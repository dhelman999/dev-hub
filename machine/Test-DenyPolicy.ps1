#Requires -Version 5.1
# Sad-path checks for the shared deny policy and the Cursor hook JSON.
$ErrorActionPreference = 'Stop'
$HubRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
. (Join-Path $HubRoot 'machine\policy\Test-DestructiveCommand.ps1')

$failures = New-Object System.Collections.Generic.List[string]
function Assert-Same([string]$Name, $Actual, $Expected) {
    if ($Actual -ne $Expected) {
        $script:failures.Add("$Name expected $Expected got $Actual")
    }
}

Assert-Same 'plain push' (Test-ForcePushToDefault 'git push origin main') $false
Assert-Same 'force main' (Test-ForcePushToDefault 'git push --force origin main') $true
Assert-Same 'force feature' (Test-ForcePushToDefault 'git push --force origin feature') $false
Assert-Same 'short develop' (Test-ForcePushToDefault 'git push -f origin develop') $true
Assert-Same 'wipe projects' (Test-RecursiveMassDelete 'Remove-Item -Recurse -Force C:\Projects') $true
Assert-Same 'wipe nested' (Test-RecursiveMassDelete 'Remove-Item -Recurse C:\Projects\dev-hub\machine') $false
Assert-Same 'rm projects' (Test-RecursiveMassDelete 'rm -rf C:\Projects') $true
Assert-Same 'protected' (Test-ProtectedBranchName 'refs/heads/main') $true
Assert-Same 'unprotected' (Test-ProtectedBranchName 'refs/heads/feature') $false
Assert-Same 'delete main' (Test-DeleteProtectedBranch 'git push origin --delete main') $true
Assert-Same 'delete feature' (Test-DeleteProtectedBranch 'git push --delete origin feature') $false
Assert-Same 'refspec main' (Test-DeleteProtectedBranch 'git push origin :main') $true
Assert-Same 'refspec develop' (Test-DeleteProtectedBranch 'git push origin :refs/heads/develop') $true
Assert-Same 'plain feature push' (Test-DeleteProtectedBranch 'git push origin feature') $false
Assert-Same 'branch -D main' (Test-DeleteProtectedBranch 'git branch -D main') $true
Assert-Same 'branch -d feature' (Test-DeleteProtectedBranch 'git branch -d feature') $false
Assert-Same 'short -d main' (Test-DeleteProtectedBranch 'git push -d origin main') $true
Assert-Same 'nested name' (Test-DeleteProtectedBranch 'git push origin --delete feature/main') $false
Assert-Same 'chained feature' (Test-DeleteProtectedBranch 'git branch -d feature && git push origin main') $false

$cursorHook = Join-Path $HubRoot 'dotfiles\cursor\hooks\deny-destructive-shell.ps1'
$denyFile = Join-Path $env:TEMP 'dev-hub-cursor-deny.json'
$allowFile = Join-Path $env:TEMP 'dev-hub-cursor-allow.json'
$deleteFile = Join-Path $env:TEMP 'dev-hub-cursor-delete.json'
Set-Content -LiteralPath $denyFile -Value '{"command":"git push --force origin master"}' -Encoding ascii
Set-Content -LiteralPath $allowFile -Value '{"command":"echo ok"}' -Encoding ascii
Set-Content -LiteralPath $deleteFile -Value '{"command":"git push origin --delete main"}' -Encoding ascii

function Invoke-CursorHook([string]$Path) {
    return Get-Content -LiteralPath $Path -Raw | & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $cursorHook 2>$null
}

$denyOut = Invoke-CursorHook $denyFile
$allowOut = Invoke-CursorHook $allowFile
$deleteOut = Invoke-CursorHook $deleteFile
if ($denyOut -notmatch '"permission":\s*"deny"') { $failures.Add("cursor deny JSON missing: $denyOut") }
if ($allowOut -notmatch '"permission":\s*"allow"') { $failures.Add("cursor allow JSON missing: $allowOut") }
if ($deleteOut -notmatch '"permission":\s*"deny"') { $failures.Add("cursor delete JSON missing: $deleteOut") }

$prePush = Join-Path $HubRoot 'dotfiles\git\pre-push.ps1'
$zero = '0' * 40
$other = 'a' * 40
$deleteRefs = Join-Path $env:TEMP 'dev-hub-pre-push-delete.txt'
$featureRefs = Join-Path $env:TEMP 'dev-hub-pre-push-feature.txt'
$nonFfRefs = Join-Path $env:TEMP 'dev-hub-pre-push-nonff.txt'
Set-Content -LiteralPath $deleteRefs -Value "refs/heads/main $zero refs/heads/main $other" -Encoding ascii
Set-Content -LiteralPath $featureRefs -Value "refs/heads/feature $zero refs/heads/feature $other" -Encoding ascii
Set-Content -LiteralPath $nonFfRefs -Value "refs/heads/main $other refs/heads/main $($zero.Substring(0, 39) + 'b')" -Encoding ascii
$prev = $ErrorActionPreference
$ErrorActionPreference = 'Continue'
$null = Get-Content -LiteralPath $deleteRefs -Raw | & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $prePush 2>$null
$deleteExit = $LASTEXITCODE
$null = Get-Content -LiteralPath $featureRefs -Raw | & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $prePush 2>$null
$featureExit = $LASTEXITCODE
$null = Get-Content -LiteralPath $nonFfRefs -Raw | & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $prePush 2>$null
$nonFfExit = $LASTEXITCODE
$ErrorActionPreference = $prev
if ($deleteExit -ne 1) { $failures.Add("pre-push delete exit $deleteExit") }
if ($featureExit -ne 0) { $failures.Add("pre-push feature delete exit $featureExit") }
if ($nonFfExit -ne 1) { $failures.Add("pre-push non-ff exit $nonFfExit") }

if ($failures.Count -gt 0) {
    $failures | ForEach-Object { Write-Host "FAIL $_" }
    exit 1
}
Write-Host 'OK deny-policy smoke'
exit 0
