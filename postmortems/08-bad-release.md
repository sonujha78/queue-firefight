# Postmortem: Bad payment worker release (21 December 2026)

## Impact
20 orders reached the dead letter queue and stayed unpaid until rollback.

## Root cause
Release v2 read the wrong field name (amount instead of amount_paise).

## Resolution
Rolled back to v1 and replayed the 20 failed messages from the DLQ.
All orders were paid; no order was paid twice.

## Action items
- Add a contract test in CI that checks the event fields the worker reads.
- Roll out new worker versions to one instance first.

## Reconciliation
```
 orders | payments | unpaid | double_charged 
--------+----------+--------+----------------
   8843 |     8843 |      0 |              0
(1 row)

```
