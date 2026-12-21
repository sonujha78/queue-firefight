import uuid
import psycopg
from psycopg.types.json import Jsonb
from fastapi import FastAPI
from pydantic import BaseModel, Field

app = FastAPI()

class Order(BaseModel):
    customer_id: str = Field(min_length=1)
    amount_paise: int = Field(gt=0)

@app.get("/health")
def health():
    with psycopg.connect() as conn:
        conn.execute("SELECT 1")
    return {"status": "ok"}

@app.post("/orders", status_code=201)
def create_order(order: Order):
    order_id = uuid.uuid4()
    event = {"order_id": str(order_id), **order.model_dump()}
    with psycopg.connect() as conn:  # one transaction
        conn.execute(
            "INSERT INTO orders (id, customer_id, amount_paise) VALUES (%s, %s, %s)",
            (order_id, order.customer_id, order.amount_paise),
        )
        conn.execute(
            "INSERT INTO outbox (order_id, payload) VALUES (%s, %s)",
            (order_id, Jsonb(event)),
        )
    return {"order_id": str(order_id), "status": "PLACED"}
