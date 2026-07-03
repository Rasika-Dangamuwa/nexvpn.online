#!/bin/bash
# NexVPN — deploy script (run from your local machine)
# Usage: bash deploy.sh <droplet-ip>

set -euo pipefail

DROPLET_IP="${1:?Usage: bash deploy.sh <droplet-ip>}"
APP_DIR="/opt/nexvpn"
WEB_DIR="/var/www/nexvpn/web"
FRONTEND_DIR="$(dirname "$0")/../frontend"
BACKEND_DIR="$(dirname "$0")/../backend"

echo "Deploying NexVPN to $DROPLET_IP..."

# ── Build Flutter web ─────────────────────────────────────────
echo "Building Flutter web..."
cd "$FRONTEND_DIR"
flutter build web --release --dart-define=API_BASE_URL=https://nexvpn.online
echo "Flutter build complete."

# ── Upload Flutter build ──────────────────────────────────────
echo "Uploading web build..."
rsync -avz --delete build/web/ "root@$DROPLET_IP:$WEB_DIR/"

# ── Upload backend ────────────────────────────────────────────
echo "Uploading backend..."
rsync -avz --delete \
    --exclude '.git' \
    --exclude '.dart_tool' \
    --exclude '.pub-cache' \
    --exclude '.env' \
    "$BACKEND_DIR/" "root@$DROPLET_IP:$APP_DIR/backend/"

# ── Install deps & restart service ───────────────────────────
echo "Installing dependencies and restarting..."
ssh "root@$DROPLET_IP" "
    cd $APP_DIR/backend
    sudo -u nexvpn dart pub get
    systemctl restart nexvpn-api
    systemctl status nexvpn-api --no-pager
"

echo ""
echo "Deploy complete! Site: https://nexvpn.online"
