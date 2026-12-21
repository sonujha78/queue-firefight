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
  topic_limits = {
    "audit.events" = {
      "retention.bytes" = "20971520" # per partition
      "segment.bytes"   = "10485760"
    }
  }

  topics = {
    "orders.placed"    = 6
    "orders.confirmed" = 3
    "orders.retry"     = 3
    "orders.dlq"       = 1
    "audit.events"     = 3
  }
}

resource "kafka_topic" "this" {
  for_each           = local.topics
  name               = each.key
  partitions         = each.value
  replication_factor = 3

  config = merge({
    "min.insync.replicas" = "2"
    "retention.ms"        = "604800000"
  }, lookup(local.topic_limits, each.key, {}))
}
