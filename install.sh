#!/usr/bin/env bash
set -euo pipefail

# ──────────────────────────────────────────────────────────────
#  Anastasis Skill Installer
#  Builds the engine + installs the Claude Code skill
# ──────────────────────────────────────────────────────────────

REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
ENGINE_DIR="$REPO_DIR/engine"
SKILL_DIR="$REPO_DIR/skill"
INSTALL_TARGET="$HOME/.claude/skills/anastasis"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m'

info()  { echo -e "${CYAN}[*]${NC} $1"; }
ok()    { echo -e "${GREEN}[+]${NC} $1"; }
warn()  { echo -e "${YELLOW}[!]${NC} $1"; }
fail()  { echo -e "${RED}[-]${NC} $1"; exit 1; }

echo ""
echo -e "${BOLD}╔═══════════════════════════════════════════════════╗${NC}"
echo -e "${BOLD}║   ANASTASIS — Skill Installer                     ║${NC}"
echo -e "${BOLD}╚═══════════════════════════════════════════════════╝${NC}"
echo ""

# ── Step 1: Check prerequisites ────────────────────────────────

info "Checking prerequisites..."

# Node.js
if ! command -v node &>/dev/null; then
    fail "Node.js not found. Install Node.js 18-22: https://nodejs.org"
fi

NODE_VERSION=$(node -v | sed 's/v//' | cut -d. -f1)
if [ "$NODE_VERSION" -lt 18 ] || [ "$NODE_VERSION" -gt 23 ]; then
    fail "Node.js v$NODE_VERSION detected. Requires 18-23. Run: nvm install 22"
fi
ok "Node.js v$(node -v | sed 's/v//') detected"

# npm
if ! command -v npm &>/dev/null; then
    fail "npm not found"
fi
ok "npm $(npm -v) detected"

# Engine directory
if [ ! -d "$ENGINE_DIR" ]; then
    fail "Engine directory not found at $ENGINE_DIR. Clone Anastasis into engine/"
fi

if [ ! -f "$ENGINE_DIR/package.json" ]; then
    fail "No package.json in $ENGINE_DIR. Is this the Anastasis repository?"
fi
ok "Engine source found"

# Claude Code skills directory
if [ ! -d "$HOME/.claude" ]; then
    warn "~/.claude not found — creating it"
    mkdir -p "$HOME/.claude/skills"
fi

if [ ! -d "$HOME/.claude/skills" ]; then
    mkdir -p "$HOME/.claude/skills"
fi
ok "Claude Code skills directory ready"

# ── Step 2: Build engine ───────────────────────────────────────

info "Installing engine dependencies..."
cd "$ENGINE_DIR"

npm install 2>&1 | tail -3
ok "Dependencies installed"

info "Building engine..."
npm run build 2>&1 | tail -3

if [ ! -f "$ENGINE_DIR/dist/scan.js" ]; then
    fail "Build failed — dist/scan.js not found"
fi
ok "Engine built successfully"

# Quick sanity test
if node "$ENGINE_DIR/dist/scan.js" --help &>/dev/null; then
    ok "Engine CLI verified"
else
    warn "Engine CLI test returned non-zero (may still work)"
fi

# ── Step 3: Install skill ─────────────────────────────────────

info "Installing Claude Code skill..."

# Remove existing install (symlink or directory)
if [ -L "$INSTALL_TARGET" ]; then
    rm "$INSTALL_TARGET"
    info "Removed existing symlink"
elif [ -d "$INSTALL_TARGET" ]; then
    warn "Existing skill directory found at $INSTALL_TARGET"
    warn "Backing up to ${INSTALL_TARGET}.bak"
    mv "$INSTALL_TARGET" "${INSTALL_TARGET}.bak.$(date +%s)"
fi

# Create symlink
ln -s "$SKILL_DIR" "$INSTALL_TARGET"
ok "Skill symlinked: $INSTALL_TARGET -> $SKILL_DIR"

# Verify symlink resolves
if [ -f "$INSTALL_TARGET/SKILL.md" ]; then
    ok "Skill SKILL.md accessible"
else
    fail "Symlink created but SKILL.md not accessible"
fi

# ── Step 4: Verify ────────────────────────────────────────────

echo ""
echo -e "${BOLD}╔═══════════════════════════════════════════════════╗${NC}"
echo -e "${BOLD}║   Installation Complete                            ║${NC}"
echo -e "${BOLD}╚═══════════════════════════════════════════════════╝${NC}"
echo ""
echo -e "  Engine:  ${GREEN}$ENGINE_DIR/dist/scan.js${NC}"
echo -e "  Skill:   ${GREEN}$INSTALL_TARGET${NC}"
echo ""
echo -e "  ${BOLD}Usage in Claude Code:${NC}"
echo -e "    \"scan example.com\""
echo -e "    \"deep scan target.com\""
echo -e "    \"analyze this JS file https://target.com/app.js\""
echo -e "    \"/anastasis scan target.com\""
echo ""
