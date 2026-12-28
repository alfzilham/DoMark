/** PayPal REST. Sandbox unless PAYPAL_MODE=live. */
const PAYPAL_BASES = {
  sandbox: 'https://api-m.sandbox.paypal.com',
  live: 'https://api-m.paypal.com',
} as const;

export type PayPalMode = keyof typeof PAYPAL_BASES;

export type Plan = 'plus' | 'pro';

export interface PayPalSubscription {
  id: string;
  plan_id: string;
  status: string;
  custom_id?: string;
  billing_info?: { next_billing_time?: string };
}

export interface PayPalDeps {
  mode: PayPalMode;
  clientId: string;
  clientSecret: string;
  webhookId: string;
  plans: Record<Plan, string>;
  fetch?: typeof fetch;
}

/**
 * Credentials and ids for one mode only: PAYPAL_*_SANDBOX or PAYPAL_*_LIVE.
 * Throws on an unknown mode or a missing variable, so the modes never mix.
 */
export function paypalFromEnv(env: Record<string, string | undefined>): PayPalDeps {
  const mode = env.PAYPAL_MODE || 'sandbox';
  if (mode !== 'sandbox' && mode !== 'live') throw new Error('invalid_env:PAYPAL_MODE');
  const value = (name: string) => {
    const key = `PAYPAL_${name}_${mode.toUpperCase()}`;
    const found = env[key];
    if (!found) throw new Error(`missing_env:${key}`);
    return found;
  };
  return {
    mode,
    clientId: value('CLIENT_ID'),
    clientSecret: value('CLIENT_SECRET'),
    webhookId: value('WEBHOOK_ID'),
    plans: { plus: value('PLAN_PLUS'), pro: value('PLAN_PRO') },
  };
}

export function createPayPal(d: PayPalDeps) {
  const base = PAYPAL_BASES[d.mode];
  const http = d.fetch ?? fetch;
  let token: { value: string; until: number } | null = null;

  async function accessToken(): Promise<string> {
    if (token && token.until > Date.now()) return token.value;
    const res = await http(`${base}/v1/oauth2/token`, {
      method: 'POST',
      headers: {
        authorization: `Basic ${Buffer.from(`${d.clientId}:${d.clientSecret}`).toString('base64')}`,
        'content-type': 'application/x-www-form-urlencoded',
      },
      body: 'grant_type=client_credentials',
    });
    if (!res.ok) throw new Error(`paypal_token_${res.status}`);
    const body = (await res.json()) as { access_token: string; expires_in: number };
    token = { value: body.access_token, until: Date.now() + (body.expires_in - 60) * 1000 };
    return token.value;
  }

  async function call(path: string, init: { method?: string; body?: string; requestId?: string } = {}) {
    const headers: Record<string, string> = {
      authorization: `Bearer ${await accessToken()}`,
      'content-type': 'application/json',
    };
    if (init.requestId) headers['paypal-request-id'] = init.requestId;
    return http(`${base}${path}`, { method: init.method ?? 'GET', headers, body: init.body });
  }

  return {
    mode: d.mode,

    planOf(planId: string): Plan | null {
      return planId === d.plans.plus ? 'plus' : planId === d.plans.pro ? 'pro' : null;
    },

    async createSubscription(input: { plan: Plan; userId: string; returnUrl: string; cancelUrl: string }) {
      const res = await call('/v1/billing/subscriptions', {
        method: 'POST',
        body: JSON.stringify({
          plan_id: d.plans[input.plan],
          custom_id: input.userId,
          application_context: {
            brand_name: 'DoMark',
            shipping_preference: 'NO_SHIPPING',
            user_action: 'SUBSCRIBE_NOW',
            return_url: input.returnUrl,
            cancel_url: input.cancelUrl,
          },
        }),
      });
      if (!res.ok) throw new Error(`paypal_create_${res.status}`);
      const body = (await res.json()) as PayPalSubscription & { links: { rel: string; href: string }[] };
      const approve = body.links.find((l) => l.rel === 'approve')?.href;
      if (!approve) throw new Error('paypal_no_approve_link');
      return { id: body.id, status: body.status, approveUrl: approve };
    },

    async getSubscription(id: string): Promise<PayPalSubscription | null> {
      const res = await call(`/v1/billing/subscriptions/${encodeURIComponent(id)}`);
      if (res.status === 404) return null;
      if (!res.ok) throw new Error(`paypal_get_${res.status}`);
      return (await res.json()) as PayPalSubscription;
    },

    async cancel(id: string): Promise<void> {
      const res = await call(`/v1/billing/subscriptions/${encodeURIComponent(id)}/cancel`, {
        method: 'POST',
        body: JSON.stringify({ reason: 'Cancelled by the account owner' }),
      });
      // 422: already cancelled or never approved.
      if (!res.ok && res.status !== 422) throw new Error(`paypal_cancel_${res.status}`);
    },

    /** `raw` goes in untouched: PayPal signs the exact bytes. */
    async verifyWebhook(headers: Headers, raw: string): Promise<boolean> {
      const field = (name: string) => JSON.stringify(headers.get(name) ?? '');
      try {
        JSON.parse(raw);
      } catch {
        return false;
      }
      const body =
        `{"auth_algo":${field('paypal-auth-algo')},"cert_url":${field('paypal-cert-url')},` +
        `"transmission_id":${field('paypal-transmission-id')},"transmission_sig":${field('paypal-transmission-sig')},` +
        `"transmission_time":${field('paypal-transmission-time')},"webhook_id":${JSON.stringify(d.webhookId)},` +
        `"webhook_event":${raw}}`;
      const res = await call('/v1/notifications/verify-webhook-signature', { method: 'POST', body });
      if (!res.ok) return false;
      return ((await res.json()) as { verification_status: string }).verification_status === 'SUCCESS';
    },
  };
}

export type PayPal = ReturnType<typeof createPayPal>;
