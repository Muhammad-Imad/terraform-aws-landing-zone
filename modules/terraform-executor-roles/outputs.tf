output "stack_set_id" {
  description = "ID of the executor roles StackSet."
  value       = aws_cloudformation_stack_set.this.id
}

output "plan_role_name" {
  description = "Executor role name used by CI plans."
  value       = var.plan_role_name
}

output "apply_role_name" {
  description = "Executor role name used by CI applies."
  value       = var.apply_role_name
}
