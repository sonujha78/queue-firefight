# Runbook: ConsumerLagHigh

## Diagnose
1. Describe the group: `kafka-consumer-groups.sh --describe --group payment-workers`
2. Lag on one partition: suspect a hot key or a poison message.
3. Lag on all partitions: consumers are too slow or too few.
4. Check worker CPU and logs. Low CPU with high lag means workers are waiting on a dependency.

## Mitigate
- Scale consumers, up to the partition count (6 for orders.placed):
  `docker compose up -d --scale payment-worker=6 payment-worker`
- Watch until lag reaches 0.

## Verify
- Every order has exactly one payment.
