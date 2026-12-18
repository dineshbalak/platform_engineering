# Quick Answer: JWT User ID Extraction

## The Answer: Method 2 is Correct ✅

**The other GPT model's approach is MORE RELIABLE:**

```xml
<set-variable name="userId"
    value="@{
        var jwt = context.Request.Headers.GetValueOrDefault(
            &quot;Authorization&quot;,
            &quot;&quot;
        ).AsJwt();

        return jwt?.Claims.GetValueOrDefault(
            &quot;oid&quot;,
            &quot;unknown&quot;
        );
    }" />
```

---

## Why Method 2 is Better

| Aspect | My Method | Other GPT's Method |
|--------|-----------|-------------------|
| **Direct JWT Parsing** | ❌ Depends on pre-auth | ✅ Directly from header |
| **Works without auth policy** | ❌ No | ✅ Yes |
| **Azure AD Compatible** | ⚠️ Conditional | ✅ Always |
| **Standard Claim (oid)** | ❌ Not guaranteed | ✅ Yes |
| **Error Handling** | ⚠️ Nullable | ✅ Returns "unknown" |

---

## What We've Updated

✅ Updated your Azure Portal setup guide with the **correct policy**  
✅ Created detailed comparison document  
✅ Added production-ready version with fallback claims

---

## The Production-Ready Version (Best Approach)

```xml
<inbound>
    <set-variable name="userId"
        value="@{
            var jwt = context.Request.Headers.GetValueOrDefault(&quot;Authorization&quot;, &quot;&quot;).AsJwt();
            
            if (jwt != null)
            {
                var oid = jwt?.Claims.GetValueOrDefault(&quot;oid&quot;, null);
                if (!string.IsNullOrEmpty(oid)) return oid;
                
                var sub = jwt?.Claims.GetValueOrDefault(&quot;sub&quot;, null);
                if (!string.IsNullOrEmpty(sub)) return sub;
                
                var email = jwt?.Claims.GetValueOrDefault(&quot;email&quot;, null);
                if (!string.IsNullOrEmpty(email)) return email;
            }
            
            if (context.User != null) return context.User.Id;
            return context.Request.Headers.GetValueOrDefault(&quot;X-User-Id&quot;, &quot;unknown&quot;);
        }" />
    
    <set-header name="X-User-Id" exists-action="override">
        <value>@((string)context.Variables["userId"])</value>
    </set-header>
    
    <base />
</inbound>
```

**Benefits:**
- ✅ Tries `oid` first (Azure AD standard)
- ✅ Falls back to `sub`, then `email`
- ✅ Graceful degradation if JWT unavailable
- ✅ No errors, always returns a value
- ✅ Sets header for APIM logging

---

## Implementation Steps

1. **In APIM Portal:**
   - Navigate to **Policies**
   - Select your API → **Edit code**
   - Paste the production-ready policy above
   - Click **Save**

2. **In Log Analytics:**
   - The policy sets `X-User-Id` header
   - This gets logged automatically
   - Your KQL queries can extract it

3. **Test It:**
   ```kusto
   ApiManagementGatewayLogs
   | where TimeGenerated > ago(1h)
   | extend UserId = tostring(request_headers_s["X-User-Id"])
   | limit 10
   ```

---

## Files Updated

📄 `/docs/AZURE-PORTAL-TOKEN-USAGE-SETUP.md` - Updated with correct policy  
📄 `/docs/JWT-USER-ID-EXTRACTION-COMPARISON.md` - Detailed comparison and explanation
