# Token Usage Tracking per User - Azure Portal Configuration Guide

## Overview
This guide walks you through configuring token usage tracking per user directly in Azure Portal using APIM, Foundry, and Log Analytics.

---

## Step 1: Verify APIM Diagnostic Settings

### 1.1 Navigate to APIM
1. Go to **Azure Portal** → Search for **API Management**
2. Select your APIM instance (e.g., `ai-gateway`)
3. In the left menu, go to **Diagnostic settings** (under Monitoring section)

### 1.2 Enable Diagnostic Logging
1. Click **+ Add diagnostic setting**
2. Name it: `apim-to-log-analytics`
3. Under **Logs**, check:
   - ✅ **GatewayLogs** (captures all API calls)
4. Under **Destination details**, select:
   - ✅ **Send to Log Analytics workspace**
5. Select your workspace (e.g., `log-analytics-workspace`)
6. Click **Save**

**Note:** If already configured, verify it's sending to Log Analytics.

---

## Step 2: Verify Foundry Logging

### 2.1 Foundry LLM Endpoint Diagnostics
1. Go to **Azure Portal** → Search for **Foundry** or your **AI Project**
2. Navigate to your **Model Deployment** (where your LLM is hosted)
3. Go to **Monitoring** → **Diagnostic settings**
4. If not enabled, click **+ Add diagnostic setting**
5. Name it: `foundry-llm-logs`
6. Under **Logs**, check:
   - ✅ **ApiRequests** (or similar, depending on deployment type)
   - ✅ **Traces**
7. Under **Destination details**, select:
   - ✅ **Send to Log Analytics workspace**
8. Select the same Log Analytics workspace
9. Click **Save**

### 2.2 Alternative: Application Insights (if Foundry uses App Service)
If your Foundry deployment is on App Service:
1. Go to your **App Service** → **Application Insights**
2. If not linked, click **Link Application Insights**
3. Select or create Application Insights instance
4. Go to Application Insights → **Diagnostic settings**
5. Enable logging to the same Log Analytics workspace

---

## Step 3: Configure APIM to Capture User Identity

### 3.1 Set Up APIM Policy to Log User Information
1. In APIM, go to **Policies** (under API Management)
2. Select your API that routes to Foundry
3. Click **Edit code** (or **All policies**)
4. In the `<inbound>` section, add the following policy to extract user ID from JWT token:

```xml
<inbound>
    <!-- Extract userId from JWT token claims -->
    <set-variable name="userId"
        value="@{
            var jwt = context.Request.Headers.GetValueOrDefault(&quot;Authorization&quot;, &quot;&quot;).AsJwt();
            
            if (jwt != null)
            {
                // Try Azure AD 'oid' claim (Object ID)
                var oid = jwt?.Claims.GetValueOrDefault(&quot;oid&quot;, null);
                if (!string.IsNullOrEmpty(oid))
                    return oid;
                
                // Fallback to 'sub' claim
                var sub = jwt?.Claims.GetValueOrDefault(&quot;sub&quot;, null);
                if (!string.IsNullOrEmpty(sub))
                    return sub;
                
                // Fallback to 'email' claim
                var email = jwt?.Claims.GetValueOrDefault(&quot;email&quot;, null);
                if (!string.IsNullOrEmpty(email))
                    return email;
            }
            
            // Last resort: try context.User
            if (context.User != null)
                return context.User.Id;
            
            // Fallback to custom header
            return context.Request.Headers.GetValueOrDefault(&quot;X-User-Id&quot;, &quot;unknown&quot;);
        }" />
    
    <!-- Set header for APIM logging -->
    <set-header name="X-User-Id" exists-action="override">
        <value>@((string)context.Variables["userId"])</value>
    </set-header>
    
    <base />
</inbound>
```

5. Click **Save**

**Note:** This policy extracts user ID from the JWT token in priority order:
1. `oid` (Azure AD Object ID) - **Most reliable**
2. `sub` (Subject claim)
3. `email` (Email address)
4. Falls back to APIM authenticated user
5. Returns "unknown" if no user ID found

### 3.2 Verify User ID Logging
1. Go to APIM → **Diagnostics settings** → Edit your diagnostic setting
2. Ensure **Log Analytics workspace** is selected
3. Ensure **Full request and response logging** is enabled so headers are captured
4. Under **HTTP Headers to log**, add:
   - `X-User-Id`
   - `Authorization` (if not already included)
