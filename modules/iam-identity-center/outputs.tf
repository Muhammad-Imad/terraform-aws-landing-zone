output "instance_arn" {
  description = "The IAM Identity Center instance ARN."
  value       = local.instance_arn
}

output "identity_store_id" {
  description = "The Identity Store ID associated with the instance."
  value       = local.identity_store_id
}

output "permission_set_arns" {
  description = "Map of permission set name => ARN."
  value       = { for k, ps in aws_ssoadmin_permission_set.this : k => ps.arn }
}

output "assignment_keys" {
  description = "Keys of all account assignments created by this module."
  value       = keys(aws_ssoadmin_account_assignment.this)
}
