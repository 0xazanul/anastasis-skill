# Authentication Pattern Analysis Reference

How to interpret Anastasis auth specs and identify authentication/authorization vulnerabilities.

---

## Anastasis Auth Spec Format

Anastasis extracts auth patterns in this format:
```json
{
  "auth": {
    "type": "bearer",          // bearer, api-key, basic, cookie, oauth2, custom
    "name": "Authorization",   // header name or cookie name
    "location": "header",      // header, query, cookie
    "required": true
  },
  "headers": [
    {"name": "Authorization", "value": "Bearer", "isStatic": false, "required": true}
  ]
}
```

---

## Auth Type Analysis

### Bearer Token (JWT)
**Indicators**: `Authorization: Bearer`, token patterns matching `eyJ...`
**What to check**:
- Is the JWT signature verified? Try modifying payload without resigning
- Algorithm confusion: change `alg` from RS256 to HS256 (use public key as HMAC secret)
- None algorithm: set `alg` to `none` and remove signature
- Expired token acceptance: use tokens past their `exp` claim
- Token scope: can a user-scoped token access admin endpoints?
- JWT secrets: weak/default secrets (`secret`, `password`, company name)
- Kid injection: `kid` header parameter may allow SQL injection or path traversal

### API Key
**Indicators**: `X-API-Key`, `api_key`, `apikey` headers or query params
**What to check**:
- Key in query string? → Logged in server logs, browser history, referer header (info leak finding)
- Key rotation: does the old key still work after regeneration?
- Key scope: does one key grant access to all endpoints or scoped resources?
- Default/test keys: try common defaults (`test`, `demo`, `12345`)
- Key enumeration: are keys sequential or predictable?

### Basic Auth
**Indicators**: `Authorization: Basic`, base64-encoded `user:password`
**What to check**:
- Credentials in client-side JS = hardcoded credentials (CRITICAL finding)
- Default credentials: `admin:admin`, `admin:password`, etc.
- Brute-force protection: is there rate limiting on the auth endpoint?

### Cookie-Based Session
**Indicators**: `Cookie` header, `Set-Cookie`, `document.cookie`, session ID patterns
**What to check**:
- CSRF protection: is there a CSRF token alongside the session cookie?
- Cookie flags: `HttpOnly`, `Secure`, `SameSite` — check in responses
- Session fixation: can you set the session cookie before auth?
- Predictable session IDs
- Session doesn't expire after password change

### OAuth2
**Indicators**: `/oauth`, `/authorize`, `client_id`, `client_secret`, `redirect_uri`, `grant_type`
**What to check**:
- Open redirect in `redirect_uri` parameter (partial match bypass)
- Authorization code reuse
- PKCE enforcement (missing `code_verifier` accepted?)
- Token leakage via referer from redirect page
- Scope escalation: request broader scopes than granted

### Custom Auth
**Indicators**: Non-standard headers like `X-Auth-Token`, `X-Session`, `X-User-ID`, custom cookie names
**What to check**:
- Is the custom token just a user ID? (horizontal privilege escalation)
- Is validation actually happening server-side?
- Can you forge the token?
- What happens when you omit it entirely?

---

## Auth Inconsistency Detection

The most valuable analysis: find auth inconsistencies across the API.

### Same API Group, Different Auth
If you see:
```
POST /api/v1/users          → Bearer auth required
GET  /api/v1/users/{id}     → Bearer auth required  
GET  /api/v1/users/export   → No auth detected
```
The `export` endpoint is a prime candidate for broken access control.

### Method-Based Inconsistency
If you see:
```
GET    /api/resources/{id}  → No auth
POST   /api/resources       → Bearer auth
DELETE /api/resources/{id}  → No auth
```
GET and DELETE without auth while POST requires it → likely auth bug on destructive operations.

### Version-Based Inconsistency
If you see:
```
GET /v1/admin/users → No auth detected
GET /v2/admin/users → Bearer auth required
```
The v1 endpoint may still work without auth — older version with weaker controls.

### Path Parameter-Based Bypass
Check if auth is only enforced at certain nesting levels:
```
GET /api/users          → Auth required (list)
GET /api/users/{id}     → Auth required
GET /api/users/{id}/data → No auth detected
```
Deeper nested paths sometimes skip auth middleware.

---

## Generating Auth Test Recommendations

Based on Anastasis output, generate specific test cases:

### For endpoints WITH auth markers
1. Remove the auth header entirely → expect 401, check for data leakage in error
2. Use an expired/invalid token → check if validation is actually happening
3. Use a valid token from a different user → horizontal privilege escalation
4. Use a valid token from a lower-privilege user → vertical privilege escalation
5. Try different HTTP methods (GET→POST, POST→PUT) → method override bypass

### For endpoints WITHOUT auth markers
1. Simply access them → if they return data, that's the finding
2. Check if they're meant to be public by comparing with API docs
3. If they return user-specific data without auth, that's IDOR
4. Try accessing with various role tokens to check for different responses

### For endpoints with auth in query string
1. Document the pattern — api key in URL is itself a low-severity finding
2. Check referer header leakage from pages that link externally
3. Check server access logs for key exposure

---

## Auth Pattern Red Flags

Flag these patterns immediately:

| Pattern | Severity | Description |
|---------|----------|-------------|
| Admin endpoint, no auth | CRITICAL | Broken access control |
| POST/PUT/DELETE, no auth, user data | HIGH | State-changing without auth |
| Auth token in query string | LOW-MEDIUM | Token exposure in logs/referer |
| Static auth header value | HIGH | Hardcoded credentials in JS |
| `X-User-ID` as only auth | HIGH | Trivially forgeable identity |
| Mixed auth types in same API | MEDIUM | Inconsistent security model |
| Basic auth in client-side JS | CRITICAL | Plaintext credentials exposed |
| OAuth without PKCE | MEDIUM | Authorization code interception |
