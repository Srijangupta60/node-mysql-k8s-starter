terraform {
  backend "azurerm" {
    resource_group_name  = "rg-terraform-state"
    storage_account_name = "elitebooktfstate2026sj"
    container_name       = "tfstate"
    key                  = "node-mysql-k8s-starter.tfstate"

    use_azuread_auth = true
  }
}
