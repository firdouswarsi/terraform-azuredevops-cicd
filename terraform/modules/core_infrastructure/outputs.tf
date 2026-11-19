output "log_analytics_workspace_id" {
  description = "Log Analytics Workspace Resource ID."
  value       = azurerm_log_analytics_workspace.law.id
}

output "log_analytics_workspace_workspace_id" {
  description = "Log Analytics Workspace Workspace GUID."
  value       = azurerm_log_analytics_workspace.law.workspace_id
}

output "key_vault_id" {
  description = "Key Vault ID."
  value       = azurerm_key_vault.kv.id
}

output "key_vault_uri" {
  description = "Key Vault URI."
  value       = azurerm_key_vault.kv.vault_uri
}

output "storage_account_id" {
  description = "Storage Account ID."
  value       = azurerm_storage_account.sa.id
}

output "storage_account_primary_blob_endpoint" {
  description = "Primary Blob Service Endpoint."
  value       = azurerm_storage_account.sa.primary_blob_endpoint
}
