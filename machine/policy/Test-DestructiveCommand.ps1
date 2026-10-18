#Requires -Version 5.1
<#
.SYNOPSIS
  Shared deny checks for Cursor beforeShellExecution, Claude PreToolUse,
  and the opt-in git pre-push template. Keep this denylist short.
#>

function Get-ShellCommand([object]$Payload) {
    if ($null -eq $Payload) { return '' }

    if ($Payload.PSObject.Properties.Name -contains 'tool_input' -and $Payload.tool_input) {
        $ti = $Payload.tool_input
        if ($ti -is [string]) { return $ti }
        foreach ($name in @('command', 'Command', 'shell_command')) {
            if ($ti.PSObject.Properties.Name -contains $name -and $ti.$name) {
                return [string]$ti.$name
            }
        }
    }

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

function Test-ProtectedBranchName([string]$RefOrBranch) {
    $name = $RefOrBranch -replace '^refs/heads/', ''
    return $name -in @('main', 'master', 'develop')
}

function Test-DeleteProtectedBranch([string]$Cmd) {
    foreach ($part in ($Cmd -split '&&|;|\|')) {
        if ($part -notmatch '(?i)\bgit(\.exe)?\b') { continue }
        $bare = '(?i)(^|[\s=])(?:refs/heads/)?(main|master|develop)(\s|$)'
        $isPush = $part -match '(?i)\bgit(\.exe)?\b.*\bpush\b'
        if ($isPush -and $part -match '(?i)(^|\s)(-d|--delete)(\s|=)' -and $part -match $bare) { return $true }
        if ($isPush -and $part -match '(?i)(^|\s):(?:refs/heads/)?(main|master|develop)(\s|$)') { return $true }

        $isBranchDelete = $part -match '(?i)\bgit(\.exe)?\b.*\bbranch\b' -and
            ($part -match '(?i)(^|\s)-[dD](\s|$)' -or $part -match '(?i)--delete\b')
        if ($isBranchDelete -and $part -match $bare) { return $true }
    }
    return $false
}
