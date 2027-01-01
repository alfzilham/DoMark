import { createHmac } from 'node:crypto';
import { afterAll, beforeEach, describe, expect, it } from 'vitest';
import { dropTestSchemas, testBackend, memoryDb } from '../server/testing.js';
import { schema } from '../server/schema.js';

type Backend = Awaited<ReturnType<typeof testBackend>>;

/** PayPal as seen over HTTP, with just enough state. */
function fakePayPal() {
  const subs = new Map<string, { id: string; plan_id: string; status: string; custom_id: string; billing_info: { next_billing_time?: string } }>();
  const calls: string[] = [];
  let signatureOk = true;
  let cancelFails = false;
  let n = 0;
  const reply = (body: unknown, status = 200) => Response.json(body, { status });
  const fetchImpl = (async (input: string | URL | Request, init?: RequestInit) => {
    const path = new URL(String(input)).pathname;
    const body = typeof init?.body === 'string' && init.body.startsWith('{') ? JSON.parse(init.body) : {};
    calls.push(`${init?.method ?? 'GET'} ${path}`);
    if (path === '/v1/oauth2/token') return reply({ access_token: 't', expires_in: 3600 });
    if (path === '/v1/notifications/verify-webhook-signature') return reply({ verification_status: signatureOk ? 'SUCCESS' : 'FAILURE' });
    if (path === '/v1/billing/subscriptions') {
      const id = `I-${++n}`;
      subs.set(id, { id, plan_id: body.plan_id, status: 'APPROVAL_PENDING', custom_id: body.custom_id, billing_info: {} });
      return reply({ id, status: 'APPROVAL_PENDING', links: [{ rel: 'approve', href: `https://sandbox.paypal.test/${id}` }] }, 201);
    }
    const [, id, action] = /subscriptions\/([^/]+)(?:\/(\w+))?$/.exec(path) ?? [];
    const sub = subs.get(id);
    if (!sub) return reply({}, 404);
    if (action === 'cancel') {
      if (cancelFails) return reply({}, 500);
      // Real PayPal (sandbox): cancelling a subscription nobody approved is a 404.
      if (sub.status === 'APPROVAL_PENDING') return reply({ name: 'RESOURCE_NOT_FOUND' }, 404);
      sub.status = 'CANCELLED';
      sub.billing_info = {};
      return new Response(null, { status: 204 });
    }
    return reply(sub);
  }) as typeof fetch;
  return {
    deps: { mode: 'sandbox' as 'sandbox' | 'live', clientId: 'id', clientSecret: 'secret', webhookId: 'WH', plans: { plus: 'P-PLUS', pro: 'P-PRO' }, fetch: fetchImpl },
    subs,
    calls,
    activate(id: string, until: string) {
      const s = subs.get(id)!;
      s.status = 'ACTIVE';
      s.billing_info = { next_billing_time: until };
    },
    set signatureOk(v: boolean) { signatureOk = v; },
    set cancelFails(v: boolean) { cancelFails = v; },
  };
}

function client(backend: Backend) {
  let token = '';
  const call = async (path: string, body?: unknown, method = body === undefined ? 'GET' : 'POST', headers: Record<string, string> = {}) => {
    const res = await backend.app(
      new Request(`${backend.baseUrl}/api${path}`, {
        method,
        headers: {
          origin: backend.baseUrl,
          'content-type': 'application/json',
          ...(token ? { authorization: `Bearer ${token}` } : {}),
          ...headers,
        },
        body: body === undefined ? undefined : typeof body === 'string' ? body : JSON.stringify(body),
      }),
    );
    token = res.headers.get('set-auth-token') ?? token;
    const text = await res.text();
    return { status: res.status, body: (text ? JSON.parse(text) : null) as Record<string, never> };
  };
  return { call, get token() { return token; }, forget() { token = ''; } };
}

const EMAIL = 'qa@example.org';
const PASSWORD = 'correct-horse-1';

