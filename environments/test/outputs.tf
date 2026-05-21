output "vpc_id" {
  value = module.vpc.vpc_id
}


output "private_subnet_ids" {
  value = module.vpc.private_subnet_ids
}

# output "route53_record" {
#   value = module.jenkins.route53
# }

# output "aws_key_pair" {
#   value = module.jenkins.aws_key_pair
# }
# output "aws_ami" {
#   value = module.jenkins.aws_ami
# }

output "iam_instance_profile" {
  value = module.jenkins.iam_instance_profile
}

// ALB outputs
/* output "frontend_alb_dns_name" {
  description = "Public DNS name of the frontend ALB"
  value       = module.alb.frontend_alb_dns_name
}

output "frontend_alb_zone_id" {
  description = "Hosted zone ID of the frontend ALB (for Route53 alias records)"
  value       = module.alb.frontend_alb_zone_id
}

output "frontend_target_group_arn" {
  description = "ARN of the frontend target group (attach via ASG target_group_arns)"
  value       = module.alb.frontend_target_group_arn
}

output "frontend_alb_security_group_id" {
  description = "Security group ID of the frontend ALB"
  value       = module.alb.frontend_alb_security_group_id
}

output "backend_alb_dns_name" {
  description = "Public DNS name of the backend ALB"
  value       = module.alb.backend_alb_dns_name
}

output "backend_alb_zone_id" {
  description = "Hosted zone ID of the backend ALB (for Route53 alias records)"
  value       = module.alb.backend_alb_zone_id
}

output "backend_target_group_arn" {
  description = "ARN of the backend target group (attach via ASG target_group_arns)"
  value       = module.alb.backend_target_group_arn
}

output "backend_alb_security_group_id" {
  description = "Security group ID of the backend ALB"
  value       = module.alb.backend_alb_security_group_id
}

output "alb_access_logs_bucket" {
  description = "S3 bucket holding ALB access logs"
  value       = module.alb.access_logs_bucket_name
} */