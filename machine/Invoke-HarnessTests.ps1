#Requires -Version 5.1
<#
.SYNOPSIS
  bat = verify.ps1. smoke = path-mapped checks for the current diff. full = bat plus pin smoke plus the eval list.
#>
[CmdletBinding()]
param(
    [ValidateSet('bat', 'smoke', 'full')]
    [string]$Profile = 'bat',
    [string]$HubRoot
)

$ErrorActionPreference = 'Stop'
if ([string]::IsNullOrWhiteSpace($HubRoot)) {
    $HubRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
}

function Invoke-Bat {
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $HubRoot 'machine\verify.ps1') -HubRoot $HubRoot
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}

function Get-ChangedPaths {
    Push-Location $HubRoot
    $prev = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $out = & git -c core.safecrlf=false diff --name-only HEAD 2>$null
        $staged = & git -c core.safecrlf=false diff --name-only --cached 2>$null
        $untracked = & git -c core.safecrlf=false ls-files --others --exclude-standard 2>$null
        return @($out + $staged + $untracked) | Where-Object { $_ } | Select-Object -Unique
    }
    finally {
        $ErrorActionPreference = $prev
        Pop-Location
    }
}

switch ($Profile) {
    'bat' { Invoke-Bat; exit 0 }
    'full' {
        Invoke-Bat
        & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $HubRoot 'machine\Test-PinnedPackages.ps1') -HubRoot $HubRoot
        if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
        Write-Host 'Human-authored evals (not executed by this script):'
        Write-Host '  agent/skills/no-mistakes/evals/evals.json'
        Write-Host '  agent/skills/grounding/evals/evals.json'
        Write-Host '  agent/skills/handoff/evals/evals.json'
        Write-Host '  agent/skills/context-engineering/evals/evals.json'
        exit 0
    }
    'smoke' {
        $map = Get-Content -LiteralPath (Join-Path $HubRoot 'machine\smoke-map.json') -Raw | ConvertFrom-Json
        $changed = @(Get-ChangedPaths)
        if ($changed.Count -eq 0) {
            Write-Host 'smoke: no changed paths'
            exit 0
        }
        $ran = @{}
        foreach ($rule in $map.rules) {
            $hit = $false
            foreach ($path in $changed) {
                $norm = ($path -replace '\\', '/')
                foreach ($prefix in $rule.paths) {
                    if ($norm.StartsWith($prefix) -or $norm -eq $prefix.TrimEnd('/')) { $hit = $true }
                }
            }
            if (-not $hit) { continue }
            if ($ran.ContainsKey($rule.id)) { continue }
            $ran[$rule.id] = $true
            Write-Host "smoke: $($rule.id)"
            if ($rule.run -eq 'bat') { Invoke-Bat }
            elseif ($rule.run -eq 'pins') {
                & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $HubRoot 'machine\Test-PinnedPackages.ps1') -HubRoot $HubRoot
                if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
            }
            elseif ($rule.eval) {
                Write-Host "  human eval $($rule.eval)"
            }
        }
        if ($ran.Count -eq 0) { Write-Host 'smoke: no mapped paths in this diff' }
        exit 0
    }
}
