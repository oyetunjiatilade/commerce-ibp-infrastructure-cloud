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

variable "my_ip" {
  description = "Your current IP address"
}

// ALB Configuration
variable "certificate_arn" {
  description = "ARN of the existing wildcard ACM certificate (*.mcultivo.com) shared by the frontend and backend ALBs. Must be issued in the same region (us-east-1)."
  type        = string
}