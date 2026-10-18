#Requires -Version 5.1
<#
.SYNOPSIS
  Copy the hub pre-push template into one repo. Does not walk other clones.
#>
[CmdletBinding()]
param(
    [string]$Repo = (Get-Location).Path,
    [string]$HubRoot
)

$ErrorActionPreference = 'Stop'
if ([string]::IsNullOrWhiteSpace($HubRoot)) {
    $HubRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
}

$gitDir = Join-Path $Repo '.git'
if (-not (Test-Path -LiteralPath $gitDir)) {
    throw "Not a git repo: $Repo"
}

$hooksDir = Join-Path $gitDir 'hooks'
if (-not (Test-Path -LiteralPath $hooksDir)) {
    New-Item -ItemType Directory -Path $hooksDir -Force | Out-Null
}

$policySrc = Join-Path $HubRoot 'machine\policy\Test-DestructiveCommand.ps1'
$prePushSrc = Join-Path $HubRoot 'dotfiles\git\pre-push.ps1'
$hookPath = Join-Path $hooksDir 'pre-push'
$ps1 = (Join-Path $hooksDir 'pre-push.ps1') -replace '\\', '/'
$hookBody = "#!/bin/sh`nexec powershell.exe -NoProfile -ExecutionPolicy Bypass -File `"$ps1`"`n"

function Test-SameText([string]$Path, [string]$Incoming) {
    if (-not (Test-Path -LiteralPath $Path)) { return $true }
    $existing = (Get-Content -LiteralPath $Path -Raw) -replace "`r`n", "`n"
    $incoming = $Incoming -replace "`r`n", "`n"
    return $existing.Trim() -eq $incoming.Trim()
}

$policyDest = Join-Path $hooksDir 'Test-DestructiveCommand.ps1'
$prePushDest = Join-Path $hooksDir 'pre-push.ps1'
foreach ($pair in @(
        @{ Path = $policyDest; Incoming = (Get-Content -LiteralPath $policySrc -Raw) },
        @{ Path = $prePushDest; Incoming = (Get-Content -LiteralPath $prePushSrc -Raw) },
        @{ Path = $hookPath; Incoming = $hookBody }
    )) {
    if (-not (Test-SameText $pair.Path $pair.Incoming)) {
        Write-Warning "Replacing $($pair.Path); it differs from the hub pre-push template."
    }
}

Copy-Item -LiteralPath $policySrc -Destination $policyDest -Force
Copy-Item -LiteralPath $prePushSrc -Destination $prePushDest -Force
Set-Content -LiteralPath $hookPath -Value $hookBody -Encoding ascii -NoNewline

Write-Host "Installed pre-push template -> $hookPath"
