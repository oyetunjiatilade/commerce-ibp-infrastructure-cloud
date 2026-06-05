output "distribution_id" {
  description = "ID of the CloudFront distribution. Use for aws-cli invalidations: aws cloudfront create-invalidation --distribution-id ..."
  value       = aws_cloudfront_distribution.this.id
}

output "distribution_arn" {
  description = "ARN of the CloudFront distribution. Use when attaching WAF web ACLs."
  value       = aws_cloudfront_distribution.this.arn
}

output "domain_name" {
  description = "The d123abc.cloudfront.net hostname AWS assigns. Set Route53 aliases to this for each of your CNAMEs."
  value       = aws_cloudfront_distribution.this.domain_name
}

output "hosted_zone_id" {
  description = "Hosted zone ID for the CloudFront distribution domain. Use when creating Route53 alias records (always Z2FDTNDATAQYW2)."
  value       = aws_cloudfront_distribution.this.hosted_zone_id
}

output "etag" {
  description = "ETag of the distribution config. Changes when any attribute changes."
  value       = aws_cloudfront_distribution.this.etag
}

output "status" {
  description = "Current status of the distribution (Deployed, InProgress, etc.)."
  value       = aws_cloudfront_distribution.this.status
}

output "aliases" {
  description = "The list of CNAMEs (alternate domain names) configured on the distribution."
  value       = aws_cloudfront_distribution.this.aliases
}
