# Example Module Configurations

## Overview

The Platform Engineer supports pulling Terraform modules from multiple sources:

1. **GitHub Repositories** - Custom modules hosted on GitHub
2. **Terraform Registry** - Official modules from Terraform Registry
3. **Local Paths** - Modules stored locally in your repository

## Configuration File Structure

The `modules-config.yaml` file in the `terraform/` directory specifies all modules to fetch:

```yaml
modules_directory: terraform/modules          # Where to store modules
auto_update: true                             # Auto-update on deployment
cache_modules: true                           # Cache downloaded modules

modules:
  - name: networking
    source: github
    repo_url: https://github.com/...
    repo_ref: main                            # Branch/tag/commit
    version: v1.0.0
    enabled: true
    variables:                                # Module input variables
      create_vnet: true
```

## Configuration Examples

### GitHub Module Source

```yaml
- name: networking
  source: github
  repo_url: https://github.com/Azure-Terraform-Modules/terraform-azurerm-network.git
  repo_ref: main
  version: v1.0.0
  enabled: true
  variables:
    create_vnet: true
    enable_ddos_protection: false
```

**Fields:**
- `source`: Must be `github`
- `repo_url`: Full URL to GitHub repository
- `repo_ref`: Git branch, tag, or commit hash (default: `main`)
- `version`: Semantic version tag (optional)
- `enabled`: Whether to fetch this module (default: `true`)
- `variables`: Input variables to pass to module

### Terraform Registry Module

```yaml
- name: keyvault
  source: registry
  registry: azurerm//keyvault
  version: "~> 1.0"
  enabled: true
  variables:
    enable_purge_on_destroy: false
```

**Fields:**
- `source`: Must be `registry`
- `registry`: Module path in Terraform Registry (e.g., `azurerm//keyvault`)
- `version`: Version constraint (e.g., `~> 1.0`, `>= 2.0`)

### Local Module

```yaml
- name: custom-module
  source: local
  local_path: ./terraform/modules/custom
  enabled: true
```

**Fields:**
- `source`: Must be `local`
- `local_path`: Path to module directory (relative to repo root)

## Using Modules in Terraform

### Referencing GitHub Modules

When a module is fetched from GitHub, reference it in your Terraform using a local path:

```hcl
module "networking" {
  source = "./modules/networking"
  
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  project_name        = var.project_name
  
  vnet_cidr = var.vnet_cidr
  
  tags = local.common_tags
}
```

### Referencing Registry Modules

Terraform Registry modules are referenced directly without local download:

```hcl
module "keyvault" {
  source = "azurerm/keyvault/azurerm"
  version = "~> 1.0"
  
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  
  enable_rbac_authorization = true
}
```

### Referencing Local Modules

Local modules use relative paths:

```hcl
module "custom" {
  source = "./modules/custom"
  
  # ... module variables
}
```

## API Endpoints

### List Modules

```bash
GET /api/v1/modules/list
```

Returns all configured modules and their status.

### Fetch All Modules

```bash
POST /api/v1/modules/fetch-all
```

Fetches all enabled modules from configured sources.

### Fetch Single Module

```bash
POST /api/v1/modules/fetch/{module_name}
```

Fetches a specific module by name.

### Get Module Status

```bash
GET /api/v1/modules/status/{module_name}
```

Returns detailed status including git info for GitHub modules.

### Update Module

```bash
PUT /api/v1/modules/update/{module_name}
```

Updates a module to the latest version from its source.

### Validate Modules

```bash
POST /api/v1/modules/validate
```

Validates that all modules are correctly fetched and have required files.

### Get Module Inputs

```bash
GET /api/v1/modules/inputs/{module_name}
```

Returns input variables for a module.

### Cleanup

```bash
DELETE /api/v1/modules/cleanup
```

**WARNING:** Removes all downloaded modules locally.

## CLI Usage

### Using cURL

```bash
# List all modules
curl http://localhost:8000/api/v1/modules/list

# Fetch all modules
curl -X POST http://localhost:8000/api/v1/modules/fetch-all

# Fetch specific module
curl -X POST http://localhost:8000/api/v1/modules/fetch/networking

# Get module status
curl http://localhost:8000/api/v1/modules/status/networking

# Update module
curl -X PUT http://localhost:8000/api/v1/modules/update/networking

# Validate modules
curl -X POST http://localhost:8000/api/v1/modules/validate

# Get module inputs
curl http://localhost:8000/api/v1/modules/inputs/networking
```

