import json
import psycopg
from confluent_kafka import Consumer

consumer = Consumer({
    "bootstrap.servers": "kafka1:19092,kafka2:19092,kafka3:19092",
    "group.id": "notification-workers",
    "enable.auto.commit": False,
    "auto.offset.reset": "earliest",
    "partition.assignment.strategy": "cooperative-sticky",
})

with psycopg.connect(autocommit=True) as conn:
    consumer.subscribe(["orders.confirmed"])
    while True:
        msg = consumer.poll(1.0)
        if msg is None:
            continue
        if msg.error():
            print(msg.error(), flush=True)
            continue
        order_id = json.loads(msg.value())["order_id"]
        new = conn.execute(
            "INSERT INTO notifications (order_id) VALUES (%s) "
            "ON CONFLICT (order_id) DO NOTHING", (order_id,)).rowcount
        print(("notified " if new else "duplicate skipped ") + order_id, flush=True)
        consumer.commit(message=msg, asynchronous=False)
