# output "vpc_id" {
#   value = module.vpc.vpc_id
# }


# output "private_subnet_ids" {
#   value = module.vpc.private_subnet_ids
# }

# output "route53_record" {
#   value = module.jenkins.route53
# }

# output "aws_key_pair" {
#   value = module.jenkins.aws_key_pair
# }
# output "aws_ami" {
#   value = module.jenkins.aws_ami
# }

# output "iam_instance_profile" {
#   value = module.jenkins.iam_instance_profile
# }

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

###############################################################################
# ASG instance security groups - update your launch templates to reference these
###############################################################################

output "frontend_instance_security_group_id" {
  description = "Security group ID of the frontend EC2 instances. Update the frontend launch template (lt-03649800b6dcd4d62) to reference this SG."
  value       = module.frontend_asg.instance_security_group_id
}

output "backend_instance_security_group_id" {
  description = "Security group ID of the backend EC2 instances. Update the backend launch template (lt-0e85808ebb1776727) to reference this SG."
  value       = module.backend_asg.instance_security_group_id
}

###############################################################################
# ASG names - useful for terraform destroy -target=... and aws-cli operations
###############################################################################

output "frontend_asg_name" {
  description = "Name of the frontend Auto Scaling Group."
  value       = module.frontend_asg.asg_name
}

/* output "backend_asg_name" {
  description = "Name of the backend Auto Scaling Group."
  value       = module.backend_asg.asg_name
}
 */

###############################################################################
# RDS outputs - use for your app's DB_HOST/DB_PORT config
###############################################################################

# output "rds_endpoint" {
#   description = "host:port endpoint of the cloned RDS. Plug this into your app's DB_URL."
#   value       = module.rds.endpoint
# }

# output "rds_address" {
#   description = "Hostname (no port) of the cloned RDS."
#   value       = module.rds.address
# }

# output "rds_port" {
#   description = "Port the cloned RDS listens on."
#   value       = module.rds.port
# }

# output "rds_security_group_id" {
#   description = "Security group ID of the cloned RDS."
#   value       = module.rds.security_group_id
# }

# output "rds_db_instance_identifier" {
#   description = "Identifier of the cloned RDS instance (for terraform destroy -target, snapshots, etc.)."
#   value       = module.rds.db_instance_identifier
# }


###############################################################################
# ElastiCache outputs - use for your app's REDIS_HOST/REDIS_PORT config
###############################################################################

output "redis_endpoint" {
  description = "host:port endpoint of the new Redis cluster. Plug into your app's REDIS_URL."
  value       = module.elasticache.endpoint
}

output "redis_address" {
  description = "Hostname (no port) of the new Redis cluster."
  value       = module.elasticache.address
}

output "redis_port" {
  description = "Port Redis listens on."
  value       = module.elasticache.port
}

output "redis_security_group_id" {
  description = "Security group ID of the new Redis cluster."
  value       = module.elasticache.security_group_id
}

output "redis_cluster_id" {
  description = "Cluster ID of the new Redis cluster (for aws-cli operations)."
  value       = module.elasticache.cluster_id
}


###############################################################################
# CloudFront outputs - distribution IDs (for invalidations), CF hostnames
# (for Route53 alias targets), and the function/KVS identifiers
###############################################################################

output "cloudfront_frontend_distribution_id" {
  description = "ID of the frontend CloudFront distribution. Use for aws cloudfront create-invalidation."
  value       = module.cloudfront_frontend.distribution_id
}

output "cloudfront_frontend_domain_name" {
  description = "AWS-assigned hostname for the frontend distribution (set Route53 aliases to this)."
  value       = module.cloudfront_frontend.domain_name
}

output "cloudfront_frontend_aliases" {
  description = "List of CNAMEs configured on the frontend distribution (filtered to .mcultivo.com)."
  value       = module.cloudfront_frontend.aliases
}

output "cloudfront_backend_distribution_id" {
  description = "ID of the backend CloudFront distribution."
  value       = module.cloudfront_backend.distribution_id
}

output "cloudfront_backend_domain_name" {
  description = "AWS-assigned hostname for the backend distribution."
  value       = module.cloudfront_backend.domain_name
}

output "cloudfront_backend_aliases" {
  description = "List of CNAMEs configured on the backend distribution."
  value       = module.cloudfront_backend.aliases
}

output "cloudfront_function_arn" {
  description = "ARN of the prod-tenants CloudFront function."
  value       = module.cloudfront_function.function_arn
}

output "cloudfront_kvs_id" {
  description = "ID of the prod-tenants-mapping key-value store."
  value       = module.cloudfront_function.kvs_id
}

output "cloudfront_kvs_entry_count" {
  description = "Number of entries in the prod-tenants-mapping KVS."
  value       = module.cloudfront_function.kvs_entry_count
}
