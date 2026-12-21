import json
import time
import psycopg
from confluent_kafka import Producer

producer = Producer({
    "bootstrap.servers": "kafka1:19092,kafka2:19092,kafka3:19092",
    "enable.idempotence": True,
    "acks": "all",
    "message.timeout.ms": 10000,
})

def publish_batch(conn):
    errors = []
    def delivered(err, msg):
        if err:
            errors.append(err)

    with conn.transaction():
        rows = conn.execute(
            "SELECT id, payload FROM outbox WHERE published_at IS NULL "
            "ORDER BY id LIMIT 100 FOR UPDATE SKIP LOCKED"
        ).fetchall()
        for _, payload in rows:
            producer.produce("orders.placed", key=payload["customer_id"],
                             value=json.dumps(payload), on_delivery=delivered)
        if producer.flush(15) or errors:
            raise RuntimeError(f"Kafka delivery failed: {errors}")
        for row_id, _ in rows:
            conn.execute("UPDATE outbox SET published_at = now() WHERE id = %s", (row_id,))
    return len(rows)

with psycopg.connect(autocommit=True) as conn:
    while True:
        count = publish_batch(conn)
        if count:
            print(f"published {count} events", flush=True)
        else:
            time.sleep(1)
