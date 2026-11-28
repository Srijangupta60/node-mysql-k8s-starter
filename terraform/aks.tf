
# --------------------------------------------------
# AKS Control Plane Managed Identity
# --------------------------------------------------

resource "azurerm_user_assigned_identity" "aks" {
  name                = "id-elitebook-aks"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name

  tags = {
    Project     = "EliteBook"
    Application = "node-mysql-k8s-starter"
    Environment = "Learning"
    ManagedBy   = "Terraform"
  }
}


# --------------------------------------------------
# Grant Network Contributor to AKS Identity
# --------------------------------------------------

resource "azurerm_role_assignment" "aks_network_contributor" {
  scope                = azurerm_subnet.aks.id
  role_definition_name = "Network Contributor"
  principal_id         = azurerm_user_assigned_identity.aks.principal_id

  principal_type                   = "ServicePrincipal"
  skip_service_principal_aad_check = true
}


# --------------------------------------------------
# Azure Kubernetes Service
# --------------------------------------------------

resource "azurerm_kubernetes_cluster" "main" {
  name                = var.aks_name
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name

  dns_prefix = var.aks_dns_prefix

  oidc_issuer_enabled       = true
  workload_identity_enabled = true

  # Free AKS management tier
  sku_tier = "Free"

  # System Node Pool
  default_node_pool {
    name       = "system"
    node_count = var.aks_node_count
    vm_size    = var.aks_node_vm_size

    vnet_subnet_id = azurerm_subnet.aks.id

    os_disk_type    = "Managed"
    os_disk_size_gb = 30

    upgrade_settings {
      max_surge                     = "10%"
      drain_timeout_in_minutes      = 0
      node_soak_duration_in_minutes = 0
    }

  }

  # User Assigned Managed Identity
  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.aks.id]
  }

  # Kubernetes Networking
  network_profile {
    network_plugin      = "azure"
    network_plugin_mode = "overlay"

    pod_cidr       = "192.168.0.0/16"
    service_cidr   = "10.96.0.0/16"
    dns_service_ip = "10.96.0.10"

    outbound_type = "loadBalancer"
  }

  tags = {
    Project     = "EliteBook"
    Application = "node-mysql-k8s-starter"
    Environment = "Learning"
    ManagedBy   = "Terraform"
  }

  # Wait for subnet permissions before creating AKS
  depends_on = [
    azurerm_role_assignment.aks_network_contributor
  ]
}
