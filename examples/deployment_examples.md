# Deployment Examples - Platform Engineer

## Example 1: Full-Stack AI Chat Application (Production)

### Use Case
Deploy a complete AI-powered chat application to production with automatic scaling and premium features.

### Form/Jira Configuration

**Jira Issue or Microsoft Forms:**
```
Project Name:          ai-chat-platform
Environment:           production
Deployment Type:       full-stack
Compute Type:          container-apps
VNet CIDR:             10.0.0.0/16
Subnet CIDR:           10.0.1.0/24
Enable Private Endpoints: true
Enable Managed Identity: true
Contact Email:         team@company.com
Cost Center:           engineering
Department:            AI Platform
```

### Generated Terraform Configuration

**terraform.tfvars (Auto-generated):**
```hcl
project_name               = "ai-chat-platform"
environment                = "production"
location                   = "eastus"
deployment_type            = "full-stack"
compute_type               = "container-apps"
vnet_cidr                  = "10.0.0.0/16"
subnet_cidr                = "10.0.1.0/24"
enable_private_endpoints   = true
enable_managed_identity    = true
enable_user_assigned_identity = true
sku_name                   = "Premium"
instance_count             = 3
replica_max                = 10
enable_monitoring          = true
enable_nat_gateway         = true

tags = {
  environment    = "production"
  project        = "ai-chat-platform"
  cost_center    = "engineering"
  department     = "AI Platform"
  created_by     = "platform-engineer"
  deployment_date = timestamp()
}
```

### Estimated Cost
~$250-350/month (production)

---

## Example 2: Backend Microservice (Staging)

### Use Case
Deploy a single backend microservice for staging/testing with manual scaling.

### Form/Jira Configuration

**Jira Issue or Microsoft Forms:**
```
Project Name:          payment-processor
Environment:           staging
Deployment Type:       backend
Compute Type:          app-service
VNet CIDR:             10.0.0.0/16
Subnet CIDR:           10.0.1.0/24
Enable Private Endpoints: false
Enable Managed Identity: true
Contact Email:         payments-team@company.com
Cost Center:           payments
Department:            Backend
```

### Generated Terraform Configuration

**terraform.tfvars (Auto-generated):**
```hcl
project_name               = "payment-processor"
environment                = "staging"
location                   = "westus"
deployment_type            = "backend"
compute_type               = "app-service"
vnet_cidr                  = "10.0.0.0/16"
subnet_cidr                = "10.0.1.0/24"
enable_private_endpoints   = false
enable_managed_identity    = true
enable_user_assigned_identity = false
sku_name                   = "B2"
instance_count             = 1
replica_max                = 3
enable_monitoring          = true
enable_nat_gateway         = false

tags = {
  environment    = "staging"
  project        = "payment-processor"
  cost_center    = "payments"
  department     = "Backend"
  created_by     = "platform-engineer"
}
```

### Estimated Cost
~$20-30/month (staging)

---

## Example 3: Frontend Application (Development)

### Use Case
Deploy a React frontend application for development with minimal cost.

### Form/Jira Configuration

**Jira Issue or Microsoft Forms:**
```
Project Name:          dashboard-ui
Environment:           development
Deployment Type:       frontend
Compute Type:          container-apps
VNet CIDR:             10.0.0.0/16
Subnet CIDR:           10.0.1.0/24
Enable Private Endpoints: false
Enable Managed Identity: false
Contact Email:         frontend-team@company.com
Cost Center:           engineering
Department:            Frontend
```

### Estimated Cost
~$8-12/month (development)

---

## Example 4: AI Agent Service (Production)

### Use Case
Deploy an autonomous AI agent service with high availability and performance features.

### Form/Jira Configuration

**Jira Issue or Microsoft Forms:**
```
Project Name:          ai-orchestrator
Environment:           production
Deployment Type:       agent-ai
Compute Type:          aks
VNet CIDR:             10.0.0.0/16
Subnet CIDR:           10.0.1.0/24
Enable Private Endpoints: true
Enable Managed Identity: true
Contact Email:         ai-team@company.com
Cost Center:           research
Department:            AI Research
```

### Estimated Cost
~$800-1200/month (production)

---

## Creating a Deployment via Jira

### Step 1: Create Issue

