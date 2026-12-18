# Deployment Guide - Platform Engineer

## Overview

Platform Engineer enables self-service infrastructure deployment through a **form-driven, serverless architecture** using Jira or Microsoft Forms as the input interface and GitHub Actions as the orchestration engine.

## Deployment Models

### Single Deployment (Dev/Test)

```
Developer → Jira/Form → GitHub Actions → Terraform → Azure Resources
                (webhook)     (orchestrate)   (provision)
```

1. Developer submits deployment request
2. Webhook triggers GitHub Actions workflow
3. Workflow parses input and generates Terraform variables
4. Terraform provisions infrastructure
5. Status reported back to developer

### Multi-Environment (Dev/Staging/Prod)

```
Jira/Form Submission
    ↓
Parse & Validate (Dev Config)
    ↓
Generate Terraform (Dev Infrastructure)
    ↓
Apply to Dev Environment
    ↓
(Manual Approval)
    ↓
Promote to Staging
    ↓
(Manual Approval)
    ↓
Promote to Production
```

## Deployment Workflow

### Phase 1: Input Collection (Jira or Forms)

**Via Jira:**
- Developer creates issue with type "Deployment Request"
- Adds label "deploy"
- Fills custom fields with configuration
- Webhook automatically sends to GitHub

**Via Microsoft Forms:**
- Developer fills out online form
- Power Automate flow captures response
- Automatically posts to GitHub dispatch endpoint

### Phase 2: Validation & Parsing

GitHub Actions workflow `deploy-from-form.yml` starts:

```yaml
1. parse-input
   - Extract values from webhook payload
   - Normalize and validate inputs
   - Output parsed variables
   
2. validate
   - Check required fields
   - Validate email/CIDR formats
   - Verify environment configuration
```

### Phase 3: Infrastructure Code Generation

```yaml
3. generate-terraform
   - Copy templates from terraform/templates/
   - Create terraform.tfvars from parsed input
   - Generate backend configuration
   
4. validate-terraform
   - Run terraform validate
   - Check syntax correctness
   - Verify module references
```

### Phase 4: Infrastructure Provisioning

```yaml
5. plan
   - Run terraform plan
   - Show what will be created/changed
   - Save plan file for apply step
   
6. apply
   - Execute terraform apply
   - Provision Azure resources
   - Output resource IDs and endpoints
```

### Phase 5: Status Reporting

```yaml
7. update-jira
   - Post status back to Jira issue
   - Include resource URLs
   - Provide deployment details
   
8. notify
   - Send Slack/Teams notification (optional)
   - Email notification (optional)
   - CI/CD status update
```

## Resource Provisioning

### Network Infrastructure

Automatically created for each deployment:

- **Virtual Network** (default: 10.0.0.0/16)
- **Application Subnet** (default: 10.0.1.0/24)
- **Network Security Group** with rules:
  - HTTP (port 80) - inbound allowed
  - HTTPS (port 443) - inbound allowed
  - All outbound - allowed
- **Private Endpoints Subnet** (optional, for sensitive services)
- **NAT Gateway** (optional, for static outbound IP)
- **Route Table** for traffic management

### Identity & Security

- **System-Assigned Managed Identity** on compute resources
- **User-Assigned Managed Identity** (optional)
- **RBAC** for Container Registry access
- **Key Vault** support (future enhancement)

### Storage

- **Storage Account** with:
  - Blob containers (app-data, backups, logs)
  - Encryption at rest
  - HTTPS-only access
  - Optional private endpoints
  - Environment-based redundancy:
    - Dev/Staging: LRS (Locally Redundant)
    - Prod: GRS (Geo-Redundant)

### Compute Resources

**Option 1: App Service**
- App Service Plan (B2 dev, P1v2 prod)
- Linux Web App
- Container support via Docker
- VNet integration
- Auto-scaling (optional)

**Option 2: Container Apps**
- Container Apps Environment
- Frontend Container App (conditional on deployment type)
- Backend Container App (conditional on deployment type)
- Auto-scaling based on concurrent requests
- HTTP/HTTPS ingress

**Option 3: AKS (Kubernetes)**
- AKS Cluster (1 node dev, 3+ nodes prod)
- Azure CNI networking
- Auto-scaling enabled
- OMS Agent for monitoring
- Container Registry integration

### Monitoring & Logging

- **Application Insights** for telemetry
- **Log Analytics Workspace** for centralized logs
- **Diagnostic Settings** for resource monitoring
- **Alert Rules** for critical metrics (e.g., failure rate > 5%)
- Environment-based retention:
  - Dev: 30 days (monitoring optional)
  - Staging: 60 days
  - Prod: 90 days

### Container Registry

- **Azure Container Registry** for image storage
- SKU based on environment:
  - Dev/Staging: Standard
  - Prod: Premium
- Admin credentials for push/pull
- Private endpoint support

## Deployment Configuration

### From Jira Custom Fields

```
Jira Custom Field → Terraform Variable Mapping

customfield_10001: Project Name
customfield_10002: Deployment Type (full-stack|backend|frontend|agent)
customfield_10003: Environment (dev|staging|prod)
customfield_10004: Compute Type (app-service|container-apps|aks)
customfield_10005: VNet CIDR (10.0.0.0/16)
customfield_10006: Subnet CIDR (10.0.1.0/24)
customfield_10007: Enable Private Endpoints (true|false)
customfield_10008: Enable Managed Identity (true|false)
```

### From Microsoft Forms

