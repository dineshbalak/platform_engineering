# Comparison: JWT User ID Extraction Methods

## Method 1: My Original Suggestion (Less Reliable ❌)
```xml
<set-header name="X-User-Id" exists-action="override">
    <value>@(context.User?.Id ?? context.Request.Headers.GetValueOrDefault("X-User-Id"))</value>
</set-header>
```

**Issues:**
- Relies on `context.User?.Id` which only populates if APIM has **already authenticated** the user
- Requires prior authentication policies (JWT validation, OAuth, etc.)
- Falls back to header only if User context is empty
- **May not work** if user hasn't been authenticated yet

---

## Method 2: Direct JWT Extraction (More Reliable ✅ RECOMMENDED)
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

**Advantages:**
- ✅ Directly extracts JWT from Authorization header
- ✅ Parses JWT and extracts `oid` claim (Azure AD Object ID)
- ✅ Works **without** prior authentication policies
- ✅ `oid` is the standard Azure AD claim for user identity
- ✅ Returns "unknown" gracefully if no JWT found

---

## Comparison Table

| Aspect | Method 1 | Method 2 |
|--------|----------|----------|
| **JWT Extraction** | Requires pre-auth | Direct from header |
| **Standard Claim** | Depends on setup | `oid` (Azure AD standard) |
| **Dependencies** | JWT validation policy | None |
| **Reliability** | Medium | High ✅ |
| **Fallback** | Header value | "unknown" |
| **Azure AD Compatible** | Yes (if auth enabled) | Yes (always) |

---

## Recommended: Method 2 with Enhancements

Use this **production-ready version** that handles multiple scenarios:

```xml
<inbound>
    <!-- Extract userId from JWT token -->
    <set-variable name="userId"
        value="@{
            var jwt = context.Request.Headers.GetValueOrDefault(&quot;Authorization&quot;, &quot;&quot;).AsJwt();
            
            if (jwt != null)
            {
                // Try Azure AD 'oid' claim first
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
    
    <!-- Set header for logging -->
    <set-header name="X-User-Id" exists-action="override">
        <value>@((string)context.Variables["userId"])</value>
    </set-header>
    
    <base />
</inbound>
```

---

## JWT Claims Priority (Recommended Order)

| Priority | Claim | Description |
|----------|-------|-------------|
| 1️⃣ | `oid` | Azure AD Object ID (most reliable) |
| 2️⃣ | `sub` | Subject claim (OAuth standard) |
| 3️⃣ | `email` | Email claim (user-friendly) |
| 4️⃣ | `context.User.Id` | APIM authenticated user |
| 5️⃣ | `X-User-Id` header | Custom header fallback |
| 6️⃣ | `unknown` | Default if none found |

---

## Where to Add in APIM

1. Go to **APIM** → **APIs** → Select your API
2. Click **Code editor** (or **Policies**)
3. In the `<inbound>` section, add the policy **before** `<base />`
4. Replace all the content with the recommended version above
5. Click **Save**

---

## How APIM Will Log This

Once the policy is set, APIM logs will include:
- Header: `X-User-Id: <extracted-user-id>`
- This will be captured in `ApiManagementGatewayLogs`
- Your KQL queries will now extract this value using:

```kusto
extend UserId = tostring(request_headers_s["X-User-Id"])
```

---

## Verification: Test Your Policy

1. Send a test request to your APIM endpoint with a valid JWT
2. Go to **APIM** → **Inspector** (if enabled)
3. Check the request headers - you should see `X-User-Id: <value>`

---

## Summary

✅ **Use Method 2 (Direct JWT Extraction)** - More reliable  
✅ **Extract in priority order** - oid → sub → email  
✅ **Set as header** - Makes it available for logging  
✅ **Fallback gracefully** - "unknown" if no JWT
