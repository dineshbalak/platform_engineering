# Jira Integration Guide

This guide helps you set up Jira Automation to trigger deployment workflows.

## Prerequisites

- Jira Cloud instance
- Admin or Automation permissions
- GitHub repository with GitHub Actions enabled
- GitHub Personal Access Token with `repo` and `workflow` scopes

## Step 1: Create Custom Issue Type

1. Go to **Jira Settings** → **Issues**
2. Click **Issue Types**
3. Click **Create Issue Type**
4. Configure:
   - **Name**: `Deployment Request`
   - **Description**: `Request infrastructure deployment to Azure`
   - **Type**: `Standard`
5. Click **Create**

## Step 2: Add Custom Fields

Create these custom fields for the Deployment Request issue type:

### Field 1: Project Name
- **Name**: Project Name
- **Type**: Short text (single line)
- **Screens**: Add to Deployment Request screen
- **Default**: (empty)

### Field 2: Deployment Type
- **Name**: Deployment Type
- **Type**: Dropdown
- **Options**:
  - Full Stack
  - Backend Only
  - Frontend Only
  - Agent Only
- **Screens**: Add to Deployment Request screen

### Field 3: Environment
- **Name**: Environment
- **Type**: Dropdown
- **Options**:
  - Development
  - Staging
  - Production
- **Screens**: Add to Deployment Request screen

### Field 4: Compute Type
- **Name**: Compute Type
- **Type**: Dropdown
- **Options**:
  - App Service
  - Container Apps
  - AKS (Kubernetes)
- **Screens**: Add to Deployment Request screen

### Field 5: Network Configuration
- **Name**: VNet CIDR Block
- **Type**: Short text (single line)
- **Default Value**: 10.0.0.0/16
- **Description**: Network CIDR range (e.g., 10.0.0.0/16)

### Field 6: Private Endpoints
- **Name**: Enable Private Endpoints
- **Type**: Checkbox
- **Screens**: Add to Deployment Request screen

### Field 7: Managed Identity
- **Name**: Enable Managed Identity
- **Type**: Checkbox
- **Default Value**: Checked
- **Screens**: Add to Deployment Request screen

### Field 8: Repository Details
- **Name**: GitHub Repository
- **Type**: Short text
- **Default**: Use project key
- **Screens**: Add to Deployment Request screen

## Step 3: Create Automation Rule

1. Go to **Jira Settings** → **Automation** → **Rules**
2. Click **Create rule**
3. Select **When created** as the trigger
4. Configure:

   **Trigger**: 
   ```
   Issue Type = Deployment Request
   AND Label = "deploy"
   ```

5. Click **Add action** → **Send web request**

6. Configure Web Request:
   ```
   URL: https://api.github.com/repos/{OWNER}/{REPO}/dispatches
   Method: POST
   Headers:
     Authorization: token {GITHUB_TOKEN}
     Accept: application/vnd.github.v3+json
     Content-Type: application/json
   
   Request Body:
   {
     "event_type": "jira-deployment-request",
     "client_payload": {
       "jira_key": "{{issue.key}}",
       "project_name": "{{issue.customfield_10001}}",
       "deployment_type": "{{issue.customfield_10002}}",
       "environment": "{{issue.customfield_10003}}",
       "compute_type": "{{issue.customfield_10004}}",
       "vnet_cidr": "{{issue.customfield_10005}}",
       "enable_private_endpoints": {{issue.customfield_10006}},
       "enable_managed_identity": {{issue.customfield_10007}},
       "repository_name": "{{issue.customfield_10008}}",
       "created_by": "{{issue.reporter.name}}",
       "created_at": "{{now}}"
     }
   }
   ```

   **Note**: Replace `{OWNER}`, `{REPO}`, and `{GITHUB_TOKEN}` with your actual values. Also, verify the custom field IDs (customfield_XXXXX) match your Jira instance.