```
Form Question → Terraform Variable Mapping

Q1. Project Name
Q2. Deployment Type
Q3. Environment
Q4. Compute Type
Q5. VNet Configuration
Q6. Enable Security Features
Q7-17. Additional Configuration
```

## Cost Estimation

### Dev Environment (Monthly)
- App Service (B2): $13
- Storage Account: $5
- Container Registry (Standard): $5
- Log Analytics (1GB/day): $3
- **Total: ~$26/month**

### Prod Environment (Monthly)
- App Service (P1v2): $120
- Storage Account (GRS): $20
- Container Registry (Premium): $30
- Log Analytics (100GB/day): $30
- Bandwidth + transactions: $10+
- **Total: ~$210/month**

### Cost Optimization Tips
- Use Container Apps instead of AKS for lower costs
- Dev: Disable monitoring, use LRS storage
- Staging: Standard configuration
- Prod: Use reserved instances for long-term commitments

## Troubleshooting

### Deployment Fails at Parse Input

**Symptom:** Workflow fails immediately after trigger

**Solutions:**
1. Verify webhook payload format
2. Check custom field IDs match workflow
3. Validate JSON escaping in automation rule
4. Test manually with GitHub `workflow_dispatch`

### Terraform Validation Fails

**Symptom:** "terraform validate" fails with syntax errors

**Solutions:**
1. Check terraform.tfvars syntax: `terraform fmt terraform.tfvars`
2. Validate locally: `terraform init -backend=false && terraform validate`
3. Check module paths: `ls terraform/templates/modules/`
4. Verify all required variables are set

### Azure Resource Creation Fails

**Symptom:** terraform apply fails with Azure API errors

**Solutions:**
1. Check Azure credentials in GitHub secrets
2. Verify subscription has adequate quota
3. Confirm resource group exists
4. Check uniqueness of storage account name (must be globally unique)
5. Review Azure Activity Log for detailed errors

### Webhook Not Triggering

**Symptom:** Deployment request submitted but workflow doesn't start

**Solutions:**
- **Jira:** Verify webhook URL in automation rule is correct
- **Jira:** Confirm issue type and label match automation trigger
- **Forms:** Check Power Automate flow run history
- **Forms:** Verify GitHub dispatch endpoint URL
- **GitHub:** Check that repository_dispatch event type is enabled

### Status Not Updated in Jira

**Symptom:** Deployment completes but Jira issue not updated

**Solutions:**
1. Check Jira API token in GitHub secrets
2. Verify workflow has `update-jira` job enabled
3. Check Jira API URL configuration
4. Review GitHub Actions logs for API errors

## Monitoring Deployments

### GitHub Actions

```bash
# Watch workflow execution
# 1. Go to GitHub repository
# 2. Click "Actions" tab
# 3. Find "Deploy Infrastructure from Form/Jira" workflow
# 4. Click to see detailed logs
```

### Azure Portal

```bash
# Verify resources created
# 1. Go to Azure Portal
# 2. Search for resource group: {project_name}-{environment}
# 3. Review resources in group
# 4. Check Application Insights for logs
```

### Command Line

```bash
# List resources in resource group
az resource list --resource-group <resource-group-name> -o table

# Get deployment outputs
cd terraform && terraform output -json

# Monitor logs
az monitor log-analytics query \
  --workspace /subscriptions/{sub-id}/resourcegroups/{rg}/providers/microsoft.operationalinsights/workspaces/{ws}
```

## Post-Deployment Tasks

### Verify Connectivity

```bash
# Test endpoints
curl https://<frontend-endpoint>/health
curl https://<backend-endpoint>/health

# Verify network connectivity
az network watcher test-connectivity \
  --source-resource <resource-id> \
  --destination-address <destination-ip>
```

### Configure Application

1. Deploy application code to Container Registry
2. Configure environment variables
3. Set up database connections
4. Configure monitoring and logging

### Set Up Custom Domain

```bash
# For App Service
az webapp config hostname add \
  --resource-group <resource-group> \
  --webapp-name <app-name> \
  --hostname <custom-domain>
```

### Enable Auto-Scaling

- Container Apps: Auto-configured (request-based)
- App Service: Configure in Azure Portal
- AKS: Cluster autoscaler enabled by default

## Cleanup

### Delete Deployment

```bash
# Via GitHub Actions workflow (manual dispatch)
# Or destroy via Terraform:
terraform destroy

# Or via Azure CLI
az group delete --name {project_name}-{environment}
```

### Cost Cleanup
- Delete unused storage accounts
- Remove old Container Registry images
- Delete unused private endpoints
- Clean up Log Analytics retention

## Advanced Configuration

### Enable Private Endpoints

Set in form/Jira:
- `enable_private_endpoints: true`

Creates private endpoints for:
- Storage Account
- Container Registry
- Application Insights

Requires manual DNS zone configuration.

### Enable NAT Gateway

Set in form/Jira:
- `enable_nat_gateway: true`

Provides:
- Static outbound IP
- Better connectivity for external APIs
- Improved security posture

### Multi-Region Deployment

Current implementation: Single region (configurable via `location` variable)

Future enhancement: Multi-region support with traffic manager.

## Related Documentation

- [JIRA_SETUP.md](docs/JIRA_SETUP.md) - Webhook configuration
- [MS_FORMS_SETUP.md](docs/MS_FORMS_SETUP.md) - Forms integration
- [Terraform Templates](terraform/templates/README.md) - Module reference
- [Architecture Design](docs/ARCHITECTURE_NEW.md) - System design
