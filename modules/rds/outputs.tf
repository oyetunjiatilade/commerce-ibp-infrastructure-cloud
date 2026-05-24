output "db_instance_identifier" {
  description = "Identifier of the cloned RDS instance."
  value       = aws_db_instance.this.identifier
}

output "db_instance_arn" {
  description = "ARN of the cloned RDS instance."
  value       = aws_db_instance.this.arn
}

output "endpoint" {
  description = "Connection endpoint of the cloned RDS, in the form 'host:port'. Use this for app DB_HOST config."
  value       = aws_db_instance.this.endpoint
}

output "address" {
  description = "Hostname (no port) of the cloned RDS."
  value       = aws_db_instance.this.address
}

output "port" {
  description = "Port the cloned RDS listens on."
  value       = aws_db_instance.this.port
}

output "engine" {
  description = "Database engine (mysql/postgres/etc.)."
  value       = aws_db_instance.this.engine
}

output "engine_version" {
  description = "Database engine version, as restored from the snapshot."
  value       = aws_db_instance.this.engine_version
}

output "security_group_id" {
  description = "Security group ID attached to the cloned RDS. The module created this SG; any app tier that should reach the DB must be in the app_security_group_ids input."
  value       = aws_security_group.rds.id
}

output "db_subnet_group_name" {
  description = "Name of the DB subnet group used by the cloned RDS."
  value       = aws_db_subnet_group.this.name
}

output "source_snapshot_identifier" {
  description = "Identifier of the snapshot the cloned RDS was restored from. Useful for audit / debugging."
  value       = aws_db_snapshot.this.id
}

output "source_snapshot_arn" {
  description = "ARN of the snapshot the cloned RDS was restored from."
  value       = aws_db_snapshot.this.db_snapshot_arn
}
