#!/usr/bin/env bash
# A malformed message lands on orders.placed during normal traffic
set -euo pipefail
cd "$(dirname "$0")/.."
python3 -c "print('[' * 100000)" | docker compose exec -T kafka1 \
  /opt/kafka/bin/kafka-console-producer.sh --bootstrap-server kafka1:19092 --topic orders.placed
docker run --rm -i --network queue-firefight_default grafana/k6:0.55.0 run -q - < load/orders.js
