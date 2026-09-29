variable "name" {
  description = "Name tag for the peering attachment."
  type        = string
}

variable "requester_tgw_id" {
  description = "Transit Gateway ID in the requester region."
  type        = string
}

variable "accepter_tgw_id" {
  description = "Transit Gateway ID in the accepter region."
  type        = string
}

variable "accepter_region" {
  description = "AWS region of the accepter Transit Gateway."
  type        = string
}

variable "requester_spokes_route_table_id" {
  description = "Requester-side spokes TGW route table ID."
  type        = string
}

variable "requester_inspection_route_table_id" {
  description = "Requester-side inspection TGW route table ID."
  type        = string
}

variable "accepter_spokes_route_table_id" {
  description = "Accepter-side spokes TGW route table ID."
  type        = string
}

variable "accepter_inspection_route_table_id" {
  description = "Accepter-side inspection TGW route table ID."
  type        = string
}

variable "requester_region_cidr" {
  description = "Aggregate CIDR of all networks in the requester region."
  type        = string
}

variable "accepter_region_cidr" {
  description = "Aggregate CIDR of all networks in the accepter region."
  type        = string
}

variable "tags" {
  description = "Tags applied to the peering attachment."
  type        = map(string)
  default     = {}
}
