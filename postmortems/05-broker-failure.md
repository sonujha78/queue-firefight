# Postmortem: Kafka broker failure (21 December 2026)

## Impact
With one broker down, publishing continued. With two down, publishing stopped.
The API kept accepting orders and 50 events waited in the outbox.

## Root cause
Brokers were killed on purpose. With two of three gone, the controller quorum
and the minimum of two in-sync replicas could not be met.

## Resolution
Both brokers were started again and the relay published the waiting events.

## Action items
- Add an alert on the age of the oldest unpublished outbox event.

## Reconciliation
```
 orders | payments | unpaid 
--------+----------+--------
   8223 |     8223 |      0
(1 row)

```
