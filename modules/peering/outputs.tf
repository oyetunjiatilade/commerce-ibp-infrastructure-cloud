output "peering_connection_id" {
  description = "ID of the VPC peering connection."
  value       = aws_vpc_peering_connection.this.id
}

output "accept_status" {
  description = "Current status of the peering connection (active, pending-acceptance, etc.)."
  value       = aws_vpc_peering_connection.this.accept_status
}

output "requester_route_ids" {
  description = "Map of static_label -> route ID for the routes created on the requester side."
  value       = { for k, r in aws_route.requester_to_accepter : k => r.id }
}

output "accepter_route_ids" {
  description = "Map of static_label -> route ID for the routes created on the accepter side."
  value       = { for k, r in aws_route.accepter_to_requester : k => r.id }
}
