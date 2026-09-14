#Requires -Version 5.1
<#
.SYNOPSIS
  Soft Claude Code check: `claude` on PATH. No hard failure. Do not auto-install.
#>
[CmdletBinding()]
param(
    [string]$HubRoot
)

$ErrorActionPreference = 'Continue'

if ([string]::IsNullOrWhiteSpace($HubRoot)) {
    $HubRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
}

function Write-Step([string]$Message) {
    Write-Host "==> $Message" -ForegroundColor Cyan
}

Write-Step 'Claude Code (optional / soft)'

$claude = Get-Command claude -ErrorAction SilentlyContinue
if (-not $claude) {
    Write-Host 'Claude Code CLI not on PATH - skipping (manual install).'
    Write-Host '  Docs: https://code.claude.com/docs/en/overview'
    Write-Host '  Then: rebuild -Target Agent -AgentSurface Claude -SkipPackages'
    return
}

Write-Host "OK Claude Code: $($claude.Source)"
$ver = & claude --version 2>$null
if ($ver) {
    Write-Host "  $ver"
}

Write-Host 'Lavish still applies on this surface (skill lavish / npx -y lavish-axi).'
Write-Host 'Provider routing (Bedrock, ZDR, CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC) is org/local env - not set by this hub. Check with /status.'
