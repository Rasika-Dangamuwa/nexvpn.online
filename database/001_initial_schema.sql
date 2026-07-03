-- NexVPN Database Schema
-- Run as: psql -U postgres -d nexvpn -f 001_initial_schema.sql

CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- Plans
CREATE TABLE IF NOT EXISTS plans (
  id            SERIAL        PRIMARY KEY,
  name          VARCHAR(50)   NOT NULL UNIQUE,
  price         NUMERIC(10,2) NOT NULL,
  max_devices   INT           NOT NULL DEFAULT 3,
  duration_days INT           NOT NULL DEFAULT 30,
  usa_access    BOOLEAN       NOT NULL DEFAULT FALSE,
  description   TEXT,
  is_active     BOOLEAN       NOT NULL DEFAULT TRUE,
  created_at    TIMESTAMPTZ   NOT NULL DEFAULT NOW()
);

-- Users
CREATE TABLE IF NOT EXISTS users (
  id              UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
  email           VARCHAR(255) NOT NULL UNIQUE,
  password_hash   VARCHAR(255) NOT NULL,
  full_name       VARCHAR(255),
  phone           VARCHAR(30),
  role            VARCHAR(20)  NOT NULL DEFAULT 'client',
  status          VARCHAR(20)  NOT NULL DEFAULT 'active',
  plan_id         INT          REFERENCES plans(id) ON DELETE SET NULL,
  plan_expires_at TIMESTAMPTZ,
  created_at      TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
  updated_at      TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_users_email  ON users(email);
CREATE INDEX IF NOT EXISTS idx_users_status ON users(status);
CREATE INDEX IF NOT EXISTS idx_users_plan   ON users(plan_id);

-- Refresh tokens
CREATE TABLE IF NOT EXISTS refresh_tokens (
  id          UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id     UUID        NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  token_hash  VARCHAR(255) NOT NULL UNIQUE,
  expires_at  TIMESTAMPTZ  NOT NULL,
  created_at  TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_refresh_user ON refresh_tokens(user_id);

-- Servers
CREATE TABLE IF NOT EXISTS servers (
  id             SERIAL       PRIMARY KEY,
  name           VARCHAR(100) NOT NULL,
  region         VARCHAR(20)  NOT NULL,
  host           VARCHAR(255) NOT NULL,
  port           INT          NOT NULL DEFAULT 443,
  protocol       VARCHAR(20)  NOT NULL DEFAULT 'vless',
  network        VARCHAR(20)  NOT NULL DEFAULT 'ws',
  path           VARCHAR(255) NOT NULL DEFAULT '/ws',
  tls            BOOLEAN      NOT NULL DEFAULT TRUE,
  sni            VARCHAR(255) DEFAULT 'zoom.us',
  alter_id       INT          NOT NULL DEFAULT 0,
  plan_required  VARCHAR(50),
  is_active      BOOLEAN      NOT NULL DEFAULT TRUE,
  created_at     TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
  updated_at     TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

-- Devices
CREATE TABLE IF NOT EXISTS devices (
  id          UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id     UUID        NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  server_id   INT         NOT NULL REFERENCES servers(id) ON DELETE RESTRICT,
  name        VARCHAR(100) NOT NULL,
  uuid        UUID        NOT NULL UNIQUE DEFAULT gen_random_uuid(),
  is_active   BOOLEAN     NOT NULL DEFAULT TRUE,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_devices_user   ON devices(user_id);
CREATE INDEX IF NOT EXISTS idx_devices_server ON devices(server_id);
CREATE INDEX IF NOT EXISTS idx_devices_uuid   ON devices(uuid);
CREATE INDEX IF NOT EXISTS idx_devices_active ON devices(is_active);

-- Audit log
CREATE TABLE IF NOT EXISTS audit_log (
  id          BIGSERIAL   PRIMARY KEY,
  actor_id    UUID        REFERENCES users(id) ON DELETE SET NULL,
  action      VARCHAR(100) NOT NULL,
  target_type VARCHAR(50),
  target_id   TEXT,
  details     JSONB,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_audit_created ON audit_log(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_audit_actor   ON audit_log(actor_id);

-- Auto-update updated_at
CREATE OR REPLACE FUNCTION touch_updated_at()
RETURNS TRIGGER AS $$
BEGIN NEW.updated_at = NOW(); RETURN NEW; END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE TRIGGER trg_users_updated_at
  BEFORE UPDATE ON users FOR EACH ROW EXECUTE FUNCTION touch_updated_at();

CREATE OR REPLACE TRIGGER trg_servers_updated_at
  BEFORE UPDATE ON servers FOR EACH ROW EXECUTE FUNCTION touch_updated_at();

CREATE OR REPLACE TRIGGER trg_devices_updated_at
  BEFORE UPDATE ON devices FOR EACH ROW EXECUTE FUNCTION touch_updated_at();
