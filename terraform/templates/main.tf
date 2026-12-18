# Main Terraform configuration
# Generated for deployment

terraform {
  required_version = ">= 1.0"
  
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.0"
    }
  }
  
  backend "azurerm" {
    # Backend configuration is provided via environment variables and backend config file
  }
}

provider "azurerm" {
  features {
    key_vault {
      purge_soft_delete_on_destroy = false
    }
    virtual_machine {
      skip_shutdown_and_force_delete = false
    }
  }
  
  subscription_id = var.azure_subscription_id
  tenant_id       = var.azure_tenant_id
}

# Resource Group
resource "azurerm_resource_group" "main" {
  name     = var.resource_group_name
  location = var.location
  
  tags = local.common_tags
}

# Networking Module
module "networking" {
  source = "./modules/networking"
  
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  project_name        = var.project_name
  environment         = var.environment
  
  vnet_cidr            = var.vnet_cidr
  subnet_cidr          = var.subnet_cidr
  enable_nat_gateway   = var.enable_nat_gateway
  enable_private_endpoints = var.enable_private_endpoints
  
  tags = local.common_tags
}

# Identity Module
module "identity" {
  source = "./modules/identity"
  
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  project_name        = var.project_name
  environment         = var.environment
  
  enable_managed_identity     = var.enable_managed_identity
  enable_user_assigned_identity = var.enable_user_assigned_identity
  
  tags = local.common_tags
}

# Storage Module
module "storage" {
  source = "./modules/storage"
  
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  project_name        = var.project_name
  environment         = var.environment
  
  storage_account_name = var.storage_account_name
  storage_tier         = var.storage_tier
  
  enable_encryption        = var.enable_encryption
  enable_https_only        = var.enable_https_only
  enable_private_endpoint  = var.enable_private_endpoints
  
  private_endpoint_subnet_id = module.networking.private_endpoint_subnet_id
  
  tags = local.common_tags
  
  depends_on = [azurerm_resource_group.main]
}

# Container Registry Module
module "container_registry" {
  source = "./modules/container-registry"
  
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  project_name        = var.project_name
  environment         = var.environment
  
  container_registry_name = var.container_registry_name
  enable_private_endpoint = var.enable_private_endpoints
  
  private_endpoint_subnet_id = module.networking.private_endpoint_subnet_id
  
  tags = local.common_tags
  
  depends_on = [azurerm_resource_group.main]
}

# Monitoring Module
module "monitoring" {
  source = "./modules/monitoring"
  
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  project_name        = var.project_name
  environment         = var.environment
  
  enable_monitoring = local.enable_monitoring
  
  tags = local.common_tags
}

# Compute Module - conditionally loaded based on compute type
module "compute" {
  source = "./modules/compute/${var.compute_type}"
  
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  project_name        = var.project_name
  environment         = var.environment
  
  # Network Configuration
  app_subnet_id              = module.networking.app_subnet_id
  enable_private_endpoints   = var.enable_private_endpoints
  
  # Identity Configuration
  managed_identity_id        = module.identity.managed_identity_id
  managed_identity_principal_id = module.identity.managed_identity_principal_id
  
  # Deployment Configuration
  deployment_type     = var.deployment_type
  container_image_url = var.container_image_url
  
  # Container Registry
  container_registry_url = module.container_registry.login_server
  
  # Monitoring
  app_insights_id = module.monitoring.app_insights_id
  
  tags = local.common_tags
  
  depends_on = [
    azurerm_resource_group.main,
    module.networking,
    module.identity,
    module.storage,
    module.container_registry
  ]
}
