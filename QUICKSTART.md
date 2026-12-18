# Platform Engineer - Quick Start Guide

## Overview

Platform Engineer is a **form-driven infrastructure provisioning system** that enables self-service Azure deployment through:
- Jira or Microsoft Forms for input collection
- GitHub Actions for orchestration (no backend service)
- Terraform for infrastructure provisioning
- Automatic resource deployment to Azure

**No backend service to run locally.** Everything is serverless via GitHub Actions!

## Prerequisites

### Required
- GitHub account with repository access
- Azure subscription with Owner or Contributor role

### Optional
- Terraform 1.6+ (for local template testing)
- Azure CLI (for manual verification, required for OIDC setup)
- Git (for repository management)

## Setup Steps

### Step 1: Fork/Clone Repository

```bash
git clone <repository-url>
cd platform_engineer
```

### Step 2: Configure GitHub Secrets with Azure OIDC

This uses **OpenID Connect (OIDC) federation** - secure, no long-lived secrets needed!

#### Option A: Automated Setup (Recommended)

```bash
chmod +x scripts/setup-github-secrets.sh
./scripts/setup-github-secrets.sh
```

This script:
1. Creates Azure Entra ID app registration
2. Sets up OIDC trust with GitHub
3. Adds role assignments
4. Configures GitHub secrets

#### Option B: Manual Setup with Azure CLI

**1. Create Azure Entra ID App Registration:**

```bash
# Create app
APP_ID=$(az ad app create --display-name "platform-engineer-github-actions" --query appId -o tsv)

# Create service principal
az ad sp create --id $APP_ID

# Get subscription ID and assign Contributor role
SUBSCRIPTION_ID=$(az account show --query id -o tsv)
az role assignment create \
  --assignee $APP_ID \
  --role Contributor \
  --scope /subscriptions/$SUBSCRIPTION_ID
```

**2. Create OIDC Federated Credential:**

```bash
az ad app federated-credential create \
  --id $APP_ID \
  --parameters '{
    "name": "github-actions",
    "issuer": "https://token.actions.githubusercontent.com",
    "subject": "repo:YOUR_ORG/platform_engineer:ref:refs/heads/main",
    "audiences": ["api://AzureADTokenExchange"]
  }'
```

**3. Configure GitHub Secrets:**

Add these 3 secrets to your GitHub repository (Settings → Secrets and variables → Actions):

```
AZURE_CLIENT_ID        = $APP_ID (from above)
AZURE_TENANT_ID        = $(az account show --query tenantId -o tsv)
AZURE_SUBSCRIPTION_ID  = $SUBSCRIPTION_ID (from above)
TERRAFORM_BACKEND_SA   = your-storage-account
TERRAFORM_BACKEND_CONTAINER = tfstate
AZURE_RESOURCE_GROUP   = your-resource-group
```

No client secret needed - OIDC handles authentication!

### Step 3: Validate Terraform Templates (Optional)

To test templates locally without applying:

```bash
cd terraform/templates

# Initialize without backend
terraform init -backend=false

# Validate syntax
terraform validate

# Check formatting
terraform fmt -recursive

# Test plan with example variables
terraform plan -var-file=terraform.tfvars.example
```

### Step 4: Set Up Input Source

Choose **one** of the following:

#### Option A: Jira Webhook (Recommended for enterprises)

1. Follow [JIRA_SETUP.md](docs/JIRA_SETUP.md) to:
   - Create custom fields in Jira
   - Set up webhook automation
   - Test with sample deployment request

#### Option B: Microsoft Forms (For Microsoft 365 users)

1. Follow [MS_FORMS_SETUP.md](docs/MS_FORMS_SETUP.md) to:
   - Create Microsoft Form with questions
   - Configure Power Automate flow
   - Test with sample submission

## Your First Deployment

### Via Jira

1. **Create Jira Issue**
   - Type: "Deployment Request"
   - Label: "deploy"
   - Fill custom fields:
     - Project Name: `my-first-app`
     - Environment: `dev`
     - Deployment Type: `full-stack`
     - Compute Type: `app-service`

2. **Monitor Workflow**
   - Go to GitHub Actions tab
   - Watch `Deploy Infrastructure from Form/Jira` workflow
   - Check logs for each job

3. **Verify Deployment**
   - Azure Portal → Resource Groups
   - Find resource group: `my-first-app-dev`
   - Confirm resources created

4. **Get Deployment Info**
   - Jira issue updated with deployment status
   - Check Terraform outputs for endpoints

### Via Microsoft Forms

1. **Fill Out Form**
   - Submit Microsoft Form with deployment details
   - Receive confirmation email

2. **Monitor Workflow**
   - GitHub Actions automatically triggered
   - Watch progress in Actions tab

3. **Verify Deployment**
   - Check Azure Portal for new resources
   - Review status in Teams/Slack notification

## Understanding Deployment Types

