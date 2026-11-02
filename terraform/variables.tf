variable "subscription_id" {
  description = "Azure subscription ID"
  type        = string
}

variable "resource_group_name" {
  description = "Name of the Azure Resource Group"
  type        = string
  default     = "rg-node-mysql-devops"
}

variable "location" {
  description = "Azure region"
  type        = string
  default     = "Central India"
}


variable "virtual_network_name" {
  description = "Name of the Azure Virtual Network"
  type        = string
  default     = "vnet-elitebook-devops"
}

variable "virtual_network_address_space" {
  description = "Address space of the Virtual Network"
  type        = list(string)
  default     = ["10.0.0.0/16"]
}

variable "aks_subnet_name" {
  description = "Subnet dedicated to AKS nodes"
  type        = string
  default     = "snet-aks-nodes"
}

variable "aks_subnet_address_prefixes" {
  description = "Address prefixes for the AKS subnet"
  type        = list(string)
  default     = ["10.0.1.0/24"]
}

variable "agent_subnet_name" {
  description = "Subnet dedicated to the Azure DevOps agent VM"
  type        = string
  default     = "snet-agent-vm"
}

variable "agent_subnet_address_prefixes" {
  description = "Address prefixes for the agent subnet"
  type        = list(string)
  default     = ["10.0.2.0/24"]
}


# AKS Configuration

variable "aks_name" {
  description = "AKS cluster name"
  type        = string
  default     = "aks-elitebook-devops"
}

variable "aks_dns_prefix" {
  description = "AKS DNS prefix"
  type        = string
  default     = "elitebook-aks"
}

variable "aks_node_count" {
  description = "Number of AKS nodes"
  type        = number
  default     = 1
}

variable "aks_node_vm_size" {
  description = "AKS worker node VM size"
  type        = string
  default     = "Standard_D2s_v5"
}


# Azure DevOps Agent VM Configuration

variable "agent_vm_name" {
  description = "Azure DevOps agent VM name"
  type        = string
  default     = "vm-elitebook-agent"
}

variable "agent_vm_size" {
  description = "Azure DevOps agent VM size"
  type        = string
  default     = "Standard_B2s_v2"
}

variable "agent_admin_username" {
  description = "Linux administrator username"
  type        = string
  default     = "azureagent"
}

variable "agent_ssh_public_key_path" {
  description = "Path to the SSH public key"
  type        = string
}

variable "agent_ssh_source_ip_cidr" {
  description = "Your public IP in CIDR notation"
  type        = string
}

variable "acr_name" {
  description = "Globally unique Azure Container Registry name"
  type        = string
}
variable "agent_location" {
  description = "Azure region for the DevOps agent VM"
  type        = string
  default     = "South India"
}

variable "agent_south_vm_name" {
  description = "South India Azure DevOps agent VM name"
  type        = string
  default     = "vm-elitebook-agent-south"
}