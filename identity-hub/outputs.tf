output "instance_arn" {
  description = "The IAM Identity Center instance ARN."
  value       = module.iam_identity_center.instance_arn
}

output "identity_store_id" {
  description = "The Identity Store ID associated with the instance."
  value       = module.iam_identity_center.identity_store_id
}

output "permission_set_arns" {
  description = "Map of permission set name => ARN."
  value       = module.iam_identity_center.permission_set_arns
}
