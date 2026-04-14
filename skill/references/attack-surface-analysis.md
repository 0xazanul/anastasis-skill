# Attack Surface Analysis Reference

Guidelines for categorizing and assessing Anastasis endpoint discovery results from a bug bounty perspective.

---

## Endpoint Categorization Taxonomy

Classify every discovered endpoint into one of these security-relevant categories. An endpoint may belong to multiple categories.

### Authentication & Session Management
**Pattern match**: path contains `auth`, `login`, `logout`, `register`, `signup`, `password`, `reset`, `verify`, `confirm`, `mfa`, `2fa`, `otp`, `token`, `refresh`, `session`, `sso`, `oauth`, `saml`, `callback`
**Security significance**: These are the keys to the kingdom. Auth bypass = critical bounty. Check for:
- Registration endpoints that allow role assignment (mass assignment)
- Password reset flows missing rate limits or with predictable tokens
- Token refresh endpoints that don't validate the old token
- OAuth callback endpoints vulnerable to open redirect
- MFA bypass via direct API calls skipping the MFA step

### User Data & Profile
**Pattern match**: path contains `user`, `profile`, `account`, `settings`, `preferences`, `me`, `self`, `personal`, `address`, `phone`, `email`
**Security significance**: IDOR goldmine. Every user-specific endpoint with an ID parameter is a potential IDOR. Check for:
- Path params like `{userId}`, `{id}`, `{accountId}` without server-side ownership validation
- Horizontal privilege escalation (access other users' data)
- Bulk data exposure via list endpoints without pagination limits

### Admin & Internal
**Pattern match**: path contains `admin`, `internal`, `debug`, `metrics`, `health`, `status`, `dashboard`, `manage`, `config`, `system`, `maintenance`, `actuator`, `monitoring`, `backoffice`
**Security significance**: These should NEVER be accessible to regular users. Finding them in client-side JS is already suspicious. Check for:
- Missing auth entirely (biggest win)
- Auth but with insufficient role checks (vertical privilege escalation)
- Debug endpoints leaking stack traces, configs, or env vars
- Health/metrics endpoints exposing infrastructure details

### File Operations
**Pattern match**: path contains `upload`, `download`, `media`, `files`, `images`, `attachments`, `documents`, `export`, `import`, `csv`, `pdf`, `assets`, `storage`, `blob`
**Security significance**: File operations are consistently high-severity. Check for:
- Unrestricted file upload (type, size, content validation)
- Path traversal in download endpoints
- SSRF via URL-based file import
- Sensitive data in export endpoints (missing auth, excessive data)

### Payment & Financial
**Pattern match**: path contains `payment`, `pay`, `billing`, `checkout`, `cart`, `order`, `invoice`, `subscription`, `plan`, `pricing`, `refund`, `credit`, `charge`, `stripe`, `transaction`
**Security significance**: Business logic bugs here have direct financial impact. Check for:
- Price manipulation in cart/checkout flows
- Race conditions in payment processing
- IDOR on order/invoice endpoints
- Subscription tier bypass

### API Versioned Endpoints
**Pattern match**: path contains `/v1/`, `/v2/`, `/v3/`, `api-version`, version query params
**Security significance**: Older API versions often have weaker security controls, missing rate limits, or bypass newer restrictions. If both `/v1/users` and `/v2/users` exist, test v1 for bugs that were fixed in v2.

### GraphQL
**Pattern match**: path is `/graphql`, `/gql`, `/graphql-api`, `/api/graphql`
**Security significance**: GraphQL introspection enabled = info disclosure finding. Beyond that:
- Check for mutation access without auth
- Look for nested query depth attacks (DoS)
- Batch query abuse
- Authorization bypass on specific resolvers

### WebSocket
**Pattern match**: `ws://`, `wss://`, path contains `socket`, `ws`, `realtime`, `live`, `stream`
**Security significance**: WebSocket endpoints often have weaker auth than REST. Check for:
- Missing origin validation (CSWSH)
- Message injection
- Missing auth after initial handshake

### Third-Party Integrations
**Pattern match**: path contains `webhook`, `callback`, `notify`, `hook`, `integration`, `slack`, `stripe`, `github`, `zapier`, `aws`
**Security significance**: Webhook endpoints may accept unvalidated external input. Check for:
- Missing signature verification on incoming webhooks
- SSRF via webhook URL configuration
- Information disclosure in webhook payloads

---

## Source Type Significance

Anastasis reports where each endpoint was discovered. Use this for confidence assessment:

| Source | Confidence | Significance |
|--------|-----------|--------------|
| `ast` | High (0.8-1.0) | Extracted from actual code. Very reliable. |
| `swagger` / `graphql` | Very High (0.95-1.0) | From official API docs. Definitely real endpoints. API doc exposure is itself a finding. |
| `sourcemap` | High (0.8-0.95) | From reconstructed original source. Sourcemap exposure is itself a finding. |
| `regex` | Medium (0.5-0.8) | Pattern-matched. May have false positives. Verify before reporting. |
| `nextjs-manifest` / `webpack-manifest` | High (0.85-0.95) | From build manifests. Real routes. Manifest exposure is a finding. |
| `well-known` / `sitemap` | High (0.9-1.0) | From standard discovery. Verified accessible. |
| `service-worker` | Medium-High (0.7-0.9) | From service worker cache. May include internal endpoints. |
| `chunk-crawler` | Medium (0.6-0.85) | From following webpack chunks. Good signal but may include unused routes. |

### Historical vs. Live Endpoints
Endpoints found only via Wayback Machine / CommonCrawl but NOT in current JS:
- May indicate removed but still functional endpoints (test them!)
- May indicate endpoints moved behind auth
- Flag as "historical — verify accessibility"

---

## Framework Detection Implications

### Next.js Applications
- `_next/data/` endpoints contain server-side props — check for data leakage
- `__NEXT_DATA__` on pages may expose server-side secrets
- API routes under `/api/` may have different auth than page routes
- Server Actions (POST to page routes) may bypass client-side validation

### React Router / SPA
- All routes are client-side; the real attack surface is the API layer
- Focus on API endpoints, not page routes
- Look for route guards that only exist client-side (bypassable)

### Vue / Nuxt
- Similar to React/Next.js patterns
- Nuxt server routes under `/api/` or `/_nuxt/`
- Check `asyncData` / `useFetch` calls for server-side data exposure

---

## Standalone Findings (Report Without Further Testing)

These Anastasis discoveries are security findings by themselves:

1. **Source map exposure** — If Anastasis successfully reconstructed source from `.map` files, that's an Information Disclosure finding. Severity: Medium-High.
2. **Swagger/OpenAPI exposure** — Public API documentation reveals the entire attack surface. Severity: Low-Medium (depends on program).
3. **GraphQL introspection** — Full schema exposure. Severity: Low-Medium.
4. **Build manifest exposure** — `_next/build-manifest.json`, `webpack-manifest.json` reveal application structure. Severity: Low.
5. **Internal/staging URLs in production JS** — URLs containing `staging.`, `dev.`, `internal.`, `localhost`. Severity: Low-Medium (info disclosure, possible SSRF target).
6. **Hardcoded credentials** — If Anastasis extracts headers with static auth tokens. Severity: High-Critical.
