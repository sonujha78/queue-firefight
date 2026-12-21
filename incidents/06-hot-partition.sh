#!/usr/bin/env bash
# One large customer sends all the traffic
set -euo pipefail
cd "$(dirname "$0")/.."
offsets() {
  docker compose exec -T kafka1 /opt/kafka/bin/kafka-get-offsets.sh \
    --bootstrap-server kafka1:19092 --topic orders.placed | sort
}
paid() {
  docker compose exec -T postgres psql -U app -d orders -tAc "SELECT count(*) FROM payments"
}
PROCESS_MS=100 docker compose up -d --build --scale payment-worker=6 payment-worker outbox-relay
sleep 60
before=$(offsets); start_count=$(paid); start=$(date +%s)
for i in $(seq 300); do
  curl -sf -o /dev/null -X POST localhost:8180/orders -H 'Content-Type: application/json' \
    -d '{"customer_id":"bigshop","amount_paise":49900}'
done
until [ $(( $(paid) - start_count )) -ge 300 ]; do sleep 1; done
echo "300 orders paid in $(( $(date +%s) - start ))s"
paste -d: <(echo "$before") <(offsets) | awk -F: '{print "partition " $2 ": " $6-$3 " new messages"}'
