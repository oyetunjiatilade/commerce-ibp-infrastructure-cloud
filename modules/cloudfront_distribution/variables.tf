###############################################################################
# Identity / tagging
###############################################################################

variable "environment" {
  description = "Environment name (e.g. test, dev, prod). Used in resource names and tags."
  type        = string
}

variable "owner" {
  description = "Owner team or product name. Used in resource names and tags."
  type        = string
}

variable "tier" {
  description = "Which tier this distribution serves ('frontend' or 'backend'). Used in tags and the distribution comment."
  type        = string

  validation {
    condition     = contains(["frontend", "backend"], var.tier)
    error_message = "tier must be 'frontend' or 'backend'."
  }
}

variable "comment" {
  description = "Optional human-readable comment shown in the AWS console for this distribution. Defaults to '$${environment} $${tier} distribution'."
  type        = string
  default     = null
}

variable "enabled" {
  description = "If false, the distribution is created but disabled (returns errors). Useful for staged rollouts."
  type        = bool
  default     = true
}

###############################################################################
# Origin
###############################################################################

variable "origin_domain_name" {
  description = "DNS name of the origin (typically the ALB's *.elb.amazonaws.com hostname). Plug in module.alb.frontend_alb_dns_name or backend_alb_dns_name."
  type        = string
}

variable "origin_id" {
  description = "Stable identifier used internally to reference this origin from cache behaviors. Defaults to '$${tier}-alb-origin'."
  type        = string
  default     = null
}

variable "origin_protocol_policy" {
  description = "How CloudFront talks to the origin: https-only, http-only, or match-viewer. https-only is recommended for production."
  type        = string
  default     = "https-only"

  validation {
    condition     = contains(["https-only", "http-only", "match-viewer"], var.origin_protocol_policy)
    error_message = "origin_protocol_policy must be https-only, http-only, or match-viewer."
  }
}

variable "origin_https_port" {
  description = "Port CloudFront uses for HTTPS origin requests."
  type        = number
  default     = 443
}

variable "origin_http_port" {
  description = "Port CloudFront uses for HTTP origin requests."
  type        = number
  default     = 80
}

variable "origin_ssl_protocols" {
  description = "Allowed TLS versions for origin connections."
  type        = list(string)
  default     = ["TLSv1.2"]
}

variable "origin_read_timeout" {
  description = "Seconds CloudFront waits for a response from the origin (1-180; default 30)."
  type        = number
  default     = 30
}

variable "origin_keepalive_timeout" {
  description = "Seconds CloudFront keeps a persistent connection to the origin (1-60; default 5)."
  type        = number
  default     = 5
}

###############################################################################
# Viewer (client-facing)
###############################################################################

variable "aliases" {
  description = "List of CNAMEs (alternate domain names) this distribution should serve. All must be covered by the cert at certificate_arn."
  type        = list(string)
  default     = []
}

variable "viewer_protocol_policy" {
  description = "How CloudFront handles HTTP/HTTPS from viewers: allow-all, https-only, redirect-to-https. Default redirects HTTP to HTTPS."
  type        = string
  default     = "redirect-to-https"

  validation {
    condition     = contains(["allow-all", "https-only", "redirect-to-https"], var.viewer_protocol_policy)
    error_message = "viewer_protocol_policy must be allow-all, https-only, or redirect-to-https."
  }
}

variable "certificate_arn" {
  description = "ARN of an ACM certificate in us-east-1 covering all `aliases`. Required when aliases is non-empty."
  type        = string
  default     = null
}

variable "minimum_protocol_version" {
  description = "Minimum TLS version the distribution accepts from viewers. TLSv1.2_2021 is the modern default."
  type        = string
  default     = "TLSv1.2_2021"
}

variable "allowed_methods" {
  description = "HTTP methods CloudFront forwards to the origin. For an API, allow all; for static frontend, GET/HEAD/OPTIONS is enough."
  type        = list(string)
  default     = ["DELETE", "GET", "HEAD", "OPTIONS", "PATCH", "POST", "PUT"]
}

variable "cached_methods" {
  description = "Subset of allowed_methods whose responses CloudFront may cache."
  type        = list(string)
  default     = ["GET", "HEAD"]
}

variable "compress" {
  description = "If true, CloudFront compresses responses (gzip/brotli) automatically when the viewer supports it."
  type        = bool
  default     = true
}

###############################################################################
# Cache + origin request policies (AWS managed by default)
###############################################################################

variable "cache_policy_name" {
  description = "Name of the AWS managed cache policy to use. Common values: Managed-CachingDisabled (no caching), Managed-CachingOptimized (cache on URL only)."
  type        = string
  default     = "Managed-CachingDisabled"
}

variable "origin_request_policy_name" {
  description = "Name of the AWS managed origin request policy. Managed-AllViewer forwards everything (headers, cookies, query strings) to the origin."
  type        = string
  default     = "Managed-AllViewer"
}

variable "response_headers_policy_name" {
  description = "Optional AWS managed response headers policy. Set to null to skip. Useful values: Managed-SecurityHeadersPolicy, Managed-CORS-With-Preflight."
  type        = string
  default     = null
}

###############################################################################
# Function associations
###############################################################################

variable "function_associations" {
  description = "Map of event_type -> CloudFront function ARN. Valid event types: viewer-request, viewer-response. Each event_type may be associated with at most one function."
  type        = map(string)
  default     = {}

  validation {
    condition     = alltrue([for k in keys(var.function_associations) : contains(["viewer-request", "viewer-response"], k)])
    error_message = "function_associations keys must be viewer-request or viewer-response."
  }
}

###############################################################################
# HTTP version + IPv6 + price class
###############################################################################

variable "http_version" {
  description = "HTTP versions supported by the distribution. http2and3 enables HTTP/2 and HTTP/3 (recommended)."
  type        = string
  default     = "http2and3"
}

variable "is_ipv6_enabled" {
  description = "If true, the distribution serves both IPv4 and IPv6."
  type        = bool
  default     = true
}

variable "price_class" {
  description = "Edge locations: PriceClass_All (all edges, highest cost), PriceClass_200 (most edges except some), PriceClass_100 (US, Canada, Europe only - cheapest)."
  type        = string
  default     = "PriceClass_All"
}

variable "wait_for_deployment" {
  description = "If true, terraform apply blocks until the distribution finishes deploying (~15 min). false makes apply return immediately while AWS continues."
  type        = bool
  default     = false
}

###############################################################################
# Geo restriction (optional)
###############################################################################

variable "geo_restriction_type" {
  description = "none / whitelist / blacklist. none disables geo restriction."
  type        = string
  default     = "none"
}

variable "geo_restriction_locations" {
  description = "ISO 3166 country codes for the whitelist/blacklist."
  type        = list(string)
  default     = []
}
