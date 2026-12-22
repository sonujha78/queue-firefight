# Queue Firefight

A production-style order platform built on Apache Kafka, used as an **incident lab**. I broke it on purpose in eight ways that real on-call engineers meet, detected each failure through alerts, found the root cause, fixed it, and wrote a runbook and a postmortem for it.

![CI](https://github.com/sonujha78/queue-firefight/actions/workflows/ci.yml/badge.svg)
![License](https://img.shields.io/badge/license-MIT-blue.svg)

---

## 1. Why this project exists

Many companies move orders, payments and notifications through message queues. When a queue backs up, the API still looks healthy while customers wait for confirmations. Nobody pages you for a slow queue unless you built the alerts, and fixing it safely needs more than restarting a container.

This project exists to practise exactly that work:

- Run a Kafka cluster that survives the loss of a broker.
- Never lose an accepted order and never charge a payment twice.
- See problems through metrics, alerts and logs, not by luck.
- Fix incidents without making them worse, then document what happened.

## 2. What it does

A customer places an order through an HTTP API. The platform then:

1. Saves the order and an event in one database transaction.
2. Publishes the event to Kafka.
3. Charges the payment and marks the order as paid.
4. Sends a confirmation notification.

Every step can be retried safely, and anything that cannot be processed ends up in a dead letter queue instead of blocking the line.

## 3. Architecture

```mermaid
flowchart LR
    K6[k6 load test] --> API[Order API<br/>FastAPI]
    API -->|one transaction| PG[(PostgreSQL<br/>orders + outbox)]
    PG --> RELAY[Outbox relay]
    RELAY -->|orders.placed| KAFKA{{Kafka<br/>3 brokers, KRaft}}
    KAFKA --> PAY[Payment worker]
    PAY -->|charge| GW[Payment gateway<br/>simulated]
    PAY -->|save payment| PG
    PAY -->|orders.confirmed| KAFKA
    PAY -.->|failed, up to 3 retries| RETRY[orders.retry]
    PAY -.->|still failing or unreadable| DLQ[orders.dlq]
    RETRY --> PAY
    KAFKA -->|orders.confirmed| NOTIFY[Notification worker]
    NOTIFY --> PG
```

### Observability

```mermaid
flowchart LR
    KAFKA{{Kafka brokers}} --> EXP[kafka-exporter]
    DISK[disk-exporter] --> PROM[Prometheus]
    EXP --> PROM
    PROM --> ALERTS[Alertmanager]
    PROM --> GRAF[Grafana]
    SERVICES[All containers] --> ALLOY[Grafana Alloy]
    ALLOY --> LOKI[Loki]
    LOKI --> GRAF
```

### Life of one order

```mermaid
sequenceDiagram
    participant C as Customer
    participant A as Order API
    participant D as PostgreSQL
    participant R as Outbox relay
    participant K as Kafka
    participant P as Payment worker
    participant N as Notification worker
    C->>A: POST /orders
    A->>D: insert order and outbox event (one transaction)
    A-->>C: 201 PLACED
    R->>D: read unpublished events
    R->>K: publish to orders.placed
    R->>D: mark event as published
    K->>P: deliver event
    P->>D: charge once, save payment, mark PAID
    P->>K: publish to orders.confirmed
    P->>K: commit offset (only after the work is saved)
    K->>N: deliver confirmation
    N->>D: record notification once
```

## 4. Design decisions

| Decision | Reason |
| --- | --- |
| **Transactional outbox** | The order and its event are saved together, so a Kafka outage never loses an accepted order. |
| **Offset commit after the work** | A crash causes redelivery, never a lost message. |
| **Idempotent consumers** | Redelivery is normal in Kafka. Payments and notifications use unique keys, and charges are keyed by `order_id`. |
| **Retry topic and dead letter queue** | One bad message must not block a partition. |
| **3 brokers, replication factor 3, `min.insync.replicas=2`** | One broker can fail without data loss or downtime. |
| **Topics as code (Terraform)** | Automatic topic creation is off, so partitions and limits are reviewed in Git. |
| **Message key is `order_id`** | Spreads load evenly. Ordering per customer is traded away. |

## 5. Technology stack

| Area | Tool |
| --- | --- |
| Services | Python 3.12, FastAPI, confluent-kafka |
| Messaging | Apache Kafka 3.9 in KRaft mode (3 brokers) |
| Database | PostgreSQL 16 |
| Runtime | Docker and Docker Compose |
| Infrastructure as code | Terraform (Kafka topics), Ansible (host checks and start) |
| Metrics and alerts | Prometheus, Alertmanager, Grafana, kafka-exporter, a small disk exporter |
| Logs | Loki and Grafana Alloy |
| Load testing | k6 |
| CI and security | GitHub Actions, Gitleaks (secrets), Trivy (image scan) |

## 6. Repository layout

```
.
├── compose.yaml            # the whole platform
├── db/init.sql             # tables
├── services/               # order-api, outbox-relay, payment-worker, notification-worker
├── infra/terraform/        # Kafka topics as code
├── infra/ansible/          # host checks and start-up playbook
├── monitoring/             # Prometheus, alerts, Alertmanager, Grafana, Loki, Alloy
├── load/                   # k6 load test
├── incidents/              # scripts that reproduce each incident
├── runbooks/               # how to handle each incident
├── postmortems/            # what happened and what changed
└── .github/workflows/      # CI
```

## 7. Run it yourself

Requirements: Linux, Docker with Compose, Terraform and about 8 GB of RAM.

```bash
git clone https://github.com/sonujha78/queue-firefight.git
cd queue-firefight

# Option A: let Ansible check the host, create .env and start everything
ansible-playbook -i infra/ansible/inventory.ini infra/ansible/site.yml

# Option B: do it by hand
cp .env.example .env        # then set real passwords
docker compose up -d

# Create the Kafka topics
terraform -chdir=infra/terraform init
terraform -chdir=infra/terraform apply
```

| Service | Address |
| --- | --- |
| Order API | http://localhost:8180 |
| Grafana (user `admin`, password from `.env`) | http://localhost:3300 |
| Prometheus | http://localhost:9190 |
| Alertmanager | http://localhost:9193 |

Place an order:

```bash
curl -X POST localhost:8180/orders -H 'Content-Type: application/json' \
  -d '{"customer_id":"c1","amount_paise":49900}'
```

## 8. Alerts

| Alert | Fires when |
| --- | --- |
| `ConsumerLagHigh` | A consumer group is more than 100 messages behind for 1 minute |
| `BrokerDown` | Fewer than 3 brokers are online |
| `UnderReplicatedPartitions` | Any partition has fewer in-sync replicas than expected |
| `MessageInDLQ` | A message reaches the dead letter queue |
| `BrokerDiskHigh` | A broker uses more than 160 MB of its 200 MB lab budget |
| `KafkaExporterDown` | Metrics collection stops |

## 9. The eight incidents

Each incident has a script in `incidents/`, a runbook in `runbooks/` and a postmortem in `postmortems/`.

```mermaid
flowchart LR
    A[Break it] --> B[Alert fires]
    B --> C[Find the root cause]
    C --> D[Fix it]
    D --> E[Check no order was lost or charged twice]
    E --> F[Runbook and postmortem]
```

| # | Incident | What happened | Root cause | Fix |
| --- | --- | --- | --- | --- |
| 1 | **Consumer lag spike** | Lag reached 2,848 while the API showed 0% errors | A slow gateway (200 ms per order) limited one consumer to 5 orders/s against 30 orders/s of traffic | Scaled consumers to the partition count. Backlog cleared in 173 s |
| 2 | **Poison message** | One partition stuck at offset 626 with a lag of 604 and 29 worker restarts | A malformed message raised an error the worker did not handle, so it crashed before committing and read the message again | Unreadable messages go to the dead letter queue, then the offset is committed |
| 3 | **Duplicate payment** | A customer was charged twice | Worker died after charging but before committing the offset, so Kafka redelivered the message | Charges are idempotent on `order_id` with a unique index. The extra charge was marked refunded |
| 4 | **Rebalance storm** | The same order was processed again and again | Processing took 12 s but `max.poll.interval.ms` was 10 s, so the consumer was removed from the group | Poll interval raised, failed commits no longer crash the worker |
| 5 | **Broker failure** | One broker down: no impact. Two down: publishing stopped | Quorum and `min.insync.replicas=2` could not be met | The outbox kept 50 accepted orders safe and published them after recovery |
| 6 | **Hot partition** | 300 orders from one customer took 36 s with six workers | The message key was `customer_id`, so everything landed on one partition | Key changed to `order_id`. The same test took 10 s |
| 7 | **Disk filling** | Brokers reached 216 MB against a 200 MB budget | A topic had time retention but no size limit | Added `retention.bytes` and `segment.bytes` in Terraform. Usage fell to 91 MB |
| 8 | **Bad release** | 20 orders reached the dead letter queue unpaid | Version 2 read the wrong field name | Rolled back to version 1 and replayed only the failed messages |

Run any of them:

```bash
./incidents/01-consumer-lag.sh
```

Scripts 01 to 08 are numbered. Read the matching runbook and postmortem afterwards.

### Final reconciliation

After all eight incidents:

| Orders | Payments | Unpaid | Double charged |
| --- | --- | --- | --- |
| 8,843 | 8,843 | 0 | 0 |

## 10. CI

On every push, GitHub Actions:

1. Scans the history for secrets with Gitleaks.
2. Validates `compose.yaml` and checks Python syntax.
3. Builds each service image and scans it with Trivy, failing on critical vulnerabilities that have a fix.

## 11. What I learned

- A healthy API says nothing about the queue behind it. Watch consumer lag.
- Add consumers only up to the partition count, and check whether the lag is on one partition or all of them.
- Retrying a message that can never succeed blocks everything behind it. Send it to a dead letter queue.
- Every side effect outside the database needs its own idempotency key.
- A message key decides how load is spread. Choose it with the business ordering needs in mind.
- Roll back first, then replay only what failed. Never reset the whole group's offsets.

## 12. Limits of this lab

- Everything runs on one machine. Brokers share the same host, so this shows software failures, not hardware or network ones.
- The payment gateway is simulated by a database table.
- Traffic between components is not encrypted and has no authentication.
- The incidents are reproduced with scripts and the loads are small.

## 13. License

MIT. See [LICENSE](LICENSE).
