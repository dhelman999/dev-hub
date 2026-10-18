#Requires -Version 5.1
<#
.SYNOPSIS
  Create/repair Agent junctions and hardlinks, and optional Dev config links.
#>
[CmdletBinding()]
param(
    [ValidateSet('Dev', 'Agent', 'All')]
    [string]$Target = 'All',

    [ValidateSet('Both', 'Cursor', 'Claude')]
    [string]$AgentSurface = 'Both',

    [string]$HubRoot,

    [string]$PersonalHubRoot = 'C:\Projects\dev-hub-personal'
)

$ErrorActionPreference = 'Stop'

if ([string]::IsNullOrWhiteSpace($HubRoot)) {
    $HubRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
}

function Write-Step([string]$Message) {
    Write-Host "==> $Message" -ForegroundColor Cyan
}

function Ensure-Dir([string]$Path) {
    if (-not (Test-Path -LiteralPath $Path)) {
        New-Item -ItemType Directory -Path $Path -Force | Out-Null
    }
}

function Set-DirectoryJunction {
    param(
        [Parameter(Mandatory)][string]$LinkPath,
        [Parameter(Mandatory)][string]$TargetPath
    )

    if (-not (Test-Path -LiteralPath $TargetPath)) {
        throw "Junction target missing: $TargetPath"
    }

    if (Test-Path -LiteralPath $LinkPath) {
        $item = Get-Item -LiteralPath $LinkPath -Force
        $isJunction = ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0

        if ($isJunction) {
            $current = $item.Target
            if ($current -is [array]) { $current = $current[0] }

            if ($current -and ((Resolve-Path -LiteralPath $current).Path -eq (Resolve-Path -LiteralPath $TargetPath).Path)) {
                Write-Host "OK junction: $LinkPath"
                return
            }

            Write-Step "Replacing junction: $LinkPath"
            cmd /c "rmdir `"$LinkPath`""
            if ($LASTEXITCODE -ne 0) { throw "Failed to remove junction: $LinkPath" }
        }
        else {
            throw "Refusing to replace non-junction path: $LinkPath"
        }
    }
    else {
        Ensure-Dir (Split-Path -Parent $LinkPath)
    }

    cmd /c "mklink /J `"$LinkPath`" `"$TargetPath`""
    if ($LASTEXITCODE -ne 0) { throw "mklink /J failed for $LinkPath" }
    Write-Host "Created junction: $LinkPath -> $TargetPath"
}

function Set-FileHardLink {
    param(
        [Parameter(Mandatory)][string]$LinkPath,
        [Parameter(Mandatory)][string]$TargetPath
    )

    if (-not (Test-Path -LiteralPath $TargetPath)) {
        throw "Hardlink target missing: $TargetPath"
    }

    Ensure-Dir (Split-Path -Parent $LinkPath)

    if (Test-Path -LiteralPath $LinkPath) {
        Remove-Item -LiteralPath $LinkPath -Force
    }

    New-Item -ItemType HardLink -Path $LinkPath -Target $TargetPath | Out-Null
    Write-Host "Hardlinked: $LinkPath -> $TargetPath"
}

function Test-HideFromCatalog {
    param([Parameter(Mandatory)][string]$SkillDir)

    $skillMd = Join-Path $SkillDir 'SKILL.md'
    if (-not (Test-Path -LiteralPath $skillMd)) {
        return $false
    }

    $head = Get-Content -LiteralPath $skillMd -TotalCount 40 -ErrorAction SilentlyContinue
    return [bool]($head -match '^\s*hide-from-catalog:\s*true\s*$')
}

function Remove-DirectoryJunction {
    param([Parameter(Mandatory)][string]$LinkPath)

    if (-not (Test-Path -LiteralPath $LinkPath)) {
        return
    }

    $item = Get-Item -LiteralPath $LinkPath -Force
    $isJunction = ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0
    if (-not $isJunction) {
        throw "Refusing to remove non-junction path: $LinkPath"
    }

    cmd /c "rmdir `"$LinkPath`""
    if ($LASTEXITCODE -ne 0) { throw "Failed to remove junction: $LinkPath" }
    Write-Host "Removed junction (hide-from-catalog): $LinkPath"
}

# Junctioned personal skill names are PII, so they are excluded locally instead of
# in the tracked .gitignore. Git on Windows would otherwise walk into the junction.
function Update-PersonalSkillExcludes {
    param([string[]]$LinkedNames)

    $excludeFile = Join-Path $HubRoot '.git\info\exclude'
    if (-not (Test-Path -LiteralPath (Split-Path -Parent $excludeFile))) {
        return
    }

    $beginMarker = '# BEGIN personal skill junctions (managed by machine/link.ps1)'
    $endMarker = '# END personal skill junctions'

    $existing = @()
    if (Test-Path -LiteralPath $excludeFile) {
        $existing = @(Get-Content -LiteralPath $excludeFile)
    }

    $kept = New-Object System.Collections.Generic.List[string]
    $inBlock = $false
    foreach ($line in $existing) {
        if ($line -eq $beginMarker) { $inBlock = $true; continue }
        if ($line -eq $endMarker) { $inBlock = $false; continue }
        if (-not $inBlock) { $kept.Add($line) }
    }

    while ($kept.Count -gt 0 -and [string]::IsNullOrWhiteSpace($kept[$kept.Count - 1])) {
        $kept.RemoveAt($kept.Count - 1)
    }

    $block = New-Object System.Collections.Generic.List[string]
    if ($LinkedNames.Count -gt 0) {
        $block.Add('')
        $block.Add($beginMarker)
        foreach ($name in ($LinkedNames | Sort-Object)) {
            $block.Add("agent/skills/$name/")
        }
        $block.Add($endMarker)
    }

    Set-Content -LiteralPath $excludeFile -Value @($kept + $block) -Encoding ascii
    Write-Host "Local git exclude updated for $($LinkedNames.Count) personal skill junction(s)"
}

function Link-PersonalSkills {
    param(
        [string]$PublicSkillsDir,
        [string]$PersonalRoot
    )

    if ([string]::IsNullOrWhiteSpace($PersonalRoot)) {
        $PersonalRoot = 'C:\Projects\dev-hub-personal'
    }

    $personalSkills = Join-Path $PersonalRoot 'skills'
    if (-not (Test-Path -LiteralPath $personalSkills)) {
        Write-Host "Personal hub not found at $PersonalRoot (optional) - skipping personal skills"
        return
    }

    Write-Step "Optional personal skills from $PersonalRoot"
    $names = Get-ChildItem -LiteralPath $personalSkills -Directory -ErrorAction SilentlyContinue |
        Select-Object -ExpandProperty Name

    if (-not $names) {
        Write-Host 'Personal skills folder is empty'
        return
    }

    $linked = New-Object System.Collections.Generic.List[string]

    foreach ($name in $names) {
        $target = Join-Path $personalSkills $name
        $link = Join-Path $PublicSkillsDir $name

        if (Test-HideFromCatalog -SkillDir $target) {
            Remove-DirectoryJunction -LinkPath $link
            Write-Host "Skip catalog-hidden personal skill (not linked into agent discovery)"
            continue
        }

        Set-DirectoryJunction -LinkPath $link -TargetPath $target
        $linked.Add($name)
    }

    Update-PersonalSkillExcludes -LinkedNames @($linked)
}

function Escape-JsonString([string]$Text) {
    return $Text.Replace('\', '\\').Replace('"', '\"')
}

function Merge-ClaudeSettings {
    param(
        [Parameter(Mandatory)][string]$HubSettingsPath,
        [Parameter(Mandatory)][string]$DestPath,
        [Parameter(Mandatory)][string]$HookScriptPath
    )

    $hookCmd = 'powershell.exe -NoProfile -ExecutionPolicy Bypass -File "' + $HookScriptPath + '"'
    $hubFilled = Join-Path $env:TEMP 'dev-hub-claude-settings-hub.json'
    $rawHub = Get-Content -LiteralPath $HubSettingsPath -Raw -Encoding UTF8
    $rawHub = $rawHub.Replace('HOOK_COMMAND_PLACEHOLDER', (Escape-JsonString $hookCmd))
    $utf8 = New-Object System.Text.UTF8Encoding $false
    [IO.File]::WriteAllText($hubFilled, $rawHub, $utf8)

    if (Test-Path -LiteralPath $DestPath) {
        $backup = "$DestPath.dev-hub-backup"
        if (-not (Test-Path -LiteralPath $backup)) {
            Copy-Item -LiteralPath $DestPath -Destination $backup -Force
            Write-Host "Backed up Claude settings -> $backup"
        }
    }

    $node = Get-Command node -ErrorAction SilentlyContinue
    if (-not $node) {
        Copy-Item -LiteralPath $hubFilled -Destination $DestPath -Force
        Write-Host "Wrote Claude Code hooks (no Node to merge) -> $DestPath"
        return
    }

    $merger = @'
const fs = require("fs");
const destPath = process.argv[2];
const hubPath = process.argv[3];
const marker = "deny-destructive-shell.ps1";
const hub = JSON.parse(fs.readFileSync(hubPath, "utf8"));
let dest = {};
if (fs.existsSync(destPath)) {
  try { dest = JSON.parse(fs.readFileSync(destPath, "utf8")); }
  catch (e) { console.error("invalid dest json"); process.exit(2); }
}
if (!dest.hooks) dest.hooks = {};
let pre = dest.hooks.PreToolUse;
if (!pre) pre = [];
if (!Array.isArray(pre)) pre = [pre];
function cmdOf(entry) {
  const hooks = entry && entry.hooks;
  const list = Array.isArray(hooks) ? hooks : (hooks ? [hooks] : []);
  return list.map(h => (h && h.command) || "").join("");
}
pre = pre.filter(e => cmdOf(e).indexOf(marker) === -1);
const hubPre = hub.hooks && hub.hooks.PreToolUse;
const add = Array.isArray(hubPre) ? hubPre : (hubPre ? [hubPre] : []);
dest.hooks.PreToolUse = pre.concat(add);
fs.writeFileSync(destPath, JSON.stringify(dest, null, 2) + "\n");
'@

    $jsPath = Join-Path $env:TEMP 'dev-hub-merge-claude-settings.js'
    [IO.File]::WriteAllText($jsPath, $merger, $utf8)
    & node $jsPath $DestPath $hubFilled
    if ($LASTEXITCODE -ne 0) {
        Write-Warning "Claude settings merge failed; hub template copied."
        Copy-Item -LiteralPath $hubFilled -Destination $DestPath -Force
    }
    else {
        Write-Host "Merged Claude Code hooks -> $DestPath"
    }
}

function Invoke-ClaudeHookSmoke {
    param([Parameter(Mandatory)][string]$HookScriptPath)

    if (-not (Test-Path -LiteralPath $HookScriptPath)) { return }

    $tester = Join-Path $PSScriptRoot 'Test-ClaudeHook.ps1'
    if (-not (Test-Path -LiteralPath $tester)) { return }

    $prev = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $tester -HookScriptPath $HookScriptPath
        if ($LASTEXITCODE -eq 0) {
            Write-Host 'OK Claude deny-destructive-shell smoke (allow echo / deny force-push, wipe, protected-branch delete)'
        }
        else {
            Write-Warning "Claude hook smoke unexpected (exit $LASTEXITCODE). Skill destructive-actions still applies."
        }
    }
    finally {
        $ErrorActionPreference = $prev
    }
}

function Install-SkillCatalog {
    param(
        [Parameter(Mandatory)][string]$LinkPath,
        [Parameter(Mandatory)][string]$HubSkills,
        [hashtable]$Overrides
    )

    $markerName = '.dev-hub-skill-catalog'
    if (-not $Overrides) { $Overrides = @{} }

    if ($Overrides.Count -eq 0) {
        if (Test-Path -LiteralPath $LinkPath) {
            $item = Get-Item -LiteralPath $LinkPath -Force
            $isJunction = ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0
            $marker = Join-Path $LinkPath $markerName
            if (-not $isJunction -and (Test-Path -LiteralPath $marker)) {
                Get-ChildItem -LiteralPath $LinkPath -Force | ForEach-Object {
                    $childJunction = ($_.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0
                    if ($childJunction) {
                        cmd /c "rmdir `"$($_.FullName)`"" | Out-Null
                    }
                    elseif ($_.Name -eq $markerName) {
                        Remove-Item -LiteralPath $_.FullName -Force
                    }
                    else {
                        throw "Refusing to clear non-junction skill catalog entry: $($_.FullName)"
                    }
                }
                Remove-Item -LiteralPath $LinkPath -Force
            }
        }
        Set-DirectoryJunction -LinkPath $LinkPath -TargetPath $HubSkills
        return
    }

    foreach ($name in @($Overrides.Keys)) {
        $target = [string]$Overrides[$name]
        $skillMd = Join-Path $target 'SKILL.md'
        if (-not (Test-Path -LiteralPath $skillMd)) {
            throw "skill_overrides.$name is not a skill directory (missing SKILL.md): $target"
        }
    }

    if (Test-Path -LiteralPath $LinkPath) {
        $item = Get-Item -LiteralPath $LinkPath -Force
        $isJunction = ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0
        if ($isJunction) {
            cmd /c "rmdir `"$LinkPath`"" | Out-Null
            if ($LASTEXITCODE -ne 0) { throw "Failed to remove skills junction: $LinkPath" }
        }
    }

    Ensure-Dir $LinkPath
    Set-Content -LiteralPath (Join-Path $LinkPath $markerName) -Value 'managed by machine/link.ps1' -Encoding ascii

    $wanted = @{}
    Get-ChildItem -LiteralPath $HubSkills -Directory | ForEach-Object { $wanted[$_.Name] = $_.FullName }
    foreach ($name in @($Overrides.Keys)) { $wanted[$name] = [string]$Overrides[$name] }

    foreach ($name in @($wanted.Keys)) {
        Set-DirectoryJunction -LinkPath (Join-Path $LinkPath $name) -TargetPath $wanted[$name]
    }

    Get-ChildItem -LiteralPath $LinkPath -Force | ForEach-Object {
        if ($_.Name -eq $markerName) { return }
        $childJunction = ($_.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0
        if ($childJunction -and -not $wanted.ContainsKey($_.Name)) {
            cmd /c "rmdir `"$($_.FullName)`"" | Out-Null
            if ($LASTEXITCODE -ne 0) { throw "Failed to remove stale skill junction: $($_.FullName)" }
            Write-Host "Removed stale skill junction: $($_.FullName)"
        }
    }
    Write-Host "Skill catalog with $($Overrides.Count) override(s): $LinkPath"
}

