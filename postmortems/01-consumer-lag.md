# Postmortem: Payment consumer lag (21 December 2026)

## Impact
Order API stayed healthy (0% errors, p95 28 ms) while payments were delayed.
Peak observed lag: 2848 messages.

## Root cause
A simulated slow payment gateway (200 ms per order) limited one consumer to
at most 5 orders/s, while 30 orders/s arrived.

## Detection
ConsumerLagHigh alert. Lag crossed the threshold at about 17:06 IST.

## Resolution
Scaled payment-worker from 1 to 6. Backlog drained in 173 seconds.

## What is still weak
- Six consumers drained about 22-24 orders/s, below the 30 orders/s spike.
- Scaling was manual.

## Action items
- Load test to size the partition count with headroom.
- Add a timeout and latency metric for the payment gateway call.

## Reconciliation
```
 orders | payments | unpaid 
--------+----------+--------
   3602 |     3602 |      0
(1 row)

```
