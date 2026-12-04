#Requires -Version 5.1
# no-mistakes go_ahead is off by default and a deeper config layer turns it on;
# evals.json stays well-formed so the eval runner can read every case.
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib\DevHubConfig.ps1')

$hubRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$root = Join-Path $env:TEMP ("dev-hub-nomistakes-" + [guid]::NewGuid().ToString('n'))
$hub = Join-Path $root 'hub'
$personal = Join-Path $root 'personal'
$project = Join-Path $root 'project'
New-Item -ItemType Directory -Path (Join-Path $hub 'machine') -Force | Out-Null
New-Item -ItemType Directory -Path $personal -Force | Out-Null
New-Item -ItemType Directory -Path (Join-Path $project '.dev-hub') -Force | Out-Null

$failures = @()
try {
    $default = Get-DevHubConfig -HubRoot $hub -PersonalHubRoot $personal -Section 'no-mistakes'
    if ($default['go_ahead'] -ne 'off') { $failures += "go_ahead default is '$($default['go_ahead'])', expected off" }

    $shipped = Get-DevHubConfig -HubRoot $hubRoot -PersonalHubRoot $personal -Section 'no-mistakes'
    if ($shipped['go_ahead'] -ne 'off') { $failures += "shipped config.defaults.yml gives go_ahead '$($shipped['go_ahead'])', expected off" }

    Set-Content -LiteralPath (Join-Path $project '.dev-hub\config.yml') -Encoding ascii -Value @"
no-mistakes:
  go_ahead: on
"@
    $on = Get-DevHubConfig -HubRoot $hub -PersonalHubRoot $personal -ProjectRoot $project -Section 'no-mistakes'
    if ($on['go_ahead'] -ne 'on') { $failures += "project go_ahead: on gave '$($on['go_ahead'])'" }
    if ($on['run'] -ne 'default') { $failures += "go_ahead override changed run to '$($on['run'])'" }

    $evalPath = Join-Path $hubRoot 'agent\skills\no-mistakes\evals\evals.json'
    $evals = Get-Content -LiteralPath $evalPath -Raw | ConvertFrom-Json
    if ($evals.skill_name -ne 'no-mistakes') { $failures += "evals.json skill_name is '$($evals.skill_name)'" }
    if (@($evals.evals).Count -eq 0) { $failures += 'evals.json has no evals' }
    $ids = @($evals.evals | ForEach-Object { $_.id })
    if (@($ids | Select-Object -Unique).Count -ne $ids.Count) { $failures += 'evals.json has duplicate ids' }
    foreach ($e in $evals.evals) {
        if ([string]::IsNullOrWhiteSpace($e.prompt)) { $failures += "eval $($e.id) has no prompt" }
        $expectations = @($e.expectations | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
        if ($expectations.Count -eq 0) { $failures += "eval $($e.id) has no expectations" }
    }
}
finally {
    Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue
}

if ($failures.Count -gt 0) {
    $failures | ForEach-Object { Write-Host "FAIL $_" }
    exit 1
}
Write-Host 'OK no-mistakes config and evals'
exit 0
