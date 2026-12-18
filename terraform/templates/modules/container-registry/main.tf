# Container Registry Module - Azure Container Registry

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

variable "container_registry_name" {
  type = string
}

variable "enable_private_endpoint" {
  type    = bool
  default = false
}

variable "private_endpoint_subnet_id" {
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

# Container Registry
resource "azurerm_container_registry" "main" {
  name                = var.container_registry_name
  resource_group_name = var.resource_group_name
  location            = var.location
  
  sku           = var.environment == "prod" ? "Premium" : "Standard"
  admin_enabled = true
  
  tags = var.tags
}

# Private Endpoint for Container Registry (if enabled)
resource "azurerm_private_endpoint" "acr" {
  count               = var.enable_private_endpoint && var.private_endpoint_subnet_id != "" ? 1 : 0
  name                = "${local.resource_prefix}-acr-pe"
  location            = var.location
  resource_group_name = var.resource_group_name
  subnet_id           = var.private_endpoint_subnet_id
  
  private_service_connection {
    name                           = "${local.resource_prefix}-acr-psc"
    private_connection_resource_id = azurerm_container_registry.main.id
    subresource_names              = ["registry"]
    is_manual_connection           = false
  }
  
  tags = var.tags
}

# Outputs
output "container_registry_id" {
  value = azurerm_container_registry.main.id
}

output "container_registry_name" {
  value = azurerm_container_registry.main.name
}

output "login_server" {
  value = azurerm_container_registry.main.login_server
}

output "admin_username" {
  value     = azurerm_container_registry.main.admin_username
  sensitive = true
}

output "admin_password" {
  value     = azurerm_container_registry.main.admin_password
  sensitive = true
}