async function signedUp(backend: Backend, email = EMAIL) {
  const c = client(backend);
  await c.call('/auth/sign-up/email', { email, password: PASSWORD, name: 'QA' });
  await c.call('/auth/email-otp/verify-email', { email, otp: backend.codes.get(email) });
  return c;
}

const webhook = (c: ReturnType<typeof client>, id: string, type: string, resource: unknown) =>
  c.call('/paypal/webhook', { id, event_type: type, resource }, 'POST');

afterAll(dropTestSchemas, 120_000);

describe('accounts', () => {
  let backend: Backend;
  beforeEach(async () => { backend = await testBackend(); });

  it('needs the email code before a session exists', async () => {
    const c = client(backend);
    await c.call('/auth/sign-up/email', { email: EMAIL, password: PASSWORD, name: 'QA' });
    expect((await c.call('/me')).status).toBe(401);
    expect((await c.call('/auth/sign-in/email', { email: EMAIL, password: PASSWORD })).status).toBe(403);
    const code = backend.codes.get(EMAIL)!;
    const wrong = code === '000000' ? '111111' : '000000';
    expect((await c.call('/auth/email-otp/verify-email', { email: EMAIL, otp: wrong })).status).toBe(400);
    expect((await c.call('/auth/email-otp/verify-email', { email: EMAIL, otp: code })).status).toBe(200);
    const me = await c.call('/me');
    expect(me.status).toBe(200);
    expect(me.body).toMatchObject({ user: { email: EMAIL }, entitlement: { plan: 'free' }, billingEnabled: false });
  });

  it('leaves no email code behind when the account is deleted', async () => {
    const c = await signedUp(backend);
    const other = await signedUp(backend, `x${EMAIL}`);
    await other.call('/auth/email-otp/request-password-reset', { email: `x${EMAIL}` });
    await c.call('/auth/email-otp/request-password-reset', { email: EMAIL });
    await c.call('/auth/delete-user', { password: PASSWORD });
    const left = await backend.db.query<{ identifier: string }>('SELECT identifier FROM verification');
    expect(left.map((r) => r.identifier)).toEqual([`forget-password-otp-x${EMAIL}`]);
  });

  it('keeps one account per email address', async () => {
    await signedUp(backend);
    const again = client(backend);
    await again.call('/auth/sign-up/email', { email: EMAIL.toUpperCase(), password: 'another-pass-2', name: 'X' });
    const rows = await backend.db.query('SELECT id FROM "user"');
    expect(rows).toHaveLength(1);
  });

  it('resets the password with a code and ends other sessions', async () => {
    const c = await signedUp(backend);
    const other = client(backend);
    await other.call('/auth/email-otp/request-password-reset', { email: EMAIL });
    const reset = await other.call('/auth/email-otp/reset-password', { email: EMAIL, otp: backend.codes.get(EMAIL), password: 'brand-new-pass-3' });
    expect(reset.status).toBe(200);
    expect((await c.call('/me')).status).toBe(401);
    expect((await other.call('/auth/sign-in/email', { email: EMAIL, password: 'brand-new-pass-3' })).status).toBe(200);
  });

  it('lists devices and revokes one', async () => {
    const phone = await signedUp(backend);
    const tablet = client(backend);
    await tablet.call('/auth/sign-in/email', { email: EMAIL, password: PASSWORD });
    const sessions = (await phone.call('/auth/list-sessions')).body as unknown as { token: string }[];
    expect(sessions).toHaveLength(2);
    const tabletToken = sessions.find((s) => !phone.token.startsWith(s.token))!.token;
    await phone.call('/auth/revoke-session', { token: tabletToken });
    expect((await tablet.call('/me')).status).toBe(401);
    expect((await phone.call('/me')).status).toBe(200);
  });

  it('changes the email only after the code sent to the new address', async () => {
    const c = await signedUp(backend);
    expect((await c.call('/auth/email-otp/request-email-change', { newEmail: 'new@example.org' })).status).toBe(200);
    expect((await c.call('/me')).body).toMatchObject({ user: { email: EMAIL } });
    expect((await c.call('/auth/email-otp/change-email', { newEmail: 'new@example.org', otp: backend.codes.get('new@example.org') })).status).toBe(200);
    expect((await c.call('/me')).body).toMatchObject({ user: { email: 'new@example.org' } });
  });

  it('rate limits sign-in', async () => {
    const limited = await testBackend({ rateLimit: true });
    const c = client(limited);
    const statuses = [];
    for (let i = 0; i < 7; i++) {
      statuses.push((await c.call('/auth/sign-in/email', { email: EMAIL, password: 'wrong-password' }, 'POST', { 'x-forwarded-for': '203.0.113.9' })).status);
    }
    expect(statuses).toContain(429);
  });

  it('stores only daily numbers and merges devices', async () => {
    const c = await signedUp(backend);
    const day = new Date().toISOString().slice(0, 10);
    const put = (deviceId: string, chars: number) =>
      c.call('/activity', { deviceId, days: [{ day, chars, files: 1, formats: { pdf: 1, secret: 'text' } }] }, 'PUT');
    await put('device-aaaa', 100);
    await put('device-aaaa', 150);
    await put('device-bbbb', 50);
    expect((await c.call('/activity')).body).toEqual({ days: [{ day, chars: 200, files: 2, formats: { pdf: 2 } }] });
    expect((await c.call('/activity', { deviceId: 'device-aaaa', days: [{ day: 'x', chars: 1, files: 1 }] }, 'PUT')).status).toBe(400);
  });

  it('refuses billing while it is off', async () => {
    const c = await signedUp(backend);
    expect((await c.call('/billing/subscribe', { plan: 'plus' })).status).toBe(403);
    expect((await c.call('/paypal/webhook', { id: 'x' })).status).toBe(404);
  });

  it('deletes the account and its data', async () => {
    const c = await signedUp(backend);
    await c.call('/activity', { deviceId: 'device-aaaa', days: [{ day: '2026-12-25', chars: 1, files: 1 }] }, 'PUT');
    expect((await c.call('/auth/delete-user', { password: PASSWORD })).status).toBe(200);
    expect(await backend.db.query('SELECT id FROM "user"')).toHaveLength(0);
    expect(await backend.db.query('SELECT * FROM activity')).toHaveLength(0);
  });
});

