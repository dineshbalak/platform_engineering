# Azure OIDC Federated Authentication Setup

## Overview

This platform uses **OpenID Connect (OIDC) federation** for secure, passwordless authentication between GitHub Actions and Azure. No long-lived secrets needed!

### Why OIDC Federation?

✅ **No Long-Lived Secrets** - GitHub Actions issues ephemeral tokens  
✅ **Automatic Token Exchange** - Terraform provider handles the exchange  
✅ **Better Audit Trail** - All authentication logged in Azure activity logs  
✅ **Shorter Lifespan** - Tokens valid only for the workflow run  
✅ **No Credential Rotation** - No manual secret management needed  

## How It Works

```
GitHub Actions Workflow
        ↓
   Issues OIDC Token
        ↓
GitHub Token Endpoint
        ↓
   Returns JWT Token
        ↓
Terraform Azure Provider
        ↓
   Exchanges JWT for Access Token
        ↓
Azure Entra ID
        ↓
   Returns Access Token
        ↓
Terraform Deploys Infrastructure
```

## Prerequisites

- Azure CLI (`az` command)
- GitHub CLI (`gh` command) or GitHub web UI access
- Owner/Contributor role on Azure subscription
- Admin access to GitHub repository

## Automated Setup

The easiest way is to run the included setup script:

```bash
chmod +x scripts/setup-github-secrets.sh
./scripts/setup-github-secrets.sh
```

This script:
1. Creates Azure Entra ID app registration
2. Creates federated credentials for GitHub
3. Assigns Azure roles
4. Sets GitHub repository secrets
5. Validates the setup

## Manual Setup with Azure CLI

Follow these steps if you prefer manual control:

### Step 1: Create Azure Entra ID App Registration

```bash
# Create the app
APP_NAME="platform-engineer-github-actions"
APP_ID=$(az ad app create --display-name "$APP_NAME" --query appId -o tsv)
echo "Created app: $APP_ID"

# Create service principal
SP_ID=$(az ad sp create --id $APP_ID --query id -o tsv)
echo "Created service principal: $SP_ID"
```

### Step 2: Assign Azure Role

```bash
# Get your subscription ID
SUBSCRIPTION_ID=$(az account show --query id -o tsv)
TENANT_ID=$(az account show --query tenantId -o tsv)

# Assign Contributor role (adjust as needed)
az role assignment create \
  --assignee $APP_ID \
  --role Contributor \
  --scope /subscriptions/$SUBSCRIPTION_ID

echo "Assigned role. Subscription: $SUBSCRIPTION_ID"
```

### Step 3: Create OIDC Federated Credential

This creates the trust relationship between GitHub and Azure:

```bash
# For main branch deployments
az ad app federated-credential create \
  --id $APP_ID \
  --parameters '{
    "name": "github-main",
    "issuer": "https://token.actions.githubusercontent.com",
    "subject": "repo:YOUR_ORG/platform_engineer:ref:refs/heads/main",
    "audiences": ["api://AzureADTokenExchange"]
  }'

echo "Created federated credential for main branch"

# Optional: For pull request deployments
az ad app federated-credential create \
  --id $APP_ID \
  --parameters '{
    "name": "github-pr",
    "issuer": "https://token.actions.githubusercontent.com",
    "subject": "repo:YOUR_ORG/platform_engineer:pull_request",
    "audiences": ["api://AzureADTokenExchange"]
  }'

echo "Created federated credential for pull requests"
```

**Note:** Replace `YOUR_ORG` with your GitHub organization/username.

### Step 4: Configure GitHub Secrets

Add these secrets to your GitHub repository:
- Settings → Secrets and variables → Actions → New repository secret

```bash
# Get values
APP_ID=$(az ad app list --filter "displayName eq 'platform-engineer-github-actions'" --query [0].appId -o tsv)
SUBSCRIPTION_ID=$(az account show --query id -o tsv)
TENANT_ID=$(az account show --query tenantId -o tsv)

echo "AZURE_CLIENT_ID=$APP_ID"
echo "AZURE_SUBSCRIPTION_ID=$SUBSCRIPTION_ID"
echo "AZURE_TENANT_ID=$TENANT_ID"
```

Add these to GitHub:
- `AZURE_CLIENT_ID` = `$APP_ID`
- `AZURE_SUBSCRIPTION_ID` = `$SUBSCRIPTION_ID`
- `AZURE_TENANT_ID` = `$TENANT_ID`

Also add these infrastructure-specific secrets:
- `TERRAFORM_BACKEND_SA` = Your storage account name for Terraform state
- `TERRAFORM_BACKEND_CONTAINER` = Container name (e.g., `tfstate`)
- `AZURE_RESOURCE_GROUP` = Resource group containing the backend storage