5. Click **Save**

**Verify it's working:**
1. Send a test request to your APIM endpoint
2. Go to **Logs** in your Log Analytics workspace
3. Run this query:
```kusto
ApiManagementGatewayLogs
| where TimeGenerated > ago(1h)
| project UserId, RequestHeaders
| limit 5
```
4. You should see the `X-User-Id` header in the logs

---

## Step 4: Set Up Log Analytics Workspace

### 4.1 Navigate to Log Analytics
1. Go to **Azure Portal** → Search for **Log Analytics workspaces**
2. Select your workspace (e.g., `log-analytics-workspace`)

### 4.2 Verify Tables
1. Go to **Tables** (left menu under Settings)
2. Look for these tables:
   - ✅ **ApiManagementGatewayLogs** (APIM logs)
   - ✅ **AzureDiagnostics** (Foundry/AppService logs)
   - ✅ **AppServiceConsoleLogs** (if using App Service)
   - ✅ **AppTraces** (Application Insights traces)

**Note:** Tables appear 5-15 minutes after logs start flowing. If missing, check diagnostic settings.

---

## Step 5: Create KQL Queries in Log Analytics

### 5.1 Open Query Explorer
1. In Log Analytics workspace, go to **Logs** (left menu)
2. Click **+ New query**

### 5.2 Query 1: Token Usage Summary (Last 24 hours)

**Copy and paste this query:**

```kusto
ApiManagementGatewayLogs
| where TimeGenerated > ago(24h)
| where BackendHost contains "foundry" or BackendHost contains "openai.azure.com"
| extend UserId = iif(isnotempty(UserId), UserId, extract(@"user-id=([^&]+)", 1, Url))
| extend RequestId = RequestId
| join kind=inner (
    AzureDiagnostics
    | where TimeGenerated > ago(24h)
    | where msg_s contains "token" or msg_s contains "usage"
    | extend RequestId = RequestId, TokenInfo = msg_s
) on RequestId
| extend InputTokens = toint(extract(@"(input_tokens|prompt_tokens)['\"]?\s*:\s*(\d+)", 2, TokenInfo))
| extend OutputTokens = toint(extract(@"(output_tokens|completion_tokens)['\"]?\s*:\s*(\d+)", 2, TokenInfo))
| summarize 
    TotalInputTokens = sum(InputTokens),
    TotalOutputTokens = sum(OutputTokens),
    RequestCount = count(),
    FirstRequest = min(TimeGenerated),
    LastRequest = max(TimeGenerated)
    by UserId, bin(TimeGenerated, 1h)
| extend TotalTokens = TotalInputTokens + TotalOutputTokens
| sort by TimeGenerated desc, TotalTokens desc
```

**Steps:**
1. Paste the query above
2. Click **Run** (or press Shift+Alt+Enter)
3. Wait for results (may take 30-60 seconds)
4. Click **Save** → Name it: `Token Usage Summary - Hourly`

### 5.3 Query 2: Total Tokens per User (7 days)

**Copy and paste:**

```kusto
ApiManagementGatewayLogs
| where TimeGenerated > ago(7d)
| where BackendHost contains "foundry" or BackendHost contains "openai.azure.com"
| extend UserId = iif(isnotempty(UserId), UserId, extract(@"user-id=([^&]+)", 1, Url))
| extend Model = extract(@"deployments/([^/]+)/", 1, Url)
| extend RequestId = RequestId
| join kind=inner (
    AzureDiagnostics
    | where TimeGenerated > ago(7d)
    | extend RequestId = RequestId, TokenInfo = msg_s
) on RequestId
| extend InputTokens = toint(extract(@"input_tokens['\"]?\s*:\s*(\d+)", 1, TokenInfo))
| extend OutputTokens = toint(extract(@"output_tokens['\"]?\s*:\s*(\d+)", 1, TokenInfo))
| summarize 
    InputTokens = sum(InputTokens),
    OutputTokens = sum(OutputTokens),
    TotalTokens = sum(InputTokens + OutputTokens),
    RequestCount = count()
    by UserId, Model
| sort by TotalTokens desc
```

**Steps:**
1. Paste and **Run**
2. Click **Save** → Name it: `Token Usage by User and Model`

### 5.4 Query 3: Hourly Token Usage Trend (30 days)

**Copy and paste:**