describe('subscriptions', () => {
  let backend: Backend;
  let paypal: ReturnType<typeof fakePayPal>;
  let c: ReturnType<typeof client>;
  const until = new Date(Date.now() + 30 * 86_400_000).toISOString();

  beforeEach(async () => {
    paypal = fakePayPal();
    backend = await testBackend({ paypal: paypal.deps });
    c = await signedUp(backend);
  });

  const subscribe = async () => (await c.call('/billing/subscribe', { plan: 'plus', lang: 'en' })).body as unknown as { subscriptionId: string; approveUrl: string };

  it('grants nothing until PayPal reports the subscription active', async () => {
    const { subscriptionId, approveUrl } = await subscribe();
    expect(approveUrl).toContain(subscriptionId);
    expect((await c.call('/billing/refresh', {})).body).toMatchObject({ plan: 'free' });
    paypal.activate(subscriptionId, until);
    expect((await c.call('/billing/refresh', {})).body).toMatchObject({ plan: 'plus', status: 'ACTIVE' });
    expect((await c.call('/billing/subscribe', { plan: 'pro' })).status).toBe(409);
  });

  it('rejects a webhook with a bad signature', async () => {
    const { subscriptionId } = await subscribe();
    paypal.activate(subscriptionId, until);
    paypal.signatureOk = false;
    expect((await webhook(c, 'WH-1', 'BILLING.SUBSCRIPTION.ACTIVATED', { id: subscriptionId })).status).toBe(400);
    expect((await c.call('/me')).body).toMatchObject({ entitlement: { plan: 'free' } });
  });

  it('handles a repeated event once and records the payment once', async () => {
    const { subscriptionId } = await subscribe();
    paypal.activate(subscriptionId, until);
    const sale = { id: 'SALE-1', billing_agreement_id: subscriptionId, amount: { total: '2.99', currency: 'USD' } };
    await webhook(c, 'WH-2', 'PAYMENT.SALE.COMPLETED', sale);
    expect((await webhook(c, 'WH-2', 'PAYMENT.SALE.COMPLETED', sale)).body).toEqual({ duplicate: true });
    await webhook(c, 'WH-3', 'PAYMENT.SALE.COMPLETED', sale);
    expect((await c.call('/billing/payments')).body).toMatchObject({ payments: [{ id: 'SALE-1', amount: '2.99', status: 'COMPLETED' }] });
    expect(((await c.call('/billing/payments')).body as unknown as { payments: unknown[] }).payments).toHaveLength(1);
    expect((await c.call('/me')).body).toMatchObject({ entitlement: { plan: 'plus' } });
  });

  it('keeps access until the paid period ends after cancelling', async () => {
    const { subscriptionId } = await subscribe();
    paypal.activate(subscriptionId, until);
    await c.call('/billing/refresh', {});
    expect((await c.call('/billing/cancel', {})).body).toMatchObject({ plan: 'plus', status: 'CANCELLED', periodEnd: until });
  });

  it('cancels at PayPal before deleting, and keeps the account if that fails', async () => {
    const { subscriptionId } = await subscribe();
    paypal.activate(subscriptionId, until);
    await c.call('/billing/refresh', {});
    paypal.cancelFails = true;
    expect((await c.call('/auth/delete-user', { password: PASSWORD })).status).toBeGreaterThanOrEqual(400);
    expect(await backend.db.query('SELECT id FROM "user"')).toHaveLength(1);
    paypal.cancelFails = false;
    expect((await c.call('/auth/delete-user', { password: PASSWORD })).status).toBe(200);
    expect(paypal.subs.get(subscriptionId)!.status).toBe('CANCELLED');
    expect(await backend.db.query('SELECT * FROM subscription')).toHaveLength(0);
  });

  const stored = async () => [
    ...(await backend.db.query('SELECT id FROM subscription')),
    ...(await backend.db.query('SELECT id FROM payment')),
  ];

  it('deletes an account that left a checkout unfinished', async () => {
    await subscribe();
    expect((await c.call('/billing/cancel', {})).status).toBe(200);
    expect((await c.call('/auth/delete-user', { password: PASSWORD })).status).toBe(200);
    expect(await backend.db.query('SELECT id FROM "user"')).toHaveLength(0);
    expect(await stored()).toHaveLength(0);
  });

  it('stores nothing when PayPal reports on a deleted account', async () => {
    const { subscriptionId } = await subscribe();
    paypal.activate(subscriptionId, until);
    await c.call('/billing/refresh', {});
    await c.call('/auth/delete-user', { password: PASSWORD });
    await webhook(c, 'WH-9', 'BILLING.SUBSCRIPTION.CANCELLED', { id: subscriptionId });
    await webhook(c, 'WH-10', 'PAYMENT.SALE.COMPLETED', { id: 'SALE-9', billing_agreement_id: subscriptionId, amount: { total: '2.99', currency: 'USD' } });
    expect(await stored()).toHaveLength(0);
  });

  it('cancels a subscription that is approved after the account was deleted', async () => {
    const { subscriptionId } = await subscribe();
    expect((await c.call('/auth/delete-user', { password: PASSWORD })).status).toBe(200);
    paypal.activate(subscriptionId, until);
    expect((await webhook(c, 'WH-11', 'BILLING.SUBSCRIPTION.ACTIVATED', { id: subscriptionId })).status).toBe(200);
    expect(paypal.subs.get(subscriptionId)!.status).toBe('CANCELLED');
    expect(await stored()).toHaveLength(0);
  });
});

