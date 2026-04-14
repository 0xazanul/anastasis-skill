# Integration Chaining Reference

How to chain Anastasis results with other Claude Code skills for comprehensive security testing.

---

## Anastasis → js-analyzer

**When to chain**: After Anastasis discovers JS file URLs during domain scanning.
**Value**: Anastasis finds endpoints; js-analyzer finds client-side vulnerabilities (DOM XSS, postMessage, prototype pollution, secrets) in the same JS files.

### Bridge Format

Anastasis discovery phase produces JS file URLs. Pass these to js-analyzer:

1. From Anastasis stdout (during scan), note the discovered JS file URLs
2. For the most interesting files (large bundles, files with many endpoints), download them:
   ```bash
   curl -sL "https://target.com/static/js/main.abc123.js" -o /tmp/target-main.js
   ```
3. Invoke js-analyzer on the downloaded files:
   - "Run js-analyzer on /tmp/target-main.js"
   - js-analyzer will perform its own phases (secrets, DOM XSS, postMessage, etc.)

### Priority Files for js-analyzer
After Anastasis scan, prioritize these JS files for deep analysis:
- The largest bundle file (contains most application logic)
- Files containing auth-related endpoints
- Files with admin/internal endpoint references
- Files where sourcemaps were found (js-analyzer can use original source)

---

## Anastasis → caido-mode

**When to chain**: After Anastasis extracts endpoints with full parameter specs (--params mode).
**Value**: Automatically construct and replay HTTP requests for the high-priority endpoints.

### Bridge Format

Transform Anastasis RequestSpec JSON into Caido replay commands:

For each high-priority endpoint from Anastasis:
```json
{
  "path": "/api/users/{userId}",
  "method": "GET",
  "pathParams": [{"name": "userId", "type": "uuid"}],
  "headers": [{"name": "Authorization", "value": "Bearer <token>"}]
}
```

Construct a curl command or Caido request:
```bash
# Using caido-mode replay
caido-client replay --method GET --path "/api/users/TARGET_UUID" \
  --header "Authorization: Bearer USER_TOKEN"
```

### Workflow
1. Run Anastasis scan with `--params`
2. Identify top 10 priority endpoints from analysis
3. Ask user for auth tokens (if not already available from Caido history)
4. Use caido-mode to:
   - Search HTTP history for existing requests to these endpoints
   - Replay with modified parameters (IDOR testing)
   - Create findings for confirmed vulnerabilities

---

## Anastasis → cod-review

**When to chain**: When Anastasis recovers original source code via sourcemap reconstruction.
**Value**: Full security code review on the recovered source — server-side logic analysis, auth implementation review, business logic bugs.

### Bridge Format

1. Anastasis sourcemap reconstruction saves recovered files (check scan output for paths)
2. If sourcemaps revealed original source structure:
   - "Run cod-review on the recovered source files in /tmp/anastasis-sources/"
   - cod-review will perform its full multi-agent security review

### When Sourcemaps Are Found
Flag this as an immediate finding:
- **Finding**: Source Map Information Disclosure
- **Severity**: Medium-High
- **Impact**: Full application source code exposed, revealing business logic, internal APIs, comments with sensitive info, developer file paths

Then offer: "Want me to run a full security code review on the recovered sources?"

---

## Anastasis → dogfood / agent-browser

**When to chain**: When Anastasis finds endpoints that need browser-based testing.
**Value**: Automated testing of endpoints that require session context, CSRF tokens, or multi-step flows.

### Use Cases
- Testing OAuth flows discovered by Anastasis
- Navigating admin panels found at discovered admin endpoints
- Testing file upload endpoints with actual browser interaction
- Verifying CSRF protection (or lack thereof) on state-changing endpoints

---

## Data Flow Summary

```
                    ┌──────────────┐
                    │   Anastasis  │
                    │  (Endpoints) │
                    └──────┬───────┘
                           │
              ┌────────────┼────────────┐
              │            │            │
              v            v            v
      ┌───────────┐ ┌──────────┐ ┌───────────┐
      │js-analyzer│ │caido-mode│ │cod-review  │
      │(Client    │ │(Request  │ │(Source     │
      │ vulns)    │ │ replay)  │ │ audit)     │
      └───────────┘ └──────────┘ └───────────┘
              │            │            │
              v            v            v
      ┌─────────────────────────────────────┐
      │       Unified Bug Bounty Report     │
      └─────────────────────────────────────┘
```

---

## Checking Skill Availability

Before suggesting a chain, verify the skill exists:
```bash
ls ~/.claude/skills/js-analyzer/SKILL.md 2>/dev/null && echo "AVAILABLE" || echo "NOT_INSTALLED"
ls ~/.claude/skills/caido-mode/SKILL.md 2>/dev/null && echo "AVAILABLE" || echo "NOT_INSTALLED"
ls ~/.claude/skills/cod-review/SKILL.md 2>/dev/null && echo "AVAILABLE" || echo "NOT_INSTALLED"
```

Only suggest chains for installed skills. If a relevant skill is not installed, mention it as an option the user could add.
