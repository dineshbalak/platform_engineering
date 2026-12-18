# Terraform Templates

This directory contains Terraform template files for provisioning Azure infrastructure. These templates are used by the GitHub Actions workflow to deploy applications based on form inputs from Jira or Microsoft Forms.

## Structure

```
templates/
├── main.tf                          # Main Terraform configuration
├── variables.tf                     # Input variable definitions
├── outputs.tf                       # Output value definitions
├── locals.tf                        # Local variable definitions
├── terraform.tfvars.example         # Example variables file
└── modules/                         # Reusable Terraform modules
    ├── networking/                  # Virtual Network, Subnets, NSG, Route Tables
    ├── identity/                    # Managed Identity and RBAC
    ├── storage/                     # Storage Account and Containers
    ├── container-registry/          # Azure Container Registry
    ├── monitoring/                  # Application Insights and Log Analytics
    └── compute/                     # Compute resources (conditional by type)
        ├── app-service/             # App Service + Plan
        ├── container-apps/          # Container Apps Environment + Apps
        └── aks/                     # Azure Kubernetes Service (AKS)
```

## Usage

### 1. Generate terraform.tfvars

The GitHub Actions workflow generates a `terraform.tfvars` file with values parsed from Jira or Microsoft Forms. This file contains:

```hcl
# Project Configuration
project_name    = "myapp"
environment     = "dev"
location        = "eastus"

# Deployment & Compute Configuration
deployment_type = "full-stack"      # Options: full-stack, fastapi-backend, react-frontend, agent-ai
compute_type    = "app-service"     # Options: app-service, container-apps, aks

# Network Configuration
vnet_cidr        = "10.0.0.0/16"
subnet_cidr      = "10.0.1.0/24"

# Feature Toggles
enable_nat_gateway           = false
enable_private_endpoints     = false
enable_managed_identity      = true
```

### 2. Initialize Terraform

```bash
terraform init \
  -backend-config="resource_group_name=${AZURE_RESOURCE_GROUP}" \
  -backend-config="storage_account_name=${TERRAFORM_BACKEND_SA}" \
  -backend-config="container_name=${TERRAFORM_BACKEND_CONTAINER}" \
  -backend-config="key=terraform.tfstate"
```

### 3. Validate & Plan

```bash
terraform validate
terraform plan -out=tfplan
```

### 4. Apply Configuration

```bash
terraform apply tfplan
```

## Variable Configuration

### Core Variables

| Variable | Type | Required | Default | Description |
|----------|------|----------|---------|-------------|
| `project_name` | string | ✓ | - | Project identifier (3-50 chars, lowercase alphanumeric) |
| `environment` | string | ✓ | - | Environment: dev, staging, or prod |
| `location` | string | ✗ | eastus | Azure region |
| `deployment_type` | string | ✓ | - | App type: full-stack, fastapi-backend, react-frontend, agent-ai |
| `compute_type` | string | ✓ | - | Compute: app-service, container-apps, aks |

### Network Variables

| Variable | Type | Default | Description |
|----------|------|---------|-------------|
| `vnet_cidr` | string | 10.0.0.0/16 | Virtual Network CIDR block |
| `subnet_cidr` | string | 10.0.1.0/24 | Subnet CIDR block |
| `enable_nat_gateway` | bool | false | Enable NAT Gateway for outbound connectivity |
| `enable_private_endpoints` | bool | false | Enable Private Endpoints for services |

### Identity & Security Variables

| Variable | Type | Default | Description |
|----------|------|---------|-------------|
| `enable_managed_identity` | bool | true | Enable system-assigned managed identity |
| `enable_user_assigned_identity` | bool | false | Enable user-assigned managed identity |

### Storage Variables

| Variable | Type | Default | Description |
|----------|------|---------|-------------|
| `storage_account_name` | string | Auto-generated | Storage Account name (must be unique) |
| `storage_tier` | string | Standard | Storage tier: Standard or Premium |
| `enable_encryption` | bool | true | Enable encryption at rest |
| `enable_https_only` | bool | true | Require HTTPS access |

### Container Variables

| Variable | Type | Default | Description |
|----------|------|---------|-------------|
| `container_registry_name` | string | Auto-generated | Container Registry name |
| `container_image_url` | string | "" | Container image URL (format: registry.azurecr.io/repo/image:tag) |

## Modules

### Networking Module (`modules/networking/`)

Provisions:
- Virtual Network with configurable CIDR
- Application Subnet
- Private Endpoints Subnet (optional)
- Network Security Group with HTTP/HTTPS rules
- Route Table
- NAT Gateway (optional, for outbound connectivity)

**Outputs:**
- `vnet_id`, `vnet_name`
- `app_subnet_id`, `app_subnet_name`
- `private_endpoint_subnet_id`
- `nsg_id`, `nat_gateway_id`

### Identity Module (`modules/identity/`)

Provisions:
- User-assigned Managed Identity (optional)
- Placeholder for system-assigned identity (created by compute module)

**Outputs:**
- `user_assigned_identity_id`, `user_assigned_identity_principal_id`

### Storage Module (`modules/storage/`)

Provisions:
- Storage Account with encryption
- Blob containers (app-data, backups, logs)
- Private Endpoint for Storage (optional)

