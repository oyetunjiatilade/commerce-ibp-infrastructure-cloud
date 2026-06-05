###############################################################################
# Locals
###############################################################################

locals {
  origin_id    = coalesce(var.origin_id, "${var.tier}-alb-origin")
  comment_text = coalesce(var.comment, "${var.environment} ${var.tier} distribution")

  common_tags = {
    Environment = var.environment
    Owner       = var.owner
    Tier        = var.tier
    Terraform   = true
    ManagedBy   = "terraform"
  }
}

###############################################################################
# Data sources: AWS managed cache / origin-request / response-headers policies
#
# Using the names instead of the (occasionally-rotating) IDs makes the config
# self-documenting and AWS console-friendly.
###############################################################################

data "aws_cloudfront_cache_policy" "this" {
  name = var.cache_policy_name
}

data "aws_cloudfront_origin_request_policy" "this" {
  name = var.origin_request_policy_name
}

data "aws_cloudfront_response_headers_policy" "this" {
  count = var.response_headers_policy_name == null ? 0 : 1
  name  = var.response_headers_policy_name
}

###############################################################################
# CloudFront Distribution
###############################################################################

resource "aws_cloudfront_distribution" "this" {
  enabled             = var.enabled
  comment             = local.comment_text
  is_ipv6_enabled     = var.is_ipv6_enabled
  http_version        = var.http_version
  price_class         = var.price_class
  aliases             = var.aliases
  wait_for_deployment = var.wait_for_deployment

  # Origin: the ALB
  origin {
    domain_name = var.origin_domain_name
    origin_id   = local.origin_id

    custom_origin_config {
      http_port                = var.origin_http_port
      https_port               = var.origin_https_port
      origin_protocol_policy   = var.origin_protocol_policy
      origin_ssl_protocols     = var.origin_ssl_protocols
      origin_read_timeout      = var.origin_read_timeout
      origin_keepalive_timeout = var.origin_keepalive_timeout
    }
  }

  # Default cache behavior
  default_cache_behavior {
    target_origin_id       = local.origin_id
    viewer_protocol_policy = var.viewer_protocol_policy
    allowed_methods        = var.allowed_methods
    cached_methods         = var.cached_methods
    compress               = var.compress

    cache_policy_id            = data.aws_cloudfront_cache_policy.this.id
    origin_request_policy_id   = data.aws_cloudfront_origin_request_policy.this.id
    response_headers_policy_id = var.response_headers_policy_name == null ? null : data.aws_cloudfront_response_headers_policy.this[0].id

    # Attach the CloudFront function(s) to whichever event types the caller specified
    dynamic "function_association" {
      for_each = var.function_associations
      content {
        event_type   = function_association.key
        function_arn = function_association.value
      }
    }
  }

  # Viewer certificate
  viewer_certificate {
    cloudfront_default_certificate = var.certificate_arn == null
    acm_certificate_arn            = var.certificate_arn
    ssl_support_method             = var.certificate_arn == null ? null : "sni-only"
    minimum_protocol_version       = var.certificate_arn == null ? "TLSv1" : var.minimum_protocol_version
  }

  # Geo restriction (none by default)
  restrictions {
    geo_restriction {
      restriction_type = var.geo_restriction_type
      locations        = var.geo_restriction_locations
    }
  }

  tags = merge(
    local.common_tags,
    { Name = "${var.environment}-${var.tier}-distribution" }
  )
}
