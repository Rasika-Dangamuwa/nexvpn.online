CREATE TABLE IF NOT EXISTS system_settings (
  key         VARCHAR(100) PRIMARY KEY,
  value       TEXT         NOT NULL,
  updated_at  TIMESTAMPTZ  DEFAULT NOW()
);

INSERT INTO system_settings (key, value)
VALUES ('signup_enabled', 'true')
ON CONFLICT (key) DO NOTHING;