```
Project:   Platform Engineering
Type:      Deployment Request
Summary:   Deploy {project-name} to {environment}
Labels:    deploy

Custom Fields:
  Project Name:              my-awesome-app
  Environment:               production
  Deployment Type:           full-stack
  Compute Type:              container-apps
  VNet CIDR:                 10.0.0.0/16
  Subnet CIDR:               10.0.1.0/24
  Enable Private Endpoints:  true
  Enable Managed Identity:   true
```

### Step 2: Webhook Triggered

GitHub automatically receives the webhook and starts the deployment workflow.

### Step 3: Monitor Workflow

1. Go to GitHub Actions tab
2. Find "Deploy Infrastructure from Form/Jira" workflow
3. Click to see detailed logs

### Step 4: Verify Deployment

Jira issue will be updated with:
- Deployment status
- Resource URLs
- Application Insights link
- Azure Portal link

---

## Creating a Deployment via Microsoft Forms

### Step 1: Fill Form

Navigate to the Microsoft Form and complete:
- Project Information section (3 questions)
- Deployment Configuration section (3 questions)
- Network Configuration section (3 questions)
- Security Settings section (2 questions)
- Contact & Approval section (6 questions)

### Step 2: Form Triggers Flow

Power Automate flow automatically:
- Captures form response
- Creates variables
- Posts to GitHub dispatch endpoint
- Sends confirmation email

### Step 3: Workflow Executes

Same as Jira workflow - GitHub Actions automatically runs deployment.

### Step 4: Email Notification

You'll receive email with:
- Deployment status
- Resource details
- Monitoring links

---

## Workflow Execution Details

### GitHub Actions Workflow Execution

```
┌─ parse-input
│  └─ Extract form/Jira values
├─ validate
│  └─ Check configuration
├─ generate-terraform
│  └─ Create terraform.tfvars
├─ validate-terraform
│  └─ Verify Terraform syntax
├─ plan
│  └─ Show what will be created
├─ apply
│  └─ Provision Azure resources
├─ update-jira
│  └─ Report status to Jira
└─ notify
   └─ Send notifications (Slack/Teams/Email)
```

### Terraform Resources Created

For each deployment, the following resources are provisioned:

1. **Networking**
   - Virtual Network
   - Subnets
   - Network Security Groups
   - Route Tables

2. **Identity & Security**
   - Managed Identities
   - RBAC Role Assignments
   - Key Vault (optional)

3. **Storage**
   - Storage Accounts
   - Blob Containers
   - Encryption at rest

4. **Container Management**
   - Azure Container Registry
   - Image repositories
   - Admin credentials

5. **Compute**
   - App Service / Container Apps / AKS
   - Auto-scaling configuration
   - VNet integration

6. **Monitoring**
   - Application Insights
   - Log Analytics Workspace
   - Diagnostic Settings
   - Alert Rules

---

## Common Deployment Patterns

### Production Deployment Checklist

Before deploying to production:
- [ ] Test with staging deployment first
- [ ] Verify all Terraform outputs
- [ ] Confirm Azure resources created
- [ ] Check Application Insights is collecting data
- [ ] Verify network connectivity
- [ ] Test backup and restore
- [ ] Configure alerting rules
- [ ] Document deployment details

### Cost Optimization Tips

- **Dev:** Disable monitoring, use LRS storage, single replica
- **Staging:** Standard configuration, 1-2 replicas
- **Prod:** Premium SKUs, multiple replicas, GRS storage
- Use Container Apps instead of AKS for lower costs
- Evaluate reserved instances for long-term commitments

---

## Troubleshooting

### Webhook Not Triggering

**Jira:**
- Verify automation rule exists
- Check webhook URL is correct
- Confirm issue has type "Deployment Request" and label "deploy"

**Forms:**
- Check Power Automate flow is enabled
- Verify GitHub dispatch endpoint URL
- Check flow run history for errors

### Terraform Plan Fails

```bash
# Test locally
cd terraform/templates
terraform init -backend=false
terraform validate
terraform plan -var-file=terraform.tfvars.example
```

### Resources Not Created

- Check GitHub Actions logs for errors
- Verify Azure credentials in secrets
- Check subscription quota
- Confirm resource group has space

---

See [QUICKSTART.md](../QUICKSTART.md) for getting started.
See [DEPLOYMENT_GUIDE.md](../DEPLOYMENT_GUIDE.md) for detailed procedures.
