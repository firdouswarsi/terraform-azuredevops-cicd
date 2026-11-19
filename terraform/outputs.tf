output "resource_group_name" {
  description = "Target Resource Group Name."
  value       = azurerm_resource_group.rg.name
}

output "log_analytics_workspace_id" {
  description = "Core Log Analytics Workspace ID."
  value       = module.core.log_analytics_workspace_id
}

output "key_vault_uri" {
  description = "Core Key Vault URI."
  value       = module.core.key_vault_uri
}

output "storage_account_primary_blob_endpoint" {
  description = "Core Storage Account Blob Endpoint."
  value       = module.core.storage_account_primary_blob_endpoint
}
