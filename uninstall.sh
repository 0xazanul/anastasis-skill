#!/usr/bin/env bash
set -euo pipefail

INSTALL_TARGET="$HOME/.claude/skills/anastasis"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

info()  { echo -e "${CYAN}[*]${NC} $1"; }
ok()    { echo -e "${GREEN}[+]${NC} $1"; }
warn()  { echo -e "${YELLOW}[!]${NC} $1"; }

echo ""
echo "  Anastasis Skill — Uninstaller"
echo ""

# Remove skill symlink/directory
if [ -L "$INSTALL_TARGET" ]; then
    rm "$INSTALL_TARGET"
    ok "Removed skill symlink at $INSTALL_TARGET"
elif [ -d "$INSTALL_TARGET" ]; then
    rm -rf "$INSTALL_TARGET"
    ok "Removed skill directory at $INSTALL_TARGET"
else
    warn "No skill installation found at $INSTALL_TARGET"
fi

# Optionally clean engine build artifacts
REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
ENGINE_DIR="$REPO_DIR/engine"

if [ -d "$ENGINE_DIR/dist" ] || [ -d "$ENGINE_DIR/node_modules" ]; then
    echo ""
    read -p "  Clean engine build artifacts (dist/, node_modules/)? [y/N] " -n 1 -r
    echo ""
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        rm -rf "$ENGINE_DIR/dist" "$ENGINE_DIR/node_modules"
        ok "Engine build artifacts cleaned"
    else
        info "Engine build artifacts kept"
    fi
fi

echo ""
ok "Uninstall complete"
echo ""