describe('sandbox and live share one database', () => {
  const until = new Date(Date.now() + 30 * 86_400_000).toISOString();

  /** A sandbox deployment with one active Plus subscriber. */
  async function subscriber(mode: 'sandbox' | 'live') {
    const paypal = fakePayPal();
    const backend = await testBackend({ paypal: { ...paypal.deps, mode } });
    const c = await signedUp(backend);
    const { subscriptionId } = (await c.call('/billing/subscribe', { plan: 'plus' })).body as unknown as { subscriptionId: string };
    paypal.activate(subscriptionId, until);
    await webhook(c, 'WH-S', 'PAYMENT.SALE.COMPLETED', { id: 'SALE-S', billing_agreement_id: subscriptionId, amount: { total: '2.99', currency: 'USD' } });
    expect((await c.call('/me')).body).toMatchObject({ entitlement: { plan: 'plus' }, billingMode: mode });
    return { paypal, backend, c, subscriptionId };
  }

  /** Another deployment on the same database. */
  async function deployment(first: Awaited<ReturnType<typeof subscriber>>, paypal: ReturnType<typeof fakePayPal> | null, mode: 'sandbox' | 'live') {
    const backend = await testBackend({ db: first.backend.db, paypal: paypal && { ...paypal.deps, mode } });
    const c = client(backend);
    await c.call('/auth/sign-in/email', { email: EMAIL, password: PASSWORD });
    return c;
  }

  it('gives no live entitlement or payment history for a sandbox subscription', async () => {
    const first = await subscriber('sandbox');
    const livePayPal = fakePayPal();
    const live = await deployment(first, livePayPal, 'live');
    expect((await live.call('/me')).body).toMatchObject({ entitlement: { plan: 'free' }, billingMode: 'live' });
    expect((await live.call('/billing/payments')).body).toEqual({ payments: [] });
    expect((await live.call('/billing/refresh', {})).body).toMatchObject({ plan: 'free' });
    expect(livePayPal.calls).toEqual([]);
    expect((await live.call('/billing/subscribe', { plan: 'plus' })).status).toBe(200);
  });

  it('deletes a live account that only has a sandbox subscription', async () => {
    const first = await subscriber('sandbox');
    const live = await deployment(first, fakePayPal(), 'live');
    expect((await live.call('/auth/delete-user', { password: PASSWORD })).status).toBe(200);
  });

  it('cancels a live subscription and then deletes the account in live mode', async () => {
    const { paypal, backend, c, subscriptionId } = await subscriber('live');
    expect((await c.call('/auth/delete-user', { password: PASSWORD })).status).toBe(200);
    expect(paypal.subs.get(subscriptionId)!.status).toBe('CANCELLED');
    expect(await backend.db.query('SELECT id FROM "user"')).toHaveLength(0);
  });

  it.each(['sandbox', 'off'])('keeps an account whose live subscription a %s deployment cannot cancel', async (kind) => {
    const first = await subscriber('live');
    const other = await deployment(first, kind === 'off' ? null : fakePayPal(), 'sandbox');
    expect((await other.call('/auth/delete-user', { password: PASSWORD })).status).toBeGreaterThanOrEqual(400);
    expect(await first.backend.db.query('SELECT id FROM "user"')).toHaveLength(1);
    expect(await first.backend.db.query('SELECT id FROM subscription')).toHaveLength(1);
  });
});

