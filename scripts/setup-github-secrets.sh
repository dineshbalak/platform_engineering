#!/bin/bash

# setup-github-secrets.sh
# Script to configure GitHub secrets for platform engineering automation with Azure OIDC federation
# Uses secure OIDC token exchange instead of long-lived client secrets

set -e

REPO=${1:-$(git config --get remote.origin.url | sed 's/.*\/\(.*\)\.git/\1/')}
OWNER=${2:-$(gh api user --jq .login)}
FULL_REPO="$OWNER/$REPO"

echo "📋 Setting up GitHub Secrets for $FULL_REPO (Azure OIDC Federation)"
echo ""

# Check prerequisites
echo "Checking prerequisites..."
command -v az &> /dev/null || { echo "❌ Azure CLI not found. Please install: https://learn.microsoft.com/cli/azure"; exit 1; }
command -v gh &> /dev/null || { echo "❌ GitHub CLI not found. Please install: https://cli.github.com"; exit 1; }
echo "✅ Prerequisites met"
echo ""

# Get Azure context
echo "Getting Azure subscription info..."
SUBSCRIPTION_ID=$(az account show --query id -o tsv)
TENANT_ID=$(az account show --query tenantId -o tsv)

if [ -z "$SUBSCRIPTION_ID" ]; then
  echo "❌ Not logged into Azure. Run: az login"
  exit 1
fi

echo "✅ Using subscription: $SUBSCRIPTION_ID"
echo "✅ Tenant: $TENANT_ID"
echo ""

# Get GitHub repo info
GITHUB_REPO_URL=$(git config --get remote.origin.url)
GITHUB_BRANCH="main"  # Default branch - can be overridden

# Offer setup options
echo "Choose setup method:"
echo "1) Automated (recommended) - Create Entra ID app and federated credentials"
echo "2) Manual - I'll create the app and provide instructions"
read -p "Enter choice (1 or 2): " SETUP_METHOD

echo ""

if [ "$SETUP_METHOD" = "1" ]; then
  # Automated Setup
  echo "Starting automated Azure Entra ID setup..."
  echo ""
  
  APP_NAME="platform-engineer-github-actions"
  
  # Check if app already exists
  EXISTING_APP=$(az ad app list --filter "displayName eq '$APP_NAME'" --query "[0].appId" -o tsv 2>/dev/null || echo "")
  
  if [ ! -z "$EXISTING_APP" ] && [ "$EXISTING_APP" != "None" ]; then
    echo "⚠️  App '$APP_NAME' already exists: $EXISTING_APP"
    read -p "Use existing app? (y/n): " USE_EXISTING
    if [ "$USE_EXISTING" = "y" ]; then
      APP_ID=$EXISTING_APP
    else
      read -p "Enter new app name: " APP_NAME
      APP_ID=$(az ad app create --display-name "$APP_NAME" --query appId -o tsv)
      echo "✅ Created new app: $APP_ID"
    fi
  else
    # Create new app
    echo "Creating Azure Entra ID app registration..."
    APP_ID=$(az ad app create --display-name "$APP_NAME" --query appId -o tsv)
    echo "✅ Created app: $APP_ID"
  fi
  
  # Create service principal if needed
  echo "Setting up service principal..."
  SP_EXISTS=$(az ad sp list --filter "appId eq '$APP_ID'" --query "[0].id" -o tsv 2>/dev/null || echo "")
  if [ -z "$SP_EXISTS" ] || [ "$SP_EXISTS" = "None" ]; then
    az ad sp create --id $APP_ID > /dev/null
    echo "✅ Created service principal"
  else
    echo "✅ Service principal already exists"
  fi
  
  # Assign Contributor role
  echo "Assigning Contributor role..."
  az role assignment create \
    --assignee $APP_ID \
    --role Contributor \
    --scope /subscriptions/$SUBSCRIPTION_ID > /dev/null 2>&1 || echo "⚠️  Role assignment may already exist"
  echo "✅ Role assigned"
  
  # Create federated credential
  echo "Creating OIDC federated credential..."
  CRED_NAME="github-main"
  
  # Check if credential exists
  EXISTING_CRED=$(az ad app federated-credential list --id $APP_ID --query "[?name=='$CRED_NAME'].name" -o tsv 2>/dev/null || echo "")
  
  if [ ! -z "$EXISTING_CRED" ]; then
    echo "⚠️  Federated credential '$CRED_NAME' already exists"
    read -p "Delete and recreate? (y/n): " RECREATE
    if [ "$RECREATE" = "y" ]; then
      az ad app federated-credential delete --id $APP_ID --federated-credential-id $CRED_NAME
    fi
  fi
  
  # Create the federated credential
  az ad app federated-credential create \
    --id $APP_ID \
    --parameters "{
      \"name\": \"$CRED_NAME\",
      \"issuer\": \"https://token.actions.githubusercontent.com\",
      \"subject\": \"repo:$FULL_REPO:ref:refs/heads/$GITHUB_BRANCH\",
      \"audiences\": [\"api://AzureADTokenExchange\"]
    }" > /dev/null
  echo "✅ Federated credential created"
  echo "   Subject: repo:$FULL_REPO:ref:refs/heads/$GITHUB_BRANCH"
  
  echo ""
  
