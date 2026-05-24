output "asg_name" {
  description = "Name of the Auto Scaling Group."
  value       = aws_autoscaling_group.this.name
}

output "asg_arn" {
  description = "ARN of the Auto Scaling Group."
  value       = aws_autoscaling_group.this.arn
}

output "asg_id" {
  description = "ID of the Auto Scaling Group (same as name on AWS)."
  value       = aws_autoscaling_group.this.id
}

output "scaling_policy_arn" {
  description = "ARN of the target-tracking CPU scaling policy."
  value       = aws_autoscaling_policy.cpu_target_tracking.arn
}

output "scaling_policy_name" {
  description = "Name of the target-tracking CPU scaling policy."
  value       = aws_autoscaling_policy.cpu_target_tracking.name
}

output "instance_security_group_id" {
  description = "ID of the security group created for this tier's EC2 instances. Update your launch template to use this SG (and only this SG, or this plus any other SGs in the same VPC)."
  value       = aws_security_group.instance.id
}

output "instance_security_group_arn" {
  description = "ARN of the instance security group."
  value       = aws_security_group.instance.arn
}

output "instance_security_group_ingress_rule_id" {
  description = "ID of the SG ingress rule allowing the ALB to reach the instances on target_port."
  value       = aws_vpc_security_group_ingress_rule.from_alb.id
}

output "min_size" {
  description = "Configured minimum ASG size."
  value       = aws_autoscaling_group.this.min_size
}

output "max_size" {
  description = "Configured maximum ASG size."
  value       = aws_autoscaling_group.this.max_size
}
