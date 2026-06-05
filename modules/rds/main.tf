###############################################################################
# Locals
###############################################################################

locals {
  name_prefix = "${var.commerce_app_name}-${var.environment}"
  db_id       = "${local.name_prefix}-db"

  common_tags = {
    Environment = var.environment
    Owner       = var.owner
    Terraform   = true
    ManagedBy   = "terraform"
  }
}

###############################################################################
# Snapshot of the source DB (Terraform-managed)
#
# This creates a fresh snapshot of var.source_db_instance_identifier on first
# apply. To re-clone with fresher data later, either:
#   1) Bump var.snapshot_identifier_suffix (e.g. "v1" -> "v2"). The new value
#      forces a new snapshot, which forces the RDS instance to be replaced
#      (via the ignore_changes carve-out on aws_db_instance.this).
#   2) Run: terraform apply -replace=module.rds.aws_db_snapshot.this
#                          -replace=module.rds.aws_db_instance.this
###############################################################################

resource "aws_db_snapshot" "this" {
  db_instance_identifier = var.source_db_instance_identifier
  db_snapshot_identifier = "${local.name_prefix}-clone-${var.snapshot_identifier_suffix}"

  tags = merge(
    local.common_tags,
    {
      Name    = "${local.name_prefix}-clone-${var.snapshot_identifier_suffix}"
      Purpose = "clone-source-snapshot"
    }
  )
}

###############################################################################
# DB subnet group in the new VPC's isolated subnets
###############################################################################

resource "aws_db_subnet_group" "this" {
  name        = "${local.name_prefix}-db-subnet-group"
  description = "Subnet group for ${local.name_prefix} RDS (isolated subnets, no internet route)"
  subnet_ids  = var.isolated_subnet_ids

  tags = merge(
    local.common_tags,
    { Name = "${local.name_prefix}-db-subnet-group" }
  )
}

###############################################################################
# RDS security group
#
# Ingress: from each app SG passed in app_security_group_ids, on var.port
# Egress: all outbound (RDS rarely initiates outbound; this is just standard)
###############################################################################

resource "aws_security_group" "rds" {
  name        = "${local.name_prefix}-rds-sg"
  description = "SG for ${local.name_prefix} RDS. Ingress from app tiers on ${var.port}."
  vpc_id      = var.vpc_id

  egress {
    description = "All outbound (RDS rarely initiates; standard practice)"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(
    local.common_tags,
    { Name = "${local.name_prefix}-rds-sg" }
  )

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_vpc_security_group_ingress_rule" "from_app" {
  # for_each over a map keyed by static labels ("backend", "frontend", etc.) so
  # the keys are known at plan time. The SG ID values come from other module
  # outputs and aren't known until apply - that's OK, only keys must be static.
  for_each = var.app_security_group_ids

  security_group_id            = aws_security_group.rds.id
  referenced_security_group_id = each.value
  from_port                    = var.port
  to_port                      = var.port
  ip_protocol                  = "tcp"
  description                  = "Allow ${each.key} tier to reach RDS on ${var.port}"

  tags = merge(
    local.common_tags,
    { Name = "${local.name_prefix}-from-${each.key}-${var.port}" }
  )
}

###############################################################################
# The cloned RDS instance
#
# Created from the snapshot above. AWS restores the snapshot into a new
# instance with the specified instance_class, in our new VPC's isolated
# subnets, behind our new SG. The engine, port, and DB name are inherited
# from the source snapshot.
###############################################################################

resource "aws_db_instance" "this" {
  identifier             = local.db_id
  snapshot_identifier    = aws_db_snapshot.this.id
  engine                 = var.engine
  instance_class         = var.instance_class
  db_subnet_group_name   = aws_db_subnet_group.this.name
  vpc_security_group_ids = [aws_security_group.rds.id]
  port                   = var.port

  multi_az             = var.multi_az
  publicly_accessible  = var.publicly_accessible
  storage_encrypted    = var.storage_encrypted
  kms_key_id           = var.kms_key_id
  parameter_group_name = var.rds_parameter_group_name
  engine_version       = var.rds_engine_version

  # Backups / maintenance
  backup_retention_period = var.rds_backup_retention_period
  backup_window           = var.rds_backup_window
  maintenance_window      = var.rds_maintenance_window

  # Destruction safety
  skip_final_snapshot       = var.rds_skip_final_snapshot
  final_snapshot_identifier = var.rds_final_snapshot_identifier
  deletion_protection       = var.rds_deletion_protection
  apply_immediately         = var.apply_immediately

  # Observability
  performance_insights_enabled    = var.performance_insights_enabled
  enabled_cloudwatch_logs_exports = var.enabled_cloudwatch_logs_exports
  monitoring_interval             = var.monitoring_interval
  monitoring_role_arn             = var.monitoring_role_arn

  tags = merge(
    local.common_tags,
    { Name = local.db_id }
  )

  # snapshot_identifier only matters at creation time; AWS doesn't let you
  # change it on an existing instance. Ignoring changes prevents Terraform
  # from trying to recreate the DB if you re-applied with a different snapshot.
  # To intentionally re-clone, use -replace= as documented above.
  lifecycle {
    ignore_changes = [snapshot_identifier]
  }

  depends_on = [aws_vpc_security_group_ingress_rule.from_app]
}
