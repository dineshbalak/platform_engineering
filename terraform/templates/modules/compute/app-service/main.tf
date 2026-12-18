# Compute Module for App Service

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

# App Service Plan
resource "azurerm_service_plan" "main" {
  name                = "${local.resource_prefix}-asp"
  location            = var.location
  resource_group_name = var.resource_group_name
  os_type             = "Linux"
  
  sku_name = var.environment == "prod" ? "P1v2" : "B2"
  
  tags = var.tags
}

# App Service
resource "azurerm_linux_web_app" "main" {
  name                = "${local.resource_prefix}-app"
  location            = var.location
  resource_group_name = var.resource_group_name
  service_plan_id     = azurerm_service_plan.main.id
  
  https_only = true
  
  site_config {
    health_check_path              = "/"
    minimum_tls_version            = "1.2"
    managed_pipeline_mode          = "Integrated"
    ftps_state                     = "Disabled"
    default_documents              = []
    
    # Container configuration if using container deployment
    application_stack {
      docker_image_name          = var.container_image_url != "" ? var.container_image_url : "nginx:latest"
      docker_registry_url        = var.container_registry_url
      docker_registry_username   = ""
      docker_registry_password   = ""
    }
  }
  
  identity {
    type = "SystemAssigned"
  }
  
  # Application Insights connection
  app_settings = {
    APPINSIGHTS_INSTRUMENTATIONKEY = var.app_insights_id != "" ? "" : ""
    APPLICATIONINSIGHTS_CONNECTION_STRING = var.app_insights_id != "" ? "" : ""
    SCM_DO_BUILD_DURING_DEPLOYMENT = "true"
    DOCKER_ENABLE_CI              = "true"
  }
  
  tags = var.tags
}

# App Service Virtual Network Integration
resource "azurerm_app_service_virtual_network_swift_connection" "main" {
  app_service_id = azurerm_linux_web_app.main.id
  subnet_id      = var.app_subnet_id
}

# Outputs
output "resource_id" {
  value = azurerm_linux_web_app.main.id
}

output "resource_name" {
  value = azurerm_linux_web_app.main.name
}

output "endpoint" {
  value = "https://${azurerm_linux_web_app.main.default_hostname}"
}

output "fqdn" {
  value = azurerm_linux_web_app.main.default_hostname
}

output "managed_identity_principal_id" {
  value = azurerm_linux_web_app.main.identity[0].principal_id
}

output "app_service_plan_id" {
  value = azurerm_service_plan.main.id
}
