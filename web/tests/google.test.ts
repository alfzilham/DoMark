import { exportJWK, generateKeyPair, SignJWT } from 'jose';
import { afterAll, beforeAll, beforeEach, describe, expect, it, vi } from 'vitest';
import { dropTestSchemas, testBackend } from '../server/testing.js';

const CLIENT = 'test-client.apps.googleusercontent.com';
const EMAIL = 'qa@example.org';
const PASSWORD = 'correct-horse-1';

let key: CryptoKey;
beforeAll(async () => {
  const pair = await generateKeyPair('RS256');
  key = pair.privateKey;
  const jwk = { ...(await exportJWK(pair.publicKey)), kid: 'k1', alg: 'RS256', use: 'sig' };
  const real = globalThis.fetch;
  // Only Google's certificate list is faked; the token checks are the real ones.
  vi.stubGlobal('fetch', async (input: string | URL | Request, init?: RequestInit) =>
    String(input instanceof Request ? input.url : input) === 'https://www.googleapis.com/oauth2/v3/certs'
      ? Response.json({ keys: [jwk] })
      : real(input, init));
});
afterAll(async () => {
  vi.unstubAllGlobals();
  await dropTestSchemas();
});

const idToken = (claims: Record<string, unknown> = {}, audience = CLIENT) =>
  new SignJWT({ email: EMAIL, email_verified: true, name: 'QA', picture: 'https://example.org/p.png', ...claims })
    .setProtectedHeader({ alg: 'RS256', kid: 'k1' })
    .setIssuer('https://accounts.google.com')
    .setAudience(audience)
    .setSubject('google-sub-1')
    .setIssuedAt()
    .setExpirationTime('10m')
    .sign(key);

type Backend = Awaited<ReturnType<typeof testBackend>>;
function client(backend: Backend) {
  let token = '';
  return async (path: string, body?: unknown) => {
    const res = await backend.app(
      new Request(`${backend.baseUrl}/api${path}`, {
        method: body === undefined ? 'GET' : 'POST',
        headers: { origin: backend.baseUrl, 'content-type': 'application/json', ...(token ? { authorization: `Bearer ${token}` } : {}) },
        body: body === undefined ? undefined : JSON.stringify(body),
      }),
    );
    token = res.headers.get('set-auth-token') ?? token;
    const text = await res.text();
    return { status: res.status, body: (text ? JSON.parse(text) : null) as Record<string, never> };
  };
}
const google = async (call: ReturnType<typeof client>, token: string) =>
  call('/auth/sign-in/social', { provider: 'google', idToken: { token } });

