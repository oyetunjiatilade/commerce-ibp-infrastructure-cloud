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
}

/* module "alb" {
  source = "../../modules/alb"

  environment       = "test"
  owner             = var.owner
  vpc_id            = module.vpc.vpc_id
  public_subnet_ids = module.vpc.public_subnet_ids
  certificate_arn   = var.certificate_arn

  # Optional overrides - uncomment if you need to deviate from defaults
  # frontend_target_port       = 443
  # backend_target_port        = 443
  # frontend_health_check_path = "/health"
  # backend_health_check_path  = "/health"
  # enable_deletion_protection = false
  # access_logs_retention_days = 90
}
 */
# module "eks" {
#   source = "../../modules/eks"

#   environment              = "test"
#   owner                    = var.owner
#   vpc_id                   = module.vpc.vpc_id
#   vpc_cidr                 = module.vpc.vpc_cidr
#   private_subnet_ids       = module.vpc.private_subnet_ids
#   cluster_version          = var.cluster_version
#   cluster_endpoint_public_access = var.cluster_endpoint_public_access
#   instance_types           = var.instance_types
#   desired_capacity         = var.desired_capacity
#   min_capacity             = var.min_capacity
#   max_capacity             = var.max_capacity
# }

# module "rds" {
#   source = "../../modules/rds"

#   environment                = "test"
#   owner                      = var.owner
#   vpc_id                     = module.vpc.vpc_id
#   isolated_subnet_ids        = module.vpc.isolated_subnet_ids
#   eks_node_security_group_id = module.eks.node_security_group_id
#   postgres_version           = var.postgres_version
#   instance_class             = var.rds_instance_class
#   allocated_storage          = var.rds_allocated_storage
#   database_name              = var.database_name
#   master_username            = var.master_username
#   master_password            = var.master_password
#   backup_retention_days      = var.backup_retention_days
#   skip_final_snapshot        = true
# }