```kusto
ApiManagementGatewayLogs
| where TimeGenerated > ago(30d)
| where BackendHost contains "foundry" or BackendHost contains "openai.azure.com"
| extend UserId = iif(isnotempty(UserId), UserId, extract(@"user-id=([^&]+)", 1, Url))
| extend RequestId = RequestId
| join kind=inner (
    AzureDiagnostics
    | where TimeGenerated > ago(30d)
    | extend RequestId = RequestId, TokenInfo = msg_s
) on RequestId
| extend InputTokens = toint(extract(@"input_tokens['\"]?\s*:\s*(\d+)", 1, TokenInfo))
| extend OutputTokens = toint(extract(@"output_tokens['\"]?\s*:\s*(\d+)", 1, TokenInfo))
| summarize 
    TotalTokens = sum(InputTokens + OutputTokens),
    InputTokens = sum(InputTokens),
    OutputTokens = sum(OutputTokens),
    RequestCount = count()
    by UserId, bin(TimeGenerated, 1h)
| order by TimeGenerated desc
```

**Steps:**
1. Paste and **Run**
2. Click **Save** → Name it: `Hourly Token Trend`

### 5.5 Query 4: Top Token Consumers (Last 30 days)

**Copy and paste:**

```kusto
ApiManagementGatewayLogs
| where TimeGenerated > ago(30d)
| where BackendHost contains "foundry"
| extend UserId = iif(isnotempty(UserId), UserId, extract(@"user-id=([^&]+)", 1, Url))
| extend RequestId = RequestId
| join kind=inner (
    AzureDiagnostics
    | where TimeGenerated > ago(30d)
    | extend RequestId = RequestId, TokenInfo = msg_s
) on RequestId
| extend InputTokens = toint(extract(@"input_tokens['\"]?\s*:\s*(\d+)", 1, TokenInfo))
| extend OutputTokens = toint(extract(@"output_tokens['\"]?\s*:\s*(\d+)", 1, TokenInfo))
| extend TotalTokens = InputTokens + OutputTokens
| summarize 
    TokensUsed = sum(TotalTokens),
    InputTokens = sum(InputTokens),
    OutputTokens = sum(OutputTokens),
    Requests = count()
    by UserId
| order by TokensUsed desc
| limit 20
```

**Steps:**
1. Paste and **Run**
2. Click **Save** → Name it: `Top 20 Token Consumers`

---

## Step 6: Create an Azure Monitor Workbook

### 6.1 Create New Workbook
1. Go to **Azure Monitor** → **Workbooks**
2. Click **+ New**
3. Name it: `Token Usage Dashboard`

### 6.2 Add Query 1: Token Usage Summary
1. Click **+ Add** → **Add query**
2. Paste the **Token Usage Summary** query (Query 1 from Step 5.2)
3. Run it
4. Change visualization to **Table**
5. Click **Done**

### 6.3 Add Query 2: Top Consumers
1. Click **+ Add** → **Add query**
2. Paste the **Top Token Consumers** query (Query 4 from Step 5.5)
3. Run it
4. Change visualization to **Bar Chart** or **Table**
5. Click **Done**

### 6.4 Add Query 3: Hourly Trend
1. Click **+ Add** → **Add query**
2. Paste the **Hourly Token Trend** query (Query 3 from Step 5.4)
3. Run it
4. Change visualization to **Line chart**
5. Click **Done**

### 6.5 Save Workbook
1. Click **Save** (top left)
2. Select your resource group
3. Name it: `Token Usage Dashboard`
4. Click **Apply**

---

## Step 7: Create Alerts for High Token Usage

### 7.1 Create Alert Rule
1. Go to **Azure Monitor** → **Alerts**
2. Click **+ Create** → **Alert rule**

### 7.2 Configure Alert Condition
1. **Resource**: Select your Log Analytics workspace
2. Click **Next: Condition**
3. **Signal name**: Select `Custom log search`
4. **Query**:
```kusto
ApiManagementGatewayLogs
| where TimeGenerated > ago(1h)
| where BackendHost contains "foundry"
| extend UserId = iif(isnotempty(UserId), UserId, extract(@"user-id=([^&]+)", 1, Url))
| extend RequestId = RequestId
| join kind=inner (
    AzureDiagnostics
    | where TimeGenerated > ago(1h)
    | extend RequestId = RequestId, TokenInfo = msg_s
) on RequestId
| extend InputTokens = toint(extract(@"input_tokens['\"]?\s*:\s*(\d+)", 1, TokenInfo))
| extend OutputTokens = toint(extract(@"output_tokens['\"]?\s*:\s*(\d+)", 1, TokenInfo))
| extend TotalTokens = InputTokens + OutputTokens
| summarize TokensUsed = sum(TotalTokens)
| where TokensUsed > 1000000
```

