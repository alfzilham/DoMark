import { createHmac, timingSafeEqual } from 'node:crypto';
import type { Auth } from './auth.js';
import type { Billing } from './billing.js';
import type { Db } from './db.js';
import type { PayPal, Plan } from './paypal.js';
import plans from '../src/data/plans.json' with { type: 'json' };

export interface AppDeps {
  db: Db;
  auth: Auth;
  baseUrl: string;
  /** Off until Live payments are approved; accounts work without it. */
  billing: { service: Billing; paypal: PayPal } | null;
  github?: { secret: string; repo: string; fetch?: typeof fetch };
}

const json = (body: unknown, status = 200) =>
  Response.json(body, { status, headers: { 'cache-control': 'no-store' } });
const fail = (status: number, code: string) => json({ error: code }, status);

const FORMATS = ['docx', 'pptx', 'xlsx', 'csv', 'pdf'];
const count = (v: unknown, max: number) => (Number.isInteger(v) && (v as number) >= 0 && (v as number) <= max ? (v as number) : null);

export function createApp(deps: AppDeps) {
  const { db, auth } = deps;

  async function userOf(req: Request) {
    const session = await auth.api.getSession({ headers: req.headers });
    return session?.user ?? null;
  }

  async function syncActivity(req: Request, userId: string) {
    const body = (await req.json().catch(() => null)) as { deviceId?: unknown; days?: unknown } | null;
    const device = typeof body?.deviceId === 'string' && /^[A-Za-z0-9-]{8,64}$/.test(body.deviceId) ? body.deviceId : null;
    if (!device || !Array.isArray(body?.days) || body.days.length > 400) return fail(400, 'invalid_activity');
    const rows: [string, number, number, string][] = [];
    for (const d of body.days as Record<string, unknown>[]) {
      const day = typeof d?.day === 'string' && /^\d{4}-\d{2}-\d{2}$/.test(d.day) && !Number.isNaN(Date.parse(d.day)) ? d.day : null;
      const chars = count(d?.chars, 1e12);
      const files = count(d?.files, 100000);
      if (!day || chars === null || files === null) return fail(400, 'invalid_activity');
      // Only known format names with counts are kept, so no text can ride along.
      const formats: Record<string, number> = {};
      for (const f of FORMATS) {
        const n = count((d.formats as Record<string, unknown> | undefined)?.[f], 100000);
        if (n) formats[f] = n;
      }
      rows.push([day, chars, files, JSON.stringify(formats)]);
    }
    for (const row of rows) {
      await db.query(
        `INSERT INTO activity (user_id, device_id, day, chars, files, formats) VALUES ($1,$2,$3,$4,$5,$6::jsonb)
         ON CONFLICT (user_id, device_id, day) DO UPDATE SET chars = $4, files = $5, formats = $6::jsonb`,
        [userId, device, ...row],
      );
    }
    return json({ synced: rows.length });
  }

  async function readActivity(userId: string) {
    const rows = await db.query<{ day: string; chars: string; files: string; formats: Record<string, number>[] }>(
      `SELECT to_char(day, 'YYYY-MM-DD') AS day, sum(chars) AS chars, sum(files) AS files, jsonb_agg(formats) AS formats
       FROM activity WHERE user_id = $1 AND day > current_date - 400 GROUP BY day ORDER BY day`,
      [userId],
    );
    return json({
      days: rows.map((r) => {
        const formats: Record<string, number> = {};
        for (const f of r.formats) for (const [k, v] of Object.entries(f)) formats[k] = (formats[k] ?? 0) + v;
        return { day: r.day, chars: Number(r.chars), files: Number(r.files), formats };
      }),
    });
  }

  async function paypalWebhook(req: Request) {
    if (!deps.billing) return fail(404, 'not_found');
    const { paypal, service } = deps.billing;
    const raw = await req.text();
    if (raw.length > 100_000 || !(await paypal.verifyWebhook(req.headers, raw))) return fail(400, 'bad_signature');
    const event = JSON.parse(raw) as {
      id: string;
      event_type: string;
      resource: { id?: string; sale_id?: string; billing_agreement_id?: string; amount?: { total?: string; currency?: string } };
    };
    const [seen] = await db.query('SELECT id FROM webhook_event WHERE id = $1', [event.id]);
    if (seen) return json({ duplicate: true });

    const type = event.event_type;
    if (type === 'PAYMENT.SALE.REFUNDED' || type === 'PAYMENT.SALE.REVERSED') {
      // A refund names the sale in sale_id; a reversal is the sale itself.
      await db.query(`UPDATE payment SET status = 'REFUNDED' WHERE id = $1 AND mode = $2`, [
        event.resource.sale_id ?? event.resource.id,
        paypal.mode,
      ]);
    }
    const sale = type === 'PAYMENT.SALE.COMPLETED';
    const subscriptionId = sale ? event.resource.billing_agreement_id : event.resource.id;
    if (subscriptionId && (sale || type.startsWith('BILLING.SUBSCRIPTION.'))) {
      const userId = await service.refresh(subscriptionId);
      const failed = type === 'BILLING.SUBSCRIPTION.PAYMENT.FAILED';
      if (userId && (sale || failed)) {
        const amount = event.resource.amount;
        await db.query(
          `INSERT INTO payment (id, user_id, subscription_id, amount, currency, status, mode) VALUES ($1,$2,$3,$4,$5,$6,$7)
           ON CONFLICT (id) DO NOTHING`,
          [sale ? event.resource.id : event.id, userId, subscriptionId, amount?.total ?? '', amount?.currency ?? 'USD', sale ? 'COMPLETED' : 'FAILED', paypal.mode],
        );
      }
    }
    // Recorded last: if anything above failed, PayPal's retry runs it again.
    await db.query('INSERT INTO webhook_event (id, type) VALUES ($1,$2) ON CONFLICT (id) DO NOTHING', [event.id, type]);
    return json({ ok: true });
  }

  async function billingRoute(req: Request, path: string, userId: string) {
    if (!deps.billing) return fail(403, 'billing_disabled');
    const { paypal, service } = deps.billing;
    if (path === '/billing/subscribe' && req.method === 'POST') {
      const body = (await req.json().catch(() => null)) as { plan?: string; lang?: string } | null;
      if (body?.plan !== 'plus' && body?.plan !== 'pro') return fail(400, 'invalid_plan');
      if ((await service.entitlement(userId)).status === 'ACTIVE') return fail(409, 'already_subscribed');
      const lang = body.lang === 'en' ? 'en' : 'id';
      const created = await paypal.createSubscription({
        plan: body.plan as Plan,
        userId,
        returnUrl: `${deps.baseUrl}/${lang}/paypal/success/`,
        cancelUrl: `${deps.baseUrl}/${lang}/paypal/cancel/`,
      });
      // Pending until PayPal says otherwise; returning to the app grants nothing.
      await db.query(
        `INSERT INTO subscription (id, user_id, plan, status, mode) VALUES ($1,$2,$3,'APPROVAL_PENDING',$4) ON CONFLICT (id) DO NOTHING`,
        [created.id, userId, body.plan, paypal.mode],
      );
      return json({ subscriptionId: created.id, approveUrl: created.approveUrl });
    }
    if (path === '/billing/refresh' && req.method === 'POST') {
      const rows = await db.query<{ id: string }>(
        "SELECT id FROM subscription WHERE user_id = $1 AND mode = $2 AND status NOT IN ('CANCELLED','EXPIRED')",
        [userId, paypal.mode],
      );
      for (const r of rows) await service.refresh(r.id);
      return json(await service.entitlement(userId));
    }
    if (path === '/billing/cancel' && req.method === 'POST') {
      await service.cancelAll(userId);
      return json(await service.entitlement(userId));
    }
    if (path === '/billing/payments' && req.method === 'GET') {
      const payments = await db.query(
        'SELECT id, amount, currency, status, paid_at AS "paidAt" FROM payment WHERE user_id = $1 AND mode = $2 ORDER BY paid_at DESC LIMIT 50',
        [userId, paypal.mode],
      );
      return json({ payments });
    }
    return fail(404, 'not_found');
  }

  async function githubWebhook(req: Request) {
    const gh = deps.github;
    if (!gh) return fail(404, 'not_found');
    const raw = await req.text();
    const expected = Buffer.from(`sha256=${createHmac('sha256', gh.secret).update(raw).digest('hex')}`);
    const given = Buffer.from(req.headers.get('x-hub-signature-256') ?? '');
    if (given.length !== expected.length || !timingSafeEqual(given, expected)) return fail(401, 'bad_signature');
    if (req.headers.get('x-github-event') !== 'release') return json({ ignored: true });
    // The payload is only a signal; the list is read from GitHub itself.
    const res = await (gh.fetch ?? fetch)(`https://api.github.com/repos/${gh.repo}/releases?per_page=30`, {
      headers: { accept: 'application/vnd.github+json', 'user-agent': 'domark-web' },
    });
    if (!res.ok) return fail(502, 'github_unavailable');
    const releases = ((await res.json()) as { tag_name: string; published_at: string; body: string | null; draft: boolean; prerelease: boolean }[])
      .filter((r) => !r.draft && !r.prerelease)
      .map((r) => ({ version: r.tag_name, date: r.published_at.slice(0, 10), notes: (r.body ?? '').slice(0, 8000) }));
    await db.query(
      `INSERT INTO kv (key, value) VALUES ('changelog', $1::jsonb) ON CONFLICT (key) DO UPDATE SET value = $1::jsonb, updated_at = now()`,
      [JSON.stringify(releases)],
    );
    return json({ releases: releases.length });
  }

  async function route(req: Request): Promise<Response> {
    const path = new URL(req.url).pathname.replace(/^\/api/, '').replace(/\/$/, '') || '/';
    if (path.startsWith('/auth/')) return auth.handler(req);
    if (path === '/health') return json({ ok: true, billing: deps.billing !== null });
    if (path === '/plans') return json(plans);
    if (path === '/paypal/webhook' && req.method === 'POST') return paypalWebhook(req);
    if (path === '/github/webhook' && req.method === 'POST') return githubWebhook(req);
    if (path === '/changelog' && req.method === 'GET') {
      const [row] = await db.query<{ value: unknown }>("SELECT value FROM kv WHERE key = 'changelog'");
      return json({ releases: row?.value ?? [] });
    }

    const user = await userOf(req);
    if (!user) return fail(401, 'signed_out');
    if (path === '/me' && req.method === 'GET') {
      const entitlement = deps.billing
        ? await deps.billing.service.entitlement(user.id)
        : { plan: 'free', status: null, periodEnd: null, subscriptionId: null };
      return json({
        user: { id: user.id, email: user.email, name: user.name },
        entitlement,
        billingEnabled: deps.billing !== null,
        billingMode: deps.billing?.paypal.mode ?? null,
        // The app offers the paid plans once, right after an account is made.
        newAccount: Date.now() - new Date(user.createdAt).getTime() < 10 * 60_000,
      });
    }
    if (path === '/activity' && req.method === 'PUT') return syncActivity(req, user.id);
    if (path === '/activity' && req.method === 'GET') return readActivity(user.id);
    if (path.startsWith('/billing/')) return billingRoute(req, path, user.id);
    return fail(404, 'not_found');
  }

  return async (req: Request): Promise<Response> => {
    try {
      return await route(req);
    } catch (e) {
      // Message only: request bodies, tokens and addresses never reach the logs.
      console.error('api_error', e instanceof Error ? e.message.slice(0, 80) : 'unknown');
      return fail(500, 'server_error');
    }
  };
}

/** Rows that belong to an account, removed with it. Payments stay with PayPal. */
export async function deleteUserData(db: Db, userId: string): Promise<void> {
  // A live subscription that was not cancelled first would keep charging: keep the
  // account. This happens when billing is off or the deployment runs in sandbox mode.
  const charging = await db.query(
    "SELECT id FROM subscription WHERE user_id = $1 AND mode = 'live' AND status IN ('APPROVED','ACTIVE','SUSPENDED')",
    [userId],
  );
  if (charging.length) throw new Error('live_subscription_not_cancelled');

  // Email codes are keyed "<kind>-otp-<email>"; a change of email adds "-<new email>".
  await db.query(
    `DELETE FROM verification v USING "user" u WHERE u.id = $1
       AND (right(v.identifier, length(u.email) + 5) = '-otp-' || u.email
         OR starts_with(v.identifier, 'change-email-otp-' || u.email || '-'))`,
    [userId],
  );
  for (const table of ['activity', 'payment', 'subscription']) {
    await db.query(`DELETE FROM ${table} WHERE user_id = $1`, [userId]);
  }
}
