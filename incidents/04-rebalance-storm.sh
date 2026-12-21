#!/usr/bin/env bash
# Processing one message takes longer than max.poll.interval.ms
set -euo pipefail
cd "$(dirname "$0")/.."
PROCESS_MS=12000 MAX_POLL_MS=10000 docker compose up -d --build payment-worker
for i in $(seq 20); do
  curl -sf -o /dev/null -X POST localhost:8180/orders -H 'Content-Type: application/json' \
    -d '{"customer_id":"c'$i'","amount_paise":49900}'
done
sleep 90
