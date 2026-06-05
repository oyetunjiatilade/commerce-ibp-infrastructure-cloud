variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

variable "owner" {
  description = "Owner team"
  type        = string
  default     = "platform-eng"
}

variable "vpc_cidr" {
  description = "VPC CIDR"
  type        = string
  default     = "10.0.0.0/16"
}

variable "instance_type" {}

variable "availability_zones" {
  description = "Availability zones"
  type        = list(string)
  default     = ["us-east-1a", "us-east-1b", "us-east-1c"]
}

variable "commerce_app_name" {
  description = "Commerce application name. Used in resource names and tags."
  type        = string
}

variable "public_subnet_cidrs" {
  type    = list(string)
  default = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]
}

variable "private_subnet_cidrs" {
  type    = list(string)
  default = ["10.0.11.0/24", "10.0.12.0/24", "10.0.13.0/24"]
}

variable "isolated_subnet_cidrs" {
  type    = list(string)
  default = ["10.0.21.0/24", "10.0.22.0/24", "10.0.23.0/24"]
}


variable "key_name" {
  description = "The name of the SSH key pair to use for the instance"
}

variable "volume_size" {
  description = "The size of the root EBS volume in GB"
  # default     = 30
}

variable "user_data_script_path" {}

variable "app_name" {}

variable "env_prefix" {}

variable "jenkins_ami" {}

variable "my_ip" {
  description = "Your current IP address"
}

// ALB Configuration
variable "certificate_arn" {
  description = "ARN of an existing ACM wildcard certificate (e.g. *.mcultivo.com) used by both the frontend and backend HTTPS:443 listeners. The cert must be in the same region as the ALBs."
  type        = string

  validation {
    condition     = can(regex("^arn:aws[a-zA-Z-]*:acm:", var.certificate_arn))
    error_message = "certificate_arn must be a valid ACM certificate ARN."
  }
}

###############################################################################
# Target wiring (re-encryption pattern: ALB -> HTTPS -> nginx on the instance)
###############################################################################

variable "frontend_target_port" {
  description = "Port on each frontend EC2 instance where nginx terminates the re-encrypted HTTPS connection from the ALB."
  type        = number
  default     = 443
}

variable "backend_target_port" {
  description = "Port on each backend EC2 instance where nginx terminates the re-encrypted HTTPS connection from the ALB."
  type        = number
  default     = 443
}

variable "frontend_health_check_path" {
  description = "Path the frontend ALB hits to determine target health (e.g. /health)."
  type        = string
  default     = "/health"
}

variable "backend_health_check_path" {
  description = "Path the backend ALB hits to determine target health (e.g. /health)."
  type        = string
  default     = "/health"
}

variable "health_check" {
  description = "Tuning knobs shared by both target groups. The defaults follow AWS best practice for ALB targets."
  type = object({
    interval            = number
    timeout             = number
    healthy_threshold   = number
    unhealthy_threshold = number
    matcher             = string
  })
  default = {
    interval            = 30
    timeout             = 5
    healthy_threshold   = 3
    unhealthy_threshold = 2
    matcher             = "200"
  }
}

###############################################################################
# Listener / ALB tuning
###############################################################################

variable "ssl_policy" {
  description = "ELB security policy for the HTTPS listeners. ELBSecurityPolicy-TLS13-1-2-2021-06 supports TLS 1.3 and 1.2 (recommended). Use ELBSecurityPolicy-TLS13-1-3-2021-06 for TLS 1.3 only."
  type        = string
  default     = "ELBSecurityPolicy-TLS13-1-2-2021-06"
}

variable "idle_timeout" {
  description = "Idle connection timeout in seconds for the ALBs."
  type        = number
  default     = 60
}

variable "deregistration_delay" {
  description = "Number of seconds the target group waits for in-flight requests to drain when a target is being deregistered (connection draining)."
  type        = number
  default     = 30
}

variable "enable_deletion_protection" {
  description = "If true, AWS will refuse to delete the ALB. Recommended for prod, off by default for non-prod environments."
  type        = bool
  default     = false
}

variable "enable_http2" {
  description = "Enable HTTP/2 on the ALBs (recommended)."
  type        = bool
  default     = true
}

variable "enable_cross_zone_load_balancing" {
  description = "Distribute traffic evenly across all healthy targets in all AZs. Always free of charge on ALBs."
  type        = bool
  default     = true
}

variable "drop_invalid_header_fields" {
  description = "Drop HTTP headers with invalid characters before forwarding to targets (security hardening)."
  type        = bool
  default     = true
}

###############################################################################
# Access logs
###############################################################################

variable "access_logs_retention_days" {
  description = "Number of days to keep ALB access logs in S3 before lifecycle expiration."
  type        = number
  default     = 90
}

variable "access_logs_bucket_force_destroy" {
  description = "If true, the access log S3 bucket can be destroyed even with objects inside. Default true for non-prod, false for prod (controlled in the env config)."
  type        = bool
  default     = true
}

###############################################################################
# ASG - Launch templates (created outside this module / Terraform)
###############################################################################

variable "frontend_launch_template_id" {
  description = "ID of the existing launch template for frontend EC2s (lt-xxxxxxxx)."
  type        = string
}

variable "frontend_launch_template_version" {
  description = "Launch template version for the frontend ASG. Defaults to $Latest."
  type        = string
  default     = "$Latest"
}

