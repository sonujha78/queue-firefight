# Postmortem: Payment worker crash loop (21 December 2026)

## Impact
orders.placed partition 3 was blocked at offset 626 with a lag of 604.
The worker had restarted 29 times when checked.

## Root cause
A deeply nested JSON message raised RecursionError. The worker did not catch it,
crashed before committing the offset, and read the same message again.

## Resolution
Any failure while parsing a message now sends it to orders.dlq and commits the offset.

## Action items
- Add an alert for consumer crash loops.
- Add a tool to inspect and replay DLQ messages.

## Reconciliation
```
 orders | payments | unpaid 
--------+----------+--------
   7203 |     7203 |      0
(1 row)

```
