# Compute Module for Azure Kubernetes Service (AKS)

variable "resource_group_name" {
  type = string
}

variable "location" {
  type = string
}

variable "project_name" {
  type = string
}

variable "environment" {
  type = string
}

variable "app_subnet_id" {
  type = string
}

variable "enable_private_endpoints" {
  type    = bool
  default = false
}

variable "managed_identity_id" {
  type    = string
  default = ""
}

variable "managed_identity_principal_id" {
  type    = string
  default = ""
}

variable "deployment_type" {
  type = string
}

variable "container_image_url" {
  type    = string
  default = ""
}

variable "container_registry_url" {
  type    = string
  default = ""
}

variable "app_insights_id" {
  type    = string
  default = ""
}

variable "tags" {
  type    = map(string)
  default = {}
}

locals {
  resource_prefix = "${var.project_name}-${var.environment}"
}

# Extract subnet ID from app_subnet_id (format: /subscriptions/.../subnets/name)
locals {
  vnet_id = join("/", slice(split("/", var.app_subnet_id), 0, 9))
}

# AKS Cluster
resource "azurerm_kubernetes_cluster" "main" {
  name                = "${local.resource_prefix}-aks"
  location            = var.location
  resource_group_name = var.resource_group_name
  dns_prefix          = "${local.resource_prefix}-dns"
  
  kubernetes_version = "1.28"
  
  default_node_pool {
    name                = "default"
    node_count          = var.environment == "prod" ? 3 : 1
    min_count           = var.environment == "prod" ? 2 : 1
    max_count           = var.environment == "prod" ? 10 : 3
    enable_auto_scaling = true
    vm_size             = var.environment == "prod" ? "Standard_D2s_v3" : "Standard_B2s"
    
    vnet_subnet_id = var.app_subnet_id
  }
  
  network_profile {
    network_plugin    = "azure"
    network_policy    = "azure"
    service_cidr      = "10.100.0.0/16"
    dns_service_ip    = "10.100.0.10"
    docker_bridge_cidr = "172.17.0.1/16"
  }
  
  # System-assigned identity
  identity {
    type = "SystemAssigned"
  }
  
  # Monitoring
  oms_agent {
    log_analytics_workspace_id = var.app_insights_id
  }
  
  # Cluster access
  api_server_access_profile {
    authorized_ip_ranges = []
  }
  
  tags = var.tags
}

# Role Assignment for AKS to access Container Registry
resource "azurerm_role_assignment" "aks_acr_pull" {
  count              = var.container_registry_url != "" ? 1 : 0
  scope              = "/subscriptions/${data.azurerm_client_config.current.subscription_id}/resourceGroups/${var.resource_group_name}"
  role_definition_name = "AcrPull"
  principal_id       = azurerm_kubernetes_cluster.main.identity[0].principal_id
}

# Get current Azure subscription context
data "azurerm_client_config" "current" {}

# Outputs
output "resource_id" {
  value = azurerm_kubernetes_cluster.main.id
}

output "resource_name" {
  value = azurerm_kubernetes_cluster.main.name
}

output "endpoint" {
  value = azurerm_kubernetes_cluster.main.kube_config[0].host
}

output "fqdn" {
  value = azurerm_kubernetes_cluster.main.fqdn
}

output "managed_identity_principal_id" {
  value = azurerm_kubernetes_cluster.main.identity[0].principal_id
}

output "kube_config" {
  value     = azurerm_kubernetes_cluster.main.kube_config_raw
  sensitive = true
}

output "kube_config_decoded" {
  value     = azurerm_kubernetes_cluster.main.kube_config
  sensitive = true
}
