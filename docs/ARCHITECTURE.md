# Architecture Overview

## New Form-Driven Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                    DEVELOPER INPUT LAYER                         │
│                                                                  │
│  ┌──────────────────┐        ┌──────────────────────────┐       │
│  │  Jira Issue      │        │  MS Forms                │       │
│  │  Template        │        │  (Power Automate)        │       │
│  │                  │        │                          │       │
│  │ • Deployment     │        │ • Form questions         │       │
│  │   request type   │        │ • Auto-submission        │       │
│  │ • Custom fields  │        │ • Email confirmation     │       │
│  │ • Automation     │        │ • Response tracking      │       │
│  │   rules          │        │                          │       │
│  └────────┬─────────┘        └────────────┬─────────────┘       │
│           │                               │                     │
│           └───────────────┬───────────────┘                     │
│                           │                                     │
└───────────────────────────┼─────────────────────────────────────┘
                            │
                    ┌───────▼────────┐
                    │   Webhook      │
                    │ Repository     │
                    │ Dispatch Event │
                    └───────┬────────┘
                            │
┌───────────────────────────┼─────────────────────────────────────┐
│              GITHUB ACTIONS ORCHESTRATION LAYER                 │
│                                                                  │
│  ┌────────────────────────────────────────────────────────────┐ │
│  │ deploy-from-form.yml Workflow                             │ │
│  │                                                            │ │
│  │ 1. Parse Input (Jira/Forms payload)                       │ │
│  │    └─► Extract project, environment, compute type        │ │
│  │                                                            │ │
│  │ 2. Validate Configuration                                 │ │
│  │    └─► Check naming, allowed values, CIDR ranges         │ │
│  │                                                            │ │
│  │ 3. Generate Terraform Files                               │ │
│  │    └─► Create main.tf, variables.tf, outputs.tf           │ │
│  │                                                            │ │
│  │ 4. Validate Terraform                                     │ │
│  │    └─► terraform init, validate, fmt                      │ │
│  │                                                            │ │
│  │ 5. Plan Terraform                                         │ │
│  │    └─► terraform plan (preview resources)                 │ │
│  │                                                            │ │
│  │ 6. Apply Terraform                                        │ │
│  │    └─► terraform apply (provision infrastructure)         │ │
│  │                                                            │ │
│  │ 7. Extract Outputs                                        │ │
│  │    └─► Resource IDs, URLs, endpoints                      │ │
│  │                                                            │ │
│  │ 8. Update Jira/Forms                                      │ │
│  │    └─► Post deployment results back to request source     │ │
│  │                                                            │ │
│  │ 9. Send Notifications                                     │ │
│  │    └─► Slack, Email, Teams                                │ │
│  └────────────────────────────┬───────────────────────────────┘ │
│                               │                                  │
└───────────────────────────────┼──────────────────────────────────┘
                                │
                    ┌───────────▼──────────┐
                    │  Azure Credentials   │
                    │  (ARM Service       │
                    │   Principal)        │
                    └───────────┬──────────┘
                                │
┌───────────────────────────────┼──────────────────────────────────┐
│              INFRASTRUCTURE PROVISIONING LAYER                   │
│                                                                  │
│                      TERRAFORM (IaC)                             │
│                                                                  │
│  ┌────────────────────────────────────────────────────────────┐ │
│  │ Azure Resources                                            │ │
│  │                                                            │ │
│  │  • Resource Groups                                        │ │
│  │  • Virtual Networks                                       │ │
│  │  • Subnets & Route Tables                                │ │
│  │  • Network Security Groups                                │ │
│  │  • Managed Identities                                     │ │
│  │  • Storage Accounts                                       │ │
│  │  • Container Registry                                     │ │
│  │  • App Service / Container Apps / AKS                     │ │
│  │  • Application Insights                                   │ │
│  │  • Key Vault                                              │ │
│  │  • Private Endpoints (optional)                           │ │
│  │  • NAT Gateways (optional)                                │ │
│  └────────────────────────────────────────────────────────────┘ │
│                                                                  │
└──────────────────────────────────────────────────────────────────┘
                                │
                                ▼
                    ┌─────────────────────┐
                    │  Deployed           │
                    │  Application        │
                    │                     │
                    │  • Container        │
                    │  • API Endpoint     │
                    │  • Frontend URL     │
                    │  • AI Agent Service │
                    └─────────────────────┘
