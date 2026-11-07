#Requires -Version 5.1
<#
.SYNOPSIS
  Show or apply pin bumps for machine/pins.yaml.
  Rebuild does not run this. A newer npm release leaves the installed pin in place.
.PARAMETER Apply
  Write the chosen version into pins.yaml, then run Test-PinnedPackages.ps1.
  Without -Apply, only print current pin vs npm latest.
.PARAMETER Name
  One package under packages: (for example lavish-axi). Default: every pinned package.
.PARAMETER Version
  Exact version to write. Requires -Name and -Apply. Without -Version, -Apply uses npm latest.
#>
[CmdletBinding()]
param(
    [switch]$Apply,
    [string]$Name,
    [string]$Version,
    [string]$HubRoot
)

$ErrorActionPreference = 'Stop'
if ([string]::IsNullOrWhiteSpace($HubRoot)) {
    $HubRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
}
. (Join-Path $PSScriptRoot 'lib\DevHubConfig.ps1')

if ($Version -and -not $Name) {
    Write-Error '-Version requires -Name'
    exit 1
}
if ($Version -and -not $Apply) {
    Write-Error '-Version requires -Apply'
    exit 1
}

$npm = Get-Command npm -ErrorAction SilentlyContinue
if (-not $npm) {
    Write-Error 'npm is not on PATH'
    exit 1
}

function Get-NpmDistVersion([string]$Spec) {
    $prev = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    $text = (& npm.cmd view $Spec version 2>$null | Out-String).Trim()
    $ErrorActionPreference = $prev
    if (-not $text) { return $null }
    $line = @($text -split "`r?`n" | Where-Object { $_.Trim() }) | Select-Object -Last 1
    return $line.Trim()
}

$pinsPath = Join-Path $HubRoot 'machine\pins.yaml'
$pins = Import-DevHubYamlFile $pinsPath
$names = @($pins.Keys | Where-Object { $_.StartsWith('packages.') } | ForEach-Object { $_.Substring('packages.'.Length) } | Sort-Object)
if ($Name) {
    if ($names -notcontains $Name) {
        Write-Error "no packages.$Name entry in $pinsPath"
        exit 1
    }
    $names = @($Name)
}
if ($names.Count -eq 0) {
    Write-Error "no packages: entries in $pinsPath"
    exit 1
}

$plan = @()
foreach ($pkg in $names) {
    $pin = [string]$pins["packages.$pkg"]
    $target = $Version
    if (-not $target) {
        $target = Get-NpmDistVersion $pkg
        if (-not $target) {
            Write-Error "npm view $pkg version returned nothing"
            exit 1
        }
    }
    else {
        $resolved = Get-NpmDistVersion "$pkg@$target"
        if ($resolved -ne $target) {
            Write-Error "$pkg@$target was not found on npm"
            exit 1
        }
    }
    $plan += [pscustomobject]@{ Name = $pkg; Pin = $pin; Target = $target }
}

foreach ($row in $plan) {
    if ($row.Pin -eq $row.Target) {
        Write-Host "OK $($row.Name) pin $($row.Pin) matches target"
    }
    else {
        Write-Host "DRIFT $($row.Name) pin $($row.Pin) -> $($row.Target)"
    }
}

$changes = @($plan | Where-Object { $_.Pin -ne $_.Target })
if ($changes.Count -eq 0) {
    Write-Host 'pins.yaml already matches the requested versions'
    exit 0
}
if (-not $Apply) {
    Write-Host 'No file written. Re-run with -Apply to update machine\pins.yaml and smoke the new pins.'
    exit 0
}

$utf8 = New-Object System.Text.UTF8Encoding $false
$original = [System.IO.File]::ReadAllText($pinsPath)
$updated = $original
foreach ($row in $changes) {
    $pkgName = $row.Name
    $pkgTarget = $row.Target
    $pattern = "(?m)^(\s+)$([regex]::Escape($pkgName)):[ \t]+\S+[ \t]*"
    $replacement = '${1}' + $pkgName + ': ' + $pkgTarget
    $next = [regex]::Replace($updated, $pattern, $replacement, 1)
    if ($next -eq $updated) {
        Write-Error "could not rewrite packages.$pkgName in $pinsPath"
        exit 1
    }
    $updated = $next
}

[System.IO.File]::WriteAllText($pinsPath, $updated, $utf8)
Write-Host "Wrote $pinsPath"
Write-Host 'Running Test-PinnedPackages.ps1'
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'Test-PinnedPackages.ps1') -HubRoot $HubRoot
if ($LASTEXITCODE -ne 0) {
    [System.IO.File]::WriteAllText($pinsPath, $original, $utf8)
    Write-Error 'pin smoke failed; restored the previous pins.yaml'
    exit 1
}
Write-Host 'Pin update applied and smoke passed'
exit 0
