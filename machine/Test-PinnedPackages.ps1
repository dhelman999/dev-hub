#Requires -Version 5.1
<#
.SYNOPSIS
  Package smoke for pinned npx CLIs. Not part of verify.ps1 (verify does not download).
#>
[CmdletBinding()]
param(
    [string]$HubRoot
)

$ErrorActionPreference = 'Continue'
if ([string]::IsNullOrWhiteSpace($HubRoot)) {
    $HubRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
}
. (Join-Path $PSScriptRoot 'lib\DevHubConfig.ps1')

$npx = Get-Command npx -ErrorAction SilentlyContinue
if (-not $npx) {
    Write-Error 'npx is not on PATH'
    exit 1
}

$failed = $false
foreach ($name in @('lavish-axi', 'quota-axi')) {
    $pin = Get-DevHubPackagePin -Name $name -HubRoot $HubRoot
    if (-not $pin) {
        Write-Error "missing pin for $name"
        $failed = $true
        continue
    }
    $spec = "$name@$pin"
    Write-Host "smoke $spec"
    $help = & npx.cmd -y $spec --help 2>&1 | Out-String
    if ($LASTEXITCODE -ne 0 -or $help -notmatch [regex]::Escape($name.Split('-')[0])) {
        Write-Error "$spec help did not look healthy"
        $failed = $true
    }
    else {
        Write-Host "OK $spec"
    }
}

if ($failed) { exit 1 }
exit 0