5. **Measurement**:
   - **Measure**: Table rows
   - **Aggregation**: Count
6. **Threshold**: Greater than 0
7. Click **Next: Actions**

### 7.3 Configure Action
1. **Action type**: Create action group
2. **Action group name**: `Token Usage Alerts`
3. **Action name**: `Email Notification`
4. **Notification type**: Email
5. **Email address**: Enter your email
6. Click **Create action group**

### 7.4 Create Alert
1. **Alert rule name**: `High Token Usage Alert`
2. **Description**: Alert when hourly token usage exceeds 1M
3. Click **Create alert rule**

---

## Step 8: Set Up Scheduled Exports/Reports

### 8.1 Create Scheduled Query Rule (optional)
1. Go to **Log Analytics workspace** → **Scheduled query rules** (under Alerts)
2. Click **+ New scheduled query rule**
3. Paste one of your queries
4. Set frequency: Daily, Weekly, or Monthly
5. Configure actions (email, teams, etc.)

---

## Step 9: Verify Data Flow

### 9.1 Check Log Ingestion
1. Go to **Log Analytics workspace** → **Usage and estimated costs**
2. Verify tables are receiving data:
   - `ApiManagementGatewayLogs` ✅
   - `AzureDiagnostics` ✅

### 9.2 Run Test Query
1. Go to **Logs**
2. Run this simple query to verify data:
```kusto
ApiManagementGatewayLogs
| where TimeGenerated > ago(1h)
| take 10
```

3. If results appear, data is flowing correctly ✅

---

## Step 10: Access Reports and Dashboard

### 10.1 View Your Dashboard
1. Go to **Azure Monitor** → **Workbooks**
2. Find your `Token Usage Dashboard`
3. Click to open and view real-time metrics

### 10.2 Run Queries Anytime
1. Go to **Log Analytics workspace** → **Logs**
2. Click **Queries** (left sidebar)
3. Find your saved queries
4. Click to run and export results

---

## Troubleshooting

| Issue | Solution |
|-------|----------|
| **No data in queries** | 1. Wait 10-15 minutes after enabling diagnostics<br>2. Verify diagnostic settings are enabled and sending to Log Analytics<br>3. Check APIM is receiving requests<br>4. Verify tables exist in Log Analytics |
| **Token values are NULL** | 1. Check Foundry logs include token information<br>2. May need to adjust regex patterns if log format differs<br>3. Try simpler query first: `AzureDiagnostics \| where msg_s contains "token"` |
| **UserId is empty** | 1. Verify APIM has user identity configured<br>2. Check JWT/claim extraction in APIM policies<br>3. May need to pass user ID via custom header |
| **Queries timeout** | 1. Reduce time range (e.g., from 30d to 7d)<br>2. Add more specific filters (e.g., by UserId)<br>3. Split into multiple queries |

---

## Cost Optimization Tips

1. **Data Retention**: Set Log Analytics data retention to what you need
   - Go to **Log Analytics workspace** → **Usage and estimated costs** → **Data Retention**
   - Adjust retention period to balance cost and historical analysis

2. **Diagnostic Logging**: Only enable necessary log categories
   - Don't enable ALL logs if you only need GatewayLogs

3. **Query Frequency**: Cache results instead of running same query hourly
   - Use Power BI integration for scheduled reports

---

## Next Steps

1. ✅ Wait 15-30 minutes for initial data to appear
2. ✅ Run test queries to verify token data is captured
3. ✅ Customize workbook and queries for your needs
4. ✅ Set up alerts for budget thresholds
5. ✅ Export reports for billing/chargeback (via Power BI optional)
6. ✅ Share dashboard with stakeholders

---

## Summary

You now have:
- ✅ APIM logging user requests to Log Analytics
- ✅ Foundry LLM token usage captured in logs
- ✅ 4 pre-built KQL queries for analysis
- ✅ Interactive workbook dashboard
- ✅ Alerts for high usage
- ✅ Real-time token usage per user tracking

All configured directly in Azure Portal, no code required!
