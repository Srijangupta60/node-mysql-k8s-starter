
# --------------------------------------------------
# South India Agent VM Public IP
# --------------------------------------------------

resource "azurerm_public_ip" "agent_south" {
  name                = "pip-elitebook-agent-south"
  location            = var.agent_location
  resource_group_name = azurerm_resource_group.main.name

  allocation_method = "Static"
  sku               = "Standard"

  tags = {
    Project     = "EliteBook"
    Application = "Azure-DevOps-Agent"
    Environment = "Learning"
    ManagedBy   = "Terraform"
  }
}


# --------------------------------------------------
# South India Agent VM Network Security Group
# --------------------------------------------------

resource "azurerm_network_security_group" "agent_south" {
  name                = "nsg-elitebook-agent-south"
  location            = var.agent_location
  resource_group_name = azurerm_resource_group.main.name

  security_rule {
    name      = "Allow-SSH-From-My-IP"
    priority  = 100
    direction = "Inbound"
    access    = "Allow"
    protocol  = "Tcp"

    source_port_range      = "*"
    destination_port_range = "22"

    source_address_prefix      = var.agent_ssh_source_ip_cidr
    destination_address_prefix = "*"
  }
  # Allow HTTP for Let's Encrypt certificate validation
  security_rule {
    name      = "Allow-HTTP-For-Atlantis-Cert"
    priority  = 110
    direction = "Inbound"
    access    = "Allow"
    protocol  = "Tcp"

    source_port_range      = "*"
    destination_port_range = "80"

    source_address_prefix      = "Internet"
    destination_address_prefix = "*"
  }

  # Allow HTTPS access to Atlantis
  security_rule {
    name      = "Allow-Atlantis-4141"
    priority  = 120
    direction = "Inbound"
    access    = "Allow"
    protocol  = "Tcp"

    source_port_range      = "*"
    destination_port_range = "4141"

    source_address_prefix      = "Internet"
    destination_address_prefix = "*"
  }

  tags = {
    Project     = "EliteBook"
    Application = "Azure-DevOps-Agent"
    Environment = "Learning"
    ManagedBy   = "Terraform"
  }
}


# --------------------------------------------------
# South India Agent VM Network Interface
# --------------------------------------------------

resource "azurerm_network_interface" "agent_south" {
  name                = "nic-elitebook-agent-south"
  location            = var.agent_location
  resource_group_name = azurerm_resource_group.main.name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.agent_south.id
    private_ip_address_allocation = "Dynamic"

    public_ip_address_id = azurerm_public_ip.agent_south.id
  }
}


# --------------------------------------------------
# Associate NSG with NIC
# --------------------------------------------------

resource "azurerm_network_interface_security_group_association" "agent_south" {
  network_interface_id      = azurerm_network_interface.agent_south.id
  network_security_group_id = azurerm_network_security_group.agent_south.id
}


# --------------------------------------------------
# South India Azure DevOps Agent VM
# Ubuntu 22.04 LTS
# --------------------------------------------------

resource "azurerm_linux_virtual_machine" "agent_south" {
  name                = var.agent_south_vm_name
  resource_group_name = azurerm_resource_group.main.name
  location            = var.agent_location

  size           = var.agent_vm_size
  admin_username = var.agent_admin_username

  network_interface_ids = [
    azurerm_network_interface.agent_south.id
  ]

  disable_password_authentication = true

  admin_ssh_key {
    username = var.agent_admin_username

    public_key = file(
      pathexpand(var.agent_ssh_public_key_path)
    )
  }

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
    disk_size_gb         = 30
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts"
    version   = "latest"
  }

  # Install required tools
  custom_data = base64encode(replace(<<-CLOUD_INIT
    #cloud-config

    package_update: true

    packages:
      - docker.io
      - git
      - curl
      - jq

    runcmd:
      - [systemctl, enable, --now, docker]
      - [usermod, -aG, docker, ${var.agent_admin_username}]
  CLOUD_INIT
  , "\n", "\r\n"))

  identity {
    type = "SystemAssigned"
  }

  tags = {
    Project     = "EliteBook"
    Application = "Azure-DevOps-Agent"
    Environment = "Learning"
    ManagedBy   = "Terraform"
  }

  depends_on = [
    azurerm_network_interface_security_group_association.agent_south
  ]
}


# --------------------------------------------------
# Grant ACR Push permission to South India Agent VM
# --------------------------------------------------

resource "azurerm_role_assignment" "agent_south_acr_push" {
  scope                = azurerm_container_registry.main.id
  role_definition_name = "AcrPush"

  principal_id   = azurerm_linux_virtual_machine.agent_south.identity[0].principal_id
  principal_type = "ServicePrincipal"

  skip_service_principal_aad_check = true
}


