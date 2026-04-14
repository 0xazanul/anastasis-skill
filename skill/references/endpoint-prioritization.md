# Endpoint Prioritization for Bug Bounty

Scoring system to rank Anastasis-discovered endpoints by bug bounty value. Focus testing effort on the highest-value targets first.

---

## Priority Scoring Formula

```
PRIORITY = base_score(method, path_pattern) 
         x auth_multiplier 
         x param_multiplier 
         x source_confidence
```

### Base Score by HTTP Method

| Method | Base Score | Rationale |
|--------|-----------|-----------|
| POST | 8 | State-changing, accepts body data, highest attack surface |
| PUT | 8 | Full resource update, mass assignment risk |
| PATCH | 7 | Partial update, field-level manipulation |
| DELETE | 7 | Destructive action, auth bypass = data loss |
| GET | 5 | Read-only but still IDOR, info disclosure |
| OPTIONS | 2 | CORS misconfiguration checking |
| HEAD | 2 | Limited attack surface |
| WS | 6 | WebSocket, often weaker auth |
| UNKNOWN | 4 | Worth investigating what methods are accepted |

### Base Score by Path Pattern

| Pattern | Multiplier | Examples |
|---------|-----------|----------|
| Admin/internal paths | x3.0 | /admin/*, /internal/*, /debug/*, /backoffice/* |
| Auth endpoints | x2.5 | /auth/*, /login, /register, /password-reset |
| Payment/financial | x2.5 | /payment/*, /checkout, /billing/*, /refund |
| File operations | x2.0 | /upload, /download/*, /export/*, /import/* |
| User data with ID param | x2.0 | /users/{id}, /profile/{userId}, /account/{id} |
| GraphQL | x1.8 | /graphql, /gql |
| Webhook/callback | x1.5 | /webhook/*, /callback/*, /notify |
| API endpoints | x1.2 | /api/*, /v1/*, /v2/* |
| Static/public | x0.5 | /public/*, /static/*, /health, /version |

### Auth Multiplier

| Auth Status | Multiplier | Rationale |
|-------------|-----------|-----------|
| No auth detected on sensitive endpoint | x3.0 | Possible broken access control — top priority |
| Auth detected but inconsistent in API group | x2.0 | May indicate auth bypass path |
| Auth detected (Bearer/JWT) | x1.0 | Standard, test for privilege escalation |
| Auth detected (API key in query) | x1.5 | API key in URL is itself a weakness (logs, referer) |
| Auth detected (Cookie) | x1.2 | Test for CSRF if no CSRF token visible |
| Public endpoint (no auth expected) | x0.5 | Lower priority unless data exposure |

### Parameter Multiplier

| Parameter Profile | Multiplier | Rationale |
|-------------------|-----------|-----------|
| 5+ body params | x2.0 | Rich attack surface, mass assignment risk |
| Has path params (IDs) | x1.8 | IDOR candidate |
| Has URL-type params | x2.0 | SSRF candidate |
| Has file/upload params | x2.0 | File upload vulnerabilities |
| Has email params | x1.5 | Account enumeration, takeover |
| Has boolean privilege params | x2.5 | isAdmin, role, verified — privilege escalation |
| 1-2 query params only | x1.0 | Standard |
| No params detected | x0.8 | Limited attack surface (but may have undocumented params) |

### Source Confidence Adjustment

| Source | Multiplier |
|--------|-----------|
| swagger, graphql (from API docs) | x1.0 (verified real) |
| ast (from code parsing) | x0.95 |
| sourcemap | x0.9 |
| nextjs-manifest, webpack-manifest | x0.85 |
| regex | x0.7 |
| chunk-crawler | x0.75 |

---

## Priority Tiers

After scoring, group endpoints:

### CRITICAL (Score > 80)
- Admin endpoints without auth
- Payment endpoints with manipulation potential
- Auth bypass paths
- File upload without restrictions
**Action**: Test immediately. These are potential high/critical bounties.

### HIGH (Score 40-80)
- IDOR candidates (user data with ID params)
- Endpoints with rich body params (mass assignment)
- GraphQL mutations without auth
- Deprecated API version endpoints
**Action**: Test after critical tier. Likely medium-high bounties.

### MEDIUM (Score 20-40)
- Standard API endpoints with auth
- Endpoints with interesting parameter types
- Historical endpoints (Wayback-only)
- Webhook endpoints
**Action**: Test when critical/high are exhausted. Potential medium bounties.

### LOW (Score < 20)
- Public read-only endpoints
- Health/status endpoints
- Static asset paths
- Well-documented standard endpoints
**Action**: Quick check for info disclosure, then move on.

---

## Quick Priority Checklist

When scanning results, immediately flag these patterns — they are almost always worth testing:

1. **POST /admin/* without auth spec** → Auth bypass, CRITICAL
2. **Any endpoint with `{id}` or `{userId}` path param** → IDOR, HIGH
3. **PUT/PATCH with 5+ body params** → Mass assignment, HIGH
4. **POST /upload or /import with file params** → Unrestricted upload, HIGH
5. **GET /users or /accounts (list endpoint)** → Bulk data exposure, HIGH
6. **DELETE without confirmation flow** → Destructive action bypass, MEDIUM-HIGH
7. **Endpoints with `url` or `webhook_url` body params** → SSRF, HIGH
8. **GraphQL mutations** → Privilege escalation, HIGH
9. **Older API version (/v1/) when /v2/ exists** → Bypass newer controls, MEDIUM
10. **Endpoints found only in Wayback/historical** → Removed but maybe functional, MEDIUM

---

## Cross-Endpoint Analysis

Beyond individual scoring, look for patterns across endpoints:

### Inconsistent Auth Patterns
If `/api/v1/users` requires Bearer auth but `/api/v1/users/export` doesn't → likely auth bug

### Missing CRUD Operations
If GET/POST/PUT exist for a resource but DELETE doesn't appear → either:
- DELETE exists but wasn't discovered (try it)
- DELETE is admin-only (test with regular user token)

### Version Discrepancies
If `/v2/users` has fewer endpoints than `/v1/users` → the removed endpoints in v1 may still work without v2's security fixes

### Parameter Drift
If the same endpoint appears multiple times with different param sets → multiple code paths, test each variant
