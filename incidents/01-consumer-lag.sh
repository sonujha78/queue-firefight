#!/usr/bin/env bash
# Slow payment gateway (200 ms per order) during a traffic spike
set -euo pipefail
cd "$(dirname "$0")/.."
PROCESS_MS=200 docker compose up -d payment-worker
docker run --rm -i --network queue-firefight_default grafana/k6:0.55.0 run - < load/orders.js
