# Postmortem: Customer charged twice (21 December 2026)

## Impact
One order was charged twice on the simulated gateway.

## Root cause
The worker was killed after charging but before committing the offset.
Kafka redelivered the message and the charge was made again.

## Resolution
Charges are now idempotent on order_id (unique index on live charges).
The extra charge was marked refunded.

## Lesson
Kafka consumers can receive a message more than once. Every side effect
outside the database transaction needs its own idempotency key.