function Link-AgentShared {
    $skills = Join-Path $HubRoot 'agent\skills'
    $surface = $AgentSurface

    Write-Step "Agent skills junctions (surface=$surface)"
    Link-PersonalSkills -PublicSkillsDir $skills -PersonalRoot $PersonalHubRoot

    . (Join-Path $PSScriptRoot 'lib\DevHubConfig.ps1')
    $skillOverrides = Get-DevHubConfig -HubRoot $HubRoot -PersonalHubRoot $PersonalHubRoot -Section skill_overrides
    if ($surface -ne 'Claude') {
        Install-SkillCatalog -LinkPath (Join-Path $env:USERPROFILE '.cursor\skills') -HubSkills $skills -Overrides $skillOverrides
    }
    Install-SkillCatalog -LinkPath (Join-Path $env:USERPROFILE '.claude\skills') -HubSkills $skills -Overrides $skillOverrides
    Install-SkillCatalog -LinkPath (Join-Path $env:USERPROFILE '.agents\skills') -HubSkills $skills -Overrides $skillOverrides

    Write-Step 'Agent memory hardlinks'
    . (Join-Path $PSScriptRoot 'Merge-AgentsMd.ps1')
    $agentsMd = Resolve-AgentsMdLivePath -HubRoot $HubRoot -PersonalHubRoot $PersonalHubRoot
    Ensure-Dir (Join-Path $env:USERPROFILE '.claude')
    Set-FileHardLink -LinkPath (Join-Path $env:USERPROFILE 'AGENTS.md') -TargetPath $agentsMd
    Set-FileHardLink -LinkPath (Join-Path $env:USERPROFILE '.claude\CLAUDE.md') -TargetPath $agentsMd
    Set-FileHardLink -LinkPath (Join-Path $env:USERPROFILE '.claude\AGENTS.md') -TargetPath $agentsMd

    $templateDir = Join-Path $env:USERPROFILE '.dev-hub\git-hooks'
    Ensure-Dir $templateDir
    Copy-Item -LiteralPath (Join-Path $HubRoot 'machine\policy\Test-DestructiveCommand.ps1') -Destination (Join-Path $templateDir 'Test-DestructiveCommand.ps1') -Force
    Copy-Item -LiteralPath (Join-Path $HubRoot 'dotfiles\git\pre-push.ps1') -Destination (Join-Path $templateDir 'pre-push.ps1') -Force
    Write-Host "Copied pre-push template -> $templateDir (opt in per repo with Install-RepoPrePush.ps1)"
}

