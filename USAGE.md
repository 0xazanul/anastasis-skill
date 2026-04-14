# Usage Guide

## Quick Start

After installation, open Claude Code and just type what you want:

```
scan target.com
```

That's it. Anastasis discovers endpoints, Claude analyzes them.

---

## Commands

### Scan a Domain

```
scan target.com
```

Runs a standard scan: discovers JS files from 23+ passive sources, parses them for API endpoints, extracts parameters, and produces a prioritized attack surface report.

### Deep Scan

```
deep scan target.com
```

Full analysis with parameter schemas, headers, auth specs, and verbose output. Takes longer but gives you everything.

### Quick Recon

```
quick scan target.com
```

Fast API documentation probe only (~15 seconds). Checks for Swagger, GraphQL, WADL, WSDL, manifests.

### Analyze a JS File

```
analyze https://target.com/static/js/main.abc123.js
```

Parse a single JS bundle URL directly. Great when you already know which file to look at.

### Scan Local Files

```
scan local files in ./downloaded-js/
```

Offline analysis. No network needed. Point it at a file or directory of JS files.

### Batch Scan

```
scan these domains: target1.com, target2.com, target3.com
```

Scans multiple targets and analyzes each.

### Explicit Invocation

```
/anastasis scan target.com
```

Use the `/anastasis` prefix if you want to be explicit about which skill to invoke.

---

## Controlling the Scan

### Speed Up

```
scan target.com faster
```

Increases concurrency to 20 parallel requests.

### Be Gentle

```
scan target.com gently
```

Reduces concurrency to 3 to avoid rate limits or blocks.

### Browser Mode

```
browser scan target.com
```

Launches headless Chromium to discover dynamically loaded JS. Use for SPAs or React/Vue apps that load JS on demand.

### API Docs Only

```
check swagger and graphql on target.com
```

Only probes for API documentation — no JS file parsing.

---

## Working with Results

### Get Raw JSON

```
show me the raw output
```

Displays the full JSON from the last scan.

### Save Results

```
scan target.com and save results to ~/bounty/target-recon.json
```

### Go Deeper

After a scan, you can ask:

```
go deeper on the auth endpoints
```

```
which endpoints are most likely to have IDOR?
```

```
show me all the export endpoints
```

```
analyze the parameter types for SSRF candidates
```

### Compare Scans

```
compare the scan results from target-old.json and target-new.json
```

Shows new endpoints, removed endpoints, and changed parameters.

---

## Chaining with Other Skills

After a scan completes, Claude will suggest relevant follow-ups if you have other skills installed:

### JS Security Analysis

```
run js-analyzer on the discovered JS files
```

Finds DOM XSS, postMessage vulnerabilities, prototype pollution, hardcoded secrets in the JS files Anastasis discovered.

### Request Replay

```
test the high-priority endpoints in caido
```

Constructs and replays HTTP requests using extracted parameter specs.

### Source Code Review

```
review the recovered sourcemap sources
```

If Anastasis found sourcemaps, run a full security code review on the original source.

---

## Examples

### Bug Bounty Recon Flow

```
1. "scan target.com"
   → Get full endpoint inventory + attack surface analysis

2. "which endpoints look most vulnerable?"
   → Claude highlights IDOR candidates, missing auth, etc.

3. "run js-analyzer on the main bundle"
   → Deep JS security analysis for client-side vulns

4. "test the admin endpoints in caido"
   → Replay requests to verify findings
```

### Quick Triage

```
"quick scan target.com"
→ 15 seconds later: "No Swagger/GraphQL found. 10 JS files discovered."

"ok do the full scan"
→ 90 seconds later: "312 endpoints found. 23 IDOR candidates. 4 admin endpoints without auth."
```

### Offline Analysis

```
"scan local files in ~/downloads/target-js/"
→ Parses all JS files in the directory
→ Full attack surface analysis without any network requests
```

---

## Tips

- **Start with a standard scan** — it covers most cases in 30-120 seconds
- **Use deep scan** for high-value targets where you want every parameter and schema
- **Use quick scan** when you just want to check if API docs are exposed
- **Use browser scan** if standard scan finds very few endpoints on a known SPA
- **The analysis is the value** — Anastasis finds endpoints, Claude tells you which ones to test first and why
