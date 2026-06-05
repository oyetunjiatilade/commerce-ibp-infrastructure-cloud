###############################################################################
# Locals
###############################################################################

locals {
  name_prefix = "${var.environment}-${var.owner}"
  pcx_name    = "${local.name_prefix}-peering-${var.name}"

  common_tags = {
    Environment = var.environment
    Owner       = var.owner
    Terraform   = true
    ManagedBy   = "terraform"
  }
}

###############################################################################
# The peering connection itself
###############################################################################

resource "aws_vpc_peering_connection" "this" {
  vpc_id      = var.requester_vpc_id
  peer_vpc_id = var.accepter_vpc_id
  auto_accept = var.auto_accept

  tags = merge(
    local.common_tags,
    { Name = local.pcx_name }
  )
}

###############################################################################
# Peering connection options: enable DNS resolution across the peering on both
# sides. Without this, AWS-internal DNS names (like RDS endpoints) resolve only
# inside their own VPC - cross-VPC clients get NXDOMAIN.
#
# Requires the peering to be in 'active' status, which auto_accept ensures.
###############################################################################

resource "aws_vpc_peering_connection_options" "this" {
  vpc_peering_connection_id = aws_vpc_peering_connection.this.id

  requester {
    allow_remote_vpc_dns_resolution = var.allow_remote_vpc_dns_resolution
  }

  accepter {
    allow_remote_vpc_dns_resolution = var.allow_remote_vpc_dns_resolution
  }
}

###############################################################################
# Routes on the requester side - one per route table that needs to send
# traffic across the peering to the accepter VPC.
#
# for_each over a map of static keys (e.g. "isolated", "public") so plan-time
# determination works even though the route table IDs themselves are
# computed.
###############################################################################

resource "aws_route" "requester_to_accepter" {
  for_each = var.requester_route_table_ids

  route_table_id            = each.value
  destination_cidr_block    = var.accepter_vpc_cidr
  vpc_peering_connection_id = aws_vpc_peering_connection.this.id
}

###############################################################################
# Routes on the accepter side - same idea, one per route table that needs to
# send traffic back across the peering to the requester VPC.
###############################################################################

resource "aws_route" "accepter_to_requester" {
  for_each = var.accepter_route_table_ids

  route_table_id            = each.value
  destination_cidr_block    = var.requester_vpc_cidr
  vpc_peering_connection_id = aws_vpc_peering_connection.this.id
}
