#Requires -Version 5.1
<#
.SYNOPSIS
  Build-acceptance test for an applied hub. No package downloads.
  Exit non-zero when a check fails.
#>
[CmdletBinding()]
param(
    [string]$HubRoot,
    [string]$PersonalHubRoot = 'C:\Projects\dev-hub-personal'
)

$ErrorActionPreference = 'Continue'
if ([string]::IsNullOrWhiteSpace($HubRoot)) {
    $HubRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
}

. (Join-Path $PSScriptRoot 'lib\DevHubConfig.ps1')

$failures = New-Object System.Collections.Generic.List[string]

function Add-Fail([string]$Message) {
    $script:failures.Add($Message)
    Write-Host "FAIL $Message" -ForegroundColor Red
}

function Add-Ok([string]$Message) {
    Write-Host "OK $Message"
}

foreach ($root in @('C:\Programs', 'C:\Projects')) {
    if (Test-Path -LiteralPath $root) { Add-Ok "root $root" }
    else { Add-Fail "missing root $root" }
}

$node = Get-Command node -ErrorAction SilentlyContinue
if ($node) { Add-Ok "node $($node.Source)" }
else { Add-Fail 'node is not on PATH' }

function Test-JunctionTarget([string]$LinkPath, [string]$Expected) {
    if (-not (Test-Path -LiteralPath $LinkPath)) {
        Add-Fail "missing junction $LinkPath"
        return
    }
    $item = Get-Item -LiteralPath $LinkPath -Force
    $isJunction = ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0
    if (-not $isJunction) {
        $marker = Join-Path $LinkPath '.dev-hub-skill-catalog'
        if (-not (Test-Path -LiteralPath $marker)) {
            Add-Fail "not a junction: $LinkPath"
            return
        }
        $overrides = Get-DevHubConfig -HubRoot $HubRoot -PersonalHubRoot $PersonalHubRoot -Section skill_overrides
        if ($overrides.Count -eq 0) {
            Add-Fail "skill catalog $LinkPath is active but skill_overrides is empty"
            return
        }
        $script:catalogOk = $true
        foreach ($name in @($overrides.Keys)) {
            $child = Join-Path $LinkPath $name
            $childItem = Get-Item -LiteralPath $child -Force -ErrorAction SilentlyContinue
            $childJunction = $childItem -and (($childItem.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0)
            if (-not $childJunction) {
                Add-Fail "override $name is not a junction at $child"
                $script:catalogOk = $false
                continue
            }
            $current = $childItem.Target
            if ($current -is [array]) { $current = $current[0] }
            $want = [string]$overrides[$name]
            if (-not (Test-Path -LiteralPath $want)) {
                Add-Fail "skill_overrides.$name target missing: $want"
                $script:catalogOk = $false
                continue
            }
            $resolved = (Resolve-Path -LiteralPath $current).Path
            $expected = (Resolve-Path -LiteralPath $want).Path
            if ($resolved -ne $expected) {
                Add-Fail "override $name -> $resolved (expected $expected)"
                $script:catalogOk = $false
            }
            if (-not (Test-Path -LiteralPath (Join-Path $expected 'SKILL.md'))) {
                Add-Fail "skill_overrides.$name has no SKILL.md"
                $script:catalogOk = $false
            }
        }
        if ($script:catalogOk) { Add-Ok "skill catalog $LinkPath" }
        return
    }
    $current = $item.Target
    if ($current -is [array]) { $current = $current[0] }
    $resolved = (Resolve-Path -LiteralPath $current).Path
    $want = (Resolve-Path -LiteralPath $Expected).Path
    if ($resolved -eq $want) { Add-Ok "junction $LinkPath" }
    else { Add-Fail "junction $LinkPath -> $resolved (expected $want)" }
}

$skills = Join-Path $HubRoot 'agent\skills'
foreach ($link in @(
        (Join-Path $env:USERPROFILE '.cursor\skills'),
        (Join-Path $env:USERPROFILE '.claude\skills'),
        (Join-Path $env:USERPROFILE '.agents\skills')
    )) {
    Test-JunctionTarget $link $skills
}

$agentsLink = Join-Path $env:USERPROFILE 'AGENTS.md'
if (-not (Test-Path -LiteralPath $agentsLink)) {
    Add-Fail "missing $agentsLink"
}
else {
    $agentsItem = Get-Item -LiteralPath $agentsLink -Force
    if ($agentsItem.LinkType -eq 'HardLink') { Add-Ok 'AGENTS.md hardlink' }
    else {
        $links = @(& fsutil hardlink list $agentsLink 2>$null)
        if ($links.Count -ge 2) { Add-Ok 'AGENTS.md hardlink' }
        else { Add-Fail 'AGENTS.md is not a hardlink' }
    }
}

$required = @(
    'machine\policy\Test-DestructiveCommand.ps1',
    'dotfiles\cursor\hooks\deny-destructive-shell.ps1',
    'dotfiles\claude\hooks\deny-destructive-shell.ps1',
    'dotfiles\git\pre-push.ps1',
    'machine\pins.yaml',
    'machine\config.defaults.yml'
)
foreach ($rel in $required) {
    $path = Join-Path $HubRoot $rel
    if (Test-Path -LiteralPath $path) { Add-Ok $rel }
    else { Add-Fail "missing $rel" }
}

$defs = Select-String -Path (Join-Path $HubRoot 'machine\policy\Test-DestructiveCommand.ps1'), (Join-Path $HubRoot 'dotfiles\cursor\hooks\deny-destructive-shell.ps1'), (Join-Path $HubRoot 'dotfiles\claude\hooks\deny-destructive-shell.ps1') -Pattern 'function Test-ForcePushToDefault' -ErrorAction SilentlyContinue
if (@($defs).Count -eq 1) { Add-Ok 'one Test-ForcePushToDefault definition' }
else { Add-Fail 'Test-ForcePushToDefault must live only in the shared policy' }

$config = Get-DevHubConfig -HubRoot $HubRoot -PersonalHubRoot $PersonalHubRoot -ProjectRoot $HubRoot
$agentsCap = [int]$config['verify.agents_md_max_lines']
$descCap = [int]$config['verify.skill_description_max_chars']
$bodyCap = [int]$config['verify.skill_body_max_lines']

$agentsFile = Join-Path $HubRoot 'agent\AGENTS.md'
$agentsLines = @(Get-Content -LiteralPath $agentsFile).Count
if ($agentsLines -le $agentsCap) { Add-Ok "AGENTS.md $agentsLines/$agentsCap lines" }
else { Add-Fail "AGENTS.md has $agentsLines lines (cap $agentsCap)" }

function Get-SkillFrontMatter([string]$Text) {
    if ($Text -match "(?s)^---\r?\n(.*?)\r?\n---") { return $Matches[1] }
    return ''
}

function Get-SkillDescription([string]$FrontMatter) {
    if ($FrontMatter -match "(?s)(?:^|\n)description:\s*>-?\s*\r?\n(.*?)(?=\r?\n[A-Za-z0-9_-]+:|\z)") {
        $lines = $Matches[1] -split '\r?\n' | ForEach-Object { $_.Trim() } | Where-Object { $_ }
        return ($lines -join ' ')
    }
    if ($FrontMatter -match '(?m)^description:\s*(.+)$') { return $Matches[1].Trim() }
    return ''
}

Get-ChildItem -LiteralPath $skills -Directory | ForEach-Object {
    $md = Join-Path $_.FullName 'SKILL.md'
    if (-not (Test-Path -LiteralPath $md)) { return }
    $text = Get-Content -LiteralPath $md -Raw
    $front = Get-SkillFrontMatter $text
    $exempt = $front -match '(?m)^budget:\s*exempt\s*$'
    $desc = Get-SkillDescription $front
    if ($desc.Length -gt $descCap) {
        Add-Fail "$($_.Name) description is $($desc.Length) chars (cap $descCap)"
    }
    $body = $text -replace "(?s)^---\r?\n.*?\r?\n---\r?\n", ''
    $bodyLines = @($body -split '\r?\n').Count
    if (-not $exempt -and $bodyLines -gt $bodyCap) {
        Add-Fail "$($_.Name) SKILL.md body is $bodyLines lines (cap $bodyCap)"
    }
}
Add-Ok 'skill size scan finished'

$hookSmoke = Join-Path $PSScriptRoot 'Test-ClaudeHook.ps1'
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File $hookSmoke
if ($LASTEXITCODE -ne 0) { Add-Fail 'Claude deny-hook smoke' }
else { Add-Ok 'Claude deny-hook smoke' }

$policySmoke = Join-Path $PSScriptRoot 'Test-DenyPolicy.ps1'
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File $policySmoke
if ($LASTEXITCODE -ne 0) { Add-Fail 'deny-policy smoke' }
else { Add-Ok 'deny-policy smoke' }

$overrideSmoke = Join-Path $PSScriptRoot 'Test-SkillOverrides.ps1'
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File $overrideSmoke
if ($LASTEXITCODE -ne 0) { Add-Fail 'skill-override config smoke' }
else { Add-Ok 'skill-override config smoke' }

$noMistakesSmoke = Join-Path $PSScriptRoot 'Test-NoMistakesSkill.ps1'
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File $noMistakesSmoke
if ($LASTEXITCODE -ne 0) { Add-Fail 'no-mistakes config and evals smoke' }
else { Add-Ok 'no-mistakes config and evals smoke' }

$pins = Import-DevHubYamlFile (Join-Path $HubRoot 'machine\pins.yaml')
$npm = Get-Command npm -ErrorAction SilentlyContinue
if (-not $pins.ContainsKey('floating.treehouse')) {
    Add-Fail 'pins.yaml must name treehouse as floating'
}
else {
    Add-Ok 'treehouse recorded as floating'
}
if (-not $npm) {
    Write-Host 'WARN npm missing; pin registry check skipped'
}
else {
    foreach ($key in @($pins.Keys | Where-Object { $_.StartsWith('packages.') })) {
        $name = $key.Substring('packages.'.Length)
        $pin = [string]$pins[$key]
        $pinned = (& npm.cmd view "$name@$pin" version 2>$null | Out-String).Trim()
        $latestText = (& npm.cmd view $name version 2>$null | Out-String).Trim()
        if (-not $pinned -and -not $latestText) {
            Write-Host "WARN npm view $name unreachable; pin not confirmed"
        }
        elseif ($latestText -and -not $pinned) {
            Add-Fail "$name pin $pin was not found on npm (latest $latestText)"
        }
        elseif ($pinned -ne $pin) {
            Add-Fail "$name pin $pin does not match npm view"
        }
        else {
            Add-Ok "$name pin $pin is on npm"
            if ($latestText -and $latestText -ne $pin) {
                Write-Host "WARN $name pin $pin is behind npm latest $latestText. Rebuild keeps this pin. Update with .\machine\Update-PinnedPackages.ps1 -Apply"
            }
        }
    }
}

if ($failures.Count -gt 0) {
    Write-Host "$($failures.Count) BAT failure(s)" -ForegroundColor Red
    exit 1
}

Write-Host 'verify.ps1 passed'
exit 0
