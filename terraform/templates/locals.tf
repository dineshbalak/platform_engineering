# Local variables and computed values

locals {
  project_name = var.project_name
  environment  = var.environment
  
  # Common tags applied to all resources
  common_tags = merge(
    var.additional_tags,
    {
      Project       = var.project_name
      Environment   = var.environment
      ManagedBy     = "Terraform"
      CreatedDate   = formatdate("YYYY-MM-DD", timestamp())
      DeploymentType = var.deployment_type
    }
  )
  
  # Naming conventions for resources
  resource_prefix = "${local.project_name}-${local.environment}"
  
  # Auto-generated names for resources
  storage_account_name = (
    var.storage_account_name != "" 
    ? var.storage_account_name 
    : substr(replace("${local.project_name}${local.environment}sa", "-", ""), 0, 24)
  )
  
  container_registry_name = (
    var.container_registry_name != ""
    ? var.container_registry_name
    : substr(replace("${local.project_name}${local.environment}acr", "-", ""), 0, 50)
  )
  
  # Environment-specific feature flags
  enable_monitoring = var.environment != "dev"
  enable_backup     = var.environment == "prod"
  enable_auto_scale = var.environment != "dev"
  enable_diagnostics = var.environment != "dev"
}
