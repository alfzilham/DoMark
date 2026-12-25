import { getMigrations } from 'better-auth/db/migration';
import { authOptions, type AuthDeps } from './auth.js';
import type { Db } from './db.js';
import { schema } from './schema.js';

/** Creates missing tables. Safe to run again. */
export async function migrate(db: Db, deps: AuthDeps): Promise<void> {
  const { runMigrations } = await getMigrations(authOptions(deps));
  await runMigrations();
  for (const statement of schema.split(';')) {
    if (statement.replace(/--.*$/gm, '').trim()) await db.query(statement);
  }
}
