output "peering_attachment_id" {
  description = "ID of the TGW peering attachment."
  value       = aws_ec2_transit_gateway_peering_attachment.this.id
}
