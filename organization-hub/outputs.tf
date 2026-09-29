output "organization_id" {
  description = "The AWS Organizations organization ID."
  value       = module.organizations.organization_id
}

output "root_id" {
  description = "The organization root ID."
  value       = module.organizations.root_id
}

output "ou_ids" {
  description = "Map of OU friendly name (top-level and \"<parent>/<child>\") => OU ID."
  value       = module.organizations.ou_ids
}

output "account_ids" {
  description = "Map of member account friendly name => account ID."
  value       = module.organizations.account_ids
}

output "scp_policy_ids" {
  description = "Map of enabled Service Control Policy friendly name => policy ID."
  value       = module.service_control_policies.policy_ids
}

output "executor_roles_stack_set_id" {
  description = "ID of the Terraform executor roles StackSet, or null if disabled."
  value       = try(module.terraform_executor_roles[0].stack_set_id, null)
}
