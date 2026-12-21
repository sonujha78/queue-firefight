# Runbook: Broker failure

## Signs
- BrokerDown or UnderReplicatedPartitions alert.

## Diagnose
- `docker compose ps -a` and `docker compose logs <broker>`.
- Check unpublished events: `SELECT count(*) FROM outbox WHERE published_at IS NULL;`

## Mitigate
- One broker down: the cluster still accepts writes. Restore it soon.
- Two brokers down: writes stop. Restore brokers; do not lower min.insync.replicas.

## Verify
- Under-replicated partitions and unpublished events both return to 0.
