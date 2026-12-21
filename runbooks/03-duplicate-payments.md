# Runbook: Duplicate payment

## Signs
- A customer reports being charged twice, often after a worker crash or deployment.

## Diagnose
- `SELECT order_id, count(*) FROM gateway_charges WHERE NOT refunded
  GROUP BY order_id HAVING count(*) > 1;`
- Check worker restarts around the time of the charges.

## Mitigate
- Refund the extra charge and mark it `refunded`. Never delete the row.

## Prevent
- Send order_id as the idempotency key with every charge.
- Commit the Kafka offset only after the work is saved.