describe('Google sign-in', () => {
  let backend: Backend;
  beforeEach(async () => { backend = await testBackend({ googleClientId: CLIENT }); });

  const users = () => backend.db.query<{ id: string; email: string; image: string | null }>('SELECT id, email, image FROM "user"');

  async function passwordAccount(verify: boolean) {
    const call = client(backend);
    await call('/auth/sign-up/email', { email: EMAIL, password: PASSWORD, name: 'QA' });
    if (verify) await call('/auth/email-otp/verify-email', { email: EMAIL, otp: backend.codes.get(EMAIL) });
    return call;
  }

  it('creates an account and a session, without keeping the profile picture', async () => {
    const call = client(backend);
    expect((await google(call, await idToken())).status).toBe(200);
    expect((await call('/me')).body).toMatchObject({ user: { email: EMAIL }, entitlement: { plan: 'free' } });
    expect(await users()).toMatchObject([{ email: EMAIL, image: null }]);
  });

  it('refuses a token made for another app', async () => {
    const call = client(backend);
    expect((await google(call, await idToken({}, 'someone-else'))).status).toBe(401);
    expect(await users()).toHaveLength(0);
  });

  it('links to the existing account when both emails are verified', async () => {
    await passwordAccount(true);
    const [before] = await users();
    const call = client(backend);
    expect((await google(call, await idToken())).status).toBe(200);
    expect((await call('/me')).body).toMatchObject({ user: { id: before.id } });
    expect(await users()).toHaveLength(1);
  });

  it('does not link when Google has not verified the email', async () => {
    await passwordAccount(true);
    const call = client(backend);
    expect((await google(call, await idToken({ email_verified: false }))).status).toBeGreaterThanOrEqual(400);
    expect((await call('/me')).status).toBe(401);
  });

  it('does not link to an account whose email was never verified', async () => {
    await passwordAccount(false);
    const call = client(backend);
    expect((await google(call, await idToken())).status).toBeGreaterThanOrEqual(400);
    expect((await call('/me')).status).toBe(401);
  });

  it('lets a Google-only account delete itself right after signing in', async () => {
    const call = client(backend);
    await google(call, await idToken());
    expect((await call('/auth/list-accounts')).body).toMatchObject([{ providerId: 'google' }]);
    expect((await call('/auth/delete-user', {})).status).toBe(200);
    expect(await users()).toHaveLength(0);
    expect(await backend.db.query('SELECT id FROM account')).toHaveLength(0);
  });

  it('lets a Google-only account delete itself on the web with an email code', async () => {
    await google(client(backend), await idToken());
    const web = client(backend);
    await web('/auth/email-otp/send-verification-otp', { email: EMAIL, type: 'sign-in' });
    expect((await web('/auth/sign-in/email-otp', { email: EMAIL, otp: backend.codes.get(EMAIL) })).status).toBe(200);
    expect((await web('/auth/delete-user', {})).status).toBe(200);
    expect(await users()).toHaveLength(0);
  });

  it('never creates an account from an email code', async () => {
    const call = client(backend);
    await call('/auth/email-otp/send-verification-otp', { email: 'nobody@example.org', type: 'sign-in' });
    expect(backend.codes.get('nobody@example.org')).toBeUndefined();
    expect((await call('/auth/sign-in/email-otp', { email: 'nobody@example.org', otp: '000000' })).status).toBeGreaterThanOrEqual(400);
    expect(await users()).toHaveLength(0);
  });

  /** Every value in every table, as one string. */
  async function everythingStored() {
    const tables = await backend.db.query<{ name: string }>(
      'SELECT table_name AS name FROM information_schema.tables WHERE table_schema = current_schema()',
    );
    expect(tables.map((t) => t.name)).toContain('account');
    const rows = await Promise.all(tables.map((t) => backend.db.query(`SELECT * FROM "${t.name}"`)));
    return JSON.stringify(rows);
  }

  const PICTURE = 'https://example.org/p.png';

  async function signInWithAllTokens(call: ReturnType<typeof client>, token: string) {
    return call('/auth/sign-in/social', {
      provider: 'google',
      idToken: { token, accessToken: 'google-access-secret', refreshToken: 'google-refresh-secret' },
    });
  }

  async function expectNothingFromGoogleKept(...tokens: string[]) {
    const stored = await everythingStored();
    // The payload part of a token carries the picture link, encoded.
    for (const secret of [PICTURE, 'google-access-secret', 'google-refresh-secret', ...tokens.flatMap((t) => [t, t.split('.')[1]])]) {
      expect(stored).not.toContain(secret);
    }
    expect(await backend.db.query(
      `SELECT "idToken", "accessToken", "refreshToken" FROM account WHERE "providerId" = 'google'`,
    )).toEqual([{ idToken: null, accessToken: null, refreshToken: null }]);
  }

  it('keeps no Google token or picture link, on the first sign-in and on later ones', async () => {
    const first = await idToken();
    expect((await signInWithAllTokens(client(backend), first)).status).toBe(200);
    await expectNothingFromGoogleKept(first);

    const later = await idToken({ name: 'QA again' });
    expect((await signInWithAllTokens(client(backend), later)).status).toBe(200);
    await expectNothingFromGoogleKept(first, later);
  });

  it('keeps no Google token when linking to an existing account', async () => {
    await passwordAccount(true);
    const token = await idToken();
    expect((await signInWithAllTokens(client(backend), token)).status).toBe(200);
    await expectNothingFromGoogleKept(token);
  });

  it('keeps no Google token when a signed-in person links Google', async () => {
    const call = await passwordAccount(true);
    await call('/auth/sign-in/email', { email: EMAIL, password: PASSWORD });
    const token = await idToken();
    expect((await call('/auth/link-social', {
      provider: 'google', idToken: { token, accessToken: 'google-access-secret', refreshToken: 'google-refresh-secret' },
    })).status).toBe(200);
    await expectNothingFromGoogleKept(token);
  });

  it('is off without a client id', async () => {
    const off = await testBackend();
    expect((await google(client(off), await idToken())).status).toBeGreaterThanOrEqual(400);
    expect(await off.db.query('SELECT id FROM "user"')).toHaveLength(0);
  });
});
