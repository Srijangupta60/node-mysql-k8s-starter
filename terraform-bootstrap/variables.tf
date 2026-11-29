variable "subscription_id" {
  description = "Azure subscription ID"
  type        = string
}

variable "location" {
  description = "Azure region for Terraform backend resources"
  type        = string
  default     = "centralindia"
}

variable "resource_group_name" {
  description = "Resource Group for Terraform remote state"
  type        = string
  default     = "rg-terraform-state"
}

variable "storage_account_name" {
  description = "Globally unique Azure Storage Account name"
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]{3,24}$", var.storage_account_name))
    error_message = "Storage Account name must contain 3-24 lowercase letters or numbers."
  }
}

variable "container_name" {
  description = "Blob Container name for Terraform state"
  type        = string
  default     = "tfstate"
}