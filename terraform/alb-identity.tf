
# --------------------------------------------------
# ALB Controller Managed Identity
# --------------------------------------------------

resource "azurerm_user_assigned_identity" "alb_controller" {
  name                = "id-elitebook-alb-controller"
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
# Federated Identity Credential for ALB Controller
# --------------------------------------------------


resource "azurerm_federated_identity_credential" "alb_controller" {
  name = "fic-elitebook-alb-controller"

  user_assigned_identity_id = azurerm_user_assigned_identity.alb_controller.id

  issuer = azurerm_kubernetes_cluster.main.oidc_issuer_url

  subject = "system:serviceaccount:azure-alb-system:alb-controller-sa"

  audience = [
    "api://AzureADTokenExchange"
  ]
}



# --------------------------------------------------
# Get AKS Node Resource Group
# --------------------------------------------------

data "azurerm_resource_group" "aks_node" {
  name = azurerm_kubernetes_cluster.main.node_resource_group
}

# --------------------------------------------------
# Grant Reader Permission to ALB Controller
# --------------------------------------------------

resource "azurerm_role_assignment" "alb_controller_reader" {
  scope                = data.azurerm_resource_group.aks_node.id
  role_definition_name = "Reader"
  principal_id         = azurerm_user_assigned_identity.alb_controller.principal_id

  principal_type                   = "ServicePrincipal"
  skip_service_principal_aad_check = true
}


# --------------------------------------------------
# Grant Application Gateway for Containers
# Configuration Manager Permission
# --------------------------------------------------

resource "azurerm_role_assignment" "alb_controller_config_manager" {
  scope                = data.azurerm_resource_group.aks_node.id
  role_definition_name = "AppGw for Containers Configuration Manager"
  principal_id         = azurerm_user_assigned_identity.alb_controller.principal_id

  principal_type                   = "ServicePrincipal"
  skip_service_principal_aad_check = true
}


