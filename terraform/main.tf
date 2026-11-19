resource "random_string" "suffix" {
  length  = 6
  special = false
  upper   = false
}

resource "azurerm_resource_group" "rg" {
  name     = "rg-${var.project_name}-${var.environment}"
  location = var.location
  tags     = var.tags
}

module "core" {
  source               = "./modules/core_infrastructure"
  resource_group_name  = azurerm_resource_group.rg.name
  location             = azurerm_resource_group.rg.location
  log_analytics_name   = "law-${var.project_name}-${var.environment}"
  key_vault_name       = "kv-${substr(var.project_name, 0, 8)}-${random_string.suffix.result}"
  storage_account_name = "st${replace(var.project_name, "-", "")}${random_string.suffix.result}"
  tags                 = var.tags
}
