###############################################################################
# Identity / tagging
###############################################################################

variable "environment" {
  description = "Environment name (e.g. test, dev, prod). Used in resource names and tags."
  type        = string
}

variable "owner" {
  description = "Owner team or product name. Used in resource names and tags."
  type        = string
}

variable "commerce_app_name" {
  description = "Commerce application name (e.g. commerce). Used in resource names and tags - mirrors the ASG/RDS module convention."
  type        = string
}

###############################################################################
# Networking
###############################################################################

variable "vpc_id" {
  description = "VPC ID where the ElastiCache security group lives. Must match the VPC of the isolated subnets."
  type        = string
}

variable "isolated_subnet_ids" {
  description = "List of isolated subnet IDs for the ElastiCache subnet group. At least 2 in different AZs recommended."
  type        = list(string)

  validation {
    condition     = length(var.isolated_subnet_ids) >= 2
    error_message = "Provide at least 2 isolated subnet IDs in different AZs."
  }
}

variable "app_security_group_ids" {
  description = "Map of static_label -> SG_ID for security groups allowed to connect to Redis on var.port. Keys must be statically known at plan time (e.g. backend, frontend, jenkins). Values may be computed from module outputs."
  type        = map(string)

  validation {
    condition     = length(var.app_security_group_ids) >= 1
    error_message = "Provide at least one app security group ID."
  }
}

###############################################################################
# Redis cluster settings
###############################################################################

variable "engine" {
  description = "Cache engine. Should be 'redis' for our use case."
  type        = string
  default     = "redis"
}

variable "engine_version" {
  description = "Redis engine version (e.g. 7.1, 7.0, 6.2). Use a recent stable version unless your app requires a specific one."
  type        = string
  default     = "7.1"
}

variable "node_type" {
  description = "ElastiCache node type. cache.t4g.micro is the cheapest modern option (~$11/mo) and fine for test loads."
  type        = string
  default     = "cache.t4g.micro"
}

variable "port" {
  description = "TCP port Redis listens on. 6379 is the default and what almost all clients expect."
  type        = number
  default     = 6379
}

variable "num_cache_nodes" {
  description = "Number of cache nodes. For Redis with aws_elasticache_cluster this must be 1 (single-node, no replication). For HA / multi-node, use aws_elasticache_replication_group instead - which would be a separate module choice."
  type        = number
  default     = 1

  validation {
    condition     = var.num_cache_nodes == 1
    error_message = "aws_elasticache_cluster with engine=redis only supports a single node. For replication, use a replication_group module instead."
  }
}

variable "parameter_group_name" {
  description = "Parameter group name. AWS provides defaults like default.redis7, default.redis7.cluster.on, etc. Match this to engine_version."
  type        = string
  default     = "default.redis7"
}

variable "maintenance_window" {
  description = "Weekly UTC window for AWS maintenance (ddd:HH24:MI-ddd:HH24:MI)."
  type        = string
  default     = "sun:04:00-sun:05:00"
}

variable "snapshot_retention_limit" {
  description = "Days to retain automatic backups. 0 disables backups (test default to save cost; raise for prod)."
  type        = number
  default     = 0
}

variable "snapshot_window" {
  description = "Daily UTC window for automatic snapshots (only relevant if snapshot_retention_limit > 0)."
  type        = string
  default     = "03:00-04:00"
}

variable "apply_immediately" {
  description = "If true, modifications take effect immediately rather than in the next maintenance window. Test: true. Prod: usually false."
  type        = bool
  default     = true
}

###############################################################################
# Security
###############################################################################

variable "transit_encryption_enabled" {
  description = "If true, encrypts data in transit between clients and Redis (TLS). Requires a Redis client that supports TLS. Defaults to false because not all clients support it out of the box."
  type        = bool
  default     = false
}

variable "at_rest_encryption_enabled" {
  description = "If true, encrypts data at rest on the Redis nodes' disks. Free, no performance impact, recommended on."
  type        = bool
  default     = true
}

variable "auth_token" {
  description = "Optional auth token (password) for Redis. Requires transit_encryption_enabled = true. If null, no auth is configured."
  type        = string
  default     = null
  sensitive   = true
}