variable "backend_launch_template_id" {
  description = "ID of the existing launch template for backend EC2s (lt-xxxxxxxx)."
  type        = string
}

variable "backend_launch_template_version" {
  description = "Launch template version for the backend ASG. Defaults to $Latest."
  type        = string
  default     = "$Latest"
}

###############################################################################
# ASG - Instance security groups (attached by the launch templates)
###############################################################################

###############################################################################
# ASG - Sizing (per tier)
###############################################################################

variable "frontend_min_size" {
  description = "Minimum frontend ASG instance count."
  type        = number
  default     = 2
}

variable "frontend_max_size" {
  description = "Maximum frontend ASG instance count."
  type        = number
  default     = 4
}

variable "frontend_desired_capacity" {
  description = "Starting / target frontend ASG instance count."
  type        = number
  default     = 2
}

variable "backend_min_size" {
  description = "Minimum backend ASG instance count."
  type        = number
  default     = 2
}

variable "backend_max_size" {
  description = "Maximum backend ASG instance count."
  type        = number
  default     = 4
}

variable "backend_desired_capacity" {
  description = "Starting / target backend ASG instance count."
  type        = number
  default     = 2
}

###############################################################################
# ASG - Scaling
###############################################################################

variable "frontend_cpu_target_value" {
  description = "Target average CPU utilization (percent) for both ASGs' target-tracking policies."
  type        = number
  default     = 60
}
variable "backend_cpu_target_value" {
  description = "Target average CPU utilization (percent) for both ASGs' target-tracking policies."
  type        = number
  default     = 60
}

###############################################################################
# RDS - clone the existing database into the new VPC
###############################################################################

variable "source_db_instance_identifier" {
  description = "Identifier (not ARN) of the EXISTING RDS instance in the old VPC. Terraform takes a snapshot of this DB and restores it into the new VPC."
  type        = string
}

variable "rds_snapshot_suffix" {
  description = "Suffix on the snapshot identifier. Bump this (e.g. v1 -> v2) to force a fresh snapshot and clone of the source DB - useful for re-cloning when prod data has moved on."
  type        = string
  default     = "v1"
}

variable "rds_engine" {
  description = "Database engine. Must match the source DB. MySQL by default."
  type        = string
  default     = "mysql"
}

variable "rds_instance_class" {
  description = "EC2 instance class for the cloned RDS in test. Default db.m6g.xlarge per architectural choice; downsize to db.t3.medium if you want to save cost."
  type        = string
  default     = "db.m6g.xlarge"
}

variable "rds_port" {
  description = "Database port. 3306 for MySQL, 5432 for PostgreSQL."
  type        = number
  default     = 3306
}

variable "rds_parameter_group_name" {
  description = "Name of the parameter group for the cloned RDS."
  type        = string
  default     = "mcultivo-mysql8-4-parameters"
}

variable "rds_multi_az" {
  description = "Multi-AZ deployment for the cloned RDS. False in test, true in prod."
  type        = bool
  default     = false
}

variable "rds_engine_version" {
  description = "Database engine version for the cloned RDS."
  type        = string
  default     = "8.4.8"
}

variable "rds_maintenance_window" {
  description = "Weekly maintenance window for the cloned RDS."
  type        = string
  default     = "sun:03:00-sun:04:00 (UTC+01:00)"
}

variable "rds_backup_retention_period" {
  description = "Number of days to retain automated backups. Set to 0 to disable backup retention."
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

variable "rds_deletion_protection" {
  description = "If true, the DB cannot be deleted. False for test, must be true for prod."
  type        = bool
  default     = false
}

###############################################################################
# ElastiCache (Redis) - fresh single-node cache in the new VPC
###############################################################################

variable "redis_engine_version" {
  description = "Redis engine version for the new ElastiCache cluster (e.g. 7.1, 7.0, 6.2). Pick something close to what your app expects."
  type        = string
  default     = "7.1"
}

variable "redis_node_type" {
  description = "ElastiCache node type. cache.t4g.micro is cheapest and fine for test loads."
  type        = string
  default     = "cache.t4g.micro"
}

variable "redis_port" {
  description = "Port Redis listens on (clients almost always expect 6379)."
  type        = number
  default     = 6379
}

variable "redis_parameter_group_name" {
  description = "Parameter group name. Must match the engine_version family (e.g. default.redis7 for 7.x)."
  type        = string
  default     = "default.redis7"
}

###############################################################################
# VPC Peering to the default VPC (where the legacy app runs)
###############################################################################

variable "default_vpc_id" {
  description = "VPC ID of the default VPC (where the legacy app lives). Find with: aws ec2 describe-vpcs --query 'Vpcs[?IsDefault==`true`].VpcId'"
  type        = string
}

variable "default_vpc_cidr" {
  description = "CIDR of the default VPC. Must not overlap with vpc_cidr."
  type        = string
}

variable "default_vpc_main_route_table_id" {
  description = "Main route table ID of the default VPC. Find with: aws ec2 describe-route-tables --filters Name=vpc-id,Values=<id> Name=association.main,Values=true"
  type        = string
}

variable "legacy_app_security_group_id" {
  description = "Security group ID attached to the legacy app instance in the default VPC. This SG is added to the new RDS's allow-list so the legacy app can connect cross-VPC via peering."
  type        = string
}
