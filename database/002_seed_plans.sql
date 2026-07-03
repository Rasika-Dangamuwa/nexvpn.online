-- Seed default plans
INSERT INTO plans (name, price, max_devices, duration_days, usa_access, description) VALUES
  ('Sim',    300.00, 3,  30, FALSE, 'Great for mobile & SIM data users. Singapore server only.'),
  ('Fiber',  600.00, 10, 30, TRUE,  'Best for fiber users. Singapore + USA servers + torrents.'),
  ('Router', 500.00, 5,  30, TRUE,  'Optimised for home router setups. Both servers included.')
ON CONFLICT (name) DO NOTHING;

-- Seed default servers (update host to your real droplet IPs after deploy)
INSERT INTO servers (name, region, host, port, protocol, network, path, tls, sni, plan_required) VALUES
  ('Singapore', 'sg', 'sg.nexvpn.online', 443, 'vless', 'ws', '/ws', TRUE, 'zoom.us', NULL),
  ('USA',       'us', 'us.nexvpn.online', 443, 'vless', 'ws', '/ws', TRUE, 'zoom.us', 'Fiber')
ON CONFLICT DO NOTHING;
