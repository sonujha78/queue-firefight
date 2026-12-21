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
