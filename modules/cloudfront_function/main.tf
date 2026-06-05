###############################################################################
# CloudFront Key-Value Store
#
# The KVS lives outside any specific function/distribution. Multiple functions
# can read from the same KVS, and a function can be associated with up to one
# KVS at a time. We create the KVS first so the function can reference it via
# key_value_store_associations.
###############################################################################

resource "aws_cloudfront_key_value_store" "this" {
  name    = var.kvs_name
  comment = var.kvs_comment
}

###############################################################################
# KVS keys - one resource per entry via for_each over a map
#
# The map's keys must be statically known at plan time (they come from
# jsondecode(file(...)) which is plan-time-evaluable, so this is safe).
# 
# If you bump the JSON file with new entries, Terraform creates/updates/deletes
# resources to match. AWS bills $0.00 for KVS itself (just for requests).
###############################################################################

resource "aws_cloudfrontkeyvaluestore_key" "this" {
  for_each = var.kvs_entries

  key_value_store_arn = aws_cloudfront_key_value_store.this.arn
  key                 = each.key
  value               = each.value
}

###############################################################################
# CloudFront Function
#
# Uses the cloudfront-js-2.0 runtime which supports the modern import syntax,
# async/await, and the cf.kvs() API for reading from a key-value store.
#
# key_value_store_associations attaches exactly one KVS to the function. AWS
# requires the KVS to exist before the function is published; the implicit
# dependency on aws_cloudfront_key_value_store.this.arn handles ordering.
###############################################################################

resource "aws_cloudfront_function" "this" {
  name    = var.function_name
  runtime = "cloudfront-js-2.0"
  publish = true
  comment = var.function_comment
  code    = file(coalesce(var.function_code_path, "${path.module}/function.js"))

  key_value_store_associations = [
    aws_cloudfront_key_value_store.this.arn,
  ]
}
