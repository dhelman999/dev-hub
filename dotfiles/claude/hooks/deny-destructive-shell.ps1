#Requires -Version 5.1
<#
.SYNOPSIS
  Claude Code PreToolUse backstop: deny force-push to default branches
  and recursive deletes of profile / C:\Projects / a project clone root.
  Chat skill destructive-actions still owns the Tier C phrase.

  Stdin is Claude Code hook JSON (tool_input.command). Deny uses
  hookSpecificOutput.permissionDecision plus exit 2 (Windows PreToolUse
  has ignored JSON-only deny in some versions).
#>
$ErrorActionPreference = 'Stop'

function Write-HookJson([object]$Object) {
    $json = ($Object | ConvertTo-Json -Compress -Depth 6)
    [Console]::Out.Write($json)
}

function Write-PreToolDecision {
    param(
        [Parameter(Mandatory)][ValidateSet('allow', 'deny')][string]$Decision,
        [string]$Reason
    )

    $output = [pscustomobject]@{
        hookEventName        = 'PreToolUse'
        permissionDecision   = $Decision
    }
    if ($Reason) {
        $output | Add-Member -NotePropertyName permissionDecisionReason -NotePropertyValue $Reason
    }

    Write-HookJson ([pscustomobject]@{ hookSpecificOutput = $output })
}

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

try {
    $raw = [Console]::In.ReadToEnd()
    if ([string]::IsNullOrWhiteSpace($raw)) {
        Write-PreToolDecision -Decision 'allow'
        exit 0
    }
    $payload = $raw | ConvertFrom-Json
    $cmd = Get-ShellCommand $payload
    if ([string]::IsNullOrWhiteSpace($cmd)) {
        Write-PreToolDecision -Decision 'allow'
        exit 0
    }

    if (Test-ForcePushToDefault $cmd) {
        $reason = 'Blocked force-push to main/master/develop. Skill destructive-actions: type yes authorize permanent deletion if you really mean Tier C.'
        [Console]::Error.WriteLine($reason)
        Write-PreToolDecision -Decision 'deny' -Reason $reason
        exit 2
    }

    if (Test-RecursiveMassDelete $cmd) {
        $reason = 'Blocked recursive delete of profile, C:\Projects, or a project clone root. Skill destructive-actions (Tier C) if you really mean it.'
        [Console]::Error.WriteLine($reason)
        Write-PreToolDecision -Decision 'deny' -Reason $reason
        exit 2
    }

    Write-PreToolDecision -Decision 'allow'
    exit 0
}
catch {
    Write-PreToolDecision -Decision 'allow'
    exit 0
}
