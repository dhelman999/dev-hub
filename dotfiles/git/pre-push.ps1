#Requires -Version 5.1
<#
.SYNOPSIS
  Opt-in git pre-push backstop. Reads the ref lines git sends on stdin.
  Denies a delete or a non-fast-forward update of main, master, or develop.
  Install with machine/Install-RepoPrePush.ps1. Apply does not write this
  into every clone.
#>
$ErrorActionPreference = 'Stop'
$policy = Join-Path $PSScriptRoot 'Test-DestructiveCommand.ps1'
if (-not (Test-Path -LiteralPath $policy)) {
    $policy = Join-Path $PSScriptRoot '..\..\machine\policy\Test-DestructiveCommand.ps1'
}
if (-not (Test-Path -LiteralPath $policy)) {
    [Console]::Error.WriteLine('Deny policy script is missing next to pre-push.ps1.')
    exit 1
}
. $policy

$raw = [Console]::In.ReadToEnd()
if ([string]::IsNullOrWhiteSpace($raw)) { exit 0 }

foreach ($line in ($raw -split "`r?`n")) {
    if ([string]::IsNullOrWhiteSpace($line)) { continue }
    $parts = $line.Trim() -split '\s+'
    if ($parts.Count -lt 4) { continue }
    $localSha = $parts[1]
    $remoteRef = $parts[2]
    $remoteSha = $parts[3]
    if (-not (Test-ProtectedBranchName $remoteRef)) { continue }
    $branch = $remoteRef -replace '^refs/heads/', ''
    if ($localSha -match '^0+$') {
        [Console]::Error.WriteLine("Blocked delete of $branch. Skill destructive-actions (Tier C) if you really mean it.")
        exit 1
    }
    if ($remoteSha -match '^0+$') { continue }

    & git merge-base --is-ancestor $remoteSha $localSha 2>$null
    if ($LASTEXITCODE -ne 0) {
        [Console]::Error.WriteLine("Blocked non-fast-forward push to $branch. Skill destructive-actions (Tier C) if you really mean a force-push.")
        exit 1
    }
}

exit 0
