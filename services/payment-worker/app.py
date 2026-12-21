import json, os, time
import psycopg
from confluent_kafka import Consumer, KafkaException, Producer

BROKERS = "kafka1:19092,kafka2:19092,kafka3:19092"
consumer = Consumer({
    "bootstrap.servers": BROKERS,
    "group.id": "payment-workers",
    "enable.auto.commit": False,
    "session.timeout.ms": 10000,
    "max.poll.interval.ms": int(os.getenv("MAX_POLL_MS", "300000")),
    "auto.offset.reset": "earliest",
    "partition.assignment.strategy": "cooperative-sticky",
})
producer = Producer({"bootstrap.servers": BROKERS, "enable.idempotence": True,
                     "message.timeout.ms": 10000})

def send(topic, key, value, headers=None):
    errors = []
    producer.produce(topic, key=key, value=value, headers=headers,
                     on_delivery=lambda e, m: errors.append(e) if e else None)
    if producer.flush(15) or errors:
        raise RuntimeError(f"delivery to {topic} failed: {errors}")

def pay(conn, event):
    conn.execute("INSERT INTO gateway_charges (order_id, amount_paise) VALUES (%s, %s) ON CONFLICT (order_id) WHERE NOT refunded DO NOTHING",
                 (event["order_id"], event["amount_paise"]))  # money leaves here
    time.sleep(int(os.getenv("PROCESS_MS", "0")) / 1000)
    with conn.transaction():
        new = conn.execute(
            "INSERT INTO payments (order_id, amount_paise) VALUES (%s, %s) "
            "ON CONFLICT (order_id) DO NOTHING",
            (event["order_id"], event["amount_paise"])).rowcount
        conn.execute("UPDATE orders SET status = 'PAID' WHERE id = %s",
                     (event["order_id"],))
    print(("paid " if new else "duplicate skipped ") + event["order_id"], flush=True)

with psycopg.connect(autocommit=True) as conn:
    consumer.subscribe(["orders.placed", "orders.retry"])
    while True:
        msg = consumer.poll(1.0)
        if msg is None:
            continue
        if msg.error():
            print(msg.error(), flush=True)
            continue
        try:
            event = json.loads(msg.value())
        except Exception as e:  # unreadable message, retrying cannot help
            print(f"unreadable partition={msg.partition()} offset={msg.offset()} "
                  f"-> orders.dlq: {type(e).__name__}", flush=True)
            send("orders.dlq", msg.key(), msg.value(), [("error", str(e)[:200])])
            consumer.commit(message=msg, asynchronous=False)
            continue
        try:
            pay(conn, event)
            send("orders.confirmed", msg.key(), msg.value())
        except (ValueError, KeyError, TypeError,
                psycopg.DataError, psycopg.IntegrityError) as e:
            attempt = int(dict(msg.headers() or []).get("attempt", b"0")) + 1
            topic = "orders.retry" if attempt <= 3 else "orders.dlq"
            print(f"failed (attempt {attempt}) -> {topic}: {e}", flush=True)
            time.sleep(1)
            send(topic, msg.key(), msg.value(),
                 [("attempt", str(attempt)), ("error", str(e)[:200])])
        try:
            consumer.commit(message=msg, asynchronous=False)  # only after the work is done
        except KafkaException as e:  # lost the partition; redelivery is safe (idempotent)
            print(f"commit failed, will be redelivered: {e}", flush=True)
