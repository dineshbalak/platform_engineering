# Microsoft Forms & Power Automate Integration Guide

This guide helps you set up MS Forms for deployment requests and Power Automate to trigger GitHub Actions.

## Prerequisites

- Microsoft 365 account with Forms and Power Automate access
- GitHub repository with GitHub Actions enabled
- GitHub Personal Access Token with `repo` and `workflow` scopes
- Service account or managed identity for automation

## Step 1: Create the Deployment Request Form

### 1.1 Create New Form

1. Go to [forms.microsoft.com](https://forms.microsoft.com)
2. Click **+ New Form**
3. Title: `Azure Deployment Request`
4. Description: `Request infrastructure deployment to Azure`

### 1.2 Add Form Questions

**Section 1: Project Information**

**Q1: Project Name** (Text input - Required)
```
Question: What is the project name?
Input type: Text
Required: Yes
Format tip: lowercase, alphanumeric and hyphens only
Example: my-ai-platform
```

**Q2: Project Description** (Paragraph - Optional)
```
Question: Brief description of the project
Input type: Paragraph
Required: No
```

**Q3: Owner/Team** (Text input - Required)
```
Question: Project owner or team name
Input type: Text
Required: Yes
Example: platform-team
```

---

**Section 2: Deployment Configuration**

**Q4: Deployment Type** (Dropdown - Required)
```
Question: What type of deployment do you need?
Input type: Choice (dropdown)
Required: Yes
Options:
  - Full Stack (FastAPI + React + AI Agent)
  - Backend Only (FastAPI)
  - Frontend Only (React)
  - Agent Only (AI Agent)
```

**Q5: Environment** (Dropdown - Required)
```
Question: Target deployment environment
Input type: Choice (dropdown)
Required: Yes
Options:
  - Development
  - Staging
  - Production
```

**Q6: Compute Type** (Dropdown - Required)
```
Question: Azure compute resource type
Input type: Choice (dropdown)
Required: Yes
Options:
  - App Service (PaaS)
  - Container Apps (Containers)
  - AKS (Kubernetes)
```

---

**Section 3: Network Configuration**

**Q7: VNet CIDR Block** (Text input - Optional)
```
Question: Virtual Network CIDR block
Input type: Text
Required: No
Default: 10.0.0.0/16
Format tip: Must be valid CIDR notation (e.g., 10.0.0.0/16)
```

**Q8: Subnet CIDR Block** (Text input - Optional)
```
Question: Subnet CIDR block
Input type: Text
Required: No
Default: 10.0.1.0/24
```

**Q9: Enable Private Endpoints** (Dropdown - Optional)
```
Question: Use private endpoints for data access?
Input type: Choice (dropdown)
Required: No
Default: Yes
Options:
  - Yes
  - No
Help text: Private endpoints restrict access to private networks only
```

**Q10: Enable NAT Gateway** (Dropdown - Optional)
```
Question: Use NAT Gateway for outbound traffic?
Input type: Choice (dropdown)
Required: No
Default: No
Options:
  - Yes
  - No
```

---

**Section 4: Security & Storage**

**Q11: Enable Managed Identity** (Dropdown - Optional)
```
Question: Use Azure Managed Identity for authentication?
Input type: Choice (dropdown)
Required: No
Default: Yes
Options:
  - Yes
  - No
Help text: Recommended for production deployments
```

**Q12: Enable Storage Encryption** (Dropdown - Optional)
```
Question: Enable encryption at rest for storage?
Input type: Choice (dropdown)
Required: No
Default: Yes
Options:
  - Yes
  - No
```

**Q13: GitHub Repository Name** (Text input - Required)
```
Question: GitHub repository name
Input type: Text
Required: Yes
Format tip: lowercase, alphanumeric and hyphens only
Example: my-ai-platform
```

**Q14: GitHub Visibility** (Dropdown - Required)
```
Question: Repository visibility
Input type: Choice (dropdown)
Required: Yes
Options:
  - Private
  - Public
```

---

**Section 5: Contact & Metadata**

**Q15: Contact Email** (Email input - Required)
```
Question: Your email address
Input type: Email
Required: Yes
Help text: We'll send deployment status updates to this email
```

**Q16: Cost Center** (Text input - Optional)
```
Question: Cost center for billing purposes
Input type: Text
Required: No
Example: ENG-001
```

**Q17: Additional Tags** (Text input - Optional)
```
Question: Additional tags (comma-separated)
Input type: Text
Required: No
Example: ml-pipeline,prod,critical
```

---

### 1.3 Configure Form Settings

1. Click **Settings** (⚙️)
2. Configure:
   - **Collect names**: Enable (collect responder name)
   - **Duplicate requests**: Disable (one submission per person)
   - **Show progress bar**: Enable
   - **One page at a time**: Enable
   - **Shuffle questions**: Disable
3. Click **Save**

### 1.4 Test the Form

1. Click **Preview**
2. Fill out the form with test data
3. Submit and verify response is captured
4. Click **Responses** to view submission

---

## Step 2: Create Power Automate Flow

### 2.1 Create Cloud Flow

1. Go to [flow.microsoft.com](https://flow.microsoft.com)
2. Click **+ Create** → **Instant cloud flow**
3. Select **Automated cloud flow**
4. **Flow name**: `Deploy to Azure from Form`
5. **Choose your flow's trigger**: Search for "Form"
6. Select **Microsoft Forms** → **When a new response is submitted**
7. Click **Create**

### 2.2 Configure Trigger

1. **Form ID**: Select your "Azure Deployment Request" form
2. Click **Save**

### 2.3 Add Parse Response Action

1. Click **+ New Step**
2. Search for **Microsoft Forms** → **Get response details**
3. Configure:
   - **Location**: (select your location)
   - **Form ID**: Your form
   - **Response ID**: (auto-populated from trigger)
4. Click **Save**

### 2.4 Create Variables for Each Response

1. Click **+ New Step**
2. Search for **Initialize variable** (repeat for each field)

Create these variables:

```
Variable: projectName
Type: String
Value: Dynamic content → Project Name (Q1 response)

Variable: projectDescription
Type: String
Value: Dynamic content → Project Description (Q2)

Variable: ownerTeam
Type: String
Value: Dynamic content → Owner/Team (Q3)

Variable: deploymentType
Type: String
Value: Dynamic content → Deployment Type (Q4)

Variable: environment
Type: String
Value: Dynamic content → Environment (Q5)

Variable: computeType
Type: String
Value: Dynamic content → Compute Type (Q6)

Variable: vnetCidr
Type: String
Value: Dynamic content → VNet CIDR (Q7) or "10.0.0.0/16"

Variable: subnetCidr
Type: String
Value: Dynamic content → Subnet CIDR (Q8) or "10.0.1.0/24"

Variable: enablePrivateEndpoints
Type: String
Value: Dynamic content → Private Endpoints (Q9)

Variable: enableNatGateway
Type: String
Value: Dynamic content → NAT Gateway (Q10)

Variable: enableManagedIdentity
Type: String
Value: Dynamic content → Managed Identity (Q11)

Variable: enableEncryption
Type: String
Value: Dynamic content → Storage Encryption (Q12)

Variable: repositoryName
Type: String
Value: Dynamic content → GitHub Repository Name (Q13) or projectName

Variable: githubVisibility
Type: String
Value: Dynamic content → GitHub Visibility (Q14)

Variable: contactEmail
Type: String
Value: Dynamic content → Contact Email (Q15)

Variable: costCenter
Type: String
Value: Dynamic content → Cost Center (Q16)

Variable: additionalTags
Type: String
Value: Dynamic content → Additional Tags (Q17)
```

### 2.5 Add GitHub Dispatch Action

1. Click **+ New Step**
2. Search for **HTTP** action
3. Configure:
   ```
   Method: POST
   URI: https://api.github.com/repos/{OWNER}/{REPO}/dispatches
   
   Headers:
   Authorization: Bearer {GITHUB_TOKEN}
   Accept: application/vnd.github.v3+json
   Content-Type: application/json
   
   Body:
   {
     "event_type": "forms-deployment-request",
     "client_payload": {
       "project_name": @{variables('projectName')},
       "project_description": @{variables('projectDescription')},
       "owner_team": @{variables('ownerTeam')},
       "deployment_type": @{variables('deploymentType')},
       "environment": @{variables('environment')},
       "compute_type": @{variables('computeType')},
       "vnet_cidr": @{variables('vnetCidr')},
       "subnet_cidr": @{variables('subnetCidr')},
       "enable_private_endpoints": @{variables('enablePrivateEndpoints')},
       "enable_nat_gateway": @{variables('enableNatGateway')},
       "enable_managed_identity": @{variables('enableManagedIdentity')},
       "enable_encryption": @{variables('enableEncryption')},
       "repository_name": @{variables('repositoryName')},
       "github_visibility": @{variables('githubVisibility')},
       "contact_email": @{variables('contactEmail')},
       "cost_center": @{variables('costCenter')},
       "additional_tags": @{variables('additionalTags')},
       "submitted_at": @{utcNow()},
       "form_response_id": @{triggerOutputs()?['body/id']}
     }
   }
   ```

   Replace `{OWNER}`, `{REPO}`, and `{GITHUB_TOKEN}` with your actual values.

4. Click **Save**

### 2.6 Add Confirmation Email

1. Click **+ New Step**
2. Search for **Send an email (V2)**
3. Configure:
   ```
   To: @{variables('contactEmail')}
   Subject: Azure Deployment Request Received
   
   Body:
   Hi @{triggerOutputs()?['body/responder_email']},
   
   Your deployment request has been received and will be processed shortly.
   
   Project Name: @{variables('projectName')}
   Environment: @{variables('environment')}
   Deployment Type: @{variables('deploymentType')}
   
   Tracking ID: @{triggerOutputs()?['body/id']}
   
   You'll receive email updates when your deployment completes.
   
   Best regards,
   Platform Engineering Team
   ```

4. Click **Save**

### 2.7 Add Success Notification

1. Click **+ New Step**
2. Search for **Compose**
3. Name: `Success Message`
4. Inputs:
   ```
   {
     "status": "success",
     "message": "Deployment request submitted to GitHub",
     "request_id": @{triggerOutputs()?['body/id']},
     "project": @{variables('projectName')}
   }
   ```

### 2.8 Test the Flow

1. Click **Save**
2. Click **Test** → **Manually**
3. Go to your form and submit a test response
4. Check flow execution history
5. Verify GitHub Actions workflow triggered

---

## Step 3: Share the Form

1. Click **Share** (in form top-right)
2. Copy form link
3. Distribute to your team
4. Options:
   - Share link (anyone with link can submit)
   - Specific users only (restrict by email)
   - Embed in website/SharePoint

---

## Step 4: Monitor Responses

### View All Responses
1. Go to **Responses** tab
2. See all submissions
3. Export to Excel if needed

### Create Alerts
1. In Power Automate, create additional flow
2. Trigger: Form response submitted
3. Action: Send email/Teams message alert
4. Customize notification

---

## Troubleshooting

### Form Not Appearing
- **Check**: Ensure you have Forms license in Microsoft 365
- **Fix**: Assign Forms license to user

### Power Automate Flow Not Triggering
- **Check**: Form ID is correct
- **Check**: GitHub token is valid
- **Fix**: Test with manual trigger first

### GitHub API Returns Error
- **401 Unauthorized**: Check GitHub token
- **404 Not Found**: Verify repo path ({OWNER}/{REPO})
- **422 Unprocessable Entity**: Validate JSON in Body

### Email Not Sending
- **Check**: Email connector is configured
- **Check**: You have Exchange Online license
- **Fix**: Use Outlook connector instead

### Variables Not Populating
- **Check**: Form response field names match
- **Fix**: Re-select dynamic content from response
- **Tip**: Use "Ask in PowerApps" for optional fields

---

## Security Best Practices

1. **GitHub Token**:
   - Use Personal Access Token (not user password)
   - Scope to `repo` and `workflow` only
   - Store securely in Power Automate

2. **Form Access**:
   - Use restricted sharing (specific users)
   - Audit form submissions
   - Export responses regularly

3. **Email Notifications**:
   - Don't include sensitive data in email
   - Use templated responses
   - Log all submissions

4. **Approval Workflow**:
   - Add approval step for production deployments
   - Require manager sign-off
   - Track approvals in audit logs

---

## Advanced: Add Approval Step

1. Before GitHub dispatch action
2. Click **+ New Step**
3. Search for **Approvals** → **Start and wait for an approval**
4. Configure:
   - **Approval type**: Approve/Reject
   - **Assigned to**: manager@company.com
   - **Title**: Approve deployment: @{variables('projectName')} to @{variables('environment')}
   - **Details**: Form response summary
5. Add condition after approval
6. If approved → Send GitHub dispatch
7. If rejected → Send rejection email

---

## Monitoring & Analytics

### Power Automate Insights
1. Go to flow details
2. Click **Analytics**
3. Monitor:
   - Run success rate
   - Average run duration
   - Error trends

### GitHub Actions Analytics
1. Go to GitHub Actions
2. View workflow runs
3. Monitor:
   - Deployment success rate
   - Average deployment time
   - Failed deployments

---

## Related Documentation

- [Jira Integration Guide](./JIRA_SETUP.md)
- [Input Sources Documentation](./INPUT_SOURCES.md)
- [GitHub Actions Workflow](../.github/workflows/deploy-from-form.yml)
- [Power Automate Documentation](https://docs.microsoft.com/en-us/power-automate/)
