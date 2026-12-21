# Runbook: Rebalance storm

## Signs
- "maximum poll interval exceeded" and "Unknown member" in consumer logs.
- The same message is processed again and again; consumers restart.

## Diagnose
- Compare processing time per message with `max.poll.interval.ms`.
- Check recent config changes and dependency latency.

## Mitigate
- Raise `max.poll.interval.ms` well above the worst processing time (`MAX_POLL_MS`).
- Scale consumers to clear the backlog.

## Prevent
- Put a timeout on dependency calls, shorter than the poll interval.
- Keep processing idempotent; redelivery will happen.