### Using Python SDK

```python
import asyncio
from app.models.terraform_modules import TerraformModuleConfig
from app.services.terraform_module_manager import TerraformModuleManager

async def main():
    # Load configuration
    config = TerraformModuleConfig(
        modules_directory="terraform/modules",
        auto_update=True,
        cache_modules=True
    )
    
    manager = TerraformModuleManager(config)
    
    # Fetch all modules
    results = await manager.fetch_all_modules()
    print(f"Fetch results: {results}")
    
    # Get module status
    status = await manager.get_module_status("networking")
    print(f"Status: {status}")
    
    # Validate all modules
    validation = await manager.validate_modules()
    print(f"Validation: {validation}")

asyncio.run(main())
```

## Best Practices

### 1. Version Management

Always pin module versions to specific tags:

```yaml
modules:
  - name: networking
    repo_ref: v1.2.3          # Use specific tag, not branch
    version: v1.2.3
```

### 2. Module Organization

Group related modules together and document dependencies:

```yaml
# Core Infrastructure
- name: networking       # Create first
  source: github
  version: v1.0.0

- name: identity        # Depends on networking
  source: github
  version: v1.0.0
  
- name: storage         # Depends on networking
  source: github
  version: v1.0.0
```

### 3. Conditional Modules

Use `enabled` flag to conditionally fetch modules:

```yaml
- name: database
  enabled: false          # Disable for dev/staging
  source: github
  version: v1.0.0
```

### 4. Module Caching

Enable caching for faster deployments:

```yaml
cache_modules: true
auto_update: false        # Don't auto-update in production
```

### 5. Securing GitHub Modules

For private repositories, use GitHub deploy keys or personal access tokens:

```bash
# Set GitHub token for authentication
export GITHUB_TOKEN=ghp_xxxxxxxxxxxxxxxxxxxx
```

Update your `modules-config.yaml`:

```yaml
- name: private-module
  source: github
  repo_url: https://${GITHUB_TOKEN}@github.com/org/private-module.git
  repo_ref: main
```

## Troubleshooting

### Module Not Found

**Error:** `Module networking not found in registry`

**Solution:** Check module name matches configuration:
```bash
curl http://localhost:8000/api/v1/modules/list
```

### Git Clone Failed

**Error:** `Failed to fetch module from repository`

**Solution:** Verify repository URL and access:
```bash
git clone --depth 1 --branch main <repo_url>
```

### Module Validation Failed

**Error:** `Module validation failed: missing main.tf`

**Solution:** Ensure module has required Terraform files:
- `main.tf` - Main configuration
- `variables.tf` - Input variables
- `outputs.tf` - Output variables

### Permission Denied

**Error:** Permission denied while cloning

**Solution:** Configure GitHub authentication:
```bash
git config --global credential.helper cache
git clone https://github.com/username/repo.git
```

## Creating Your Own Modules

To create a module for use in Platform Engineer:

1. **Create GitHub Repository** with standard Terraform module structure
2. **Add Required Files:**
   - `main.tf` - Resource definitions
   - `variables.tf` - Input variables
   - `outputs.tf` - Output values
   - `README.md` - Documentation

3. **Tag Release:**
   ```bash
   git tag v1.0.0
   git push origin v1.0.0
   ```

4. **Add to Configuration:**
   ```yaml
   modules:
     - name: my-module
       source: github
       repo_url: https://github.com/username/terraform-azurerm-mymodule.git
       repo_ref: v1.0.0
   ```

5. **Reference in Terraform:**
   ```hcl
   module "my_module" {
     source = "./modules/my-module"
     # ... variables
   }
   ```

## Resource Links

- [Terraform Registry](https://registry.terraform.io)
- [Azure Terraform Modules](https://github.com/Azure-Terraform-Modules)
- [Terraform Module Documentation](https://www.terraform.io/language/modules)
- [GitHub Terraform Modules](https://github.com/topics/terraform-module)
