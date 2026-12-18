# Contributing to Platform Engineer

Welcome to Platform Engineer! This guide will help you understand the form-driven infrastructure provisioning system and contribute effectively.

## Project Structure

```
platform_engineer/
├── .github/
│   └── workflows/                        # GitHub Actions workflows
│       ├── deploy-from-form.yml          # Main deployment orchestration
│       └── fetch-modules.yml             # Terraform module management
│
├── terraform/
│   ├── templates/                        # Base Terraform templates
│   │   ├── main.tf                       # Main configuration
│   │   ├── variables.tf                  # Input variables
│   │   ├── outputs.tf                    # Output definitions
│   │   ├── locals.tf                     # Computed values
│   │   └── modules/                      # Reusable modules
│   │       ├── networking/               # VNet, subnets, NSG
│   │       ├── identity/                 # Managed Identity
│   │       ├── storage/                  # Storage Account
│   │       ├── container-registry/       # Container Registry
│   │       ├── monitoring/               # App Insights, Log Analytics
│   │       └── compute/                  # Compute resources
│   │           ├── app-service/
│   │           ├── container-apps/
│   │           └── aks/
│   └── modules-config.yaml               # Module configuration
│
├── docs/
│   ├── ARCHITECTURE_NEW.md               # System architecture
│   ├── JIRA_SETUP.md                     # Jira webhook integration
│   ├── MS_FORMS_SETUP.md                 # Microsoft Forms integration
│   ├── INPUT_SOURCES.md                  # Form input configuration
│   └── QUICKSTART_FORMS.md               # Quick start guide
│
├── scripts/
│   └── setup-github-secrets.sh           # GitHub secrets configuration
│
├── examples/
│   ├── deployment_examples.md            # Example configurations
│   └── deployment_examples.py            # Python examples
│
├── CONTRIBUTING.md                       # This file
├── README.md                             # Project overview
└── QUICKSTART_FORMS.md                   # Quick start guide
```

## Architecture Overview

Platform Engineer is a **form-driven infrastructure provisioning system** that:

1. **Accepts Form Input** via Jira issues or Microsoft Forms
2. **Triggers GitHub Actions** via webhooks
3. **Orchestrates Deployment** with GitHub Actions workflow
4. **Provisions Azure Resources** using Terraform templates

**No backend service.** All orchestration happens in GitHub Actions.

## How It Works

### Request Flow

```
Jira Issue / MS Forms
        ↓
    Webhook
        ↓
GitHub Actions (deploy-from-form.yml)
        ↓
Parse Input
        ↓
Generate Terraform Variables
        ↓
Run Terraform
        ↓
Provision Azure Resources
        ↓
Report Status Back
```

## Development Setup

### Prerequisites

- Git
- GitHub account with repository access
- Azure subscription with credentials
- Terraform 1.6+ (for local template testing)
- Azure CLI (for local testing)
- Jira or Microsoft 365 account (for form testing)

