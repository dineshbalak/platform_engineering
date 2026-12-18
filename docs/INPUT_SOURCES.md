# Platform Engineering - Input Forms & Webhooks

## Overview

This document describes how to configure input sources (Jira or MS Forms) to trigger deployment workflows.

## Option 1: Jira Integration

### Jira Automation Setup

1. **Create Custom Issue Type**
   - Name: "Deployment Request"
   - Fields:
     - Project Name (text)
     - Deployment Type (dropdown: full-stack, backend, frontend, agent)
     - Environment (dropdown: dev, staging, prod)
     - Compute Type (dropdown: app-service, container-apps, aks)
     - VNet CIDR (text, default: 10.0.0.0/16)
     - Enable Private Endpoints (checkbox)
     - Enable Managed Identity (checkbox)
     - Repository Name (text)
     - Owner/Team (text)

2. **Create Automation Rule**
   - **Trigger**: Issue created with label "deploy"
   - **Action**: Send webhook to GitHub Actions

3. **Webhook Configuration**
   ```
   URL: https://api.github.com/repos/{owner}/{repo}/dispatches
   Method: POST
   Headers:
     - Authorization: token {GITHUB_TOKEN}
     - Accept: application/vnd.github.v3+json
   Body (JSON):
   {
     "event_type": "jira-deployment-request",
     "client_payload": {
       "jira_key": "{{issue.key}}",
       "project_name": "{{issue.customfield_10001}}",
       "deployment_type": "{{issue.customfield_10002}}",
       "environment": "{{issue.customfield_10003}}",
       "compute_type": "{{issue.customfield_10004}}",
       "vnet_cidr": "{{issue.customfield_10005}}",
       "enable_private_endpoints": "{{issue.customfield_10006}}",
       "enable_managed_identity": "{{issue.customfield_10007}}",
       "repository_name": "{{issue.customfield_10008}}",
       "owner": "{{issue.customfield_10009}}",
       "created_by": "{{issue.reporter.name}}",
       "created_at": "{{now}}"
     }
   }
   ```

### Jira Issue Template Example

```
Title: Deploy my-ai-app to production

Description:
We need to deploy the my-ai-app application to Azure production environment.

Custom Fields:
- Project Name: my-ai-app
- Deployment Type: full-stack
- Environment: prod
- Compute Type: container-apps
- VNet CIDR: 10.0.0.0/16
- Enable Private Endpoints: Yes
- Enable Managed Identity: Yes
- Repository Name: my-ai-app
- Owner: platform-team

Labels: deploy
```

---

## Option 2: Microsoft Forms Integration

### MS Forms Setup

1. **Create Form**
   - Title: "Azure Deployment Request"
   - Description: "Request infrastructure deployment"

2. **Form Questions**

   **Section 1: Project Information**
   - Q1: "Project Name" (Text input)
   - Q2: "Project Description" (Paragraph)
   - Q3: "Owner/Team" (Text input)

   **Section 2: Deployment Configuration**
   - Q4: "Deployment Type" (Choice)
     - Full Stack
     - Backend Only
     - Frontend Only
     - Agent Only
   - Q5: "Environment" (Choice)
     - Development
     - Staging
     - Production
   - Q6: "Compute Type" (Choice)
     - App Service
     - Container Apps
     - AKS

   **Section 3: Network Configuration**
   - Q7: "VNet CIDR Block" (Text, default: 10.0.0.0/16)
   - Q8: "Subnet CIDR Block" (Text, default: 10.0.1.0/24)
   - Q9: "Enable Private Endpoints?" (Choice: Yes/No)
   - Q10: "Enable NAT Gateway?" (Choice: Yes/No)

   **Section 4: Security & Storage**
   - Q11: "Enable Managed Identity?" (Choice: Yes/No)
   - Q12: "Enable Storage Encryption?" (Choice: Yes/No)
   - Q13: "GitHub Repository Name" (Text input)
   - Q14: "GitHub Visibility" (Choice: Private/Public)

   **Section 5: Additional**
   - Q15: "Contact Email" (Email input)
   - Q16: "Cost Center" (Text input)
   - Q17: "Tags" (Text input, comma-separated)

### MS Forms to GitHub Automation

**Using Power Automate:**

1. Create new Cloud Flow → Automated
2. Trigger: "When a new response is submitted" → Select your form
3. Add actions:

```
Action 1: Get response details
  - Form ID: (your form)
  - Response ID: (from trigger)

Action 2: Create variables for each form response
  - Variable: projectName = Question 1 response
  - Variable: deploymentType = Question 4 response
  - etc.

Action 3: Call GitHub API
  - Method: POST
  - URL: https://api.github.com/repos/{owner}/{repo}/dispatches
  - Headers:
      Authorization: Bearer {GITHUB_TOKEN}
      Accept: application/vnd.github.v3+json
  - Body:
      {
        "event_type": "forms-deployment-request",
        "client_payload": {
          "project_name": @{variables('projectName')},
          "deployment_type": @{variables('deploymentType')},
          "environment": @{variables('environment')},
          "compute_type": @{variables('computeType')},
          "vnet_cidr": @{variables('vnetCidr')},
          "subnet_cidr": @{variables('subnetCidr')},
          "enable_private_endpoints": @{variables('enablePE')},
          "enable_managed_identity": @{variables('enableMI')},
          "repository_name": @{variables('repoName')},
          "github_visibility": @{variables('visibility')},
          "contact_email": @{variables('email')},
          "created_at": @{utcNow()}
        }
      }

Action 4: Send confirmation email
  - To: @{outputs('contactEmail')}
  - Subject: Deployment Request Received
  - Body: Your deployment request has been received. Tracking ID: {form_response_id}
```

