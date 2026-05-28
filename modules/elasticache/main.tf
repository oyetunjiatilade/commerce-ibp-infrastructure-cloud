###############################################################################
# Locals
###############################################################################

locals {
  name_prefix = "${var.commerce_app_name}-${var.environment}"
  cluster_id  = "${local.name_prefix}-redis"

  common_tags = {
    Environment = var.environment
    Owner       = var.owner
    Terraform   = true
    ManagedBy   = "terraform"
  }
}

###############################################################################
# Cache subnet group (in the new VPC's isolated subnets)
###############################################################################

resource "aws_elasticache_subnet_group" "this" {
  name        = "${local.name_prefix}-redis-subnet-group"
  description = "Subnet group for ${local.cluster_id} (isolated subnets, no internet route)"
  subnet_ids  = var.isolated_subnet_ids

  tags = merge(
    local.common_tags,
    { Name = "${local.name_prefix}-redis-subnet-group" }
  )
}

###############################################################################
# Redis security group
#
# Same pattern as the RDS module: no inline ingress blocks, all ingress managed
# by separate aws_vpc_security_group_ingress_rule resources to avoid the
# ownership conflict that causes perpetual drift.
###############################################################################

resource "aws_security_group" "redis" {
  name        = "${local.name_prefix}-redis-sg"
  description = "SG for ${local.cluster_id}. Ingress from app tiers on ${var.port}, all egress."
  vpc_id      = var.vpc_id

  egress {
    description = "All outbound; rarely used by ElastiCache but standard practice"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(
    local.common_tags,
    { Name = "${local.name_prefix}-redis-sg" }
  )

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_vpc_security_group_ingress_rule" "from_app" {
  # Map-based for_each: keys are static (backend/frontend/jenkins/etc.),
  # values can be computed from module outputs.
  for_each = var.app_security_group_ids

  security_group_id            = aws_security_group.redis.id
  referenced_security_group_id = each.value
  from_port                    = var.port
  to_port                      = var.port
  ip_protocol                  = "tcp"
  description                  = "Allow ${each.key} tier to reach Redis on ${var.port}"

  tags = merge(
    local.common_tags,
    { Name = "${local.name_prefix}-from-${each.key}-${var.port}" }
  )
}

###############################################################################
# The Redis cluster (single node, no replication)
###############################################################################

resource "aws_elasticache_cluster" "this" {
  cluster_id           = local.cluster_id
  engine               = var.engine
  engine_version       = var.engine_version
  node_type            = var.node_type
  num_cache_nodes      = var.num_cache_nodes
  parameter_group_name = var.parameter_group_name
  port                 = var.port

  subnet_group_name  = aws_elasticache_subnet_group.this.name
  security_group_ids = [aws_security_group.redis.id]

  maintenance_window       = var.maintenance_window
  snapshot_retention_limit = var.snapshot_retention_limit
  snapshot_window          = var.snapshot_window
  apply_immediately        = var.apply_immediately

  # NOTE: at_rest_encryption_enabled and transit_encryption_enabled are
  # available on aws_elasticache_cluster only when engine=redis. AWS rejects
  # encryption modifications after creation - these are set-once.

  tags = merge(
    local.common_tags,
    { Name = local.cluster_id }
  )

  depends_on = [aws_vpc_security_group_ingress_rule.from_app]
}
