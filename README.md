# Anastasis — Claude Code Skill

JavaScript endpoint discovery and attack surface mapping for bug bounty, powered by [Claude Code](https://claude.ai/code).

Say `"scan target.com"` in Claude Code and get a full API endpoint inventory with prioritized attack surface analysis.

## What It Does

```
You: "scan target.com"

Claude:
  ╔═══════════════════════════════════════════════════╗
  ║   ANASTASIS — JS Endpoint Discovery Engine        ║
  ╚═══════════════════════════════════════════════════╝

  Target:     target.com
  Endpoints:  312 unique
  With Params: 89
  Sources:    ast(198) swagger(32) graphql(8) sourcemap(74)

  CRITICAL: 4 admin endpoints without auth markers
  HIGH:     23 IDOR candidates with path params
  HIGH:     12 export endpoints (bulk data exfil)
  ...
```

Anastasis discovers JS files from **23+ passive sources**, extracts API endpoints via **AST parsing**, reconstructs **sourcemaps**, follows **webpack chunks**, and probes **API documentation** (Swagger, GraphQL, WADL, WSDL). Claude then analyzes the results through a security lens — categorizing endpoints, scoring priority, identifying auth gaps, and suggesting attack strategies.

## Requirements

- **Claude Code** — [claude.ai/code](https://claude.ai/code)
- **Node.js 18-22** — [nodejs.org](https://nodejs.org) (v22 recommended)
- **macOS / Linux / Windows (WSL)**

## Installation

```bash
git clone https://github.com/0xazanul/anastasis-skill.git
cd anastasis-skill
git clone https://github.com/0xazanul/Anastasis.git engine
./install.sh
```

The installer:
1. Checks Node.js version
2. Installs dependencies and builds the Anastasis engine
3. Symlinks the skill to `~/.claude/skills/anastasis/`

**Windows (PowerShell):**
```powershell
.\install.ps1
```

### Manual Installation

If you prefer to set it up yourself:

```bash
# 1. Clone and build engine
git clone https://github.com/0xazanul/Anastasis.git engine
cd engine && npm install && npm run build && cd ..

# 2. Symlink skill
ln -s "$(pwd)/skill" ~/.claude/skills/anastasis
```

## Usage

Once installed, just talk to Claude Code naturally:

| What you say | What happens |
|---|---|
| `scan target.com` | Standard scan — 23+ sources, endpoint extraction, attack surface analysis |
| `deep scan target.com` | Full scan — parameters, schemas, headers, auth analysis |
| `quick scan target.com` | Fast API documentation probe (~15 seconds) |
| `analyze this JS https://target.com/app.js` | Parse a single JS file |
| `scan local files ./downloaded-js/` | Offline analysis of local JS files |
| `/anastasis scan target.com` | Explicit skill invocation |

### Scan Modes

| Mode | Flags | Time | Best For |
|------|-------|------|----------|
| Quick | `--fast` | ~15s | Fast API doc probe |
| Standard | `--params` | 30-120s | Default recon |
| Deep | `--params --build-schemas --verbose --show-headers` | 1-5min | Comprehensive analysis |
| Browser | `--params -b` | 1-5min | SPAs, dynamic JS |
| Local | `-fs <path> --params --build-schemas` | 5-30s | Offline analysis |

### What You Get

After every scan, Claude produces:

1. **Attack Surface Summary** — endpoints categorized by security relevance (auth, admin, user data, payments, file upload, etc.)
2. **Priority Targets** — top endpoints ranked by bug bounty value (IDOR candidates, auth bypass, mass assignment, etc.)
3. **Auth Analysis** — auth types detected, inconsistencies between endpoints, missing auth on sensitive paths
4. **Parameter Analysis** — type-specific attack strategies (email→enumeration, url→SSRF, boolean→privilege escalation)
5. **Standalone Findings** — sourcemap exposure, API doc exposure, internal URL leakage
6. **Next Steps** — concrete testing recommendations and skill chaining suggestions

## Architecture

```
anastasis-skill/
├── engine/                 # Anastasis source (cloned separately)
│   ├── src/                #   TypeScript source
│   ├── dist/               #   Compiled JS (after build)
│   └── package.json
├── skill/                  # Claude Code skill
│   ├── SKILL.md            #   Orchestration logic
│   └── references/         #   Security analysis knowledge
│       ├── attack-surface-analysis.md
│       ├── endpoint-prioritization.md
│       ├── auth-pattern-analysis.md
│       ├── parameter-fuzzing-guide.md
│       └── integration-chaining.md
├── install.sh              # macOS/Linux installer
├── install.ps1             # Windows installer
├── uninstall.sh            # Uninstaller
└── README.md
```

### How It Works

```
You: "scan target.com"
         │
         ▼
   SKILL.md (Claude reads orchestration instructions)
         │
         ▼
   node engine/dist/scan.js -u target.com --params -o json
         │
         ▼
   Anastasis Engine (real tool, not reimplemented)
   ├── 23+ passive sources (Wayback, OTX, URLScan, GAU, ...)
   ├── Tree-Sitter AST parsing (acorn fallback)
   ├── Sourcemap reconstruction
   ├── Webpack chunk following
   ├── API doc probing (Swagger, GraphQL, WADL, WSDL)
   └── Parameter extraction with types & constraints
         │
         ▼
   JSON output → Claude reads & analyzes
         │
         ▼
   references/*.md (security knowledge applied)
         │
         ▼
   Prioritized attack surface report
```

The skill runs the **real Anastasis engine** — no parsing logic is reimplemented. Claude adds the intelligence layer: categorization, prioritization, auth analysis, and attack strategy generation.

## Skill Chaining

Anastasis integrates with other Claude Code skills:

- **js-analyzer** — After endpoint discovery, run deep JS security analysis (DOM XSS, postMessage, prototype pollution) on the discovered JS files
- **caido-mode** — Construct and replay test requests for high-priority endpoints using extracted parameter specs
- **cod-review** — If sourcemaps are recovered, run a full security code review on the original source

Claude suggests these automatically when relevant and the skill is installed.

## Compatibility

| Platform | Status | Notes |
|----------|--------|-------|
| macOS (Apple Silicon) | Fully supported | Primary development platform |
| macOS (Intel) | Fully supported | |
| Linux (x64) | Fully supported | |
| Linux (ARM64) | Supported | tree-sitter may need rebuild |
| Windows (WSL2) | Fully supported | Run inside WSL |
| Windows (native) | Supported | Use install.ps1 |

**tree-sitter compilation**: If native modules fail to compile, Anastasis automatically falls back to acorn/acorn-loose. All features work regardless — AST parsing quality is maintained through the 3-tier fallback chain.

## Uninstall

```bash
./uninstall.sh
```

Removes the skill symlink. Optionally cleans engine build artifacts.

## License

MIT

## Credits

- **Anastasis Engine** by [@0xazanul](https://github.com/0xazanul)
- **Claude Code Skill** integration and security analysis layer
