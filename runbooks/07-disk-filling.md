# Runbook: BrokerDiskHigh

## Diagnose
- Find the largest topics:
  `docker compose exec kafka1 sh -c 'du -sh /var/lib/kafka/data/* | sort -h | tail'`
- Check their retention.ms and retention.bytes.

## Mitigate
- Set retention.bytes and segment.bytes in Terraform, then apply.
- Deletion is not immediate: only closed segments are removed, on a periodic check.
- Never delete log files by hand.

## Caution
- retention.bytes is per partition, per replica.
- Lower retention permanently deletes data. Confirm with the topic owner.
