terraform {
  required_version = ">= 1.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "6.45.0"
    }
  }

  backend "s3" {
    bucket = "mcultivo-test-terraform-state"
    region = "us-east-1"
    key    = "prod/terraform.tfstate"
    # dynamodb_table = "terraform-lock"
    encrypt = true
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Environment = "prod"
      ManagedBy   = "terraform"
      Terraform   = true
    }
  }
}

###############################################################################
# Read shared infrastructure from the test environment's state
#
# Prod consumes test's VPC and supporting resources. terraform_remote_state
# pulls test's outputs directly from its S3 state file. Test must be applied
# BEFORE prod; prod's plan/apply reads (read-only) from test's state bucket.
#
# Convention: every prod resource that needs something from test references
# local.test.X (where X is an output exposed by environments/test/outputs.tf).
# Adding a new shared resource means adding an output in test AND consuming
# it here via local.test.
###############################################################################

data "terraform_remote_state" "test" {
  backend = "s3"
  config = {
    bucket = "mcultivo-test-terraform-state"
    region = "us-east-1"
    key    = "test/terraform.tfstate"
  }
}

locals {
  # Short alias so references read like `local.test.vpc_id` instead of
  # `data.terraform_remote_state.test.outputs.vpc_id`.
  test = data.terraform_remote_state.test.outputs
}



module "alb" {
  source = "../../modules/alb"

  environment       = var.env_prefix
  owner             = var.owner
  vpc_id            = local.test.vpc_id
  public_subnet_ids = local.test.public_subnet_ids
  certificate_arn   = var.certificate_arn
  commerce_app_name = var.commerce_app_name

  # Optional overrides - uncomment if you need to deviate from defaults
  frontend_target_port       = var.frontend_target_port
  backend_target_port        = var.backend_target_port
  frontend_health_check_path = var.frontend_health_check_path
  backend_health_check_path  = var.backend_health_check_path
  enable_deletion_protection = var.enable_deletion_protection
  access_logs_retention_days = var.access_logs_retention_days
}

module "frontend_asg" {
  source = "../../modules/asg"

  environment = var.env_prefix
  owner       = var.owner
  tier        = "frontend"

  vpc_id             = local.test.vpc_id
  private_subnet_ids = local.test.private_subnet_ids
  commerce_app_name  = var.commerce_app_name

  launch_template_id      = var.frontend_launch_template_id
  launch_template_version = var.frontend_launch_template_version

  target_group_arn      = module.alb.frontend_target_group_arn
  alb_security_group_id = module.alb.frontend_alb_security_group_id
  target_port           = var.frontend_target_port

  min_size         = var.frontend_min_size
  max_size         = var.frontend_max_size
  desired_capacity = var.frontend_desired_capacity
  cpu_target_value = var.frontend_cpu_target_value
}

module "backend_asg" {
  source = "../../modules/asg"

  environment = var.env_prefix
  owner       = var.owner
  tier        = "backend"

  vpc_id             = local.test.vpc_id
  private_subnet_ids = local.test.private_subnet_ids
  commerce_app_name  = var.commerce_app_name

  launch_template_id      = var.backend_launch_template_id
  launch_template_version = var.backend_launch_template_version

  target_group_arn      = module.alb.backend_target_group_arn
  alb_security_group_id = module.alb.backend_alb_security_group_id
  target_port           = var.backend_target_port

  min_size         = var.backend_min_size
  max_size         = var.backend_max_size
  desired_capacity = var.backend_desired_capacity
  cpu_target_value = var.backend_cpu_target_value
}

# module "eks" {
#   source = "../../modules/eks"
#   # ... (re-enable when EKS module is added)
# }

module "rds" {
  source = "../../modules/rds"

  environment       = var.env_prefix
  owner             = var.owner
  commerce_app_name = var.commerce_app_name

  vpc_id              = local.test.vpc_id
  isolated_subnet_ids = local.test.isolated_subnet_ids

  # App tiers that need DB access. Typically just backend; add frontend if it
  # also queries the DB directly (uncommon in a tiered architecture).
  app_security_group_ids = {
    backend  = module.backend_asg.instance_security_group_id
    frontend = module.frontend_asg.instance_security_group_id
    jenkins  = local.test.jenkins_security_group_id
  }

