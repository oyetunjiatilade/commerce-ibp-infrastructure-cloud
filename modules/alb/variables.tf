###############################################################################
# Required inputs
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

variable "vpc_id" {
  description = "ID of the VPC where the ALBs and security groups will live."
  type        = string
}

variable "public_subnet_ids" {
  description = "List of public subnet IDs across at least 2 AZs. Both ALBs are internet-facing and will be placed in these subnets."
  type        = list(string)

  validation {
    condition     = length(var.public_subnet_ids) >= 2
    error_message = "ALBs require at least 2 subnets in different Availability Zones."
  }
}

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
