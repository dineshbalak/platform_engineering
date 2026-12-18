# Terraform Module Management - Integration Guide

## Overview

The Platform Engineer platform includes comprehensive module management to pull Terraform resource modules from external GitHub repositories and the Terraform Registry. This document explains the complete integration.

## Quick Start

### 1. Initialize Module System

```bash
cd terraform
./manage-modules.sh init
```

### 2. Fetch Modules

```bash
# Fetch all configured modules
./manage-modules.sh fetch-all

# Or fetch specific module
./manage-modules.sh fetch networking
```

### 3. Validate Installation

```bash
./manage-modules.sh validate
```

### 4. Use in Terraform

```bash
cd terraform
terraform init
terraform plan
terraform apply
```

## Configuration

### Module Configuration File

Edit `terraform/modules-config.yaml` to specify which modules to fetch:

```yaml
modules_directory: terraform/modules
auto_update: true
cache_modules: true

modules:
  - name: networking
    source: github
    repo_url: https://github.com/Azure-Terraform-Modules/terraform-azurerm-network.git
    repo_ref: main
    version: v1.0.0
    enabled: true
```

### Supported Module Sources

#### GitHub Repositories

```yaml
- name: my-module
  source: github
  repo_url: https://github.com/org/terraform-module.git
  repo_ref: main          # Branch, tag, or commit
  version: v1.0.0
  enabled: true
```

#### Terraform Registry

```yaml
- name: keyvault
  source: registry
  version: "~> 1.0"       # Version constraint
  enabled: true
```

#### Local Modules

```yaml
- name: local-module
  source: local
  local_path: ./terraform/modules/custom
  enabled: true
```

## CLI Commands

Use the management script for command-line operations:

```bash
cd terraform

# Show help
./manage-modules.sh help

# Initialize
./manage-modules.sh init

# List modules
./manage-modules.sh list

# Fetch modules
./manage-modules.sh fetch-all
./manage-modules.sh fetch <module_name>

# Check status
./manage-modules.sh status
./manage-modules.sh status <module_name>

# Update modules
./manage-modules.sh update <module_name>

# Validate
./manage-modules.sh validate

# Cleanup
./manage-modules.sh clean
```

## GitHub Actions Automation

The `.github/workflows/fetch-modules.yml` workflow automatically:

- **Scheduled**: Fetches modules weekly on Monday
- **On Pull Request**: Validates module configuration changes
- **On Demand**: Can be triggered manually via workflow dispatch

This ensures modules stay updated and configuration changes are validated.

## Deployment Integration

Modules are automatically fetched during deployment:

1. **Validation Phase**: Checks module configuration
2. **Fetch Phase**: Downloads modules from sources
3. **Validation Phase**: Verifies module structure
4. **Terraform Phase**: Uses modules for infrastructure provisioning

## Security Considerations

### Private Repositories

For private GitHub repositories:

```bash
# Set GitHub token for authentication
export GITHUB_TOKEN=ghp_xxxxxxxxxxxxxxxxxxxx

# Update modules-config.yaml to use HTTPS with token
- name: private-module
  source: github
  repo_url: https://${GITHUB_TOKEN}@github.com/org/private-module.git
  repo_ref: main
```

### GitHub Actions Secrets

Configure in GitHub repository settings:

```
Settings → Secrets → New repository secret

GITHUB_TOKEN = ghp_xxxxxxxxxxxxxxxxxxxx
```

Use in workflows:

```yaml
env:
  GITHUB_TOKEN: ${{ secrets.GITHUB_TOKEN }}
```

## Troubleshooting

### Module Not Fetched

```bash
# Check configuration
cat terraform/modules-config.yaml

# Test Git access
git clone --depth 1 https://github.com/org/module.git

# Fetch via CLI
./manage-modules.sh fetch networking
```

### Permission Denied

```bash
# Configure Git credentials
git config --global user.email "your-email@example.com"
git config --global user.name "Your Name"

# Or set GitHub token
export GITHUB_TOKEN=ghp_xxxxxxxxxxxxxxxxxxxx
```

### Module Validation Failed

```bash
# Check module structure
ls -la terraform/modules/networking/

# Required files:
# - main.tf
# - variables.tf
# - outputs.tf (optional but recommended)
```

### Timeout on Large Repositories

```yaml
# For large repos, use shallow clone with specific version
modules:
  - name: large-module
    source: github
    repo_url: https://github.com/org/large-module.git
    repo_ref: v1.0.0        # Use specific tag, not branch
    version: v1.0.0
```

## Best Practices

1. **Version Pinning**: Always use specific versions (tags), not branches
   ```yaml
   repo_ref: v1.2.3    # ✓ Good
   repo_ref: main      # ✗ Avoid in production
   ```

2. **Module Documentation**: Keep README in modules
   ```
   modules/networking/
   ├── main.tf
   ├── variables.tf
   ├── outputs.tf
   └── README.md        # Document module usage
   ```

3. **Testing**: Validate before committing
   ```bash
   terraform validate
   ./manage-modules.sh validate
   ```

4. **Dependency Management**: Document module dependencies
   ```yaml
   modules:
     - name: networking          # Create first
     - name: storage             # Depends on networking
     - name: compute             # Depends on both above
   ```

5. **Caching**: Enable for faster deployments in CI/CD
   ```yaml
   cache_modules: true
   ```

## Common Workflows

### Add New Module

1. Edit `terraform/modules-config.yaml`:
   ```yaml
   - name: new-module
     source: github
     repo_url: https://github.com/org/terraform-module.git
     repo_ref: main
   ```

2. Fetch module:
   ```bash
   ./manage-modules.sh fetch new-module
   ```

3. Use in Terraform:
   ```hcl
   module "new_module" {
     source = "./modules/new-module"
     # ... configuration
   }
   ```

4. Test:
   ```bash
   terraform validate
   terraform plan
   ```

### Update Module Version

1. Edit `terraform/modules-config.yaml`:
   ```yaml
   - name: networking
     repo_ref: v2.0.0    # Update version
   ```

2. Update:
   ```bash
   ./manage-modules.sh update networking
   ```

3. Test and deploy:
   ```bash
   terraform plan
   terraform apply
   ```

### Remove Module

1. Disable in configuration:
   ```yaml
   - name: old-module
     enabled: false      # Disable instead of delete
   ```

2. Remove from Terraform code

3. Cleanup (optional):
   ```bash
   rm -rf terraform/modules/old-module
   ```

## Additional Resources

- [Complete Module Documentation](./docs/TERRAFORM_MODULES.md)
- [Module Usage Examples](./terraform/MODULES_USAGE.md)
- [Module Management CLI](./terraform/manage-modules.sh)
- [GitHub Actions Workflow](./.github/workflows/fetch-modules.yml)

## Support

For issues or questions:

1. Check the troubleshooting section
2. Review module configuration in `terraform/modules-config.yaml`
3. Run `./manage-modules.sh validate` to check status
4. Check GitHub Actions workflow for automated fetch errors
