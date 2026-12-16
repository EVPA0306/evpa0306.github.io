#!/usr/bin/env bash
# Build the app and deploy it to the production Oracle Cloud VM (Nginx).
#
# Usage:  npm run deploy:vm            (or: ./scripts/deploy-vm.sh)
#         SKIP_BUILD=1 npm run deploy:vm   to deploy the existing dist/ as is
#
# Server details are read from .deploy.env in the project root (git-ignored,
# because this repo is public). Copy .deploy.env.example and fill it in.
set -euo pipefail

cd "$(dirname "$0")/.."

if [[ -f .deploy.env ]]; then
  # shellcheck disable=SC1091
  source .deploy.env
fi

: "${DEPLOY_HOST:?Set DEPLOY_HOST (e.g. ubuntu@1.2.3.4) in .deploy.env}"
: "${DEPLOY_KEY:?Set DEPLOY_KEY (path to the SSH private key) in .deploy.env}"
DEPLOY_KEY="${DEPLOY_KEY/#\~/$HOME}"
WEB_ROOT="${WEB_ROOT:-/var/www/html/angular}"
SITE_URL="${SITE_URL:-https://epavlenko.dev}"
KEEP_BACKUPS="${KEEP_BACKUPS:-5}"
DIST_DIR="dist/sport-app"

# The remote step deletes files and old backups next to WEB_ROOT: refuse odd paths.
[[ "$WEB_ROOT" =~ ^/var/www/[A-Za-z0-9._/-]+$ && "$WEB_ROOT" != */ ]] \
  || { echo "Refusing unsafe WEB_ROOT: '$WEB_ROOT'" >&2; exit 1; }
[[ "$KEEP_BACKUPS" =~ ^[1-9][0-9]*$ ]] || { echo "KEEP_BACKUPS must be >= 1" >&2; exit 1; }

[[ -f "$DEPLOY_KEY" ]] || { echo "SSH key not found: $DEPLOY_KEY" >&2; exit 1; }

SSH_OPTS=(-i "$DEPLOY_KEY" -o BatchMode=yes -o ConnectTimeout=15)

if [[ -z "${SKIP_BUILD:-}" ]]; then
  echo "==> Building (production)"
  npm run build:prod
fi

[[ -f "$DIST_DIR/index.html" ]] || { echo "No build found in $DIST_DIR" >&2; exit 1; }
MAIN_JS="$(cd "$DIST_DIR" && ls main-*.js)"

echo "==> Uploading $DIST_DIR to $DEPLOY_HOST"
ssh "${SSH_OPTS[@]}" "$DEPLOY_HOST" 'rm -rf ~/deploy-angular && mkdir ~/deploy-angular'
scp -q "${SSH_OPTS[@]}" -r "$DIST_DIR/." "$DEPLOY_HOST:deploy-angular/"

echo "==> Backing up live site and swapping in the new build"
ssh "${SSH_OPTS[@]}" "$DEPLOY_HOST" bash -s -- "$WEB_ROOT" "$KEEP_BACKUPS" <<'REMOTE'
set -euo pipefail
WEB_ROOT="$1"; KEEP="$2"
TS="$(date +%Y%m%d-%H%M%S)"
sudo cp -a "$WEB_ROOT" "$WEB_ROOT.bak-$TS"
sudo find "$WEB_ROOT" -maxdepth 1 -type f \( -name '*.js' -o -name '*.css' \) -delete
sudo cp -rf ~/deploy-angular/. "$WEB_ROOT/"
sudo chown -R www-data:www-data "$WEB_ROOT"
rm -rf ~/deploy-angular
# Keep only the newest $KEEP backups.
ls -1d "$WEB_ROOT".bak-* 2>/dev/null | sort | head -n -"$KEEP" | xargs -r sudo rm -rf
echo "    backup: $WEB_ROOT.bak-$TS"
REMOTE

echo "==> Verifying $SITE_URL"
if curl -fsS "$SITE_URL/" | grep -q "$MAIN_JS"; then
  echo "    OK: live site serves $MAIN_JS"
else
  echo "    WARNING: $SITE_URL does not reference $MAIN_JS (cache, or deploy failed?)" >&2
  exit 1
fi
