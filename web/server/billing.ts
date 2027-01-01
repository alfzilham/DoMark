import type { Db } from './db.js';
import type { PayPal, PayPalSubscription } from './paypal.js';

export interface Entitlement {
  plan: 'free' | 'plus' | 'pro';
  status: string | null;
  periodEnd: string | null;
  subscriptionId: string | null;
}

const GRACE_MS = 3 * 24 * 60 * 60 * 1000;
const RANK = { free: 0, plus: 1, pro: 2 };

/** Statuses in which PayPal can still take money, and therefore accepts a cancel. */
const CHARGEABLE = ['APPROVED', 'ACTIVE', 'SUSPENDED'];

export function createBilling(db: Db, paypal: PayPal, now: () => number = Date.now) {
  /** Stores PayPal's current view of one subscription. PayPal is the source of truth. */
  async function save(sub: PayPalSubscription, userId: string) {
    const plan = paypal.planOf(sub.plan_id);
    if (!plan) return;
    await db.query(
      `INSERT INTO subscription (id, user_id, plan, status, period_end, mode) VALUES ($1,$2,$3,$4,$5,$6)
       ON CONFLICT (id) DO UPDATE SET plan = $3, status = $4,
         period_end = COALESCE($5, subscription.period_end), updated_at = now()`,
      [sub.id, userId, plan, sub.status, sub.billing_info?.next_billing_time ?? null, paypal.mode],
    );
  }

  /** Re-reads a subscription from PayPal. Returns its owner, or null if unknown. */
  async function refresh(id: string): Promise<string | null> {
    const sub = await paypal.getSubscription(id);
    if (!sub) return null;
    const [row] = await db.query<{ user_id: string }>('SELECT user_id FROM subscription WHERE id = $1', [id]);
    const userId = row?.user_id ?? sub.custom_id;
    if (!userId) return null;
    const [account] = await db.query('SELECT id FROM "user" WHERE id = $1', [userId]);
    if (!account) {
      // Deleted account: store nothing, and stop anything that could still charge
      // (a checkout left open can be approved after the deletion).
      if (CHARGEABLE.includes(sub.status)) await paypal.cancel(id);
      return null;
    }
    await save(sub, userId);
    return userId;
  }

  async function entitlement(userId: string): Promise<Entitlement> {
    const rows = await db.query<{ id: string; plan: 'plus' | 'pro'; status: string; period_end: Date | null; last_payment: string | null }>(
      `SELECT s.id, s.plan, s.status, s.period_end,
         (SELECT p.status FROM payment p WHERE p.subscription_id = s.id AND p.mode = s.mode AND p.status <> 'FAILED'
           ORDER BY p.paid_at DESC, p.id DESC LIMIT 1) AS last_payment
       FROM subscription s WHERE s.user_id = $1 AND s.mode = $2`,
      [userId, paypal.mode],
    );
    let best: Entitlement = { plan: 'free', status: null, periodEnd: null, subscriptionId: null };
    for (const r of rows) {
      if (!['ACTIVE', 'CANCELLED', 'SUSPENDED'].includes(r.status) || !r.period_end) continue;
      // Cancelled and refunded: the money went back, so the rest of the period ends too.
      if (r.status === 'CANCELLED' && r.last_payment === 'REFUNDED') continue;
      const end = new Date(r.period_end).getTime();
      // An active subscription gets a few days in case the renewal webhook is late.
      if (end + (r.status === 'ACTIVE' ? GRACE_MS : 0) <= now()) continue;
      if (RANK[r.plan] > RANK[best.plan]) {
        best = { plan: r.plan, status: r.status, periodEnd: new Date(end).toISOString(), subscriptionId: r.id };
      }
    }
    return best;
  }

  /** Cancels every subscription that can still charge. Throws if PayPal refuses. */
  async function cancelAll(userId: string): Promise<void> {
    const rows = await db.query<{ id: string }>(
      "SELECT id FROM subscription WHERE user_id = $1 AND mode = $2 AND status IN ('APPROVAL_PENDING','APPROVED','ACTIVE','SUSPENDED')",
      [userId, paypal.mode],
    );
    for (const r of rows) {
      // PayPal rejects cancelling a checkout nobody approved, and such a checkout cannot charge.
      const sub = await paypal.getSubscription(r.id);
      if (sub && CHARGEABLE.includes(sub.status)) await paypal.cancel(r.id);
      await refresh(r.id);
    }
  }

  return { save, refresh, entitlement, cancelAll };
}

export type Billing = ReturnType<typeof createBilling>;
