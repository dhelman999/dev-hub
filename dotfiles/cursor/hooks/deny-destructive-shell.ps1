#Requires -Version 5.1
<#
.SYNOPSIS
  Cursor beforeShellExecution backstop: deny force-push to default branches
  and recursive deletes of profile / C:\Projects / a project clone root.
  Chat skill destructive-actions still owns the Tier C phrase.
#>
$ErrorActionPreference = 'Stop'

function Write-HookJson([hashtable]$Object) {
    $json = ($Object | ConvertTo-Json -Compress)
    [Console]::Out.Write($json)
}

function Get-ShellCommand([object]$Payload) {
    foreach ($name in @('command', 'Command', 'shell_command')) {
        if ($Payload.PSObject.Properties.Name -contains $name -and $Payload.$name) {
            return [string]$Payload.$name
        }
    }
    if ($Payload.PSObject.Properties.Name -contains 'input' -and $Payload.input) {
        return Get-ShellCommand $Payload.input
    }
    return ''
}

function Test-ForcePushToDefault([string]$Cmd) {
    if ($Cmd -notmatch '(?i)(^|\s|;)git(\.exe)?(\s+.*)?\bpush\b') { return $false }
    $force = $Cmd -match '(?i)--force-with-lease' -or
        $Cmd -match '(?i)--force\b' -or
        $Cmd -match '(?i)\s-f(\s|$)' -or
        $Cmd -match '(?i)\s\+(refs/heads/)?(main|master|develop)(\s|:|$)'
    if (-not $force) { return $false }
    return [bool]($Cmd -match '(?i)(^|[\s/:])(main|master|develop)(\s|:|$)')
}

function Test-MassWipePath([string]$Raw) {
    if ([string]::IsNullOrWhiteSpace($Raw)) { return $false }
    $n = $Raw.Trim().Trim('"').Trim("'")
    $n = [Environment]::ExpandEnvironmentVariables($n)
    if ($n.StartsWith('~')) {
        $n = $n -replace '^~', $env:USERPROFILE
    }
    try {
        $full = [IO.Path]::GetFullPath($n)
    }
    catch {
        $full = $n
    }
    $full = $full.TrimEnd('\', '/')
    $profile = ([IO.Path]::GetFullPath($env:USERPROFILE)).TrimEnd('\', '/')
    if ([string]::Equals($full, $profile, [StringComparison]::OrdinalIgnoreCase)) { return $true }
    if ([string]::Equals($full, 'C:\Projects', [StringComparison]::OrdinalIgnoreCase)) { return $true }
    if ($full -match '^(?i)C:\\Projects\\[^\\]+$') { return $true }
    return $false
}

function Test-RecursiveMassDelete([string]$Cmd) {
    $recursive = $Cmd -match '(?i)(^|\s|;)rm(\.exe)?\s+[^\r\n]*-(?:[A-Za-z]*r[A-Za-z]*f|[A-Za-z]*f[A-Za-z]*r)' -or
        $Cmd -match '(?i)Remove-Item[^\r\n]*-Recurse' -or
        $Cmd -match '(?i)\b(rmdir|rd)\s+/s'
    if (-not $recursive) { return $false }

    $tokens = [regex]::Matches($Cmd, '(?:"([^"]+)"|''([^'']+)''|(?<=\s)([A-Za-z]:\\[^\s]+)|(?<=\s)(~[^\s]*))')
    foreach ($m in $tokens) {
        $p = $m.Groups[1].Value
        if (-not $p) { $p = $m.Groups[2].Value }
        if (-not $p) { $p = $m.Groups[3].Value }
        if (-not $p) { $p = $m.Groups[4].Value }
        if (Test-MassWipePath $p) { return $true }
    }
    return $false
}

try {
    $raw = [Console]::In.ReadToEnd()
    if ([string]::IsNullOrWhiteSpace($raw)) {
        Write-HookJson @{ permission = 'allow' }
        exit 0
    }
    $payload = $raw | ConvertFrom-Json
    $cmd = Get-ShellCommand $payload
    if ([string]::IsNullOrWhiteSpace($cmd)) {
        Write-HookJson @{ permission = 'allow' }
        exit 0
    }

    if (Test-ForcePushToDefault $cmd) {
        Write-HookJson @{
            permission    = 'deny'
            user_message  = 'Blocked force-push to main/master/develop. Skill destructive-actions: type yes authorize permanent deletion if you really mean Tier C.'
            agent_message = 'beforeShellExecution denied git force-push to a default branch. Do not retry. Follow skill destructive-actions (Tier C).'
        }
        exit 0
    }

    if (Test-RecursiveMassDelete $cmd) {
        Write-HookJson @{
            permission    = 'deny'
            user_message  = 'Blocked recursive delete of profile, C:\Projects, or a project clone root. Skill destructive-actions (Tier C) if you really mean it.'
            agent_message = 'beforeShellExecution denied mass recursive delete. Do not retry. Follow skill destructive-actions (Tier C).'
        }
        exit 0
    }

    Write-HookJson @{ permission = 'allow' }
    exit 0
}
catch {
    # Valid JSON so failClosed does not lock every matched shell on a parse bug.
    Write-HookJson @{ permission = 'allow' }
    exit 0
}
