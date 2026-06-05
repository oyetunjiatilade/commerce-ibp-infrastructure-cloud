output "function_arn" {
  description = "ARN of the CloudFront function. Use this in the cloudfront_distribution module's function_associations input."
  value       = aws_cloudfront_function.this.arn
}

output "function_name" {
  description = "Name of the CloudFront function."
  value       = aws_cloudfront_function.this.name
}

output "function_etag" {
  description = "ETag of the published function (changes when the code or KVS association changes; useful for invalidations / cache busting)."
  value       = aws_cloudfront_function.this.etag
}

output "kvs_id" {
  description = "ID of the key-value store (used for aws-cli operations like UpdateKeys)."
  value       = aws_cloudfront_key_value_store.this.id
}

output "kvs_arn" {
  description = "ARN of the key-value store."
  value       = aws_cloudfront_key_value_store.this.arn
}

output "kvs_name" {
  description = "Name of the key-value store."
  value       = aws_cloudfront_key_value_store.this.name
}

output "kvs_entry_count" {
  description = "Number of KVS entries Terraform is managing."
  value       = length(aws_cloudfrontkeyvaluestore_key.this)
}
