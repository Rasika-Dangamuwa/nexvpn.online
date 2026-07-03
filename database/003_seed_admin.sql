-- Seed admin user
-- Default password: Admin@NexVPN1  (change immediately after first login)
-- bcrypt hash of 'Admin@NexVPN1' with cost 12:
INSERT INTO users (email, password_hash, full_name, role, status)
VALUES (
  'admin@nexvpn.online',
  '$2b$12$7IgguJOV.iy.hMK/AxIwrOjAFREq2qCayIk601/YN8H4ek2tOz.3K',
  'NexVPN Admin',
  'admin',
  'active'
) ON CONFLICT (email) DO NOTHING;
