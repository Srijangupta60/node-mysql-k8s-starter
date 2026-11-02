output "resource_group_name" {
  description = "Created Resource Group name"
  value       = azurerm_resource_group.main.name
}

output "resource_group_location" {
  description = "Resource Group location"
  value       = azurerm_resource_group.main.location
}

output "virtual_network_name" {
  description = "Name of the Virtual Network"
  value       = azurerm_virtual_network.main.name
}

output "virtual_network_id" {
  description = "ID of the Virtual Network"
  value       = azurerm_virtual_network.main.id
}

output "aks_subnet_id" {
  description = "ID of the AKS subnet"
  value       = azurerm_subnet.aks.id
}




output "aks_cluster_name" {
  description = "AKS cluster name"
  value       = azurerm_kubernetes_cluster.main.name
}

output "aks_cluster_id" {
  description = "AKS cluster resource ID"
  value       = azurerm_kubernetes_cluster.main.id
}

output "aks_kubelet_identity_object_id" {
  description = "AKS kubelet identity object ID for future ACR permissions"
  value       = azurerm_kubernetes_cluster.main.kubelet_identity[0].object_id
}


output "acr_name" {
  description = "Azure Container Registry name"
  value       = azurerm_container_registry.main.name
}

output "acr_login_server" {
  description = "ACR login server URL"
  value       = azurerm_container_registry.main.login_server
}

output "acr_id" {
  description = "Azure Container Registry resource ID"
  value       = azurerm_container_registry.main.id
}

output "agent_south_vm_public_ip" {
  description = "South India agent VM public IP"
  value       = azurerm_public_ip.agent_south.ip_address
}

output "agent_south_vm_private_ip" {
  description = "South India agent VM private IP"
  value       = azurerm_network_interface.agent_south.private_ip_address
}

output "agent_south_vm_name" {
  description = "South India agent VM name"
  value       = azurerm_linux_virtual_machine.agent_south.name
}