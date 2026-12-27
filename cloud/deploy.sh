#!/usr/bin/env bash
# Publishes the browser game to Cloudflare in one go: creates the D1 database if it is missing, loads the schema,
# packs the Web build into ./site and deploys the Worker.
#
#   CLOUDFLARE_API_TOKEN=... CLOUDFLARE_ACCOUNT_ID=... ./deploy.sh <KampungMalaysia-Web.zip or the folder with index.html>
#
# Optional: CF_CUSTOM_DOMAIN=kampung-malaysia.example.com also serves the game on that hostname
# (the domain's zone must be on the same Cloudflare account). Without it the game is on the Worker's workers.dev address.
set -euo pipefail
cd "$(dirname "$0")"
src="${1:?give the Web zip or the folder with index.html}"
: "${CLOUDFLARE_API_TOKEN:?set CLOUDFLARE_API_TOKEN}"
: "${CLOUDFLARE_ACCOUNT_ID:?set CLOUDFLARE_ACCOUNT_ID}"

npm ci --no-audit --no-fund

db=kampung-saves
db_id() { npx wrangler d1 list --json | python3 -c "import sys, json; print(next((d['uuid'] for d in json.load(sys.stdin) if d['name'] == '$db'), ''))"; }
id=$(db_id)
if [ -z "$id" ]; then
  echo "Creating the D1 database $db"
  npx wrangler d1 create "$db" > /dev/null
  id=$(db_id)
fi
[ -n "$id" ] || { echo "could not find or create the D1 database $db" >&2; exit 1; }

# wrangler.jsonc keeps a placeholder id; the real one goes into a copy that is never committed
cp wrangler.jsonc wrangler.deploy.jsonc
sed -i "s|REPLACE_WITH_YOUR_D1_ID|$id|" wrangler.deploy.jsonc
if [ -n "${CF_CUSTOM_DOMAIN:-}" ]; then
  sed -i "s|^  \"main\": \"src/worker.js\",|  \"main\": \"src/worker.js\",\n  \"routes\": [{ \"pattern\": \"$CF_CUSTOM_DOMAIN\", \"custom_domain\": true }],|" wrangler.deploy.jsonc
  grep -q "custom_domain" wrangler.deploy.jsonc || { echo "could not add the custom domain route" >&2; exit 1; }
fi

npx wrangler d1 execute "$db" --remote --file=schema.sql --config wrangler.deploy.jsonc   # safe to repeat: every statement is IF NOT EXISTS
./build.sh "$src"
npx wrangler deploy --config wrangler.deploy.jsonc
