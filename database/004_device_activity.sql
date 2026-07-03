-- Device activity tracking
ALTER TABLE devices ADD COLUMN IF NOT EXISTS last_seen_at TIMESTAMPTZ;
ALTER TABLE devices ADD COLUMN IF NOT EXISTS last_client_ip TEXT;
ALTER TABLE devices ADD COLUMN IF NOT EXISTS connection_count INT DEFAULT 0;
