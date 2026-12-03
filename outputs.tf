output "resource_group_name" {
  value = azurerm_resource_group.lab.name
}

output "storage_account_name" {
  value = azurerm_storage_account.lab.name
}

output "managed_identity_principal_id" {
  value = azurerm_user_assigned_identity.blob_reader.principal_id
}

output "log_analytics_workspace_name" {
  value = azurerm_log_analytics_workspace.audit.name
}

output "policy_assignment_id" {
  value = azurerm_resource_group_policy_assignment.require_cost_center.id
}
