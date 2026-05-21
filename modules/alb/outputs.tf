###############################################################################
# Frontend ALB outputs
###############################################################################

output "frontend_alb_arn" {
  description = "ARN of the frontend ALB."
  value       = aws_lb.frontend.arn
}

output "frontend_alb_dns_name" {
  description = "Public DNS name of the frontend ALB. Use as the Route53 alias target."
  value       = aws_lb.frontend.dns_name
}

output "frontend_alb_zone_id" {
  description = "Hosted zone ID of the frontend ALB. Pair with frontend_alb_dns_name when creating an aws_route53_record alias."
  value       = aws_lb.frontend.zone_id
}

output "frontend_target_group_arn" {
  description = "ARN of the frontend target group. Pass to the future ASG module via its target_group_arns argument."
  value       = aws_lb_target_group.frontend.arn
}

output "frontend_alb_security_group_id" {
  description = "Security group ID of the frontend ALB. The instance security group should allow ingress on the target port from this SG."
  value       = aws_security_group.frontend_alb.id
}

output "frontend_https_listener_arn" {
  description = "ARN of the frontend HTTPS:443 listener (for attaching additional certs or rules later)."
  value       = aws_lb_listener.frontend_https.arn
}

###############################################################################
# Backend ALB outputs
###############################################################################

output "backend_alb_arn" {
  description = "ARN of the backend ALB."
  value       = aws_lb.backend.arn
}

output "backend_alb_dns_name" {
  description = "Public DNS name of the backend ALB. Use as the Route53 alias target."
  value       = aws_lb.backend.dns_name
}

output "backend_alb_zone_id" {
  description = "Hosted zone ID of the backend ALB. Pair with backend_alb_dns_name when creating an aws_route53_record alias."
  value       = aws_lb.backend.zone_id
}

output "backend_target_group_arn" {
  description = "ARN of the backend target group. Pass to the future ASG module via its target_group_arns argument."
  value       = aws_lb_target_group.backend.arn
}

output "backend_alb_security_group_id" {
  description = "Security group ID of the backend ALB. The instance security group should allow ingress on the target port from this SG."
  value       = aws_security_group.backend_alb.id
}

output "backend_https_listener_arn" {
  description = "ARN of the backend HTTPS:443 listener (for attaching additional certs or rules later)."
  value       = aws_lb_listener.backend_https.arn
}

###############################################################################
# Access logging outputs
###############################################################################

output "access_logs_bucket_name" {
  description = "Name of the S3 bucket that holds ALB access logs."
  value       = aws_s3_bucket.access_logs.id
}

output "access_logs_bucket_arn" {
  description = "ARN of the S3 bucket that holds ALB access logs."
  value       = aws_s3_bucket.access_logs.arn
}
