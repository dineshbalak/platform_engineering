# Identity Module - Managed Identity and RBAC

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

variable "enable_managed_identity" {
  type    = bool
  default = true
}

variable "enable_user_assigned_identity" {
  type    = bool
  default = false
}

variable "tags" {
  type    = map(string)
  default = {}
}

locals {
  resource_prefix = "${var.project_name}-${var.environment}"
}

# System-assigned Managed Identity (created at compute resource level)
# This output placeholder allows other modules to reference it
output "managed_identity_id" {
  value       = ""
  description = "Managed Identity ID (provided by compute module)"
}

output "managed_identity_principal_id" {
  value       = ""
  description = "Managed Identity Principal ID (provided by compute module)"
}

output "managed_identity_name" {
  value       = ""
  description = "Managed Identity name (provided by compute module)"
}

# User-assigned Managed Identity (if enabled)
resource "azurerm_user_assigned_identity" "main" {
  count               = var.enable_user_assigned_identity ? 1 : 0
  name                = "${local.resource_prefix}-identity"
  location            = var.location
  resource_group_name = var.resource_group_name
  
  tags = var.tags
}

# Output user-assigned identity if created
output "user_assigned_identity_id" {
  value = try(azurerm_user_assigned_identity.main[0].id, "")
}

output "user_assigned_identity_principal_id" {
  value = try(azurerm_user_assigned_identity.main[0].principal_id, "")
}
