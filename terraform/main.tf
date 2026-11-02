resource "azurerm_resource_group" "main" {
  name     = var.resource_group_name
  location = var.location

  tags = {
    Project     = "EliteBook"
    Application = "node-mysql-k8s-starter"
    Environment = "Learning"
    ManagedBy   = "Terraform"
  }
}