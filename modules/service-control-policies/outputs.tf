output "policy_ids" {
  description = "Map of enabled SCP friendly name => policy ID."
  value       = local.policy_ids
}

output "policy_arns" {
  description = "Map of enabled SCP friendly name => policy ARN."
  value = merge(
    var.deny_leave_org ? { deny_leave_org = aws_organizations_policy.deny_leave_org[0].arn } : {},
    var.deny_root_user ? { deny_root_user = aws_organizations_policy.deny_root_user[0].arn } : {},
    var.require_imdsv2 ? { require_imdsv2 = aws_organizations_policy.require_imdsv2[0].arn } : {},
    var.region_restriction ? { region_restriction = aws_organizations_policy.region_restriction[0].arn } : {},
  )
}

output "attachment_keys" {
  description = "Keys of all policy-to-target attachments created by this module."
  value       = keys(aws_organizations_policy_attachment.this)
}
