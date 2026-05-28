output "cluster_id" {
  description = "ID of the ElastiCache Redis cluster."
  value       = aws_elasticache_cluster.this.cluster_id
}

output "cluster_arn" {
  description = "ARN of the ElastiCache Redis cluster."
  value       = aws_elasticache_cluster.this.arn
}

output "address" {
  description = "Hostname clients should connect to. For a single-node Redis, this is the first (and only) cache node's address."
  value       = aws_elasticache_cluster.this.cache_nodes[0].address
}

output "port" {
  description = "Port Redis listens on."
  value       = aws_elasticache_cluster.this.port
}

output "endpoint" {
  description = "host:port endpoint of the Redis cluster (convenience output for app config)."
  value       = "${aws_elasticache_cluster.this.cache_nodes[0].address}:${aws_elasticache_cluster.this.port}"
}

output "engine_version_actual" {
  description = "Actual Redis engine version running (may differ from requested if requested was a minor-version family like '7.1' and AWS picked '7.1.x')."
  value       = aws_elasticache_cluster.this.engine_version_actual
}

output "security_group_id" {
  description = "Security group ID attached to the Redis cluster. Any tier that should reach Redis must be in app_security_group_ids."
  value       = aws_security_group.redis.id
}

output "subnet_group_name" {
  description = "Name of the cache subnet group."
  value       = aws_elasticache_subnet_group.this.name
}
