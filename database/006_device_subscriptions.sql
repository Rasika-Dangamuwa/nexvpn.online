-- Device subscription plans
CREATE TABLE IF NOT EXISTS device_plans (
  id          SERIAL PRIMARY KEY,
  name        TEXT NOT NULL,
  price       DECIMAL(10,2) NOT NULL,
  duration_days INT NOT NULL DEFAULT 30,
  description TEXT,
  is_active   BOOLEAN DEFAULT TRUE,
  created_at  TIMESTAMPTZ DEFAULT NOW()
);

INSERT INTO device_plans (name, price, duration_days, description) VALUES
  ('1 Month Basic',  300.00, 30, '1-month access — Singapore server'),
  ('1 Month Premium',600.00, 30, '1-month access — Singapore + USA servers')
ON CONFLICT DO NOTHING;

-- Subscription fields on devices
ALTER TABLE devices ADD COLUMN IF NOT EXISTS subscription_expires_at TIMESTAMPTZ;
ALTER TABLE devices ADD COLUMN IF NOT EXISTS payment_status TEXT DEFAULT 'none';
  -- 'none' | 'pending' | 'confirmed' | 'rejected'

-- Payment records
CREATE TABLE IF NOT EXISTS device_payments (
  id             UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  device_id      UUID NOT NULL REFERENCES devices(id) ON DELETE CASCADE,
  user_id        UUID NOT NULL REFERENCES users(id),
  plan_id        INT  NOT NULL REFERENCES device_plans(id),
  amount         DECIMAL(10,2) NOT NULL,
  payment_type   TEXT NOT NULL DEFAULT 'new',   -- 'new' | 'extend'
  bank_slip_data TEXT,                           -- base64 image
  bank_slip_name TEXT,
  status         TEXT NOT NULL DEFAULT 'pending',-- 'pending' | 'confirmed' | 'rejected'
  admin_note     TEXT,
  new_expires_at TIMESTAMPTZ NOT NULL,           -- expiry the device was set to on submit
  created_at     TIMESTAMPTZ DEFAULT NOW(),
  reviewed_at    TIMESTAMPTZ,
  reviewed_by    UUID REFERENCES users(id)
);

CREATE INDEX IF NOT EXISTS idx_device_payments_device_id ON device_payments(device_id);
CREATE INDEX IF NOT EXISTS idx_device_payments_status    ON device_payments(status);