  # Source DB to clone (existing RDS in the OLD VPC).
  source_db_instance_identifier = var.source_db_instance_identifier
  snapshot_identifier_suffix    = var.rds_snapshot_suffix

  # Cloned DB settings
  engine         = var.rds_engine
  instance_class = var.rds_instance_class
  port           = var.rds_port
  multi_az       = var.rds_multi_az
  rds_parameter_group_name = var.rds_parameter_group_name
  rds_skip_final_snapshot     = var.rds_skip_final_snapshot
  rds_deletion_protection     = var.rds_deletion_protection
  rds_backup_retention_period = var.rds_backup_retention_period
  rds_backup_window           = var.rds_backup_window
  rds_maintenance_window      = var.rds_maintenance_window
  rds_engine_version          = var.rds_engine_version


}

module "elasticache" {
  source = "../../modules/elasticache"

  environment       = var.env_prefix
  owner             = var.owner
  commerce_app_name = var.commerce_app_name

  vpc_id              = local.test.vpc_id
  isolated_subnet_ids = local.test.isolated_subnet_ids

  # Same allow-list pattern as RDS: backend, frontend, and jenkins (for cache debugging)
  app_security_group_ids = {
    backend  = module.backend_asg.instance_security_group_id
    frontend = module.frontend_asg.instance_security_group_id
    jenkins  = local.test.jenkins_security_group_id
  }

  engine_version = var.redis_engine_version
  node_type      = var.redis_node_type
  port           = var.redis_port

  parameter_group_name     = var.redis_parameter_group_name
  snapshot_retention_limit = 0
}

###############################################################################
# CloudFront tenant-mapping function + KVS
#
# One KVS ("prod-tenants-mapping") seeded from prod-tenants.json, plus one
# function ("prod-tenants") that reads from it. The function is associated
# with both distributions below via viewer-request.
###############################################################################

module "cloudfront_function" {
  source = "../../modules/cloudfront_function"

  environment   = var.env_prefix
  owner         = var.owner
  function_name = "prod-tenants"
  kvs_name      = "prod-tenants-mapping"

  # File lives in this env folder; jsondecode at plan time so map keys are static
  kvs_entries = jsondecode(file("${path.module}/prod-tenants.json"))
}

###############################################################################
# Compute the alias lists from the URL files
#
# - Trim whitespace per line
# - Drop empty lines
# - Drop non-mcultivo.com domains (covered by the *.mcultivo.com cert)
#   The .auction and haciendaesmeralda.com domains need a different cert
#   and are intentionally excluded here per the architectural decision.
###############################################################################

locals {
  # File reads can pick up null-byte sync artifacts; replace them, then trim,
  # then filter empty lines and non-mcultivo domains.
  raw_frontend_urls = split("\n", file("${path.module}/frontend-urls"))
  raw_backend_urls  = split("\n", file("${path.module}/backend-urls"))

  cleaned_frontend_urls = [for u in local.raw_frontend_urls : trimspace(replace(u, "\u0000", ""))]
  cleaned_backend_urls  = [for u in local.raw_backend_urls : trimspace(replace(u, "\u0000", ""))]

  frontend_aliases = [for u in local.cleaned_frontend_urls : u if u != "" && endswith(u, ".mcultivo.com")]
  backend_aliases  = [for u in local.cleaned_backend_urls : u if u != "" && endswith(u, ".mcultivo.com")]
}

###############################################################################
# Frontend CloudFront distribution -> frontend ALB
###############################################################################

module "cloudfront_frontend" {
  source = "../../modules/cloudfront_distribution"

  environment = var.env_prefix
  owner       = var.owner
  tier        = "frontend"

  origin_domain_name = module.alb.frontend_alb_dns_name
  aliases            = local.frontend_aliases
  certificate_arn    = var.certificate_arn

  function_associations = {
    "viewer-request" = module.cloudfront_function.function_arn
  }
}

###############################################################################
# Backend CloudFront distribution -> backend ALB
###############################################################################

module "cloudfront_backend" {
  source = "../../modules/cloudfront_distribution"

  environment = var.env_prefix
  owner       = var.owner
  tier        = "backend"

  origin_domain_name = module.alb.backend_alb_dns_name
  aliases            = local.backend_aliases
  certificate_arn    = var.certificate_arn

  function_associations = {
    "viewer-request" = module.cloudfront_function.function_arn
  }
}
