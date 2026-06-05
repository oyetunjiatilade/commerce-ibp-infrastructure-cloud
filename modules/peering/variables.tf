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

variable "name" {
  description = "Short descriptive name for this peering (e.g. 'default-vpc', 'shared-services'). Used in the peering connection's Name tag."
  type        = string
}

###############################################################################
# Requester (the side that initiates the peering - typically the new VPC)
###############################################################################

variable "requester_vpc_id" {
  description = "VPC ID of the requester (typically the Terraform-managed new VPC)."
  type        = string
}

variable "requester_vpc_cidr" {
  description = "CIDR of the requester VPC. Used in the route entries on the accepter side."
  type        = string
}

variable "requester_route_table_ids" {
  description = "Map of static_label -> route_table_id for all requester-side route tables that need a route to the accepter VPC. Keys must be statically known at plan time (e.g. 'public', 'private_a', 'isolated')."
  type        = map(string)

  validation {
    condition     = length(var.requester_route_table_ids) >= 1
    error_message = "Provide at least one requester route table ID."
  }
}

###############################################################################
# Accepter (the other side - typically an existing/external VPC like default VPC)
###############################################################################

variable "accepter_vpc_id" {
  description = "VPC ID of the accepter (e.g. the default VPC, or another team's VPC). Must be in the same AWS account and region for auto-accept."
  type        = string
}

variable "accepter_vpc_cidr" {
  description = "CIDR of the accepter VPC. Used in the route entries on the requester side. Must not overlap with requester_vpc_cidr."
  type        = string
}

variable "accepter_route_table_ids" {
  description = "Map of static_label -> route_table_id for accepter-side route tables that need a route to the requester VPC. Typically just the main route table. Keys must be static."
  type        = map(string)

  validation {
    condition     = length(var.accepter_route_table_ids) >= 1
    error_message = "Provide at least one accepter route table ID."
  }
}

###############################################################################
# Behavior
###############################################################################

variable "auto_accept" {
  description = "If true, Terraform auto-accepts the peering connection. Only works when both VPCs are in the same AWS account."
  type        = bool
  default     = true
}

variable "allow_remote_vpc_dns_resolution" {
  description = "If true, enables DNS resolution across the peering on BOTH sides. CRITICAL for cross-VPC private DNS lookups (e.g. RDS endpoints). Without this, RDS hostnames won't resolve from the peered VPC."
  type        = bool
  default     = true
}
