terraform {
  required_providers {
    kafka = {
      source  = "Mongey/kafka"
      version = "~> 0.7"
    }
  }
}

provider "kafka" {
  bootstrap_servers = ["localhost:29092"]
  tls_enabled       = false
}

locals {
  topics = {
    "orders.placed"    = 6
    "orders.confirmed" = 3
    "orders.retry"     = 3
    "orders.dlq"       = 1
  }
}

resource "kafka_topic" "this" {
  for_each           = local.topics
  name               = each.key
  partitions         = each.value
  replication_factor = 3

  config = {
    "min.insync.replicas" = "2"
    "retention.ms"        = "604800000"
  }
}
