output "organization_id" {
  description = "The AWS Organizations organization ID."
  value       = aws_organizations_organization.this.id
}

output "organization_arn" {
  description = "The ARN of the organization."
  value       = aws_organizations_organization.this.arn
}

output "root_id" {
  description = "The root ID of the organization."
  value       = local.root_id
}

output "ou_ids" {
  description = "Map of OU friendly name (top-level and \"<parent>/<child>\") => OU ID."
  value       = local.ou_ids
}

output "account_ids" {
  description = "Map of account friendly name => account ID."
  value       = { for k, a in aws_organizations_account.this : k => a.id }
}

output "account_arns" {
  description = "Map of account friendly name => account ARN."
  value       = { for k, a in aws_organizations_account.this : k => a.arn }
}
