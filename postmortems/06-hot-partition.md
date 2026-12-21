# Postmortem: Hot partition (21 December 2026)

## Impact
300 orders from one customer took 36 s to be paid with 6 workers.

## Root cause
The message key was customer_id, so all messages went to partition 3.

## Resolution
The key is now order_id. Messages spread across 6 partitions and the same
test took 10 s. Orders of one customer are no longer processed in sequence.

## Reconciliation
```
 orders | payments | unpaid 
--------+----------+--------
   8823 |     8823 |      0
(1 row)

```
