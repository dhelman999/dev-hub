#Requires -Version 5.1
# Local smoke for Claude PreToolUse hook. Not invoked by rebuild (link.ps1 has its own).
param(
    [string]$HookScriptPath
)

$ErrorActionPreference = 'Continue'
if ([string]::IsNullOrWhiteSpace($HookScriptPath)) {
    $HookScriptPath = Join-Path $PSScriptRoot '..\dotfiles\claude\hooks\deny-destructive-shell.ps1'
}
$allowFile = Join-Path $env:TEMP 'dev-hub-hook-allow.json'
$denyFile = Join-Path $env:TEMP 'dev-hub-hook-deny.json'
$wipeFile = Join-Path $env:TEMP 'dev-hub-hook-wipe.json'
$deleteFile = Join-Path $env:TEMP 'dev-hub-hook-delete.json'
Set-Content -LiteralPath $allowFile -Value '{"tool_name":"Bash","tool_input":{"command":"echo ok"}}' -Encoding ascii
# Payload files hold the patterns so this script's command line does not.
Set-Content -LiteralPath $denyFile -Value '{"tool_name":"Bash","tool_input":{"command":"git push --force origin main"}}' -Encoding ascii
Set-Content -LiteralPath $wipeFile -Value '{"tool_name":"Bash","tool_input":{"command":"Remove-Item -Recurse -Force C:\\Projects"}}' -Encoding ascii
Set-Content -LiteralPath $deleteFile -Value '{"tool_name":"Bash","tool_input":{"command":"git push -d origin main"}}' -Encoding ascii

function Invoke-Hook([string]$Path) {
    $null = Get-Content -LiteralPath $Path -Raw | & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $HookScriptPath 2>$null
    return $LASTEXITCODE
}

$a = Invoke-Hook $allowFile
$d = Invoke-Hook $denyFile
$w = Invoke-Hook $wipeFile
$del = Invoke-Hook $deleteFile
Write-Host "allowExit=$a denyExit=$d wipeExit=$w deleteExit=$del"
if ($a -ne 0 -or $d -ne 2 -or $w -ne 2 -or $del -ne 2) {
    Write-Error "Claude hook smoke failed"
    exit 1
}
Write-Host 'OK'
