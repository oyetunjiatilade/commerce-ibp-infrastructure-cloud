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
  description = "Commerce application name (e.g. frontend, backend). Used in resource names and tags."
  type        = string
}


###############################################################################
# Networking
###############################################################################

variable "vpc_id" {
  description = "VPC ID where the RDS security group lives. Must match the VPC of the isolated subnets and the app instances that connect to it."
  type        = string
}

variable "isolated_subnet_ids" {
  description = "List of isolated (no internet route) subnet IDs for the DB subnet group. At least 2 in different AZs required by RDS even for single-AZ deployments."
  type        = list(string)

  validation {
    condition     = length(var.isolated_subnet_ids) >= 2
    error_message = "Provide at least 2 isolated subnet IDs in different AZs (RDS subnet groups require this)."
  }
}

variable "app_security_group_ids" {
  description = "Map of static_label to SG_ID for security groups that should be allowed to connect to the RDS on var.port. Keys are arbitrary stable labels (e.g. backend, frontend) - they must be statically known at plan time so for_each can use them as resource keys. Values may be computed (e.g. from module outputs)."
  type        = map(string)

  validation {
    condition     = length(var.app_security_group_ids) >= 1
    error_message = "Provide at least one app security group ID."
  }
}

###############################################################################
# Source DB (the existing RDS we're cloning from)
###############################################################################

variable "source_db_instance_identifier" {
  description = "Identifier (NOT ARN) of the existing RDS instance to snapshot and clone. Must be in the same region. The source DB can be in a different VPC - snapshots are not VPC-bound."
  type        = string
}

variable "snapshot_identifier_suffix" {
  description = "Optional suffix appended to the auto-generated snapshot identifier. Change this to force a fresh snapshot of the source DB (alternative to `terraform apply -replace=...`)."
  type        = string
  default     = "v1"
}

###############################################################################
# New (cloned) DB instance settings
###############################################################################

variable "db_instance_identifier" {
  description = "Identifier for the new (cloned) RDS instance. AWS-visible name. If null, defaults to '$${environment}-$${owner}-db'."
  type        = string
  default     = null
}

variable "engine" {
  description = "Database engine. Must match the source DB's engine."
  type        = string
  default     = "mysql"
}

variable "instance_class" {
  description = "EC2 instance class for the cloned RDS (e.g. db.m6g.xlarge, db.t3.medium). Can be smaller than the source to save cost in non-prod."
  type        = string
  default     = "db.m6g.xlarge"
}

variable "port" {
  description = "TCP port the database listens on. 3306 for MySQL/MariaDB, 5432 for PostgreSQL."
  type        = number
  default     = 3306
}

variable "multi_az" {
  description = "If true, RDS runs a synchronous standby in another AZ for automatic failover. Doubles instance cost; usually off for test."
  type        = bool
  default     = false
}

variable "storage_encrypted" {
  description = "If true, the cloned DB's storage is encrypted at rest. Inherits the source DB's KMS key by default (cannot mix - if source is encrypted, the clone must be too)."
  type        = bool
  default     = true
}

variable "kms_key_id" {
  description = "Custom KMS key ARN for encryption. If null, AWS uses the default RDS key. Only relevant if you want to re-encrypt with a different key."
  type        = string
  default     = null
}

variable "rds_parameter_group_name" {
  description = "Parameter group name for the cloned RDS instance. Must be compatible with the engine and version of the source DB. If null, AWS uses the default parameter group for the engine."
  type        = string
}

variable "rds_engine_version" {
  description = "Database engine version for the cloned RDS instance. Must be compatible with the source DB's engine and version."
  type        = string
}

variable "rds_maintenance_window" {
  description = "Weekly maintenance window for the cloned RDS instance. Must be compatible with the source DB's maintenance window."
  type        = string
}

variable "publicly_accessible" {
  description = "If true, RDS gets a public IP. Should be false since we're in isolated subnets with no IGW route anyway."
  type        = bool
  default     = false
}

###############################################################################
# Backup, maintenance, deletion
###############################################################################

variable "rds_backup_retention_period" {
  description = "Days to retain automated backups. 0 disables automated backups (test default to save cost; raise for prod-like envs)."
  type        = number
  default     = 0
}

variable "rds_backup_window" {
  description = "Daily UTC window for automated backups (HH24:MI-HH24:MI). Only relevant if backup_retention_period > 0."
  type        = string
  default     = "03:00-04:00"
}


variable "rds_skip_final_snapshot" {
  description = "If true, no final snapshot is taken when the DB is destroyed. True for test, must be false for prod."
  type        = bool
  default     = true
}

variable "rds_final_snapshot_identifier" {
  description = "Identifier for the final snapshot (only used when rds_skip_final_snapshot = false). Must be unique."
  type        = string
  default     = null
}

variable "rds_deletion_protection" {
  description = "If true, AWS refuses to delete the DB. Recommended ON for prod, OFF for test."
  type        = bool
  default     = false
}

variable "apply_immediately" {
  description = "If true, modifications take effect immediately rather than in the next maintenance window. Test: true. Prod: usually false."
  type        = bool
  default     = true
}

###############################################################################
# Monitoring & logging
###############################################################################

variable "performance_insights_enabled" {
  description = "Enable RDS Performance Insights. ~$0 for default retention (7 days); useful even in test."
  type        = bool
  default     = false
}

variable "enabled_cloudwatch_logs_exports" {
  description = "List of log types to export to CloudWatch. For MySQL: 'error', 'general', 'slowquery', 'audit'."
  type        = list(string)
  default     = []
}

variable "monitoring_interval" {
  description = "Enhanced monitoring interval in seconds (0, 1, 5, 10, 15, 30, 60). 0 disables enhanced monitoring."
  type        = number
  default     = 0
}

variable "monitoring_role_arn" {
  description = "IAM role ARN for enhanced monitoring. Required if monitoring_interval > 0."
  type        = string
  default     = null
}
