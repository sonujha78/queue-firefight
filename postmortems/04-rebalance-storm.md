# Postmortem: Payment consumer rebalance storm (21 December 2026)

## Impact
Payment processing repeated the same order instead of moving forward.
The worker had restarted 3 times when checked.

## Root cause
Processing took 12 s per order while max.poll.interval.ms was 10 s.
The consumer was removed from the group, its commit failed and it crashed.

## Resolution
Poll interval raised to 60 s, consumers scaled to 6, and a failed commit
is now logged instead of crashing the worker.

## Reconciliation
```
 orders | payments | unpaid 
--------+----------+--------
   8123 |     8123 |      0
(1 row)

```
