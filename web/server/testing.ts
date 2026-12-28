/** In-memory backend for tests and local development: PGlite, captured codes, fake or real PayPal. */
import { randomBytes } from 'node:crypto';
import { PGlite } from '@electric-sql/pglite';
import { neonConfig, Pool } from '@neondatabase/serverless';
import { PGliteDialect } from 'kysely';
import { createApp, deleteUserData, type AppDeps } from './app.js';
import { createAuth, type AuthDeps, type CodeKind } from './auth.js';
import { createBilling } from './billing.js';
import type { Db } from './db.js';
import { migrate } from './migrate.js';
import { createPayPal, type PayPalDeps } from './paypal.js';

export async function memoryDb(): Promise<Db> {
  const pg = new PGlite();
  return {
    auth: { dialect: new PGliteDialect({ pglite: pg }), type: 'postgres' },
    query: async <T>(sql: string, params?: unknown[]) => (await pg.query<T>(sql, params)).rows,
  };
}

const schemas: { pool: Pool; name: string }[] = [];

/** A real Postgres confined to a new throwaway schema; `dropTestSchemas` removes it. */
export async function postgresDb(url: string): Promise<Db> {
  neonConfig.webSocketConstructor = globalThis.WebSocket;
  const name = `test_${randomBytes(6).toString('hex')}`;
  const pool = new Pool({ connectionString: url });
  pool.on('connect', (client: { query: (sql: string) => Promise<unknown> }) => {
    void client.query(`SET search_path TO ${name}`);
  });
  await pool.query(`CREATE SCHEMA ${name}`);
  schemas.push({ pool, name });
  return { auth: pool, query: async (sql, params) => (await pool.query(sql, params)).rows };
}

/** Drops only the schemas this process created. */
export async function dropTestSchemas(): Promise<void> {
  for (const { pool, name } of schemas.splice(0)) {
    await pool.query(`DROP SCHEMA ${name} CASCADE`);
    await pool.end();
  }
}

export interface TestOptions {
  baseUrl?: string;
  /** Reuse a database, to act as a second deployment on it. */
  db?: Db;
  paypal?: PayPalDeps | null;
  github?: AppDeps['github'];
  rateLimit?: boolean;
  googleClientId?: string;
  onCode?: (email: string, code: string, kind: CodeKind) => void;
}

export async function testBackend(o: TestOptions = {}) {
  const url = process.env.TEST_DATABASE_URL;
  const db = o.db ?? (url ? await postgresDb(url) : await memoryDb());
  const baseUrl = o.baseUrl ?? 'https://api.test';
  const codes = new Map<string, string>();
  const paypal = o.paypal ? createPayPal(o.paypal) : null;
  const service = paypal ? createBilling(db, paypal) : null;
  const deps: AuthDeps = {
    database: db.auth,
    baseUrl,
    secret: 'test-secret-that-is-long-enough-for-better-auth',
    googleClientId: o.googleClientId,
    rateLimit: o.rateLimit ?? false,
    sendCode: async (email, code, kind) => {
      codes.set(email, code);
      o.onCode?.(email, code, kind);
    },
    beforeDelete: async (userId) => {
      await service?.cancelAll(userId);
      await deleteUserData(db, userId);
    },
  };
  await migrate(db, deps);
  const app = createApp({
    db,
    auth: createAuth(deps),
    baseUrl,
    billing: paypal && service ? { service, paypal } : null,
    github: o.github,
  });
  return { app, db, codes, baseUrl, service };
}
