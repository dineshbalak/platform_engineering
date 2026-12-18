# Terraform outputs

output "resource_group_name" {
  description = "Name of the created resource group"
  value       = azurerm_resource_group.main.name
}

output "resource_group_id" {
  description = "ID of the created resource group"
  value       = azurerm_resource_group.main.id
}

output "location" {
  description = "Azure region where resources were deployed"
  value       = azurerm_resource_group.main.location
}

# Networking Outputs
output "vnet_id" {
  description = "Virtual Network ID"
  value       = module.networking.vnet_id
}

output "vnet_name" {
  description = "Virtual Network name"
  value       = module.networking.vnet_name
}

output "subnet_id" {
  description = "App Subnet ID"
  value       = module.networking.app_subnet_id
}

output "subnet_name" {
  description = "App Subnet name"
  value       = module.networking.app_subnet_name
}

output "network_security_group_id" {
  description = "Network Security Group ID"
  value       = module.networking.nsg_id
}

# Identity Outputs
output "managed_identity_id" {
  description = "Managed Identity resource ID"
  value       = module.identity.managed_identity_id
}

output "managed_identity_principal_id" {
  description = "Managed Identity Principal ID (for RBAC assignments)"
  value       = module.identity.managed_identity_principal_id
}

output "managed_identity_name" {
  description = "Managed Identity name"
  value       = module.identity.managed_identity_name
}

# Storage Outputs
output "storage_account_id" {
  description = "Storage Account resource ID"
  value       = module.storage.storage_account_id
}

output "storage_account_name" {
  description = "Storage Account name"
  value       = module.storage.storage_account_name
}

output "storage_primary_blob_endpoint" {
  description = "Primary Blob endpoint for Storage Account"
  value       = module.storage.storage_primary_blob_endpoint
}

output "storage_connection_string" {
  description = "Storage Account connection string"
  value       = module.storage.storage_connection_string
  sensitive   = true
}

# Container Registry Outputs
output "container_registry_id" {
  description = "Container Registry resource ID"
  value       = module.container_registry.container_registry_id
}

output "container_registry_name" {
  description = "Container Registry name"
  value       = module.container_registry.container_registry_name
}

output "container_registry_login_server" {
  description = "Container Registry login server URL"
  value       = module.container_registry.login_server
}

output "container_registry_admin_username" {
  description = "Container Registry admin username"
  value       = module.container_registry.admin_username
  sensitive   = true
}

# Monitoring Outputs
output "app_insights_id" {
  description = "Application Insights resource ID"
  value       = module.monitoring.app_insights_id
}

output "app_insights_instrumentation_key" {
  description = "Application Insights instrumentation key"
  value       = module.monitoring.app_insights_instrumentation_key
  sensitive   = true
}

output "log_analytics_workspace_id" {
  description = "Log Analytics Workspace ID"
  value       = module.monitoring.log_analytics_workspace_id
}

# Compute Outputs (varies by compute type)
output "compute_resource_id" {
  description = "Compute resource ID (App Service, Container Apps cluster, AKS cluster, etc.)"
  value       = module.compute.resource_id
}

output "compute_resource_name" {
  description = "Compute resource name"
  value       = module.compute.resource_name
}

output "compute_resource_type" {
  description = "Type of compute resource deployed"
  value       = var.compute_type
}

output "compute_endpoint" {
  description = "Compute resource endpoint URL (if applicable)"
  value       = try(module.compute.endpoint, "N/A")
}

output "compute_fqdn" {
  description = "Compute resource FQDN (if applicable)"
  value       = try(module.compute.fqdn, "N/A")
}

# Summary Outputs
output "deployment_summary" {
  description = "Summary of deployed infrastructure"
  value = {
    project_name      = var.project_name
    environment        = var.environment
    location           = azurerm_resource_group.main.location
    deployment_type   = var.deployment_type
    compute_type      = var.compute_type
    resource_group    = azurerm_resource_group.main.name
    vnet_cidr         = var.vnet_cidr
    enable_private_endpoints = var.enable_private_endpoints
    enable_managed_identity  = var.enable_managed_identity
  }
}

output "azure_portal_url" {
  description = "Direct link to resource group in Azure Portal"
  value       = "https://portal.azure.com/#@/resource${azurerm_resource_group.main.id}"
}

output "resources_deployed" {
  description = "Count of deployed resources by module"
  value = {
    resource_group     = 1
    networking_resources = "VNet, Subnets, NSG, Route Tables, (optional) NAT Gateway"
    identity_resources = "Managed Identity with RBAC assignments"
    storage_resources  = "Storage Account with containers/blobs"
    registry_resources = "Container Registry with repositories"
    monitoring_resources = "Application Insights, Log Analytics"
    compute_resources  = "Varies by compute type (App Service, Container Apps, or AKS)"
  }
}
