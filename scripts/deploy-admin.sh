#!/usr/bin/env bash
# Rebuild and restart the admin desk on the server from the latest main.
# Run it on the server, from anywhere inside the repo:  bash scripts/deploy-admin.sh
# Optional: set CLOUDFRONT_DISTRIBUTION_ID to clear the CloudFront cache afterwards
# (needs the AWS CLI with permission to create invalidations).
set -euo pipefail

repo="$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"
cd "$repo"

echo "==> Pulling main"
git fetch origin
git checkout main
git pull --ff-only origin main

echo "==> Building the admin desk"
cd admin
npm ci
npm run build

echo "==> Restarting the admin desk"
if command -v pm2 >/dev/null 2>&1 && pm2 jlist 2>/dev/null | grep -q '"name"'; then
  pm2 restart all --update-env
  pm2 save
elif systemctl list-units --type=service --all 2>/dev/null | grep -qiE 'admin|next'; then
  service="$(systemctl list-units --type=service --all --no-legend | grep -iE 'admin|next' | awk '{print $1}' | head -n1)"
  sudo systemctl restart "$service"
  echo "Restarted $service"
else
  echo "No pm2 app or admin/next systemd service found."
  echo "Restart the admin desk the way it was started (for example: npm run start)."
fi

if [ -n "${CLOUDFRONT_DISTRIBUTION_ID:-}" ]; then
  echo "==> Clearing the CloudFront cache"
  aws cloudfront create-invalidation --distribution-id "$CLOUDFRONT_DISTRIBUTION_ID" --paths '/*'
else
  echo "==> Now clear the CloudFront cache: AWS console > CloudFront > this distribution > Invalidations > create one for /*"
fi

echo "Done."
