-- Multi-server + REALITY protocol support

ALTER TABLE servers ADD COLUMN IF NOT EXISTS subdomain       TEXT;
ALTER TABLE servers ADD COLUMN IF NOT EXISTS status          TEXT NOT NULL DEFAULT 'ready';
  -- pending | provisioning | ready | failed | standby
ALTER TABLE servers ADD COLUMN IF NOT EXISTS provision_error TEXT;
ALTER TABLE servers ADD COLUMN IF NOT EXISTS reality_pub_key TEXT;
ALTER TABLE servers ADD COLUMN IF NOT EXISTS reality_prv_key TEXT;
ALTER TABLE servers ADD COLUMN IF NOT EXISTS reality_short_id TEXT;
ALTER TABLE servers ADD COLUMN IF NOT EXISTS reality_dest    TEXT DEFAULT 'www.microsoft.com:443';
ALTER TABLE servers ADD COLUMN IF NOT EXISTS xray_port       INT  DEFAULT 8443;
ALTER TABLE servers ADD COLUMN IF NOT EXISTS is_local        BOOLEAN NOT NULL DEFAULT FALSE;

-- Mark existing server as local + assign subdomain sg1
UPDATE servers SET is_local = TRUE, subdomain = 'sg1', status = 'ready' WHERE id = (SELECT MIN(id) FROM servers);

-- Management SSH key pair (generated once, reused for all remote server operations)
INSERT INTO system_settings (key, value) VALUES ('mgmt_ssh_public_key',  '') ON CONFLICT DO NOTHING;
INSERT INTO system_settings (key, value) VALUES ('mgmt_ssh_private_key', '') ON CONFLICT DO NOTHING;
