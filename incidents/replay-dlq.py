import json, sys
from datetime import datetime, timezone
from confluent_kafka import Consumer, Producer

since = datetime.fromisoformat(sys.argv[1]).replace(tzinfo=timezone.utc).timestamp() * 1000
c = Consumer({"bootstrap.servers": "kafka1:19092", "group.id": "dlq-replay",
              "enable.auto.commit": False, "auto.offset.reset": "earliest"})
p = Producer({"bootstrap.servers": "kafka1:19092", "enable.idempotence": True})
c.subscribe(["orders.dlq"])
replayed, quiet = 0, 0
while quiet < 5:
    m = c.poll(1.0)
    if m is None:
        quiet += 1
        continue
    quiet = 0
    if m.error() or m.timestamp()[1] < since:
        continue
    try:
        json.loads(m.value())
    except Exception:
        continue
    p.produce("orders.placed", key=m.key(), value=m.value())
    replayed += 1
p.flush(15)
print(f"replayed {replayed} messages")
