#Requires -Version 5.1
# Deepest skill_overrides path wins: hub defaults, then personal, then project.
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib\DevHubConfig.ps1')

$root = Join-Path $env:TEMP ("dev-hub-overrides-" + [guid]::NewGuid().ToString('n'))
$hub = Join-Path $root 'hub'
$personal = Join-Path $root 'personal'
$project = Join-Path $root 'project'
New-Item -ItemType Directory -Path (Join-Path $hub 'machine') -Force | Out-Null
New-Item -ItemType Directory -Path $personal -Force | Out-Null
New-Item -ItemType Directory -Path (Join-Path $project '.dev-hub') -Force | Out-Null

Set-Content -LiteralPath (Join-Path $hub 'machine\config.defaults.yml') -Encoding ascii -Value @"
skill_overrides:
  grounding: C:\hub-grounding
  java-coding-style: C:\hub-java
"@
Set-Content -LiteralPath (Join-Path $personal 'config.yml') -Encoding ascii -Value @"
skill_overrides:
  java-coding-style: C:\personal-java
"@
Set-Content -LiteralPath (Join-Path $project '.dev-hub\config.yml') -Encoding ascii -Value @"
skill_overrides:
  grounding: C:\project-grounding
"@

try {
    $cfg = Get-DevHubConfig -HubRoot $hub -PersonalHubRoot $personal -ProjectRoot $project -Section skill_overrides
    $failures = @()
    if ($cfg['grounding'] -ne 'C:\project-grounding') { $failures += "grounding=$($cfg['grounding'])" }
    if ($cfg['java-coding-style'] -ne 'C:\personal-java') { $failures += "java-coding-style=$($cfg['java-coding-style'])" }
    if ($failures.Count -gt 0) {
        $failures | ForEach-Object { Write-Host "FAIL $_" }
        exit 1
    }
    Write-Host 'OK skill-override config'
    exit 0
}
finally {
    Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue
}
