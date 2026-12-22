#!/usr/bin/env bash
# A release with a wrong field name reaches the payment worker
set -euo pipefail
cd "$(dirname "$0")/.."
docker compose build payment-worker          # v1 = current good code
bad=$(mktemp -d)
cp services/payment-worker/* "$bad"
sed -i 's/event\["amount_paise"\])).rowcount/event["amount"])).rowcount/' "$bad/app.py"
grep -q 'event\["amount"\]' "$bad/app.py"
docker build -q -t queue-firefight-payment-worker:v2 "$bad"
rm -rf "$bad"

date -u +%Y-%m-%dT%H:%M:%S.000 > /tmp/release_time
PAYMENT_TAG=v2 docker compose up -d --no-build payment-worker
for i in $(seq 20); do
  curl -sf -o /dev/null -X POST localhost:8180/orders -H 'Content-Type: application/json' \
    -d '{"customer_id":"c'$i'","amount_paise":49900}'
done
sleep 120