function Restore-CursorEditorLayout {
    param([Parameter(Mandatory)][string]$HubRoot)

    $layoutFile = Join-Path $HubRoot 'dotfiles\cursor\editor-layout.json'
    $db = Join-Path $env:APPDATA 'Cursor\User\globalStorage\state.vscdb'
    if (-not (Test-Path -LiteralPath $layoutFile)) { return }
    if (-not (Test-Path -LiteralPath $db)) {
        Write-Host 'Cursor state database not found. Layout restore runs after Cursor is installed.'
        return
    }
    $sqlite = Get-Command sqlite3 -ErrorAction SilentlyContinue
    if (-not $sqlite) {
        Write-Warning 'sqlite3 missing; skip Cursor editor layout restore'
        return
    }

    $layout = Get-Content -LiteralPath $layoutFile -Raw | ConvertFrom-Json
    $prev = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    foreach ($prop in $layout.PSObject.Properties) {
        $key = $prop.Name.Replace("'", "''")
        $value = ([string]$prop.Value).Replace("'", "''")
        @"
UPDATE ItemTable SET value = '$value' WHERE key = '$key';
INSERT INTO ItemTable (key, value)
SELECT '$key', '$value' WHERE NOT EXISTS (SELECT 1 FROM ItemTable WHERE key = '$key');
"@ | & sqlite3 $db
        if ($LASTEXITCODE -ne 0) {
            $ErrorActionPreference = $prev
            Write-Warning "Could not write Cursor layout key $key. Close Cursor and run Agent apply again."
            return
        }
    }
    $ErrorActionPreference = $prev
    Write-Host 'Restored Cursor editor layout (mode and model on the agent input, editor kept visible). Close Cursor before Agent apply so an open session does not overwrite these keys on exit.'
}