## Verification

### Test the Workflow Manually

```bash
# Trigger workflow via GitHub CLI
gh workflow run deploy-from-form.yml \
  -f project_name="test-project" \
  -f deployment_type="full-stack" \
  -f environment="dev" \
  -f compute_type="container-apps"

# Watch the run
gh run list --workflow deploy-from-form.yml
```

Or via GitHub web UI: Actions → Deploy Infrastructure from Form/Jira → Run workflow

### Check Azure Activity Logs

Verify authentication is working via Azure:

```bash
# Check for successful token exchanges
az monitor activity-log list \
  --resource-group YOUR_RESOURCE_GROUP \
  --filter "eventName.value eq 'CreateOrUpdateFederatedIdentityCredential'" \
  --query '[0:3].{eventName: eventName.value, principalName: caller}' \
  -o table
```

## Scoped Down Permissions (Optional)

Instead of `Contributor`, you can use a more restrictive role:

```bash
# For Container Apps deployments only
az role assignment create \
  --assignee $APP_ID \
  --role "Contributor" \
  --scope /subscriptions/$SUBSCRIPTION_ID/resourceGroups/YOUR_RG
```

Or create a custom role with exactly the permissions needed.

## Revoking Access

If you need to revoke GitHub Actions access:

```bash
# Delete the federated credential
az ad app federated-credential delete \
  --id $APP_ID \
  --federated-credential-id "github-main"

# Or delete the entire app
az ad app delete --id $APP_ID
```

## Troubleshooting

### "Invalid audience" Error

**Error:** `"error": "invalid_audience"`

**Cause:** Audience in federated credential doesn't match `api://AzureADTokenExchange`

**Fix:** Recreate federated credential with correct audience value

### "Subject claim mismatch" Error

**Error:** `"subject": "Subject claim mismatch"`

**Cause:** GitHub branch/workflow context doesn't match the subject in federated credential

**Fix:** Verify the subject matches your GitHub repo path:
- `repo:OWNER/REPO:ref:refs/heads/BRANCH` for branch workflows
- `repo:OWNER/REPO:pull_request` for PR workflows

### Token Exchange Fails in Workflow

**Error:** `Failed to get OIDC token from GitHub`

**Cause:** 
1. Workflow missing `permissions: id-token: write`
2. GitHub Actions OIDC provider not enabled in repo

**Fix:**
1. Check `.github/workflows/deploy-from-form.yml` has permissions section:
```yaml
permissions:
  id-token: write
  contents: read
```

2. In GitHub repo Settings → Actions → General, ensure "Allow GitHub Actions to create and approve pull requests" is enabled

### Terraform "Access Denied" Error

**Error:** `"statusCode": 403, "statusMessage": "Forbidden"`

**Cause:** Service principal doesn't have required permissions in Azure

**Fix:**
```bash
# Verify role assignment
az role assignment list --assignee $APP_ID

# If missing, add Contributor role
az role assignment create \
  --assignee $APP_ID \
  --role Contributor \
  --scope /subscriptions/$SUBSCRIPTION_ID
```

## Multiple Environments

For separate staging/prod environments with different subscriptions:

```bash
# Create separate apps
az ad app create --display-name "platform-engineer-dev"
az ad app create --display-name "platform-engineer-prod"

# Create federated credentials for each
az ad app federated-credential create \
  --id $DEV_APP_ID \
  --parameters '{"name": "github", "issuer": "https://token.actions.githubusercontent.com", "subject": "repo:ORG/REPO:environment:dev", "audiences": ["api://AzureADTokenExchange"]}'

az ad app federated-credential create \
  --id $PROD_APP_ID \
  --parameters '{"name": "github", "issuer": "https://token.actions.githubusercontent.com", "subject": "repo:ORG/REPO:environment:prod", "audiences": ["api://AzureADTokenExchange"]}'
```

Then in workflow, use environment secrets to dynamically select the correct client ID.

## Security Best Practices

1. **Least Privilege** - Use scoped role assignments or custom roles
2. **Branch Protection** - Require reviews for production workflows
3. **Audit Logging** - Regularly review Azure activity logs
4. **Token Rotation** - No manual rotation needed, OIDC provides new token per run
5. **Federated Credential Scope** - Keep subjects specific (branch-limited, not `*`)

## References

- [GitHub Actions OIDC Provider Documentation](https://docs.github.com/en/actions/deployment/security-hardening-your-deployments/about-security-hardening-with-openid-connect)
- [Azure Terraform Provider OIDC Configuration](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/guides/managed_service_identity)
- [Azure Workload Identity Federation Docs](https://learn.microsoft.com/en-us/azure/active-directory/workload-identities/workload-identity-federation-create-trust)
