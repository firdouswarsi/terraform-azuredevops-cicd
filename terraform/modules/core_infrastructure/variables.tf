variable "resource_group_name" {
  description = "Name of the resource group."
  type        = string
}

variable "location" {
  description = "Azure region."
  type        = string
}

variable "log_analytics_name" {
  description = "Log Analytics Workspace name."
  type        = string
}

variable "key_vault_name" {
  description = "Key Vault name (max 24 chars, alphanumeric and hyphens)."
  type        = string
}

variable "storage_account_name" {
  description = "Storage account name (lowercase alphanumeric, 3-24 chars)."
  type        = string
}

variable "tags" {
  description = "Tags applied to all core resources."
  type        = map(string)
  default     = {}
}
