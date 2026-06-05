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
    key    = "test/terraform.tfstate"
    # dynamodb_table = "terraform-lock"
    encrypt = true
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Environment = "test"
      ManagedBy   = "terraform"
      Terraform   = true
    }
  }
}

module "vpc" {
  source = "../../modules/vpc"

  environment           = "test"
  owner                 = var.owner
  vpc_cidr              = var.vpc_cidr
  availability_zones    = var.availability_zones
  public_subnet_cidrs   = var.public_subnet_cidrs
  private_subnet_cidrs  = var.private_subnet_cidrs
  isolated_subnet_cidrs = var.isolated_subnet_cidrs
}

module "jenkins" {
  source = "../../modules/jenkins"

  subnet_id             = module.vpc.public_subnet_ids[0]
  instance_type         = var.instance_type
  key_name              = var.key_name
  env_prefix            = "test"
  volume_size           = var.volume_size
  user_data_script_path = var.user_data_script_path
  app_name              = var.app_name
  owner                 = var.owner
  vpc_id                = module.vpc.vpc_id
  my_ip                 = var.my_ip
  jenkins_ami           = var.jenkins_ami
}

module "alb" {
  source = "../../modules/alb"

  environment       = var.env_prefix
  owner             = var.owner
  vpc_id            = module.vpc.vpc_id
  public_subnet_ids = module.vpc.public_subnet_ids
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

  vpc_id             = module.vpc.vpc_id
  private_subnet_ids = module.vpc.private_subnet_ids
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

  vpc_id             = module.vpc.vpc_id
  private_subnet_ids = module.vpc.private_subnet_ids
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

  vpc_id              = module.vpc.vpc_id
  isolated_subnet_ids = module.vpc.isolated_subnet_ids

  # App tiers that need DB access. Typically just backend; add frontend if it
  # also queries the DB directly (uncommon in a tiered architecture).
  app_security_group_ids = {
    backend    = module.backend_asg.instance_security_group_id
    frontend   = module.frontend_asg.instance_security_group_id
    jenkins    = module.jenkins.security_group_id
    legacy_app = var.legacy_app_security_group_id
  }

  # Source DB to clone (existing RDS in the OLD VPC).
  source_db_instance_identifier = var.source_db_instance_identifier
  snapshot_identifier_suffix    = var.rds_snapshot_suffix

  # Cloned DB settings
  engine                      = var.rds_engine
  instance_class              = var.rds_instance_class
  port                        = var.rds_port
  multi_az                    = var.rds_multi_az
  rds_parameter_group_name    = var.rds_parameter_group_name
  rds_engine_version          = var.rds_engine_version
  rds_maintenance_window      = var.rds_maintenance_window
  rds_backup_retention_period = var.rds_backup_retention_period
  rds_backup_window           = var.rds_backup_window

  # Test-friendly defaults
  rds_skip_final_snapshot = var.rds_skip_final_snapshot
  rds_deletion_protection = var.rds_deletion_protection
  # rds_final_snapshot_identifier = var.rds_final_snapshot_identifier


  # Cross-VPC SG references (legacy_app) require the peering to exist first,
  # so AWS recognizes the referenced SG as reachable. Without this, the
  # ingress rule creation races the peering and fails with:
  #   "You have specified two resources that belong to different networks."
  depends_on = [module.peering_default_vpc]

}

module "elasticache" {
  source = "../../modules/elasticache"

  environment       = var.env_prefix
  owner             = var.owner
  commerce_app_name = var.commerce_app_name

  vpc_id              = module.vpc.vpc_id
  isolated_subnet_ids = module.vpc.isolated_subnet_ids

  # Same allow-list pattern as RDS: backend, frontend, and jenkins (for cache debugging)
  app_security_group_ids = {
    backend  = module.backend_asg.instance_security_group_id
    frontend = module.frontend_asg.instance_security_group_id
    jenkins  = module.jenkins.security_group_id
  }

  engine_version = var.redis_engine_version
  node_type      = var.redis_node_type
  port           = var.redis_port

  parameter_group_name     = var.redis_parameter_group_name
  snapshot_retention_limit = 0
}

module "peering_default_vpc" {
  source = "../../modules/peering"

  environment = var.env_prefix
  owner       = var.owner
  name        = "default-vpc"

  # Requester: our new (Terraform-managed) VPC
  requester_vpc_id   = module.vpc.vpc_id
  requester_vpc_cidr = var.vpc_cidr
  requester_route_table_ids = {
    public    = module.vpc.public_route_table_id
    private_a = module.vpc.private_route_table_ids[0]
    private_b = module.vpc.private_route_table_ids[1]
    private_c = module.vpc.private_route_table_ids[2]
    isolated  = module.vpc.isolated_route_table_id
  }

  # Accepter: the default VPC (where the legacy app runs)
  accepter_vpc_id   = var.default_vpc_id
  accepter_vpc_cidr = var.default_vpc_cidr
  accepter_route_table_ids = {
    main = var.default_vpc_main_route_table_id
  }
}