7. Add optional action: **Send notification** to notify the reporter

8. Click **Save**

## Step 4: Find Custom Field IDs

To find the correct custom field IDs:

1. Go to **Jira Settings** → **Custom Fields**
2. For each custom field, click the field name
3. Look for the ID in the URL or field details: `customfield_10001`, etc.
4. Update the automation rule with correct IDs

**Alternative**: Use Jira REST API to list fields:
```bash
curl -u user@example.com:API_TOKEN \
  https://your-org.atlassian.net/rest/api/3/field | jq '.[] | select(.custom == true)'
```

## Step 5: Create Deployment Request Issue Template

1. Go to **Projects** → Your Project → **Project Settings** → **Issue Types**
2. Edit **Deployment Request** issue type
3. Configure the screen to show all deployment fields
4. Create an example issue

**Example Issue**:
```
Title: Deploy my-ai-platform to production

Description:
We need to deploy the AI platform to production Azure environment 
for the upcoming product launch.

Custom Fields:
- Project Name: my-ai-platform
- Deployment Type: Full Stack
- Environment: Production
- Compute Type: Container Apps
- VNet CIDR Block: 10.0.0.0/16
- Enable Private Endpoints: ✓ (checked)
- Enable Managed Identity: ✓ (checked)
- GitHub Repository: my-ai-platform

Labels: deploy
Assignee: Platform Team
```

## Step 6: Test the Integration

### Test 1: Manual Jira Issue
1. Create a new Deployment Request issue in Jira
2. Fill in all fields
3. Add the label `deploy` to trigger automation
4. Go to **GitHub** → **Actions** → Watch for workflow run
5. Check **GitHub Actions** logs

### Test 2: Direct API Call
```bash
curl -X POST https://api.github.com/repos/YOUR_OWNER/YOUR_REPO/dispatches \
  -H "Authorization: token YOUR_GITHUB_TOKEN" \
  -H "Accept: application/vnd.github.v3+json" \
  -d '{
    "event_type": "jira-deployment-request",
    "client_payload": {
      "jira_key": "JIRA-123",
      "project_name": "test-project",
      "deployment_type": "full-stack",
      "environment": "dev",
      "compute_type": "container-apps",
      "vnet_cidr": "10.0.0.0/16",
      "enable_private_endpoints": true,
      "enable_managed_identity": true
    }
  }'
```

### Test 3: Check Automation Rule
1. In **Jira Automation**, click your rule
2. Check **Rule Activity** to see recent runs
3. Verify the web request was sent successfully

## Troubleshooting

### Webhook Not Firing
- **Check**: Automation rule has `Label = "deploy"` in trigger
- **Check**: Custom field IDs match your Jira instance
- **Check**: GitHub token has correct permissions

### Request Failed
- **Error 401**: GitHub token invalid or expired
- **Error 404**: Repository not found
- **Error 422**: Invalid request body format
- **Check**: Review webhook in rule activity logs

### Custom Fields Not Appearing
- **Verify**: Custom fields are added to Deployment Request screen
- **Verify**: Field associations are configured correctly
- **Try**: Refresh the issue type configuration

## Security Notes

1. **GitHub Token**: Store in Jira as a secure authentication
2. **Custom Fields**: Don't expose sensitive data in field values
3. **Audit**: Enable automation audit logs in Jira
4. **RBAC**: Restrict who can create Deployment Request issues

## Next Steps

1. ✅ Test the integration with sample deployment
2. ✅ Set up approval workflows for production deployments
3. ✅ Configure Slack notifications for deployment status
4. ✅ Create runbooks for common deployment scenarios
5. ✅ Add cost estimation to deployment requests

## Related Documentation

- [MS Forms Integration Guide](./MS_FORMS_SETUP.md)
- [GitHub Actions Workflow](../.github/workflows/deploy-from-form.yml)
- [Input Sources Documentation](./INPUT_SOURCES.md)
