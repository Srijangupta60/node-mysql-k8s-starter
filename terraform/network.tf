# Azure Virtual Network

resource "azurerm_virtual_network" "main" {
  name                = var.virtual_network_name
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name

  address_space = var.virtual_network_address_space

  tags = {
    Project     = "EliteBook"
    Application = "node-mysql-k8s-starter"
    Environment = "Learning"
    ManagedBy   = "Terraform"
  }
}


# AKS Subnet

resource "azurerm_subnet" "aks" {
  name                 = var.aks_subnet_name
  resource_group_name  = azurerm_resource_group.main.name
  virtual_network_name = azurerm_virtual_network.main.name

  address_prefixes = var.aks_subnet_address_prefixes
}