function Link-Cursor {
    $cursorSettingsSrc = Join-Path $HubRoot 'dotfiles\cursor\settings.json'
    $cursorSettingsDst = Join-Path $env:APPDATA 'Cursor\User\settings.json'

    if (Test-Path -LiteralPath $cursorSettingsSrc) {
        Write-Step 'Cursor settings.json'
        Ensure-Dir (Split-Path -Parent $cursorSettingsDst)

        if (Test-Path -LiteralPath $cursorSettingsDst) {
            $backup = "$cursorSettingsDst.dev-hub-backup"
            if (-not (Test-Path -LiteralPath $backup)) {
                Copy-Item -LiteralPath $cursorSettingsDst -Destination $backup -Force
            }
        }

        Copy-Item -LiteralPath $cursorSettingsSrc -Destination $cursorSettingsDst -Force
        Write-Host "Copied Cursor settings -> $cursorSettingsDst"
        Restore-CursorEditorLayout -HubRoot $HubRoot
    }

    $keySrc = Join-Path $HubRoot 'dotfiles\cursor\keybindings.json'
    $keyDst = Join-Path $env:APPDATA 'Cursor\User\keybindings.json'

    if (Test-Path -LiteralPath $keySrc) {
        Copy-Item -LiteralPath $keySrc -Destination $keyDst -Force
        Write-Host "Copied Cursor keybindings -> $keyDst"
    }

    $rulesSrcDir = Join-Path $HubRoot 'dotfiles\cursor\rules'
    $rulesDstDir = Join-Path $env:USERPROFILE '.cursor\rules'
    if (Test-Path -LiteralPath $rulesSrcDir) {
        Write-Step 'Cursor rules (.mdc)'
        Ensure-Dir $rulesDstDir
        Get-ChildItem -LiteralPath $rulesSrcDir -File -Filter '*.mdc' | ForEach-Object {
            $dst = Join-Path $rulesDstDir $_.Name
            Copy-Item -LiteralPath $_.FullName -Destination $dst -Force
            Write-Host "Copied Cursor rule -> $dst"
        }
    }

    $cmdSrcDir = Join-Path $HubRoot 'dotfiles\cursor\commands'
    $cmdDstDir = Join-Path $env:USERPROFILE '.cursor\commands'
    if (Test-Path -LiteralPath $cmdSrcDir) {
        Write-Step 'Cursor slash commands'
        Ensure-Dir $cmdDstDir
        Get-ChildItem -LiteralPath $cmdSrcDir -File -Filter '*.md' | ForEach-Object {
            $dst = Join-Path $cmdDstDir $_.Name
            Copy-Item -LiteralPath $_.FullName -Destination $dst -Force
            Write-Host "Copied Cursor command -> $dst"
        }
        # Retired hub commands: copy-only apply would leave them on disk and
        # Cursor can keep injecting a missing /usage as <cursor_commands>.
        foreach ($retired in @('usage.md')) {
            $srcRetired = Join-Path $cmdSrcDir $retired
            $dstRetired = Join-Path $cmdDstDir $retired
            if (-not (Test-Path -LiteralPath $srcRetired) -and (Test-Path -LiteralPath $dstRetired)) {
                Remove-Item -LiteralPath $dstRetired -Force
                Write-Host "Removed retired Cursor command -> $dstRetired"
            }
        }
    }

    $hooksJsonSrc = Join-Path $HubRoot 'dotfiles\cursor\hooks.json'
    $hooksJsonDst = Join-Path $env:USERPROFILE '.cursor\hooks.json'
    $hooksDirSrc = Join-Path $HubRoot 'dotfiles\cursor\hooks'
    $hooksDirDst = Join-Path $env:USERPROFILE '.cursor\hooks'
    if (Test-Path -LiteralPath $hooksJsonSrc) {
        Write-Step 'Cursor user hooks'
        Ensure-Dir (Split-Path -Parent $hooksJsonDst)
        Copy-Item -LiteralPath $hooksJsonSrc -Destination $hooksJsonDst -Force
        Write-Host "Copied Cursor hooks.json -> $hooksJsonDst"
        if (Test-Path -LiteralPath $hooksDirSrc) {
            Ensure-Dir $hooksDirDst
            Get-ChildItem -LiteralPath $hooksDirSrc -File | ForEach-Object {
                $dst = Join-Path $hooksDirDst $_.Name
                Copy-Item -LiteralPath $_.FullName -Destination $dst -Force
                Write-Host "Copied Cursor hook script -> $dst"
            }
            Copy-Item -LiteralPath (Join-Path $HubRoot 'machine\policy\Test-DestructiveCommand.ps1') -Destination (Join-Path $hooksDirDst 'Test-DestructiveCommand.ps1') -Force
            Write-Host "Copied shared deny policy -> $hooksDirDst"
        }
    }
}

