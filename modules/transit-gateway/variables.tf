variable "name" {
  description = "Name prefix for the Transit Gateway and related resources."
  type        = string
  default     = "acme-tgw"
}

variable "amazon_side_asn" {
  description = "Private ASN for the Amazon side of the Transit Gateway."
  type        = number
  default     = 64512
}

variable "auto_accept_shared_attachments" {
  description = "Whether to automatically accept cross-account attachments shared via RAM."
  type        = bool
  default     = true
}

variable "enable_dns_support" {
  description = "Enable DNS support on the Transit Gateway."
  type        = bool
  default     = true
}

variable "default_route_table_association" {
  description = "Automatically associate attachments with the default route table."
  type        = bool
  default     = false
}

variable "default_route_table_propagation" {
  description = "Automatically propagate attachments to the default route table."
  type        = bool
  default     = false
}

variable "share_with_organization_arn" {
  description = "Organization ARN to share the Transit Gateway with via RAM. If null, no resource share is created."
  type        = string
  default     = null
}

variable "route_tables" {
  description = "Named TGW route tables to create (e.g. \"prod\", \"nonprod\", \"egress\")."
  type        = set(string)
  default     = []
}

variable "tags" {
  description = "Tags applied to all created resources."
  type        = map(string)
  default     = {}
}