---

## Integration Flow Diagram

```
┌─────────────────────┐
│  Developer Input    │
│                     │
│ Option 1: Jira      │
│ Option 2: MS Forms  │
│ Option 3: CLI       │
└──────────┬──────────┘
           │
           ▼
┌─────────────────────────────────┐
│ Webhook / Automation            │
│                                 │
│ - Jira → Automation Rule        │
│ - MS Forms → Power Automate     │
│ - CLI → Direct dispatch         │
└──────────┬──────────────────────┘
           │
           ▼
┌─────────────────────────────────────────┐
│ GitHub Repository Dispatch Event        │
│ Event Type: deployment-request          │
│ Payload: Configuration in JSON          │
└──────────┬──────────────────────────────┘
           │
           ▼
┌─────────────────────────────────────────┐
│ GitHub Actions Workflow                 │
│                                         │
│ 1. Parse input payload                 │
│ 2. Validate configuration              │
│ 3. Generate Terraform files            │
│ 4. Run terraform init                  │
│ 5. Run terraform plan                  │
│ 6. Run terraform apply                 │
│ 7. Extract outputs                     │
│ 8. Create deployment record            │
│ 9. Update Jira/Form with status       │
└──────────┬──────────────────────────────┘
           │
           ▼
┌──────────────────────────┐
│ Azure Infrastructure     │
│ (via Terraform)          │
│                          │
│ - Resource Groups        │
│ - VNets & Subnets        │
│ - Managed Identities     │
│ - Storage Accounts       │
│ - Compute Resources      │
│ - etc.                   │
└──────────────────────────┘
```

---

## Input Validation Rules

All inputs must pass these validations:

```yaml
project_name:
  - Required: true
  - Pattern: ^[a-z0-9-]{3,50}$
  - Unique: Check against existing deployments

deployment_type:
  - Required: true
  - Allowed: [full-stack, fastapi-backend, nextjs-frontend, agent-ai]

environment:
  - Required: true
  - Allowed: [dev, staging, prod]

compute_type:
  - Required: true
  - Allowed: [app-service, container-apps, aks]

vnet_cidr:
  - Format: Valid CIDR block (e.g., 10.0.0.0/16)
  - Default: 10.0.0.0/16

subnet_cidr:
  - Format: Valid CIDR block
  - Default: 10.0.1.0/24

github_visibility:
  - Allowed: [private, public]
  - Default: private

contact_email:
  - Format: Valid email address
  - Required: true
```

---

## Configuration File Format

If using CLI or direct file input:

```json
{
  "metadata": {
    "request_id": "JIRA-12345",
    "created_by": "user@company.com",
    "created_at": "2024-01-15T10:30:00Z",
    "source": "jira" | "forms" | "cli"
  },
  "deployment": {
    "project_name": "my-ai-app",
    "description": "Production deployment",
    "deployment_type": "full-stack",
    "environment": "prod",
    "compute_type": "container-apps"
  },
  "network": {
    "vnet_cidr": "10.0.0.0/16",
    "subnet_cidr": "10.0.1.0/24",
    "enable_private_endpoints": true,
    "enable_nat_gateway": false
  },
  "security": {
    "enable_managed_identity": true,
    "enable_encryption": true
  },
  "github": {
    "repository_name": "my-ai-app",
    "visibility": "private",
    "enable_workflows": true
  },
  "contact": {
    "email": "user@company.com",
    "owner": "platform-team",
    "cost_center": "engineering"
  },
  "tags": {
    "Owner": "platform-team",
    "Environment": "prod",
    "Application": "ai-app"
  }
}
```

---

## Testing Inputs

### Test Jira Webhook
```bash
curl -X POST https://api.github.com/repos/{owner}/{repo}/dispatches \
  -H "Authorization: token $GITHUB_TOKEN" \
  -H "Accept: application/vnd.github.v3+json" \
  -d '{
    "event_type": "jira-deployment-request",
    "client_payload": {
      "jira_key": "TEST-123",
      "project_name": "test-project",
      "deployment_type": "full-stack",
      "environment": "dev"
    }
  }'
```

### Test MS Forms (via Power Automate)
1. Manually run the Flow from Flow page
2. Check execution history
3. Verify GitHub dispatch was sent

### Test via curl (Manual)
```bash
curl -X POST https://api.github.com/repos/{owner}/{repo}/dispatches \
  -H "Authorization: token $GITHUB_TOKEN" \
  -H "Accept: application/vnd.github.v3+json" \
  -d @payload.json
```

---

## Security Considerations

1. **Token Management**
   - Store GITHUB_TOKEN in Jira Webhook Auth
   - Store GITHUB_TOKEN in Power Automate connection
   - Use least-privilege service account

2. **Input Validation**
   - Validate all form inputs on GitHub Actions side
   - Reject malformed requests
   - Log all requests

3. **Access Control**
   - Restrict who can submit deployment requests
   - Audit all deployments
   - Require approval for production

4. **Secrets Protection**
   - Never log sensitive values
   - Use GitHub Secrets for credentials
   - Mask outputs in logs
