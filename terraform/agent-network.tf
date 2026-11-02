
# --------------------------------------------------
# South India VNet for Azure DevOps Agent
# --------------------------------------------------

resource "azurerm_virtual_network" "agent" {
  name                = "vnet-elitebook-agent-south"
  location            = var.agent_location
  resource_group_name = azurerm_resource_group.main.name

  address_space = ["10.1.0.0/16"]

  tags = {
    Project     = "EliteBook"
    Application = "Azure-DevOps-Agent"
    Environment = "Learning"
    ManagedBy   = "Terraform"
  }
}


# --------------------------------------------------
# Agent VM Subnet
# --------------------------------------------------

resource "azurerm_subnet" "agent_south" {
  name                 = "snet-agent-vm-south"
  resource_group_name  = azurerm_resource_group.main.name
  virtual_network_name = azurerm_virtual_network.agent.name

  address_prefixes = ["10.1.1.0/24"]
}
