#Requires -Version 5.1
<#
.SYNOPSIS
  Claude Code PreToolUse backstop. Policy lives in
  machine/policy/Test-DestructiveCommand.ps1 (copied beside this script on apply).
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
        hookEventName      = 'PreToolUse'
        permissionDecision = $Decision
    }
    if ($Reason) {
        $output | Add-Member -NotePropertyName permissionDecisionReason -NotePropertyValue $Reason
    }

    Write-HookJson ([pscustomobject]@{ hookSpecificOutput = $output })
}

function Resolve-DenyPolicy {
    $beside = Join-Path $PSScriptRoot 'Test-DestructiveCommand.ps1'
    if (Test-Path -LiteralPath $beside) { return $beside }
    $hub = Join-Path $PSScriptRoot '..\..\..\machine\policy\Test-DestructiveCommand.ps1'
    if (Test-Path -LiteralPath $hub) { return $hub }
    return $null
}

$policy = Resolve-DenyPolicy
if (-not $policy) {
    $reason = 'Deny policy script is missing next to the Claude hook.'
    [Console]::Error.WriteLine($reason)
    Write-PreToolDecision -Decision 'deny' -Reason $reason
    exit 2
}
. $policy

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

    if ((Test-ForcePushToDefault $cmd) -or (Test-DeleteProtectedBranch $cmd)) {
        $reason = 'Blocked force-push or delete of main/master/develop. Skill destructive-actions: type yes authorize permanent deletion if you really mean Tier C.'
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
