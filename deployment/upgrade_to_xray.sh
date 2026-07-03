#!/bin/bash
# NexVPN — upgrade existing server from V2Ray to Xray-core
# Run on the server as root AFTER uploading the updated backend and DB migration.
# Usage: bash upgrade_to_xray.sh

set -euo pipefail

BACKEND_ENV="/opt/nexvpn/backend/.env"
XRAY_CONFIG_DIR="/usr/local/etc/xray"
MIGRATION="/root/nexvpn-setup/008_multi_server.sql"

# Load .env so we can talk to the DB
# shellcheck disable=SC1090
set -o allexport; source "$BACKEND_ENV"; set +o allexport

echo "=== NexVPN: V2Ray → Xray upgrade ==="

# ── 1. Install Xray ──────────────────────────────────────────
if ! command -v xray &>/dev/null; then
    echo "Installing Xray-core..."
    bash -c "$(curl -L https://github.com/XTLS/Xray-install/raw/main/install-release.sh)" @ install
else
    echo "Xray already installed: $(xray version 2>&1 | head -1)"
fi
mkdir -p "$XRAY_CONFIG_DIR"

# ── 2. Update .env ───────────────────────────────────────────
sed -i '/^V2RAY_CONFIG_PATH/d' "$BACKEND_ENV"
sed -i '/^V2RAY_SERVICE_NAME/d' "$BACKEND_ENV"
grep -q "^XRAY_CONFIG_PATH" "$BACKEND_ENV" \
    || echo "XRAY_CONFIG_PATH=/usr/local/etc/xray/config.json" >> "$BACKEND_ENV"
grep -q "^XRAY_SERVICE_NAME" "$BACKEND_ENV" \
    || echo "XRAY_SERVICE_NAME=xray" >> "$BACKEND_ENV"
echo ".env: XRAY variables set"

# ── 3. Update sudoers ────────────────────────────────────────
cat > /etc/sudoers.d/nexvpn <<'SUDOERS'
nexvpn ALL=(ALL) NOPASSWD: /bin/cp /tmp/xray_config_new.json /usr/local/etc/xray/config.json
nexvpn ALL=(ALL) NOPASSWD: /bin/systemctl restart xray
SUDOERS
chmod 440 /etc/sudoers.d/nexvpn
echo "Sudoers updated"

# ── 4. Apply DB migration ────────────────────────────────────
if [ -f "$MIGRATION" ]; then
    echo "Applying 008_multi_server.sql..."
    PGPASSWORD="$DB_PASSWORD" psql -h "${DB_HOST:-localhost}" -U "$DB_USER" -d "$DB_NAME" \
        -f "$MIGRATION"
    echo "Migration applied"
else
    echo "WARNING: $MIGRATION not found — upload it first, or apply manually."
fi

# ── 5. Generate REALITY x25519 keypair for local server ──────
echo "Generating REALITY keypair..."
XRAY_KEYS=$(xray x25519)
PRIV_KEY=$(echo "$XRAY_KEYS" | grep "^PrivateKey:" | awk '{print $2}')
PUB_KEY=$(echo  "$XRAY_KEYS" | grep "^Password"    | awk '{print $3}')
SHORT_ID=$(openssl rand -hex 8)
echo "  Public key : $PUB_KEY"
echo "  Short ID   : $SHORT_ID"

# ── 6. Store keys in DB ──────────────────────────────────────
PGPASSWORD="$DB_PASSWORD" psql -h "${DB_HOST:-localhost}" -U "$DB_USER" -d "$DB_NAME" <<SQL
UPDATE servers SET
  reality_pub_key  = '$PUB_KEY',
  reality_prv_key  = '$PRIV_KEY',
  reality_short_id = '$SHORT_ID',
  reality_dest     = 'www.microsoft.com:443',
  xray_port        = 8443,
  status           = 'ready'
WHERE is_local = TRUE;
SQL
echo "REALITY keys stored in DB"

# ── 7. Open firewall ports ───────────────────────────────────
ufw allow 8443/tcp   # REALITY direct
ufw allow 10000/tcp  # WebSocket inbound
echo "UFW: ports 8443 and 10000 open"

# ── 8. Enable and start Xray ─────────────────────────────────
systemctl enable xray
systemctl restart xray
systemctl status xray --no-pager

# ── 9. Stop V2Ray ────────────────────────────────────────────
if systemctl is-active --quiet v2ray 2>/dev/null; then
    systemctl stop v2ray
    systemctl disable v2ray
    echo "V2Ray stopped and disabled"
fi

# ── 10. Restart backend ──────────────────────────────────────
echo "Restarting nexvpn-api..."
systemctl restart nexvpn-api
sleep 3
systemctl status nexvpn-api --no-pager

echo ""
echo "=== Upgrade complete ==="
echo "Next: Admin → Servers → 'Sync Xray' to push the Xray config to the local server."
echo "Then: add DNS A record  sg1.nexvpn.online → $(hostname -I | awk '{print $1}')  TTL 300"
