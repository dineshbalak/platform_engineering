# Platform Engineering - Form-Driven Infrastructure Provisioning

A form-driven platform for self-service Azure infrastructure provisioning. Developers submit deployment requests via Jira or Microsoft Forms, which trigger GitHub Actions to provision infrastructure via Terraform.

## Features

- **Form-Driven Interface**: Submit deployment requests via Jira issues or Microsoft Forms
- **Webhook Integration**: Automatic GitHub Actions trigger via Jira webhooks
- **Infrastructure as Code**: Terraform templates for Azure resource provisioning
- **Multi-Environment Support**: Dev, Staging, and Production configurations
- **Network Segregation**: VNet, subnet, managed identity, and private endpoint configuration
- **Multi-Compute Options**: App Service, Container Apps, or AKS deployment targets
- **Comprehensive Monitoring**: Application Insights and Log Analytics integration

## Project Structure

```
platform_engineer/
├── .github/
│   └── workflows/                    # GitHub Actions workflows
│       ├── deploy-from-form.yml      # Main orchestration (Jira/Forms → Terraform)
│       └── fetch-modules.yml         # Terraform module management
├── terraform/                        # Infrastructure as Code
│   ├── templates/                    # Base Terraform templates
│   │   ├── main.tf                   # Main configuration
│   │   ├── variables.tf              # Input variables
│   │   ├── outputs.tf                # Output definitions
│   │   ├── locals.tf                 # Computed values
│   │   └── modules/                  # Reusable modules
│   │       ├── networking/           # VNet, Subnets, NSG
│   │       ├── identity/             # Managed Identity
│   │       ├── storage/              # Storage Account
│   │       ├── container-registry/   # Container Registry
│   │       ├── monitoring/           # App Insights, Log Analytics
│   │       └── compute/              # App Service, Container Apps, AKS
│   └── modules-config.yaml           # Module configuration
├── docs/                             # Documentation
│   ├── ARCHITECTURE_NEW.md           # Architecture design
│   ├── JIRA_SETUP.md                 # Jira webhook integration
│   ├── MS_FORMS_SETUP.md             # Microsoft Forms setup
│   ├── INPUT_SOURCES.md              # Input source configuration
│   └── QUICKSTART_FORMS.md           # Quick start guide
├── scripts/                          # Utility scripts
│   └── setup-github-secrets.sh       # GitHub secrets configuration
├── examples/                         # Example configurations
└── docs/                            # Additional documentation
```

## Getting Started

1. **Configure Jira Webhook** (see [JIRA_SETUP.md](docs/JIRA_SETUP.md))
   - Create custom fields for deployment configuration
   - Set up webhook to trigger GitHub Actions on issue creation

2. **Or Setup Microsoft Forms** (see [MS_FORMS_SETUP.md](docs/MS_FORMS_SETUP.md))
   - Create form with deployment questions
   - Configure Power Automate flow to send to GitHub

3. **Configure GitHub Secrets**
   - Run `./scripts/setup-github-secrets.sh`
   - Add Azure credentials and backend configuration

4. **Submit Deployment Request**
   - Create Jira issue with label "deploy" OR submit Microsoft Form
   - Workflow automatically triggers and provisions infrastructure

## Deployment Flow

1. Developer submits form via Jira issue or Microsoft Forms
2. Webhook sends deployment request to GitHub
3. GitHub Actions workflow `deploy-from-form.yml` triggers
4. Input is parsed and validated
5. Terraform templates are generated with configuration values
6. Terraform provisions Azure resources (VNet, compute, storage, monitoring)
7. Deployment status is reported back to Jira/Forms
8. Slack/Email notifications sent to team

## Security & Compliance

- Network segregation with VNets and subnets
- Managed identities for service authentication
- Private endpoints for secure Azure service access
- RBAC configuration for least privilege access
- Encryption at rest and in transit
- All secrets stored in GitHub encrypted secrets
