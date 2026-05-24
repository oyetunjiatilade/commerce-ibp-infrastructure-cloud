###############################################################################
# Identity / tagging
###############################################################################

variable "environment" {
  description = "Environment name (e.g. test, dev, prod). Used in resource names and tags."
  type        = string
}

variable "commerce_app_name" {
  description = "Commerce application name (e.g. frontend, backend). Used in resource names and tags."
  type        = string
}

variable "owner" {
  description = "Owner team or product name. Used in resource names and tags."
  type        = string
}

variable "tier" {
  description = "Which tier this ASG serves. Used in resource names and tags. Must be 'frontend' or 'backend' (extendable if you later add more tiers)."
  type        = string

  validation {
    condition     = contains(["frontend", "backend"], var.tier)
    error_message = "tier must be one of: frontend, backend."
  }
}

###############################################################################
# Networking
###############################################################################

variable "vpc_id" {
  description = "VPC ID where the instance security group will be created. Must match the VPC of the private subnets and the ALB."
  type        = string
}

variable "private_subnet_ids" {
  description = "List of private subnet IDs the ASG launches instances into (at least 2 AZs for HA)."
  type        = list(string)

  validation {
    condition     = length(var.private_subnet_ids) >= 2
    error_message = "Provide at least 2 private subnet IDs in different AZs."
  }
}

###############################################################################
# Launch template (pre-existing, version = $Latest by default)
#
# IMPORTANT: After this module is applied, you must update the launch template
# (in AWS Console or via aws ec2 create-launch-template-version) to reference
# the instance_security_group_id output of this module. The LT must use SGs
# from the same VPC as the ASG's subnets, so any old-VPC SGs in the LT have to
# be swapped for the new SG this module creates.
###############################################################################

variable "launch_template_id" {
  description = "ID of the pre-existing launch template that defines the AMI, user-data, instance type, key, and IAM profile for this tier. The SG inside the LT MUST be the one this module creates and outputs (instance_security_group_id) - update the LT after first apply."
  type        = string

  validation {
    condition     = can(regex("^lt-[0-9a-f]+$", var.launch_template_id))
    error_message = "launch_template_id must look like 'lt-0123abc...'."
  }
}

variable "launch_template_version" {
  description = "Launch template version to use. $Latest follows the latest version automatically (combined with instance refresh, gives rolling deploys when you publish a new LT version)."
  type        = string
  default     = "$Latest"
}

###############################################################################
# ALB wiring
###############################################################################

variable "target_group_arn" {
  description = "ARN of the ALB target group this ASG attaches to. The ASG registers each new instance with this target group automatically."
  type        = string
}

variable "alb_security_group_id" {
  description = "Security group ID of the ALB (must be in the same VPC). The module creates an ingress rule on the instance SG allowing the ALB to reach the EC2s on target_port."
  type        = string
}

variable "target_port" {
  description = "TCP port on each instance where the ALB sends traffic (typically 443 since nginx terminates HTTPS on the instance per the re-encryption pattern)."
  type        = number
  default     = 443
}

###############################################################################
# Sizing
###############################################################################

variable "min_size" {
  description = "Minimum number of instances in the ASG. The ASG will never shrink below this."
  type        = number
  default     = 2
}

variable "max_size" {
  description = "Maximum number of instances in the ASG. The ASG will never grow above this."
  type        = number
  default     = 4
}

variable "desired_capacity" {
  description = "Starting / target number of instances. The scaling policy can move this within [min_size, max_size]. Set to 0 on first apply if you haven't yet updated the LT to reference the new SG."
  type        = number
  default     = 2
}

###############################################################################
# Scaling policy (target tracking on CPU)
###############################################################################

variable "cpu_target_value" {
  description = "Average CPU utilization (percent) the ASG aims to maintain."
  type        = number
  default     = 60
}

###############################################################################
# Health & lifecycle
###############################################################################

variable "health_check_type" {
  description = "ASG health check source. 'ELB' uses ALB target group health checks (recommended). 'EC2' uses only EC2 status checks."
  type        = string
  default     = "EC2"

  validation {
    condition     = contains(["ELB", "EC2"], var.health_check_type)
    error_message = "health_check_type must be 'ELB' or 'EC2'."
  }
}

variable "health_check_grace_period" {
  description = "Seconds the ASG waits after launching an instance before considering it for health checks."
  type        = number
  default     = 180
}

variable "instance_refresh_min_healthy_percentage" {
  description = "During instance refresh (rolling deploys when LT version changes), keep at least this percentage of instances healthy."
  type        = number
  default     = 50
}

variable "termination_policies" {
  description = "Order AWS uses when picking which instance to terminate during scale-in or instance refresh."
  type        = list(string)
  default     = ["OldestLaunchTemplate", "OldestInstance"]
}
