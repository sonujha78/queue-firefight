# Runbook: Poison message

## Signs
- Lag stuck on one partition, committed offset not moving.
- Consumer restart count keeps rising.

## Diagnose
1. `kafka-consumer-groups.sh --describe --group payment-workers`: note partition and offset.
2. `docker compose logs payment-worker`: find the exception.

## Mitigate
- Unreadable messages must go to `orders.dlq`, then commit the offset.
- Do not reset the whole group's offsets; that can skip good orders.

## Verify
- Restart count stays at 0 and partition lag reaches 0.
