/** Tables owned by DoMark. Better Auth creates its own (see migrate.ts). */
export const schema = `
CREATE TABLE IF NOT EXISTS subscription (
  id text PRIMARY KEY,
  user_id text NOT NULL,
  plan text NOT NULL,
  status text NOT NULL,
  period_end timestamptz,
  updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS subscription_user ON subscription (user_id);

CREATE TABLE IF NOT EXISTS payment (
  id text PRIMARY KEY,
  user_id text NOT NULL,
  subscription_id text NOT NULL,
  amount text NOT NULL,
  currency text NOT NULL,
  status text NOT NULL,
  paid_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS payment_user ON payment (user_id);

-- Sandbox and live can share a database, so a row only counts in the mode that wrote it.
ALTER TABLE subscription ADD COLUMN IF NOT EXISTS mode text NOT NULL DEFAULT 'sandbox';
ALTER TABLE payment ADD COLUMN IF NOT EXISTS mode text NOT NULL DEFAULT 'sandbox';

CREATE TABLE IF NOT EXISTS webhook_event (
  id text PRIMARY KEY,
  type text NOT NULL,
  received_at timestamptz NOT NULL DEFAULT now()
);

-- Daily numbers only, per device. Never document content or file names.
CREATE TABLE IF NOT EXISTS activity (
  user_id text NOT NULL,
  device_id text NOT NULL,
  day date NOT NULL,
  chars bigint NOT NULL,
  files integer NOT NULL,
  formats jsonb NOT NULL,
  PRIMARY KEY (user_id, device_id, day)
);

CREATE TABLE IF NOT EXISTS kv (
  key text PRIMARY KEY,
  value jsonb NOT NULL,
  updated_at timestamptz NOT NULL DEFAULT now()
);
`;
