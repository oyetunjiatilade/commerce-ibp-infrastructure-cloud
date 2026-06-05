###############################################################################
# Identity / tagging
###############################################################################

variable "environment" {
  description = "Environment name (e.g. test, dev, prod). Used in resource names."
  type        = string
}

variable "owner" {
  description = "Owner team or product name."
  type        = string
}

variable "function_name" {
  description = "Name of the CloudFront function. Becomes the AWS resource name."
  type        = string
}

variable "kvs_name" {
  description = "Name of the CloudFront key-value store. Becomes the AWS resource name."
  type        = string
}

variable "kvs_comment" {
  description = "Optional comment shown on the key-value store in the AWS console."
  type        = string
  default     = "Maps request hostnames to tenant identifiers"
}

variable "function_comment" {
  description = "Optional comment shown on the CloudFront function in the AWS console."
  type        = string
  default     = "Looks up the request host in the KVS and sets the x-tenant header"
}

###############################################################################
# KVS data
###############################################################################

variable "kvs_entries" {
  description = "Map of static key -> value for the KVS. Pass jsondecode(file(\"...\")) from the caller. Keys must be statically known at plan time so for_each can use them."
  type        = map(string)
}

###############################################################################
# Function source
###############################################################################

variable "function_code_path" {
  description = "Path to the JavaScript file containing the CloudFront function source. Defaults to function.js next to the module."
  type        = string
  default     = null
}
