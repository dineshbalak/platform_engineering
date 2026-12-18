# Terraform Configuration - Using External Modules

This is an example of how to use the external Terraform modules fetched from GitHub
via the Platform Engineer module management system.

## Module Structure

```
terraform/
├── modules/
│   ├── networking/          # Fetched from GitHub
│   ├── identity/            # Fetched from GitHub
│   ├── storage/             # Fetched from GitHub
│   ├── compute/             # Fetched from GitHub
│   └── keyvault/            # From Terraform Registry
├── main.tf                  # Main configuration (example below)
├── variables.tf
├── outputs.tf
└── modules-config.yaml      # Module sources configuration
```

## Example main.tf with External Modules

```hcl
# Networking Module (from GitHub)
module "networking" {
  source = "./modules/networking"
  
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  project_name        = var.project_name
  environment         = var.environment
  
  # Module inputs from config
  vnet_cidr  = var.vnet_cidr
  subnet_cidr = var.subnet_cidr
  
  enable_nat_gateway = var.enable_nat_gateway
  enable_private_endpoints = var.enable_private_endpoints
  
  tags = local.common_tags
}

# Identity Module (from GitHub)
module "identity" {
  source = "./modules/identity"
  
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  project_name        = var.project_name
  environment         = var.environment
  
  enable_managed_identity = var.enable_managed_identity
  enable_user_assigned    = var.enable_user_assigned_identity
  
  tags = local.common_tags
}

# Storage Module (from GitHub)
module "storage" {
  source = "./modules/storage"
  
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  project_name        = var.project_name
  environment         = var.environment
  
  storage_account_name = var.storage_account_name
  storage_tier         = var.storage_tier
  
  enable_encryption = var.enable_encryption
  enable_https_only = var.enable_https_only
  enable_private_endpoint = var.enable_private_endpoints
  
  private_endpoint_subnet_id = module.networking.private_endpoint_subnet_id
  
  tags = local.common_tags
  
  depends_on = [azurerm_resource_group.main]
}

# Key Vault Module (from Terraform Registry)
module "keyvault" {
  source  = "azurerm/keyvault/azurerm"
  version = "~> 1.0"
  
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  
  vault_name = "${var.project_name}-${var.environment}-kv"
  
  enable_rbac_authorization = true
  enable_purge_on_destroy    = var.environment == "dev"
  
  network_acls = {
    bypass           = ["AzureServices"]
    default_action   = "Deny"
    virtual_network_subnet_ids = [module.networking.app_subnet_id]
  }
  
  tags = local.common_tags
}

# Compute Module (from GitHub)
module "compute" {
  source = "./modules/compute"
  
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  project_name        = var.project_name
  environment         = var.environment
  
  app_subnet_id      = module.networking.app_subnet_id
  managed_identity_id = module.identity.managed_identity_id
  
  deployment_type = var.deployment_type
  
  tags = local.common_tags
  
  depends_on = [
    azurerm_resource_group.main,
    module.networking,
    module.identity
  ]
}

# Output from modules
output "vnet_id" {
  value = module.networking.vnet_id
}

output "storage_account_id" {
  value = module.storage.storage_account_id
}

output "keyvault_id" {
  value = module.keyvault.keyvault_id
}
```

## Module Output References

Each module exposes outputs that can be referenced by other modules or outputs:

### Networking Module
```hcl
outputs:
  - vnet_id
  - vnet_name
  - app_subnet_id
  - subnet_name
  - private_endpoint_subnet_id
```

### Identity Module
```hcl
outputs:
  - managed_identity_id
  - managed_identity_principal_id
  - managed_identity_client_id
```

### Storage Module
```hcl
outputs:
  - storage_account_id
  - storage_account_name
  - storage_primary_blob_endpoint
```

### Compute Module
```hcl
outputs:
  - resource_id
  - resource_name
  - fqdn (if applicable)
```

### Key Vault Module
```hcl
outputs:
  - keyvault_id
  - keyvault_uri
  - keyvault_name
```

## Workflow

### 1. Initialize Modules

Before deploying, fetch all modules:

```bash
cd terraform

# Initialize Terraform
terraform init

# Fetch modules (if using local API)
./manage-modules.sh init
./manage-modules.sh fetch-all

# Or use GitHub Actions workflow
# Push changes and watch .github/workflows/fetch-modules.yml
```

### 2. Validate Configuration

```bash
# Validate Terraform files
terraform validate

# Validate modules were fetched correctly
./manage-modules.sh validate
```

### 3. Plan Deployment

```bash
# Generate plan
terraform plan -out=tfplan

# Review the plan
terraform show tfplan
```

### 4. Apply Configuration

```bash
# Apply the plan
terraform apply tfplan
```

### 5. Update Modules (when needed)

```bash
# Update specific module
./manage-modules.sh update networking

# Or fetch all modules again
./manage-modules.sh fetch-all

# Then re-apply
terraform plan
terraform apply
```

## Module Dependencies

Modules are designed to work together with proper dependency management:

```
Resource Group
    ↓
Networking ←─────────────────┐
    ↓                         │
Storage (uses networking)     │
    ↓                         │
Identity                      │
    ↓                         │
Key Vault (uses networking) ──┘
    ↓
Compute (uses all above)
```

## Advanced Usage

### Conditional Module Deployment

```hcl
# Enable/disable database module based on environment
module "database" {
  count   = var.environment == "prod" ? 1 : 0
  source  = "./modules/database"
  
  # ... configuration
}
```

### Module Input Variables

```hcl
# Pass variables from root module to child modules
module "networking" {
  source = "./modules/networking"
  
  # Variable from root
  vnet_cidr = var.vnet_cidr
  
  # Or hardcoded
  enable_nat_gateway = true
}
```

### Module Versioning

Track module versions in `modules-config.yaml`:

```yaml
modules:
  - name: networking
    source: github
    repo_url: https://github.com/org/terraform-azurerm-network
    repo_ref: v2.1.0          # Specific version
    version: v2.1.0           # Track in metadata
```

## Troubleshooting

### Module Not Found

```bash
# Check if module was fetched
ls -la terraform/modules/

# Fetch specific module
./manage-modules.sh fetch networking
```

### Terraform Init Fails

```bash
# Remove terraform cache and retry
rm -rf .terraform
terraform init
```

### Module Output Not Available

```bash
# Check module outputs
terraform console
> module.networking.vnet_id
```

## Best Practices

1. **Pin Module Versions** - Use specific git tags, not branches
2. **Document Module Usage** - Add comments explaining module purpose
3. **Validate Before Deploy** - Always run terraform validate
4. **Review Module Changes** - Check module updates in PRs
5. **Test in Dev First** - Deploy to dev/staging before prod
6. **Keep Modules Updated** - Run scheduled module updates

## Additional Resources

- See [TERRAFORM_MODULES.md](../docs/TERRAFORM_MODULES.md) for complete module management guide
- See [manage-modules.sh](./manage-modules.sh) for CLI commands
- See [modules-config.yaml](./modules-config.yaml) for module configuration
