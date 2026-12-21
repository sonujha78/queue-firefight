#!/usr/bin/env bash
# Lose one Kafka broker, then a second one, while orders keep arriving
set -euo pipefail
cd "$(dirname "$0")/.."
orders() {
  for i in $(seq 50); do
    curl -sf -o /dev/null -X POST localhost:8180/orders -H 'Content-Type: application/json' \
      -d '{"customer_id":"c'$i'","amount_paise":49900}'
  done
  echo "50 orders accepted by the API"
}
pending() {
  echo "unpublished events in outbox: $(docker compose exec -T postgres psql -U app -d orders -tAc \
    'SELECT count(*) FROM outbox WHERE published_at IS NULL')"
}

echo "--- one broker down"
docker compose kill kafka2
orders
sleep 90
pending
curl -s localhost:9190/api/v1/alerts | grep -oE '"alertname":"[A-Za-z]+"' || echo "no alerts"

echo "--- two brokers down"
docker compose kill kafka3
orders
sleep 45
pending
docker compose logs outbox-relay --since 45s --no-log-prefix | grep -iE 'failed|error' | tail -3 || true

echo "--- recovery"
docker compose start kafka2 kafka3
sleep 90
pending