**Outputs:**
- `storage_account_id`, `storage_account_name`
- `storage_primary_blob_endpoint`
- `storage_connection_string` (sensitive)

### Container Registry Module (`modules/container-registry/`)

Provisions:
- Azure Container Registry (Standard or Premium based on environment)
- Private Endpoint (optional)

**Outputs:**
- `container_registry_id`, `container_registry_name`
- `login_server`
- `admin_username`, `admin_password` (sensitive)

### Monitoring Module (`modules/monitoring/`)

Provisions:
- Log Analytics Workspace
- Application Insights
- Diagnostic Settings
- Alert Rules

**Outputs:**
- `app_insights_id`, `app_insights_instrumentation_key`
- `log_analytics_workspace_id`, `log_analytics_customer_id`

### Compute Modules

#### App Service (`modules/compute/app-service/`)

Provisions:
- App Service Plan (B2 for dev, P1v2 for prod)
- Linux Web App with container support
- Virtual Network integration
- System-assigned identity

**Deployment Types Supported:**
- Any (full-stack, fastapi-backend, react-frontend, agent-ai)

#### Container Apps (`modules/compute/container-apps/`)

Provisions:
- Container Apps Environment
- Frontend Container App (for full-stack, react-frontend)
- Backend Container App (for full-stack, fastapi-backend, agent-ai)
- Auto-scaling rules (concurrent request-based)

**Deployment Types Supported:**
- full-stack (both frontend & backend)
- fastapi-backend (backend only)
- react-frontend (frontend only)
- agent-ai (backend only)

#### AKS (`modules/compute/aks/`)

Provisions:
- AKS Cluster with configurable node count
- Network profile with Azure CNI
- System-assigned identity
- RBAC for Container Registry access
- Monitoring integration

**Deployment Types Supported:**
- Any (full-stack, fastapi-backend, react-frontend, agent-ai)

## Outputs

The templates produce comprehensive outputs for workflow reporting:

### Infrastructure Outputs
- `resource_group_name`, `resource_group_id`
- `vnet_id`, `vnet_name`, `subnet_id`, `subnet_name`
- `managed_identity_id`, `managed_identity_principal_id`
- `storage_account_id`, `storage_connection_string` (sensitive)
- `container_registry_id`, `login_server`
- `app_insights_id`, `app_insights_instrumentation_key` (sensitive)

### Deployment Outputs
- `compute_resource_id`, `compute_resource_name`, `compute_resource_type`
- `compute_endpoint`, `compute_fqdn`
- `deployment_summary` (JSON summary of deployed infrastructure)
- `azure_portal_url` (direct link to resource group)

## Environment-Specific Behavior

### Dev Environment
- Smaller SKUs (B2 App Service, 1 AKS node, Standard storage)
- Shorter retention periods (30 days for logs)
- Minimal auto-scaling (max 3 replicas)
- No backup policies

### Staging Environment
- Standard SKUs
- Standard retention periods (60 days)
- Moderate auto-scaling (max 5 replicas)

### Production Environment
- Premium SKUs (P1v2 App Service, Premium storage, Premium ACR)
- Long retention periods (90 days)
- Aggressive auto-scaling (max 10-20 replicas)
- Backup policies enabled
- Geo-redundant storage (GRS)

## Best Practices

1. **Naming Conventions**
   - All resources prefixed with `{project_name}-{environment}` (e.g., myapp-dev)
   - Names must be unique within Azure scope (especially storage accounts)
   - Auto-generated names remove hyphens for Azure naming constraints

2. **Security**
   - HTTPS enforced on all endpoints
   - Managed identities for service authentication
   - Network Security Groups restrict inbound to HTTP/HTTPS
   - Secrets stored in sensitive output attributes

3. **Networking**
   - Private Endpoints isolate services from public internet
   - NAT Gateway provides static egress IP
   - Service endpoints grant VNet access to Azure services

4. **Monitoring**
   - Application Insights enabled by default (except dev)
   - Log Analytics Workspace for centralized logging
   - Alert rules for failure rate monitoring

## Troubleshooting

### Storage Account Name Conflicts
If `terraform apply` fails due to storage account name uniqueness:
- Set explicit `storage_account_name` in terraform.tfvars
- Must be 3-24 characters, lowercase alphanumeric only

### Subnet CIDR Conflicts
- Ensure `subnet_cidr` is within `vnet_cidr` address space
- Example: `subnet_cidr = "10.0.1.0/24"` for `vnet_cidr = "10.0.0.0/16"`

### Container Image Pull Failures
- Verify `container_image_url` format: `registry.azurecr.io/repo/image:tag`
- Ensure Container Registry credentials are configured in compute module

### Private Endpoint Issues
- Enable `enable_private_endpoints = true`
- Requires corresponding private DNS zones (not auto-provisioned in base templates)

## Related Documentation

- [GitHub Actions Workflow](../../.github/workflows/deploy-from-form.yml)
- [Architecture Design](../../docs/ARCHITECTURE_NEW.md)
- [Jira Setup Guide](../../docs/JIRA_SETUP.md)
- [Microsoft Forms Setup Guide](../../docs/MS_FORMS_SETUP.md)
