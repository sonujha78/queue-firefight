CREATE TABLE IF NOT EXISTS orders (
  id UUID PRIMARY KEY,
  customer_id TEXT NOT NULL,
  amount_paise BIGINT NOT NULL CHECK (amount_paise > 0),
  status TEXT NOT NULL DEFAULT 'PLACED',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS outbox (
  id BIGSERIAL PRIMARY KEY,
  order_id UUID NOT NULL REFERENCES orders(id),
  payload JSONB NOT NULL,
  published_at TIMESTAMPTZ
);
CREATE TABLE IF NOT EXISTS payments (
  order_id UUID PRIMARY KEY REFERENCES orders(id),
  amount_paise BIGINT NOT NULL CHECK (amount_paise > 0),
  paid_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS notifications (
  order_id UUID PRIMARY KEY REFERENCES orders(id),
  sent_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS gateway_charges (
  id BIGSERIAL PRIMARY KEY,
  order_id UUID NOT NULL,
  amount_paise BIGINT NOT NULL
);
ALTER TABLE gateway_charges ADD COLUMN IF NOT EXISTS refunded BOOLEAN NOT NULL DEFAULT false;
UPDATE gateway_charges g SET refunded = true
 WHERE NOT g.refunded AND EXISTS (SELECT 1 FROM gateway_charges f
   WHERE f.order_id = g.order_id AND f.id < g.id AND NOT f.refunded);
CREATE UNIQUE INDEX IF NOT EXISTS one_live_charge_per_order
  ON gateway_charges (order_id) WHERE NOT refunded;