function Link-Claude {
    $hooksSrc = Join-Path $HubRoot 'dotfiles\claude\hooks\deny-destructive-shell.ps1'
    $settingsSrc = Join-Path $HubRoot 'dotfiles\claude\settings.json'
    if (-not (Test-Path -LiteralPath $hooksSrc) -or -not (Test-Path -LiteralPath $settingsSrc)) {
        Write-Warning 'Claude Code dotfiles missing (dotfiles\claude). Skip Claude surface files.'
        return
    }

    Write-Step 'Claude Code user hooks + settings'
    $claudeDir = Join-Path $env:USERPROFILE '.claude'
    $hooksDstDir = Join-Path $claudeDir 'hooks'
    $hooksDst = Join-Path $hooksDstDir 'deny-destructive-shell.ps1'
    $settingsDst = Join-Path $claudeDir 'settings.json'
    Ensure-Dir $hooksDstDir
    Copy-Item -LiteralPath $hooksSrc -Destination $hooksDst -Force
    Copy-Item -LiteralPath (Join-Path $HubRoot 'machine\policy\Test-DestructiveCommand.ps1') -Destination (Join-Path $hooksDstDir 'Test-DestructiveCommand.ps1') -Force
    Write-Host "Copied Claude hook script -> $hooksDst"
    Merge-ClaudeSettings -HubSettingsPath $settingsSrc -DestPath $settingsDst -HookScriptPath $hooksDst
    Invoke-ClaudeHookSmoke -HookScriptPath $hooksDst
}

function Link-Agent {
    Link-AgentShared
    if ($AgentSurface -ne 'Claude') {
        Link-Cursor
    }
    if ($AgentSurface -ne 'Cursor') {
        Link-Claude
    }
}

function Link-Dev {
    Write-Step 'Dev profile links'

    $profileSrc = Join-Path $HubRoot 'dotfiles\powershell\Microsoft.PowerShell_profile.ps1'

    if (Test-Path -LiteralPath $profileSrc) {
        $profileDir = Join-Path $env:USERPROFILE 'Documents\PowerShell'
        Ensure-Dir $profileDir
        $profileDst = Join-Path $profileDir 'Microsoft.PowerShell_profile.ps1'
        Copy-Item -LiteralPath $profileSrc -Destination $profileDst -Force
        Write-Host "Copied PowerShell profile -> $profileDst"
    }
    else {
        Write-Host 'No PowerShell profile in hub (optional)'
    }
}

switch ($Target) {
    'Dev' { Link-Dev }
    'Agent' { Link-Agent }
    'All' {
        Link-Dev
        Link-Agent
    }
}

Write-Step "link.ps1 complete ($Target, surface=$AgentSurface)"
