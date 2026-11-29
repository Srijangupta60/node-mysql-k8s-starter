# --------------------------------------------------
# Current Azure Identity
# --------------------------------------------------

data "azurerm_client_config" "current" {}


# --------------------------------------------------
# Terraform State Blob Access
# --------------------------------------------------

resource "azurerm_role_assignment" "state_blob_access" {
  scope = azurerm_storage_container.state.id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = data.azurerm_client_config.current.object_id
}