import { neonConfig, Pool } from '@neondatabase/serverless';
import { createApp, deleteUserData } from './app.js';
import { createAuth } from './auth.js';
import { createBilling } from './billing.js';
import type { Db } from './db.js';
import { resendSender } from './email.js';
import { createPayPal } from './paypal.js';

function required(env: NodeJS.ProcessEnv, name: string): string {
  const value = env[name];
  if (!value) throw new Error(`missing_env:${name}`);
  return value;
}

export function neonDb(url: string): Db {
  neonConfig.webSocketConstructor = globalThis.WebSocket;
  const pool = new Pool({ connectionString: url });
  return { auth: pool, query: async (sql, params) => (await pool.query(sql, params)).rows };
}

/** Wires the production services from environment variables. */
export function appFromEnv(env: NodeJS.ProcessEnv = process.env) {
  const db = neonDb(required(env, 'DATABASE_URL'));
  const baseUrl = env.APP_BASE_URL || (env.VERCEL_URL ? `https://${env.VERCEL_URL}` : 'https://domark.xyz');
  const paypal =
    env.BILLING_ENABLED === 'true'
      ? createPayPal({
          clientId: required(env, 'PAYPAL_CLIENT_ID_SANDBOX'),
          clientSecret: required(env, 'PAYPAL_CLIENT_SECRET_SANDBOX'),
          webhookId: required(env, 'PAYPAL_WEBHOOK_ID_SANDBOX'),
          plans: { plus: required(env, 'PAYPAL_PLAN_PLUS_SANDBOX'), pro: required(env, 'PAYPAL_PLAN_PRO_SANDBOX') },
        })
      : null;
  const service = paypal ? createBilling(db, paypal) : null;
  const auth = createAuth({
    database: db.auth,
    baseUrl,
    secret: required(env, 'BETTER_AUTH_SECRET'),
    sendCode: resendSender(required(env, 'RESEND_API_KEY'), env.EMAIL_FROM || 'DoMark <no-reply@domark.xyz>'),
    beforeDelete: async (userId) => {
      // Cancel first: if PayPal refuses, the account stays.
      await service?.cancelAll(userId);
      await deleteUserData(db, userId);
    },
  });
  return createApp({
    db,
    auth,
    baseUrl,
    billing: paypal && service ? { service, paypal } : null,
    github: env.GITHUB_WEBHOOK_SECRET ? { secret: env.GITHUB_WEBHOOK_SECRET, repo: 'alfzilham/DoMark' } : undefined,
  });
}
