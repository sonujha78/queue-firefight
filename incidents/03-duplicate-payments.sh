#!/usr/bin/env bash
# The payment worker is killed after charging, before saving the result
set -euo pipefail
cd "$(dirname "$0")/.."
charges() {
  docker compose exec -T postgres psql -U app -d orders -tAc "SELECT count(*) FROM gateway_charges"
}
PROCESS_MS=200 docker compose up -d --build payment-worker
before=$(charges)
for i in $(seq 300); do
  curl -sf -o /dev/null -X POST localhost:8180/orders -H 'Content-Type: application/json' \
    -d '{"customer_id":"c'$i'","amount_paise":49900}'
done
echo "waiting for the worker to start charging..."
until [ $(( $(charges) - before )) -ge 50 ]; do sleep 1; done
docker compose kill payment-worker
echo "worker killed after $(( $(charges) - before )) charges"
PROCESS_MS=200 docker compose up -d payment-worker
sleep 120