### Setup Steps

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd platform_engineer
   ```

2. **Configure GitHub secrets**
   ```bash
   chmod +x scripts/setup-github-secrets.sh
   ./scripts/setup-github-secrets.sh
   ```

3. **Test Terraform templates locally**
   ```bash
   cd terraform/templates
   terraform init -backend=false
   terraform validate
   terraform plan -var-file=terraform.tfvars.example
   ```

## Customization Guides

### Adding a New Terraform Module

1. **Create module directory**
   ```bash
   mkdir -p terraform/templates/modules/my_service
   ```

2. **Add module files**
   ```bash
   touch terraform/templates/modules/my_service/{main.tf,variables.tf,outputs.tf}
   ```

3. **Reference in main.tf**
   ```hcl
   module "my_service" {
     source = "./modules/my_service"
     
     resource_group_name = azurerm_resource_group.rg.name
     location            = var.location
     # Add your variables
   }
   ```

4. **Update workflow** if new inputs needed in `deploy-from-form.yml`

### Adding a New Deployment Type

1. **Update workflow input** in `.github/workflows/deploy-from-form.yml`
   - Add to deployment_type choices

2. **Update variables validation** in `terraform/templates/variables.tf`
   - Add to allowed values

3. **Update compute module** in `terraform/templates/modules/compute/*/main.tf`
   - Add conditional logic for new deployment type

4. **Test end-to-end**
   - Create test issue/form submission
   - Verify workflow execution

### Adding Jira Custom Fields

1. **Add field in Jira admin**
   - Note the field ID (e.g., customfield_10001)

2. **Update webhook mapping** in `docs/JIRA_SETUP.md`
   - Document the field and its mapping

3. **Update GitHub workflow** in `deploy-from-form.yml`
   - Extract the value in `parse-input` job

4. **Pass to Terraform** via terraform.tfvars

## Code Standards

### Terraform Code

- **Version:** Terraform 1.6+
- **Format:** Use `terraform fmt`
- **Validation:** Run `terraform validate` before commit
- **Style Guide:**
  - Use lowercase for resource names
  - Use underscores for variable names
  - Include type and description for all variables
  - Include description for all outputs
  - Use locals for computed values

```hcl
# Good example
variable "enable_nat_gateway" {
  description = "Enable NAT Gateway for outbound connectivity"
  type        = bool
  default     = false
}

output "nat_gateway_id" {
  description = "ID of the NAT Gateway"
  value       = azurerm_nat_gateway.nat[0].id
}
```

### GitHub Actions Workflow

- Use descriptive job names
- Include comments for complex logic
- Use environment variables for configuration
- Mask sensitive output with GitHub secrets
- Add error handling and status checks

```yaml
- name: Parse Input Payload
  id: parse
  run: |
    # Extract and validate input
    PROJECT_NAME=$(echo "$PAYLOAD" | jq -r '.project_name')
    # Add validation
```

### Documentation

- Keep markdown files up-to-date with code changes
- Include examples where applicable
- Document both happy path and error scenarios
- Include troubleshooting sections

## Testing

### Testing Terraform Templates

```bash
cd terraform/templates

# Initialize without backend
terraform init -backend=false

# Validate syntax
terraform validate

# Plan with variables
terraform plan -var-file=terraform.tfvars.example

# Format check
terraform fmt -check -recursive
```

### Testing GitHub Actions Workflow

1. **Create test issue in Jira** (if testing Jira webhook)
   - Add label "deploy"
   - Populate custom fields

2. **Or submit Microsoft Form** (if testing Forms integration)
   - Fill out all required fields

3. **Monitor workflow execution**
   - GitHub Actions → Actions tab
   - Check logs for each job

4. **Verify Azure resources** (if plan/apply runs)
   - Azure Portal → Resource Groups
   - Confirm resources are created

### Testing End-to-End

```bash
# 1. Create test deployment request
# Via Jira or Forms

# 2. Watch workflow execute
# GitHub Actions UI

# 3. Verify provisioning
az resource list --resource-group <resource-group-name>

# 4. Check outputs
terraform output -json
```

## Troubleshooting Development

### Terraform Validation Fails

```bash
# Format first
terraform fmt -recursive

# Then validate
terraform validate

# Check for missing variables
terraform plan -var-file=terraform.tfvars.example
```

### Workflow Fails to Parse Input

1. Check webhook payload format
2. Verify JSON escaping in workflow
3. Test with `jq` locally

```bash
echo "$PAYLOAD" | jq '.'
```

### Azure Resources Not Creating

1. Check Azure credentials in GitHub secrets
2. Verify subscription has available quota
3. Check resource naming (must be unique)
4. Review terraform apply logs in workflow

## Contributing Workflow

1. **Fork the repository** (or create a branch)
2. **Make your changes**
3. **Test locally**
   - Run terraform validate
   - Test workflow if modified
4. **Commit with clear messages**
5. **Push and create pull request**
6. **Address review comments**
7. **Merge after approval**

## Security Best Practices

1. **Never Commit Secrets**
   - Use `.gitignore` for local files
   - Store secrets in GitHub encrypted secrets
   - Use environment variables in workflows

2. **RBAC & Access Control**
   - Use managed identities in Terraform
   - Apply least privilege principle
   - Audit all operations

3. **Data Encryption**
   - Enable encryption at rest in storage
   - Use TLS 1.2+ for transit
   - Rotate keys regularly

4. **Input Validation**
   - Validate all form inputs
   - Sanitize strings in workflow
   - Validate CIDR ranges in Terraform

## Related Documentation

- [Architecture Design](docs/ARCHITECTURE_NEW.md)
- [Jira Setup Guide](docs/JIRA_SETUP.md)
- [Microsoft Forms Setup](docs/MS_FORMS_SETUP.md)
- [Quick Start Guide](QUICKSTART_FORMS.md)
- [Terraform README](terraform/templates/README.md)

---

**Happy Contributing!** 🚀