describe('upgrading an existing database', () => {
  it('marks stored subscriptions and payments as sandbox', async () => {
    const db = await memoryDb();
    await db.query('CREATE TABLE subscription (id text PRIMARY KEY, user_id text NOT NULL, plan text NOT NULL, status text NOT NULL, period_end timestamptz, updated_at timestamptz NOT NULL DEFAULT now())');
    await db.query("INSERT INTO subscription (id, user_id, plan, status) VALUES ('I-OLD','u','pro','ACTIVE')");
    for (const s of schema.split(';')) if (s.replace(/--.*$/gm, '').trim()) await db.query(s);
    expect(await db.query('SELECT mode FROM subscription')).toEqual([{ mode: 'sandbox' }]);
  });
});

describe('subscription events and refunds', () => {
  const until = new Date(Date.now() + 30 * 86_400_000).toISOString();

  async function paid() {
    const paypal = fakePayPal();
    const backend = await testBackend({ paypal: paypal.deps });
    const c = await signedUp(backend);
    const { subscriptionId } = (await c.call('/billing/subscribe', { plan: 'plus' })).body as unknown as { subscriptionId: string };
    paypal.activate(subscriptionId, until);
    await webhook(c, 'WH-1', 'PAYMENT.SALE.COMPLETED', { id: 'SALE-1', billing_agreement_id: subscriptionId, amount: { total: '2.99', currency: 'USD' } });
    const plan = async () => ((await c.call('/me')).body as unknown as { entitlement: { plan: string } }).entitlement.plan;
    const history = async () => ((await c.call('/billing/payments')).body as unknown as { payments: { status: string }[] }).payments.map((p) => p.status);
    return { paypal, c, subscriptionId, plan, history };
  }

  it('follows an update and a re-activation', async () => {
    const { paypal, c, subscriptionId, plan } = await paid();
    const sub = paypal.subs.get(subscriptionId)!;
    sub.plan_id = 'P-PRO';
    await webhook(c, 'WH-2', 'BILLING.SUBSCRIPTION.UPDATED', { id: subscriptionId });
    expect(await plan()).toBe('pro');
    sub.status = 'EXPIRED';
    await webhook(c, 'WH-3', 'BILLING.SUBSCRIPTION.EXPIRED', { id: subscriptionId });
    expect(await plan()).toBe('free');
    sub.status = 'ACTIVE';
    await webhook(c, 'WH-4', 'BILLING.SUBSCRIPTION.RE-ACTIVATED', { id: subscriptionId });
    expect(await plan()).toBe('pro');
  });

  it.each(['PAYMENT.SALE.REFUNDED', 'PAYMENT.SALE.REVERSED'])('records %s and keeps an active plan', async (type) => {
    const { c, plan, history } = await paid();
    await webhook(c, 'WH-R', type, type.endsWith('REFUNDED') ? { id: 'R-1', sale_id: 'SALE-1' } : { id: 'SALE-1' });
    expect(await history()).toEqual(['REFUNDED']);
    expect(await plan()).toBe('plus');
  });

  it('ends access when a cancelled subscription is refunded, in either order', async () => {
    for (const order of [['cancel', 'refund'], ['refund', 'cancel']]) {
      const { c, plan } = await paid();
      for (const step of order) {
        if (step === 'cancel') await c.call('/billing/cancel', {});
        else await webhook(c, 'WH-R', 'PAYMENT.SALE.REFUNDED', { id: 'R-1', sale_id: 'SALE-1' });
      }
      expect(await plan(), order.join(' then ')).toBe('free');
    }
  }, 30_000);
});

