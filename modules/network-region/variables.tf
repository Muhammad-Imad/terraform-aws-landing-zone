variable "name" {
  description = "Name prefix for all regional network resources."
  type        = string
}

variable "region_short" {
  description = "Short region code used in resource names (e.g. \"use1\")."
  type        = string
}

variable "amazon_side_asn" {
  description = "Private ASN for this region's Transit Gateway. Must be unique per region when peering."
  type        = number
}

variable "organization_arn" {
  description = "AWS Organizations ARN the Transit Gateway is shared with via RAM."
  type        = string
}

variable "inspection_vpc_cidr" {
  description = "CIDR block (/16 recommended) for the inspection + egress VPC."
  type        = string
}

variable "internal_cidrs" {
  description = "All private address space used by the organization. Traffic to these ranges is routed back to the TGW after inspection."
  type        = list(string)
  default     = ["10.0.0.0/8"]
}

variable "az_count" {
  description = "Number of Availability Zones for the inspection VPC (2-4)."
  type        = number
  default     = 2

  validation {
    condition     = var.az_count >= 2 && var.az_count <= 4
    error_message = "az_count must be between 2 and 4."
  }
}

variable "spoke_attachments" {
  description = "Spoke TGW attachment IDs in this region (friendly name => attachment ID). Associated with the spokes RT and propagated to the inspection RT."
  type        = map(string)
  default     = {}
}

variable "egress_allowed_domains" {
  description = "Domains spokes may reach over HTTP/HTTPS. A leading dot allows all subdomains (e.g. \".amazonaws.com\")."
  type        = list(string)
  default     = [".amazonaws.com", ".github.com", ".githubusercontent.com"]
}

variable "firewall_delete_protection" {
  description = "Enable delete and subnet-change protection on the Network Firewall."
  type        = bool
  default     = true
}

variable "log_retention_days" {
  description = "Retention for VPC flow logs and firewall logs."
  type        = number
  default     = 365
}

variable "tags" {
  description = "Tags applied to all taggable resources."
  type        = map(string)
  default     = {}
}
