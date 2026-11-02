
# --------------------------------------------------
# Azure Container Registry
# --------------------------------------------------

resource "azurerm_container_registry" "main" {
  name                = var.acr_name
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location

  sku           = "Basic"
  admin_enabled = false

  # Use traditional registry-level RBAC permissions
  role_assignment_mode = "LegacyRegistryPermissions"

  tags = {
    Project     = "EliteBook"
    Application = "node-mysql-k8s-starter"
    Environment = "Learning"
    ManagedBy   = "Terraform"
  }
}


# --------------------------------------------------
# AKS: AcrPull Permission
# --------------------------------------------------

resource "azurerm_role_assignment" "aks_acr_pull" {
  scope                = azurerm_container_registry.main.id
  role_definition_name = "AcrPull"

  principal_id   = azurerm_kubernetes_cluster.main.kubelet_identity[0].object_id
  principal_type = "ServicePrincipal"

  skip_service_principal_aad_check = true
}
