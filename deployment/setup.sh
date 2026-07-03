#!/bin/bash
# NexVPN — DigitalOcean droplet setup script
# Run as root on a fresh Ubuntu 22.04 droplet
# Usage: bash setup.sh

set -euo pipefail

DOMAIN="nexvpn.online"
APP_USER="nexvpn"
APP_DIR="/opt/nexvpn"
WEB_DIR="/var/www/nexvpn/web"
DB_NAME="nexvpn"
DB_USER="nexvpn_user"
DB_PASS="$(openssl rand -base64 24 | tr -d '/+=')"

echo "=== NexVPN Server Setup ==="
echo "Domain: $DOMAIN"

# ── 1. System update ──────────────────────────────────────────
apt-get update -y && apt-get upgrade -y
apt-get install -y nginx certbot python3-certbot-nginx \
    postgresql postgresql-contrib ufw curl git rsync

# ── 2. Install Dart SDK ───────────────────────────────────────
if ! command -v dart &>/dev/null; then
    apt-get install -y apt-transport-https
    wget -qO- https://dl-ssl.google.com/linux/linux_signing_key.pub \
        | gpg --dearmor -o /usr/share/keyrings/dart.gpg
    echo 'deb [signed-by=/usr/share/keyrings/dart.gpg] https://storage.googleapis.com/download.dartlang.org/linux/debian stable main' \
        > /etc/apt/sources.list.d/dart_stable.list
    apt-get update -y && apt-get install -y dart
fi
echo "Dart: $(dart --version 2>&1)"

# ── 3. Install Xray-core ─────────────────────────────────────
if ! command -v xray &>/dev/null; then
    bash -c "$(curl -L https://github.com/XTLS/Xray-install/raw/main/install-release.sh)" @ install
fi
mkdir -p /usr/local/etc/xray

# ── 4. PostgreSQL setup ───────────────────────────────────────
sudo -u postgres psql -c "CREATE USER $DB_USER WITH PASSWORD '$DB_PASS';" || true
sudo -u postgres psql -c "CREATE DATABASE $DB_NAME OWNER $DB_USER;" || true
sudo -u postgres psql -d "$DB_NAME" -c "GRANT ALL PRIVILEGES ON DATABASE $DB_NAME TO $DB_USER;" || true

# ── 5. Create app user and directories ────────────────────────
id "$APP_USER" &>/dev/null || useradd -r -m -s /bin/bash "$APP_USER"
mkdir -p "$APP_DIR/backend" "$WEB_DIR"
chown -R "$APP_USER:$APP_USER" "$APP_DIR"
chown -R www-data:www-data "$WEB_DIR"

# ── 6. Nginx config ───────────────────────────────────────────
cp "$(dirname "$0")/nginx.conf" /etc/nginx/sites-available/nexvpn.conf
ln -sf /etc/nginx/sites-available/nexvpn.conf /etc/nginx/sites-enabled/
rm -f /etc/nginx/sites-enabled/default
nginx -t && systemctl restart nginx

# ── 7. TLS certificate ────────────────────────────────────────
# Uncomment after DNS is pointed at this server:
# certbot --nginx -d "$DOMAIN" -d "www.$DOMAIN" --non-interactive --agree-tos -m "admin@$DOMAIN"

# ── 8. Sudoers for V2Ray sync ─────────────────────────────────
cp "$(dirname "$0")/sudoers.d.nexvpn" /etc/sudoers.d/nexvpn
chmod 440 /etc/sudoers.d/nexvpn

# ── 9. Systemd service ────────────────────────────────────────
cp "$(dirname "$0")/nexvpn-api.service" /etc/systemd/system/
systemctl daemon-reload
systemctl enable nexvpn-api

# ── 10. Firewall ──────────────────────────────────────────────
ufw allow OpenSSH
ufw allow 80/tcp
ufw allow 443/tcp
ufw allow 8443/tcp   # Xray REALITY (direct TCP, not proxied by Nginx)
ufw allow 10000/tcp  # Xray WebSocket inbound (proxied by Nginx on 443)
ufw --force enable

# ── 11. Write .env template ───────────────────────────────────
cat > "$APP_DIR/backend/.env" <<ENV
DB_HOST=localhost
DB_PORT=5432
DB_NAME=$DB_NAME
DB_USER=$DB_USER
DB_PASSWORD=$DB_PASS
JWT_SECRET=$(openssl rand -hex 32)
JWT_EXPIRY_MINUTES=60
REFRESH_TOKEN_EXPIRY_DAYS=30
PORT=8080
XRAY_CONFIG_PATH=/usr/local/etc/xray/config.json
XRAY_SERVICE_NAME=xray
CORS_ORIGIN=https://$DOMAIN
ENV

chown "$APP_USER:$APP_USER" "$APP_DIR/backend/.env"
chmod 600 "$APP_DIR/backend/.env"

echo ""
echo "=== Setup complete! ==="
echo ""
echo "Database password (save this): $DB_PASS"
echo ""
echo "Next steps:"
echo "  1. Copy your backend code to $APP_DIR/backend/"
echo "  2. cd $APP_DIR/backend && dart pub get"
echo "  3. Run DB migrations: psql -U $DB_USER -d $DB_NAME -f /path/to/migrations/"
echo "  4. Copy Flutter web build to $WEB_DIR"
echo "  5. Point nexvpn.online DNS A record to this server IP"
echo "  6. Run: certbot --nginx -d nexvpn.online -d www.nexvpn.online"
echo "  7. systemctl start nexvpn-api && systemctl start v2ray"
echo ""
echo "Xray config path: /usr/local/etc/xray/config.json"
echo "Admin default login: admin@nexvpn.online / Admin@NexVPN1 (change immediately!)"
