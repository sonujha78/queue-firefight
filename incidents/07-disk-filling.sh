#!/usr/bin/env bash
# A chatty service floods a topic that has no size limit
set -euo pipefail
cd "$(dirname "$0")/.."
docker compose exec -T kafka1 /opt/kafka/bin/kafka-producer-perf-test.sh \
  --topic audit.events --num-records 200000 --record-size 1024 --throughput -1 \
  --producer-props bootstrap.servers=kafka1:19092 acks=all
sleep 60
curl -s localhost:9190/api/v1/query?query=kafka_log_dir_bytes; echo
curl -s localhost:9190/api/v1/alerts; echo