elif [ "$SETUP_METHOD" = "2" ]; then
  # Manual setup - ask user for app ID
  echo "Manual setup mode"
  echo ""
  echo "Please complete these steps in Azure:"
  echo "1. Create Azure Entra ID app registration"
  echo "2. Create service principal"
  echo "3. Assign Contributor role"
  echo "4. Create OIDC federated credential"
  echo ""
  echo "Then provide the app ID:"
  read -p "Enter Azure Entra ID app ID (client ID): " APP_ID
  echo ""
  
else
  echo "❌ Invalid choice"
  exit 1
fi

# Store Azure OIDC secrets (NO CLIENT SECRET!)
echo "Storing GitHub secrets (OIDC-based, no client secret)..."
echo ""

gh secret set AZURE_CLIENT_ID --body "$APP_ID" --repo "$FULL_REPO"
echo "✅ Set AZURE_CLIENT_ID"

gh secret set AZURE_TENANT_ID --body "$TENANT_ID" --repo "$FULL_REPO"
echo "✅ Set AZURE_TENANT_ID"

gh secret set AZURE_SUBSCRIPTION_ID --body "$SUBSCRIPTION_ID" --repo "$FULL_REPO"
echo "✅ Set AZURE_SUBSCRIPTION_ID"

echo ""

# Terraform backend configuration
echo "Terraform Backend Configuration"
read -p "Enter Azure Resource Group name: " RESOURCE_GROUP
read -p "Enter Terraform backend Storage Account name: " TERRAFORM_BACKEND_SA
read -p "Enter Terraform backend Container name (default: tfstate): " TERRAFORM_BACKEND_CONTAINER
TERRAFORM_BACKEND_CONTAINER=${TERRAFORM_BACKEND_CONTAINER:-tfstate}

gh secret set AZURE_RESOURCE_GROUP --body "$RESOURCE_GROUP" --repo "$FULL_REPO"
echo "✅ Set AZURE_RESOURCE_GROUP"

gh secret set TERRAFORM_BACKEND_SA --body "$TERRAFORM_BACKEND_SA" --repo "$FULL_REPO"
echo "✅ Set TERRAFORM_BACKEND_SA"

gh secret set TERRAFORM_BACKEND_CONTAINER --body "$TERRAFORM_BACKEND_CONTAINER" --repo "$FULL_REPO"
echo "✅ Set TERRAFORM_BACKEND_CONTAINER"

echo ""

# Optional: Jira Configuration
echo "Configuring Jira (optional)..."
read -p "Do you want to configure Jira integration? (y/n): " JIRA_SETUP

if [ "$JIRA_SETUP" = "y" ]; then
  read -p "Enter Jira Host (e.g., https://your-org.atlassian.net): " JIRA_HOST
  read -p "Enter Jira Username/Email: " JIRA_USERNAME
  read -s -p "Enter Jira API Token: " JIRA_API_TOKEN
  echo ""
  
  gh secret set JIRA_HOST --body "$JIRA_HOST" --repo "$FULL_REPO"
  gh secret set JIRA_USERNAME --body "$JIRA_USERNAME" --repo "$FULL_REPO"
  gh secret set JIRA_API_TOKEN --body "$JIRA_API_TOKEN" --repo "$FULL_REPO"
  
  echo "✅ Jira credentials configured"
fi
echo ""

# Optional: Slack Notifications
echo "Configuring notifications (optional)..."
read -p "Do you want to setup Slack notifications? (y/n): " SLACK_SETUP

if [ "$SLACK_SETUP" = "y" ]; then
  read -p "Enter Slack Webhook URL: " SLACK_WEBHOOK_URL
  gh secret set SLACK_WEBHOOK_URL --body "$SLACK_WEBHOOK_URL" --repo "$FULL_REPO"
  echo "✅ Slack configured"
fi
echo ""

# Optional: Email Notifications
read -p "Do you want to setup Email notifications? (y/n): " EMAIL_SETUP

if [ "$EMAIL_SETUP" = "y" ]; then
  read -p "Enter SMTP Server: " SMTP_SERVER
  read -p "Enter SMTP Port: " SMTP_PORT
  read -p "Enter SMTP Username: " SMTP_USERNAME
  read -s -p "Enter SMTP Password: " SMTP_PASSWORD
  echo ""
  read -p "Enter notification email address: " NOTIFICATION_EMAIL
  
  gh secret set SMTP_SERVER --body "$SMTP_SERVER" --repo "$FULL_REPO"
  gh secret set SMTP_PORT --body "$SMTP_PORT" --repo "$FULL_REPO"
  gh secret set SMTP_USERNAME --body "$SMTP_USERNAME" --repo "$FULL_REPO"
  gh secret set SMTP_PASSWORD --body "$SMTP_PASSWORD" --repo "$FULL_REPO"
  gh secret set NOTIFICATION_EMAIL --body "$NOTIFICATION_EMAIL" --repo "$FULL_REPO"
  
  echo "✅ Email notifications configured"
fi
echo ""

# List configured secrets
echo "Current secrets configured:"
gh secret list --repo "$FULL_REPO" | grep -v "Updated" || true

echo ""
echo "✅ GitHub secrets setup complete!"
echo ""
echo "Next steps:"
echo "1. Verify OIDC setup: gh secret list --repo $FULL_REPO"
echo "2. Create Jira Automation Rule (see docs/INPUT_SOURCES.md)"
echo "3. Create MS Forms and Power Automate flow (see docs/INPUT_SOURCES.md)"
echo "4. Test workflow: gh workflow run deploy-from-form.yml --ref main"
echo ""
echo "⚠️  Do NOT use AZURE_CLIENT_SECRET - this workflow uses OIDC federation!"

