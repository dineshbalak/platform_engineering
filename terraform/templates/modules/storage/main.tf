# Storage Module - Storage Account and Containers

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

variable "storage_account_name" {
  type = string
}

variable "storage_tier" {
  type    = string
  default = "Standard"
}

variable "enable_encryption" {
  type    = bool
  default = true
}

variable "enable_https_only" {
  type    = bool
  default = true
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

# Storage Account
resource "azurerm_storage_account" "main" {
  name                     = var.storage_account_name
  resource_group_name      = var.resource_group_name
  location                 = var.location
  account_tier             = var.storage_tier
  account_replication_type = var.environment == "prod" ? "GRS" : "LRS"
  
  https_only                     = var.enable_https_only
  shared_access_key_enabled      = true
  infrastructure_encryption_enabled = var.enable_encryption
  
  tags = var.tags
}

# Blob Service for Storage Account
resource "azurerm_storage_account_blob_properties" "main" {
  storage_account_id = azurerm_storage_account.main.id
  
  cors_rule {
    allowed_headers    = ["*"]
    allowed_methods    = ["GET", "HEAD", "DELETE", "PUT", "POST", "OPTIONS", "MERGE", "PATCH"]
    allowed_origins    = ["*"]
    exposed_headers    = ["*"]
    max_age_in_seconds = 0
  }
}

# Storage Container for application data
resource "azurerm_storage_container" "app_data" {
  name                  = "${local.resource_prefix}-data"
  storage_account_name  = azurerm_storage_account.main.name
  container_access_type = "private"
}

# Storage Container for backups
resource "azurerm_storage_container" "backups" {
  name                  = "${local.resource_prefix}-backups"
  storage_account_name  = azurerm_storage_account.main.name
  container_access_type = "private"
}

# Storage Container for logs
resource "azurerm_storage_container" "logs" {
  name                  = "${local.resource_prefix}-logs"
  storage_account_name  = azurerm_storage_account.main.name
  container_access_type = "private"
}

# Private Endpoint for Storage Account (if enabled)
resource "azurerm_private_endpoint" "storage" {
  count               = var.enable_private_endpoint && var.private_endpoint_subnet_id != "" ? 1 : 0
  name                = "${local.resource_prefix}-storage-pe"
  location            = var.location
  resource_group_name = var.resource_group_name
  subnet_id           = var.private_endpoint_subnet_id
  
  private_service_connection {
    name                           = "${local.resource_prefix}-storage-psc"
    private_connection_resource_id = azurerm_storage_account.main.id
    subresource_names              = ["blob"]
    is_manual_connection           = false
  }
  
  tags = var.tags
}

# Outputs
output "storage_account_id" {
  value = azurerm_storage_account.main.id
}

output "storage_account_name" {
  value = azurerm_storage_account.main.name
}

output "storage_primary_blob_endpoint" {
  value = azurerm_storage_account.main.primary_blob_endpoint
}

output "storage_connection_string" {
  value     = azurerm_storage_account.main.primary_connection_string
  sensitive = true
}

output "storage_account_key" {
  value     = azurerm_storage_account.main.primary_access_key
  sensitive = true
}

output "app_data_container_id" {
  value = azurerm_storage_container.app_data.id
}

output "app_data_container_name" {
  value = azurerm_storage_container.app_data.name
}
