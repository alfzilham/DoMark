import { describe, expect, it } from 'vitest';
import { createPayPal, paypalFromEnv } from '../server/paypal.js';

const both = {
  PAYPAL_CLIENT_ID_SANDBOX: 'sb-id', PAYPAL_CLIENT_SECRET_SANDBOX: 'sb-secret', PAYPAL_WEBHOOK_ID_SANDBOX: 'sb-wh',
  PAYPAL_PLAN_PLUS_SANDBOX: 'sb-plus', PAYPAL_PLAN_PRO_SANDBOX: 'sb-pro',
  PAYPAL_CLIENT_ID_LIVE: 'lv-id', PAYPAL_CLIENT_SECRET_LIVE: 'lv-secret', PAYPAL_WEBHOOK_ID_LIVE: 'lv-wh',
  PAYPAL_PLAN_PLUS_LIVE: 'lv-plus', PAYPAL_PLAN_PRO_LIVE: 'lv-pro',
};

describe('PAYPAL_MODE', () => {
  it('uses sandbox when unset', () => {
    expect(paypalFromEnv(both)).toEqual({
      mode: 'sandbox', clientId: 'sb-id', clientSecret: 'sb-secret', webhookId: 'sb-wh',
      plans: { plus: 'sb-plus', pro: 'sb-pro' },
    });
  });

  it('uses only the live variables in live mode', () => {
    expect(paypalFromEnv({ ...both, PAYPAL_MODE: 'live' })).toEqual({
      mode: 'live', clientId: 'lv-id', clientSecret: 'lv-secret', webhookId: 'lv-wh',
      plans: { plus: 'lv-plus', pro: 'lv-pro' },
    });
  });

  it.each(['Live', 'production', ' live', 'true'])('refuses the unknown value "%s"', (value) => {
    expect(() => paypalFromEnv({ ...both, PAYPAL_MODE: value })).toThrow('invalid_env:PAYPAL_MODE');
  });

  it.each(['CLIENT_ID', 'CLIENT_SECRET', 'WEBHOOK_ID', 'PLAN_PLUS', 'PLAN_PRO'])(
    'never fills a missing live %s from sandbox',
    (name) => {
      const env: Record<string, string> = { ...both, PAYPAL_MODE: 'live' };
      delete env[`PAYPAL_${name}_LIVE`];
      expect(() => paypalFromEnv(env)).toThrow(`missing_env:PAYPAL_${name}_LIVE`);
    },
  );

  it.each([
    ['sandbox', 'api-m.sandbox.paypal.com'],
    ['live', 'api-m.paypal.com'],
  ] as const)('calls the %s API', async (mode, host) => {
    const hosts: string[] = [];
    const paypal = createPayPal({
      mode, clientId: 'i', clientSecret: 's', webhookId: 'w', plans: { plus: 'a', pro: 'b' },
      fetch: (async (url: string) => {
        hosts.push(new URL(url).host);
        return Response.json({ access_token: 't', expires_in: 3600, id: 'I-1' });
      }) as typeof fetch,
    });
    await paypal.getSubscription('I-1');
    expect(hosts).toEqual([host, host]);
  });
});
