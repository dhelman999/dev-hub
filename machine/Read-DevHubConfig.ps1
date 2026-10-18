#Requires -Version 5.1
param(
    [string]$Section,
    [string]$HubRoot,
    [string]$ProjectRoot,
    [string]$PersonalHubRoot = 'C:\Projects\dev-hub-personal'
)

. (Join-Path $PSScriptRoot 'lib\DevHubConfig.ps1')
$config = Get-DevHubConfig -HubRoot $HubRoot -PersonalHubRoot $PersonalHubRoot -ProjectRoot $ProjectRoot -Section $Section
$config.GetEnumerator() | Sort-Object Name | ForEach-Object {
    Write-Output ("{0}={1}" -f $_.Key, $_.Value)
}
