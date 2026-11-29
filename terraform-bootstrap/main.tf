# --------------------------------------------------
# 1. Resource Group
# --------------------------------------------------

resource "azurerm_resource_group" "state" {
  name     = var.resource_group_name
  location = var.location

  tags = {
    Project   = "EliteBook"
    ManagedBy = "Terraform"
    Purpose   = "Terraform Remote State"
  }
}


# --------------------------------------------------
# 2. Storage Account
# --------------------------------------------------

resource "azurerm_storage_account" "state" {
  name                     = var.storage_account_name
  resource_group_name      = azurerm_resource_group.state.name
  location                 = azurerm_resource_group.state.location
  account_tier             = "Standard"
  account_replication_type = "LRS"
  account_kind             = "StorageV2"

  min_tls_version                 = "TLS1_2"
  https_traffic_only_enabled      = true
  allow_nested_items_to_be_public = false

  tags = {
    Project   = "EliteBook"
    ManagedBy = "Terraform"
    Purpose   = "Terraform Remote State"
  }
}


# --------------------------------------------------
# 3. Blob Container
# --------------------------------------------------

resource "azurerm_storage_container" "state" {
  name                  = var.container_name
  storage_account_id    = azurerm_storage_account.state.id
  container_access_type = "private"
}