```

## Data Flow

### Jira Flow
```
1. Developer creates Jira issue "Deployment Request"
   ├─ Fill custom fields (project, environment, compute type, etc.)
   └─ Add label "deploy"

2. Jira Automation Rule triggered
   ├─ Validates issue has required fields
   ├─ Sends webhook to GitHub repository/dispatches
   └─ Posts comment: "Deployment initiated"

3. GitHub Actions receives repository_dispatch event
   ├─ Parses Jira payload
   ├─ Runs deploy-from-form.yml workflow
   └─ Provisions infrastructure via Terraform

4. GitHub Actions updates Jira
   ├─ On success: Posts deployment details, resource links
   ├─ On failure: Posts error logs, retry link
   └─ Updates issue status/fields
```

### Microsoft Forms Flow
```
1. Developer fills MS Forms
   ├─ Enter project name, deployment type, environment
   ├─ Configure network/security options
   ├─ Provide contact email
   └─ Submit form

2. Power Automate processes response
   ├─ Reads all form responses
   ├─ Creates variables for each field
   ├─ Sends GitHub repository dispatch
   └─ Sends confirmation email

3. GitHub Actions receives repository_dispatch event
   ├─ Parses Power Automate payload
   ├─ Runs deploy-from-form.yml workflow
   └─ Provisions infrastructure via Terraform

4. GitHub Actions sends status
   ├─ Sends email to responder (from Power Automate connection)
   ├─ Posts to Slack/Teams channel
   └─ Updates GitHub Actions run details
```

## Benefits of Form-Based Approach

### vs. REST API Backend

| Aspect | REST API Backend | Form-Based Approach |
|--------|-----------------|-------------------|
| Complexity | High (FastAPI + services) | Low (GitHub Actions only) |
| Maintenance | Python + dependencies | YAML workflows + Terraform |
| Scalability | Horizontal (scale API) | Native (GitHub Actions scales) |
| Developer UX | Custom portal | Native Jira/Forms interface |
| Authentication | Custom handling | Built-in SSO (Jira/Azure AD) |
| Cost | API server + hosting | Free GitHub Actions quota |
| Time to Deploy | Longer (more code) | Faster (workflows direct) |
| Debugging | API logs + app logs | GitHub Actions logs |
| Approval Workflow | Must build custom | Power Automate built-in |
| Notifications | Must implement | Jira + Power Automate |
| Audit Trail | Custom logging | Jira + GitHub native audit |

## Technology Stack

### Input Layer
- **Jira**: Issue tracking + Automation (webhook trigger)
- **Microsoft Forms**: Form builder + survey tool
- **Power Automate**: Workflow orchestration + API integration

### Orchestration Layer
- **GitHub Actions**: CI/CD + workflow engine
- **GitHub Repository Dispatch**: Webhook trigger for workflows
- **Bash/Python scripts**: Configuration generation

### Infrastructure Layer
- **Terraform**: Infrastructure as Code
- **Azure SDK**: Direct Azure resource management (future)
- **Azure Authentication**: Service Principal / Managed Identity

### Deployment Layer
- **Azure Resources**: VNets, Subnets, App Services, Container Apps, AKS
- **Docker**: Container images (application-level)
- **GitHub Container Registry**: Image storage

## Workflow Execution

### GitHub Actions Workflow Jobs

```mermaid
graph LR
    A[Trigger: Form/Jira] --> B[Parse Input]
    B --> C{Validate}
    C -->|Invalid| D[Fail]
    C -->|Valid| E[Generate Terraform]
    E --> F[Validate TF]
    F --> G{Valid?}
    G -->|No| D
    G -->|Yes| H[Terraform Plan]
    H --> I[Terraform Apply]
    I --> J{Success?}
    J -->|No| D
    J -->|Yes| K[Extract Outputs]
    K --> L[Update Jira/Forms]
    L --> M[Send Notifications]
    M --> N[Complete]
    D --> O[Send Failure Notification]
    O --> N
```

## Security Architecture

### Authentication & Authorization (OIDC Federation)

```
┌────────────────────────────────────────────┐
│     GitHub Actions Workflow Run            │
│                                            │
│  1. GitHub generates OIDC token (JWT)      │
│  2. Token contains:                        │
│     - Repository info                      │
│     - Branch/workflow context              │
│     - GitHub's identity provider signature │
└──────────────────┬─────────────────────────┘
                   │
                   │ (OIDC Token Exchange)
                   ▼
