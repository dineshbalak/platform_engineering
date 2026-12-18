# Terraform variables

# Azure Configuration
variable "azure_subscription_id" {
  description = "Azure Subscription ID"
  type        = string
  sensitive   = true
}

variable "azure_tenant_id" {
  description = "Azure Tenant ID"
  type        = string
  sensitive   = true
}

# Project Configuration
variable "project_name" {
  description = "Project name (used for naming resources)"
  type        = string
  
  validation {
    condition     = length(var.project_name) >= 3 && length(var.project_name) <= 50
    error_message = "Project name must be between 3 and 50 characters."
  }
  
  validation {
    condition     = can(regex("^[a-z0-9-]+$", var.project_name))
    error_message = "Project name must contain only lowercase letters, numbers, and hyphens."
  }
}

variable "environment" {
  description = "Environment (dev, staging, prod)"
  type        = string
  
  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "Environment must be dev, staging, or prod."
  }
}

variable "location" {
  description = "Azure region for resources"
  type        = string
  default     = "eastus"
}

variable "resource_group_name" {
  description = "Azure Resource Group name"
  type        = string
  default     = ""
}

variable "deployment_type" {
  description = "Deployment type (full-stack, fastapi-backend, react-frontend, agent-ai)"
  type        = string
  
  validation {
    condition     = contains(["full-stack", "fastapi-backend", "react-frontend", "agent-ai"], var.deployment_type)
    error_message = "Deployment type must be one of: full-stack, fastapi-backend, react-frontend, agent-ai"
  }
}

variable "compute_type" {
  description = "Compute resource type (app-service, container-apps, aks)"
  type        = string
  
  validation {
    condition     = contains(["app-service", "container-apps", "aks"], var.compute_type)
    error_message = "Compute type must be one of: app-service, container-apps, aks"
  }
}

# Network Configuration
variable "vnet_cidr" {
  description = "Virtual Network CIDR block"
  type        = string
  default     = "10.0.0.0/16"
}

variable "subnet_cidr" {
  description = "Subnet CIDR block"
  type        = string
  default     = "10.0.1.0/24"
}

variable "enable_nat_gateway" {
  description = "Enable NAT Gateway for outbound connectivity"
  type        = bool
  default     = false
}

variable "enable_private_endpoints" {
  description = "Enable Private Endpoints for Azure services"
  type        = bool
  default     = false
}

# Identity Configuration
variable "enable_managed_identity" {
  description = "Enable system-assigned managed identity"
  type        = bool
  default     = true
}

variable "enable_user_assigned_identity" {
  description = "Enable user-assigned managed identity"
  type        = bool
  default     = false
}

# Storage Configuration
variable "storage_account_name" {
  description = "Storage Account name (must be globally unique, lowercase, alphanumeric)"
  type        = string
  default     = ""
  
  validation {
    condition     = var.storage_account_name == "" || (length(var.storage_account_name) >= 3 && length(var.storage_account_name) <= 24)
    error_message = "Storage account name must be 3-24 characters if provided."
  }
}

variable "storage_tier" {
  description = "Storage Account tier (Standard or Premium)"
  type        = string
  default     = "Standard"
  
  validation {
    condition     = contains(["Standard", "Premium"], var.storage_tier)
    error_message = "Storage tier must be Standard or Premium."
  }
}

variable "enable_encryption" {
  description = "Enable encryption at rest for storage"
  type        = bool
  default     = true
}

variable "enable_https_only" {
  description = "Require HTTPS for Storage Account access"
  type        = bool
  default     = true
}

# Container Registry Configuration
variable "container_registry_name" {
  description = "Container Registry name (must be globally unique, lowercase)"
  type        = string
  default     = ""
}

# Container Image Configuration
variable "container_image_url" {
  description = "Container image URL (format: registry.azurecr.io/repo/image:tag)"
  type        = string
  default     = ""
}

# Additional Tags
variable "additional_tags" {
  description = "Additional tags to apply to all resources"
  type        = map(string)
  default     = {}
}
