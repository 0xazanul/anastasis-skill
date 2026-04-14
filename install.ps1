# ──────────────────────────────────────────────────────────────
#  Anastasis Skill Installer (Windows / PowerShell)
#  Builds the engine + installs the Claude Code skill
# ──────────────────────────────────────────────────────────────

$ErrorActionPreference = "Stop"

$RepoDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$EngineDir = Join-Path $RepoDir "engine"
$SkillDir = Join-Path $RepoDir "skill"
$InstallTarget = Join-Path $env:USERPROFILE ".claude\skills\anastasis"

function Info($msg)  { Write-Host "[*] $msg" -ForegroundColor Cyan }
function Ok($msg)    { Write-Host "[+] $msg" -ForegroundColor Green }
function Warn($msg)  { Write-Host "[!] $msg" -ForegroundColor Yellow }
function Fail($msg)  { Write-Host "[-] $msg" -ForegroundColor Red; exit 1 }

Write-Host ""
Write-Host "  ANASTASIS - Skill Installer (Windows)" -ForegroundColor White
Write-Host ""

# ── Step 1: Prerequisites ─────────────────────────────────────

Info "Checking prerequisites..."

# Node.js
try {
    $nodeVersion = (node -v) -replace 'v', ''
    $major = [int]($nodeVersion.Split('.')[0])
    if ($major -lt 18 -or $major -gt 23) {
        Fail "Node.js v$nodeVersion detected. Requires 18-23."
    }
    Ok "Node.js v$nodeVersion detected"
} catch {
    Fail "Node.js not found. Install from https://nodejs.org"
}

# Engine
if (-not (Test-Path "$EngineDir\package.json")) {
    Fail "Engine not found at $EngineDir. Clone Anastasis into engine/"
}
Ok "Engine source found"

# Skills directory
$skillsParent = Join-Path $env:USERPROFILE ".claude\skills"
if (-not (Test-Path $skillsParent)) {
    New-Item -ItemType Directory -Path $skillsParent -Force | Out-Null
}
Ok "Claude Code skills directory ready"

# ── Step 2: Build engine ──────────────────────────────────────

Info "Installing engine dependencies..."
Push-Location $EngineDir
npm install 2>&1 | Select-Object -Last 3
Ok "Dependencies installed"

Info "Building engine..."
npm run build 2>&1 | Select-Object -Last 3

if (-not (Test-Path "$EngineDir\dist\scan.js")) {
    Fail "Build failed - dist\scan.js not found"
}
Ok "Engine built successfully"
Pop-Location

# ── Step 3: Install skill ─────────────────────────────────────

Info "Installing Claude Code skill..."

# Remove existing
if (Test-Path $InstallTarget) {
    $item = Get-Item $InstallTarget
    if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) {
        Remove-Item $InstallTarget -Force
        Info "Removed existing junction"
    } else {
        $backup = "${InstallTarget}.bak.$(Get-Date -Format 'yyyyMMddHHmmss')"
        Move-Item $InstallTarget $backup
        Warn "Existing directory backed up to $backup"
    }
}

# Create junction (Windows symlink equivalent for directories)
New-Item -ItemType Junction -Path $InstallTarget -Target $SkillDir | Out-Null
Ok "Skill linked: $InstallTarget -> $SkillDir"

if (Test-Path "$InstallTarget\SKILL.md") {
    Ok "Skill SKILL.md accessible"
} else {
    Fail "Link created but SKILL.md not accessible"
}

# ── Step 4: Done ──────────────────────────────────────────────

Write-Host ""
Write-Host "  Installation Complete" -ForegroundColor Green
Write-Host ""
Write-Host "  Engine:  $EngineDir\dist\scan.js"
Write-Host "  Skill:   $InstallTarget"
Write-Host ""
Write-Host "  Usage in Claude Code:"
Write-Host '    "scan example.com"'
Write-Host '    "deep scan target.com"'
Write-Host '    "/anastasis scan target.com"'
Write-Host ""