### Full Stack
- **Compute:** Both frontend and backend containers
- **Use Case:** Complete AI applications
- **Resources:** Container Apps environment, frontend & backend apps

### Backend Only
- **Compute:** Backend service only
- **Use Case:** Microservices, APIs
- **Resources:** Container Apps environment, backend app

### Frontend Only
- **Compute:** Frontend service only
- **Use Case:** Static/React applications
- **Resources:** Container Apps environment, frontend app

### Agent AI
- **Compute:** AI agent backend only
- **Use Case:** Autonomous agents, AI services
- **Resources:** Container Apps environment, backend app

## Compute Type Options

### App Service
- **Best for:** Simple web apps, microservices
- **Scalability:** Manual or schedule-based
- **Cost:** Lower for dev/staging
- **Management:** Simpler, managed by Azure

### Container Apps
- **Best for:** Containerized microservices
- **Scalability:** Auto-scaling based on demand
- **Cost:** Pay-per-request
- **Management:** Serverless container orchestration

### AKS
- **Best for:** Production, complex deployments
- **Scalability:** Full Kubernetes control
- **Cost:** Higher, requires more management
- **Management:** Full Kubernetes cluster

## Environment Configuration

### Dev
- Smaller SKUs for cost savings
- Minimal replicas (1-3)
- Shorter log retention (30 days)
- No backup policies

### Staging
- Standard SKUs
- Moderate replicas (max 5)
- Standard retention (60 days)
- Optional backups

### Production
- Premium SKUs
- Max replicas (10-20)
- Long retention (90 days)
- Backup policies enabled
- Geo-redundant storage (GRS)

## Customization

### Add Custom Terraform Variables

Edit [terraform/templates/variables.tf](terraform/templates/variables.tf):

```hcl
variable "my_custom_variable" {
  description = "Description of my variable"
  type        = string
  default     = "default-value"
}
```

Update [.github/workflows/deploy-from-form.yml](.github/workflows/deploy-from-form.yml):

```yaml
- name: Extract Custom Variable
  id: parse
  run: |
    MY_VAR=$(echo "$PAYLOAD" | jq -r '.my_custom_variable // "default"')
    echo "my_custom_variable=$MY_VAR" >> $GITHUB_OUTPUT
```

### Add New Terraform Module

1. Create module directory:
   ```bash
   mkdir -p terraform/templates/modules/my-module
   cd terraform/templates/modules/my-module
   touch {main.tf,variables.tf,outputs.tf}
   ```

2. Reference in [main.tf](terraform/templates/main.tf):
   ```hcl
   module "my_module" {
     source = "./modules/my-module"
     # Variables...
   }
   ```

## Troubleshooting

### Workflow Fails: "Parse Input Failed"
- Check webhook payload format
- Verify custom fields exist in Jira/Form
- Check workflow logs for JSON errors
- Validate `jq` commands in workflow

### Terraform Init Fails
- Check storage account name is unique
- Verify Azure credentials in secrets
- Check subscription quota
- Run `terraform init -backend=false` locally to test

### Azure Resource Creation Fails
- Check Azure credentials have correct permissions
- Verify subscription has quota available
- Review terraform apply logs in workflow
- Confirm resource naming (must be globally unique for storage)

### Webhook Not Triggering
**Jira:** Verify webhook URL in automation rule
**Forms:** Check Power Automate flow status and runs

## Next Steps

1. **Customize Configuration**
   - Review [terraform/templates/variables.tf](terraform/templates/variables.tf)
   - Update defaults as needed

2. **Set Up Monitoring**
   - Configure Slack/Teams notifications in workflow
   - Set up Azure alerts for resources

3. **Enable Advanced Features**
   - Add private endpoints for security
   - Configure NAT Gateway for outbound connections
   - Set up VNET integration

4. **Production Readiness**
   - Enable geo-redundant storage (GRS)
   - Configure backup policies
   - Set up disaster recovery
   - Implement cost controls

## Security Checklist

- [ ] All GitHub secrets configured
- [ ] Azure credentials stored securely
- [ ] RBAC roles follow least privilege
- [ ] Network security groups configured
- [ ] Private endpoints enabled for sensitive services
- [ ] Encryption at rest enabled
- [ ] HTTPS enforced
- [ ] Managed identities configured

## Related Documentation

- [JIRA Setup Guide](docs/JIRA_SETUP.md) - Configure Jira webhook
- [Microsoft Forms Setup](docs/MS_FORMS_SETUP.md) - Configure Forms + Power Automate
- [Architecture Design](docs/ARCHITECTURE_NEW.md) - System design and flow
- [Terraform Templates](terraform/templates/README.md) - Detailed template reference
- [Contributing Guide](CONTRIBUTING.md) - For developers

## Getting Help

- Check workflow logs in GitHub Actions
- Review Terraform error messages
- See [docs/](docs/) for detailed guides
- Check [examples/](examples/) for sample configurations

---

**Ready to deploy?** Start with [Step 4](#step-4-set-up-input-source)!
