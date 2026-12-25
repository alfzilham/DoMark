/**
 * Local backend for trying the app: in-memory database (lost on restart), codes printed
 * here instead of emailed, PayPal sandbox when the root .env has the plan ids.
 *   npm run dev:api            then point the app at http://10.0.2.2:8787 (emulator)
 */
import { readFileSync } from 'node:fs';
import { createServer } from 'node:http';
import { testBackend } from '../server/testing.js';

const env: Record<string, string> = {};
for (const line of readFileSync(new URL('../../.env', import.meta.url), 'utf8').split(/\r?\n/)) {
  const m = /^\s*([A-Z0-9_]+)\s*=\s*(.*?)\s*$/.exec(line);
  if (m) env[m[1]] = m[2].replace(/^(["'])(.*)\1$/, '$2');
}
const port = Number(process.env.PORT ?? 8787);
const baseUrl = process.env.BASE_URL ?? `http://10.0.2.2:${port}`;
const paypal = env.PAYPAL_PLAN_PLUS_SANDBOX
  ? {
      clientId: env.PAYPAL_CLIENT_ID_SANDBOX,
      clientSecret: env.PAYPAL_CLIENT_SECRET_SANDBOX,
      webhookId: env.PAYPAL_WEBHOOK_ID_SANDBOX ?? '',
      plans: { plus: env.PAYPAL_PLAN_PLUS_SANDBOX, pro: env.PAYPAL_PLAN_PRO_SANDBOX },
    }
  : null;
const { app, db } = await testBackend({
  baseUrl,
  paypal,
  onCode: (email, code, kind) => console.log(`[dev code] ${kind} for ${email}: ${code}`),
});

// DEV_GRANT=email:plan marks that account as subscribed, to try paid limits
// without a PayPal buyer. Local development only.
const [grantEmail, grantPlan] = (process.env.DEV_GRANT ?? '').split(':');
if (grantEmail && grantPlan) {
  setInterval(() => {
    void db.query(
      `INSERT INTO subscription (id, user_id, plan, status, period_end)
       SELECT 'DEV-GRANT', id, $2, 'ACTIVE', now() + interval '30 days' FROM "user" WHERE email = $1
       ON CONFLICT (id) DO NOTHING`,
      [grantEmail, grantPlan],
    );
  }, 1000);
}

createServer(async (req, res) => {
  const chunks: Buffer[] = [];
  for await (const c of req) chunks.push(c as Buffer);
  const headers = new Headers();
  for (const [k, v] of Object.entries(req.headers)) if (typeof v === 'string') headers.set(k, v);
  const out = await app(
    new Request(new URL(req.url ?? '/', baseUrl), {
      method: req.method,
      headers,
      body: chunks.length ? Buffer.concat(chunks) : undefined,
    }),
  );
  res.statusCode = out.status;
  out.headers.forEach((v, k) => res.setHeader(k, v));
  res.end(Buffer.from(await out.arrayBuffer()));
}).listen(port, '127.0.0.1', () => console.log(`api on http://127.0.0.1:${port} (app base ${baseUrl}), billing ${paypal ? 'sandbox' : 'off'}`));
