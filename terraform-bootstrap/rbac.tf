# --------------------------------------------------
# Current Azure Identity
# --------------------------------------------------

data "azurerm_client_config" "current" {}


# --------------------------------------------------
# Terraform State Blob Access
# --------------------------------------------------

resource "azurerm_role_assignment" "state_blob_access" {
  scope                = azurerm_storage_container.state.id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = data.azurerm_client_config.current.object_id
}

# --------------------------------------------------
# Atlantis VM - Terraform State Access
# --------------------------------------------------

resource "azurerm_role_assignment" "atlantis_blob_access" {
  count = var.atlantis_vm_principal_id == null ? 0 : 1

  scope                = azurerm_storage_container.state.id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = var.atlantis_vm_principal_id
}

# --------------------------------------------------
# Atlantis Resource Group References
# --------------------------------------------------

data "azurerm_resource_group" "atlantis_project" {
  count = var.atlantis_project_resource_group_name == null ? 0 : 1

  name = var.atlantis_project_resource_group_name
}

data "azurerm_resource_group" "atlantis_aks_node" {
  count = var.atlantis_aks_node_resource_group_name == null ? 0 : 1

  name = var.atlantis_aks_node_resource_group_name
}


# --------------------------------------------------
# Atlantis - Project Infrastructure Management
# --------------------------------------------------

resource "azurerm_role_assignment" "atlantis_project_contributor" {
  count = var.atlantis_vm_principal_id != null && var.atlantis_project_resource_group_name != null ? 1 : 0

  scope                = data.azurerm_resource_group.atlantis_project[0].id
  role_definition_name = "Contributor"
  principal_id         = var.atlantis_vm_principal_id

  principal_type                   = "ServicePrincipal"
  skip_service_principal_aad_check = true
}


# --------------------------------------------------
# Atlantis - Project Resource Group RBAC Management
# --------------------------------------------------

resource "azurerm_role_assignment" "atlantis_project_rbac_admin" {
  count = var.atlantis_vm_principal_id != null && var.atlantis_project_resource_group_name != null ? 1 : 0

  scope                = data.azurerm_resource_group.atlantis_project[0].id
  role_definition_name = "Role Based Access Control Administrator"
  principal_id         = var.atlantis_vm_principal_id

  principal_type                   = "ServicePrincipal"
  skip_service_principal_aad_check = true
}


# --------------------------------------------------
# Atlantis - AKS Managed Resource Group RBAC
# --------------------------------------------------

resource "azurerm_role_assignment" "atlantis_aks_node_rbac_admin" {
  count = var.atlantis_vm_principal_id != null && var.atlantis_aks_node_resource_group_name != null ? 1 : 0

  scope                = data.azurerm_resource_group.atlantis_aks_node[0].id
  role_definition_name = "Role Based Access Control Administrator"
  principal_id         = var.atlantis_vm_principal_id

  principal_type                   = "ServicePrincipal"
  skip_service_principal_aad_check = true
}