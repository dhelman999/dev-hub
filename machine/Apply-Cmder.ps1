#Requires -Version 5.1
<#
.SYNOPSIS
  Apply hub Cmder configs to C:\Programs\cmder and remove the login Startup shortcut.
#>
[CmdletBinding()]
param(
    [string]$HubRoot,
    [string]$CmderRoot = 'C:\Programs\cmder',
    [switch]$SkipAutostart
)

$ErrorActionPreference = 'Stop'

if ([string]::IsNullOrWhiteSpace($HubRoot)) {
    $HubRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
}

function Write-Step([string]$Message) {
    Write-Host "==> $Message" -ForegroundColor Cyan
}

$srcDir = Join-Path $HubRoot 'dotfiles\cmder'
$exe = Join-Path $CmderRoot 'Cmder.exe'

if (-not (Test-Path -LiteralPath $exe)) {
    Write-Warning "Cmder not found at $exe - skip apply"
    return
}

$cmderProcs = Get-Process -Name 'Cmder','ConEmu64','ConEmu' -ErrorAction SilentlyContinue
if ($cmderProcs) {
    Write-Warning 'Cmder/ConEmu appears to be running. Close it, then re-run Apply-Cmder.ps1 for a clean XML write.'
}

$configDir = Join-Path $CmderRoot 'config'
$vendorXml = Join-Path $CmderRoot 'vendor\conemu-maximus5\ConEmu.xml'
New-Item -ItemType Directory -Path $configDir -Force | Out-Null

Write-Step 'Applying Cmder curated files'
$files = @(
    @{ Name = 'user-ConEmu.xml'; Dests = @((Join-Path $configDir 'user-ConEmu.xml'), $vendorXml) },
    @{ Name = 'user_aliases.cmd'; Dests = @((Join-Path $configDir 'user_aliases.cmd')) },
    @{ Name = 'user_profile.cmd'; Dests = @((Join-Path $configDir 'user_profile.cmd')) },
    @{ Name = 'user_profile.ps1'; Dests = @((Join-Path $configDir 'user_profile.ps1')) }
)

foreach ($entry in $files) {
    $src = Join-Path $srcDir $entry.Name
    if (-not (Test-Path -LiteralPath $src)) { continue }

    foreach ($dst in $entry.Dests) {
        $parent = Split-Path -Parent $dst
        if (-not (Test-Path -LiteralPath $parent)) {
            New-Item -ItemType Directory -Path $parent -Force | Out-Null
        }
        Copy-Item -LiteralPath $src -Destination $dst -Force
        Write-Host "Copied $($entry.Name) -> $dst"
    }
}

Write-Step 'Removing Startup shortcut'
$lnkPath = Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs\Startup\Cmder.lnk'
if (Test-Path -LiteralPath $lnkPath) {
    Remove-Item -LiteralPath $lnkPath -Force
    Write-Host "Removed Startup shortcut: $lnkPath"
}
else {
    Write-Host "No Startup shortcut: $lnkPath"
}
if ($SkipAutostart) {
    Write-Host 'SkipAutostart is the default. Cmder does not start at sign-in.'
}

Write-Step 'Apply-Cmder complete'
