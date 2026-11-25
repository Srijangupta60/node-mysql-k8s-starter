
# --------------------------------------------------
# Application Gateway for Containers Subnet
# --------------------------------------------------

resource "azurerm_subnet" "alb" {
  name                 = "snet-alb"
  resource_group_name  = azurerm_resource_group.main.name
  virtual_network_name = azurerm_virtual_network.main.name

  address_prefixes = ["10.0.3.0/24"]

  delegation {
    name = "alb-delegation"

    service_delegation {
      name = "Microsoft.ServiceNetworking/trafficControllers"

      actions = [
        "Microsoft.Network/virtualNetworks/subnets/join/action"
      ]
    }
  }
}


# --------------------------------------------------
# Grant Network Contributor to ALB Controller
# --------------------------------------------------

resource "azurerm_role_assignment" "alb_controller_network" {
  scope                = azurerm_subnet.alb.id
  role_definition_name = "Network Contributor"
  principal_id         = azurerm_user_assigned_identity.alb_controller.principal_id

  principal_type                   = "ServicePrincipal"
  skip_service_principal_aad_check = true
}