describe('new account flag', () => {
  it('is true right after sign-up and false later', async () => {
    const backend = await testBackend();
    const c = await signedUp(backend);
    expect((await c.call('/me')).body).toMatchObject({ newAccount: true });
    await backend.db.query(`UPDATE "user" SET "createdAt" = now() - interval '1 day'`);
    await c.call('/auth/sign-in/email', { email: EMAIL, password: PASSWORD });
    expect((await c.call('/me')).body).toMatchObject({ newAccount: false });
  });
});

describe('changelog webhook', () => {
  it('accepts only a signed release event and serves the list', async () => {
    const releases = [{ tag_name: 'v9.9.9', published_at: '2026-12-25T00:00:00Z', body: 'notes', draft: false, prerelease: false }];
    const backend = await testBackend({ github: { secret: 's', repo: 'o/r', fetch: (async () => Response.json(releases)) as typeof fetch } });
    const c = client(backend);
    const payload = JSON.stringify({ action: 'published' });
    const signature = `sha256=${createHmac('sha256', 's').update(payload).digest('hex')}`;
    expect((await c.call('/github/webhook', payload, 'POST', { 'x-github-event': 'release', 'x-hub-signature-256': 'sha256=00' })).status).toBe(401);
    expect((await c.call('/github/webhook', payload, 'POST', { 'x-github-event': 'release', 'x-hub-signature-256': signature })).status).toBe(200);
    expect((await c.call('/changelog')).body).toEqual({ releases: [{ version: 'v9.9.9', date: '2026-12-25', notes: 'notes' }] });
  });
});
