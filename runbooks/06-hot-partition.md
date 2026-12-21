# Runbook: Hot partition

## Signs
- Lag grows on one partition while other consumers are idle.

## Diagnose
- Compare per-partition offsets and lag.
- Check which message key is being used and whether one value dominates.

## Mitigate
- Adding consumers does not help; one partition is read by one consumer in a group.
- Choose a key with many distinct values, such as order_id.

## Trade-off
- Ordering is only guaranteed per key, so confirm what ordering the business needs.
