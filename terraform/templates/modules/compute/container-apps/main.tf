# Compute Module for Container Apps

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

# Container Apps Environment
resource "azurerm_container_app_environment" "main" {
  name                           = "${local.resource_prefix}-cae"
  location                       = var.location
  resource_group_name            = var.resource_group_name
  infrastructure_subnet_id       = var.app_subnet_id
  internal_load_balancer_enabled = var.enable_private_endpoints
  
  tags = var.tags
}

# Container App (Frontend)
resource "azurerm_container_app" "frontend" {
  count                        = contains(["full-stack", "react-frontend"], var.deployment_type) ? 1 : 0
  name                         = "${local.resource_prefix}-frontend"
  container_app_environment_id = azurerm_container_app_environment.main.id
  resource_group_name          = var.resource_group_name
  revision_mode                = "Single"
  
  identity {
    type = "SystemAssigned"
  }
  
  template {
    container {
      name   = "frontend"
      image  = var.container_image_url != "" ? var.container_image_url : "nginx:latest"
      cpu    = 0.25
      memory = "0.5Gi"
    }
    
    tcp_scale_rule {
      concurrent_requests = 100
      min_replicas        = 1
      max_replicas        = var.environment == "prod" ? 10 : 3
    }
  }
  
  ingress {
    allow_insecure_connections = false
    external_enabled           = true
    target_port                = 80
    traffic_weight {
      label          = "current"
      latest_revision = true
      percentage_traffic = 100
    }
  }
  
  tags = var.tags
}

# Container App (Backend)
resource "azurerm_container_app" "backend" {
  count                        = contains(["full-stack", "fastapi-backend", "agent-ai"], var.deployment_type) ? 1 : 0
  name                         = "${local.resource_prefix}-backend"
  container_app_environment_id = azurerm_container_app_environment.main.id
  resource_group_name          = var.resource_group_name
  revision_mode                = "Single"
  
  identity {
    type = "SystemAssigned"
  }
  
  template {
    container {
      name   = "backend"
      image  = var.container_image_url != "" ? var.container_image_url : "mcr.microsoft.com/azuredocs/containerapps-helloworld:latest"
      cpu    = 0.5
      memory = "1Gi"
    }
    
    tcp_scale_rule {
      concurrent_requests = 100
      min_replicas        = 1
      max_replicas        = var.environment == "prod" ? 20 : 5
    }
  }
  
  ingress {
    allow_insecure_connections = false
    external_enabled           = true
    target_port                = 8000
    traffic_weight {
      label          = "current"
      latest_revision = true
      percentage_traffic = 100
    }
  }
  
  tags = var.tags
}

# Outputs
output "resource_id" {
  value = azurerm_container_app_environment.main.id
}

output "resource_name" {
  value = azurerm_container_app_environment.main.name
}

output "frontend_endpoint" {
  value = contains(["full-stack", "react-frontend"], var.deployment_type) ? try(azurerm_container_app.frontend[0].ingress[0].fqdn, "") : ""
}

output "backend_endpoint" {
  value = contains(["full-stack", "fastapi-backend", "agent-ai"], var.deployment_type) ? try(azurerm_container_app.backend[0].ingress[0].fqdn, "") : ""
}

output "endpoint" {
  value = contains(["full-stack", "react-frontend"], var.deployment_type) ? try(azurerm_container_app.frontend[0].ingress[0].fqdn, "") : try(azurerm_container_app.backend[0].ingress[0].fqdn, "")
}

output "fqdn" {
  value = try(azurerm_container_app_environment.main.name, "")
}

output "container_app_environment_id" {
  value = azurerm_container_app_environment.main.id
}