┌────────────────────────────────────────────┐
│  Azure Entra ID (Identity Provider)        │
│                                            │
│  1. Validates GitHub OIDC token            │
│  2. Matches subject to federated           │
│     credential (repo:ORG/REPO:branch)      │
│  3. Exchanges for Azure access token       │
└──────────────────┬─────────────────────────┘
                   │
                   │ (Access Token)
                   ▼
┌────────────────────────────────────────────┐
│  Terraform Azure Provider                  │
│                                            │
│  - Uses access token for authentication    │
│  - No client secret stored/transmitted     │
│  - Token valid only for this workflow run  │
│  - Automatic expiration after run          │
└────────────────────────────────────────────┘
```

**Key Benefits:**
- ✅ No long-lived secrets (client secret not needed)
- ✅ Ephemeral tokens (valid only for workflow run)
- ✅ Automatic token renewal (no rotation)
- ✅ Full Azure audit trail
- ✅ Subject-scoped (branch/environment specific)

**GitHub Secrets (Only 3):**
```
AZURE_CLIENT_ID       # Entra ID app client ID
AZURE_SUBSCRIPTION_ID # Azure subscription ID
AZURE_TENANT_ID       # Azure tenant ID
TERRAFORM_BACKEND_*   # Backend storage configuration
JIRA_TOKEN           # Jira integration (optional)
SLACK_WEBHOOK_URL    # Slack notifications (optional)
```

No AZURE_CLIENT_SECRET needed - OIDC federation handles auth!
│  └─────────────────────────────────┘ │
└──────────────────────────────────────┘
         │
         ▼
    ┌─────────────────────────────────────┐
    │    Azure Authentication             │
    │                                     │
    │  Service Principal (App-only auth)  │
    │  - Tenant ID                        │
    │  - Client ID                        │
    │  - Client Secret                    │
    │                                     │
    │  Permissions (RBAC):                │
    │  - Contributor on subscription      │
    │  - Or scoped to resource groups     │
    └─────────────────────────────────────┘
```

## Deployment Environments

### Environment Protection Rules

```
dev      → Auto-approve, instant deployment
staging  → Auto-approve, instant deployment
prod     → Requires manual approval (GitHub Environments)
```

### GitHub Environments

```yaml
# Production environment requires:
- Manual approval by team member
- Specific branch (main only)
- Environment secrets (prod-specific creds)
- Deployment history tracking
```

## Monitoring & Observability

### Log Sources

1. **Jira Automation Logs**: Issue history, webhook execution
2. **Power Automate Logs**: Flow execution history, errors
3. **GitHub Actions Logs**: Workflow run logs, artifact storage
4. **Azure Monitor**: Application Insights, resource metrics
5. **Slack/Email**: Notifications and alerts

### Dashboard

Recommended: Create dashboard to track:
- Deployment frequency
- Deployment success rate
- Average deployment time
- Failed deployments (by cause)
- Infrastructure cost trends

## Migration from FastAPI Backend

### Files to Remove
- `backend/app/routers/` - No longer needed
- `backend/app/services/` - Logic moved to GitHub Actions
- FastAPI Docker image
- Backend deployment configurations

### Files to Keep/Update
- `terraform/` - Use directly in GitHub Actions
- `.github/workflows/` - Now primary orchestrator
- `docs/` - Update architecture docs
- `scripts/` - Helper scripts for setup

### Benefits

1. **Reduced Complexity**: No Python backend to maintain
2. **Lower Costs**: No server resources needed
3. **Faster Development**: Changes in YAML vs Python
4. **Better Integration**: Native Jira/Forms support
5. **Easier Debugging**: GitHub Actions built-in logging

---

## Next Steps

1. ✅ Review new architecture
2. ✅ Choose input method (Jira or MS Forms or both)
3. ✅ Run `scripts/setup-github-secrets.sh` to configure secrets
4. ✅ Follow setup guides:
   - [Jira Setup](./JIRA_SETUP.md)
   - [MS Forms Setup](./MS_FORMS_SETUP.md)
5. ✅ Test with sample deployment request
6. ✅ Configure monitoring & alerts
7. ✅ Document runbooks for team
