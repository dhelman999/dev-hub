#Requires -Version 5.1
<#
.SYNOPSIS
  Cursor beforeShellExecution backstop. Policy lives in
  machine/policy/Test-DestructiveCommand.ps1 (copied beside this script on apply).
#>
$ErrorActionPreference = 'Stop'

function Write-HookJson([hashtable]$Object) {
    $json = ($Object | ConvertTo-Json -Compress)
    [Console]::Out.Write($json)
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
    Write-HookJson @{
        permission    = 'deny'
        user_message  = 'Deny policy script is missing next to the Cursor hook.'
        agent_message = 'Test-DestructiveCommand.ps1 missing. Do not retry the matched command.'
    }
    exit 0
}
. $policy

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

    if ((Test-ForcePushToDefault $cmd) -or (Test-DeleteProtectedBranch $cmd)) {
        Write-HookJson @{
            permission    = 'deny'
            user_message  = 'Blocked force-push or delete of main/master/develop. Skill destructive-actions: type yes authorize permanent deletion if you really mean Tier C.'
            agent_message = 'beforeShellExecution denied a Tier C git change to a protected branch. Do not retry. Follow skill destructive-actions (Tier C).'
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
    # Valid JSON so failClosed does not block every matched shell on a parse bug.
    Write-HookJson @{ permission = 'allow' }
    exit 0
}
