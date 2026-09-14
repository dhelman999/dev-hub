#Requires -Version 5.1
<#
.SYNOPSIS
  If this repo has AGENTS.md and no CLAUDE.md, write a stub that @-includes AGENTS.md.
  Claude Code loads CLAUDE.md; Cursor loads AGENTS.md. Rebuild cannot stamp every clone.
#>
[CmdletBinding()]
param(
    [string]$ProjectRoot
)

$ErrorActionPreference = 'Stop'

if ([string]::IsNullOrWhiteSpace($ProjectRoot)) {
    $ProjectRoot = (Get-Location).Path
}

$agents = Join-Path $ProjectRoot 'AGENTS.md'
$claude = Join-Path $ProjectRoot 'CLAUDE.md'

if (-not (Test-Path -LiteralPath $agents)) {
    Write-Host "No AGENTS.md at $ProjectRoot - skip"
    exit 0
}

if (Test-Path -LiteralPath $claude) {
    Write-Host "CLAUDE.md already exists: $claude"
    exit 0
}

@(
    '@AGENTS.md'
    ''
) | Set-Content -LiteralPath $claude -Encoding utf8
Write-Host "Wrote $claude (@AGENTS.md)"
