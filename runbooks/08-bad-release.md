# Runbook: Bad consumer release

## Signs
- MessageInDLQ alert right after a deployment.
- Same error in every failed message.

## Mitigate
1. Roll back first: `PAYMENT_TAG=v1 docker compose up -d --no-build payment-worker`
2. Replay only the messages that failed after the release time:
   `incidents/replay-dlq.py <release time in UTC>`
3. Do not reset offsets for the whole group.

## Verify
- Unpaid orders return to 0 and the DLQ stops growing.
- Replay is safe because payments and charges are idempotent.
