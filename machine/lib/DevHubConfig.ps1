#Requires -Version 5.1
<#
.SYNOPSIS
  Read hub config layers. Deepest uncommented key wins.
  Hardcoded fallbacks, machine/config.defaults.yml,
  dev-hub-personal/config.yml, then <project>/.dev-hub/config.yml.
#>

function Import-DevHubYamlFile([string]$Path) {
    $result = @{}
    if (-not (Test-Path -LiteralPath $Path)) { return $result }
    $section = $null
    foreach ($line in Get-Content -LiteralPath $Path) {
        if ($line -match '^\s*#' -or $line -match '^\s*$') { continue }
        if ($line -match '^([A-Za-z0-9_-]+):\s*$') {
            $section = $Matches[1]
            continue
        }
        if ($section -and $line -match '^\s+([A-Za-z0-9_-]+):\s*(.+?)\s*$') {
            $val = $Matches[2].Trim().Trim("'").Trim('"')
            $result["$section.$($Matches[1])"] = $val
        }
    }
    return $result
}

function Get-DevHubConfigFallback {
    return @{
        'no-mistakes.run'                       = 'default'
        'no-mistakes.risk_default'              = 'low'
        'no-mistakes.security_review'           = 'skipped'
        'no-mistakes.go_ahead'                  = 'off'
        'grounding.report_level'                = 'low'
        'context-engineering.retrieval_doc_cap' = '4'
        'verify.agents_md_max_lines'            = '80'
        'verify.skill_description_max_chars'    = '900'
        'verify.skill_body_max_lines'           = '160'
    }
}

function Get-DevHubConfig {
    param(
        [string]$HubRoot,
        [string]$PersonalHubRoot = 'C:\Projects\dev-hub-personal',
        [string]$ProjectRoot,
        [string]$Section
    )

    if ([string]::IsNullOrWhiteSpace($HubRoot)) {
        $HubRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
    }

    $merged = Get-DevHubConfigFallback
    $layers = @(
        (Join-Path $HubRoot 'machine\config.defaults.yml')
        (Join-Path $PersonalHubRoot 'config.yml')
    )
    if ($ProjectRoot) {
        $layers += (Join-Path $ProjectRoot '.dev-hub\config.yml')
    }

    foreach ($layer in $layers) {
        $parsed = Import-DevHubYamlFile $layer
        foreach ($key in $parsed.Keys) {
            $merged[$key] = $parsed[$key]
        }
    }

    if ($Section) {
        $prefix = "$Section."
        $filtered = @{}
        foreach ($key in $merged.Keys) {
            if ($key.StartsWith($prefix)) {
                $filtered[$key.Substring($prefix.Length)] = $merged[$key]
            }
        }
        return $filtered
    }
    return $merged
}

function Get-DevHubPackagePin {
    param(
        [Parameter(Mandatory)][string]$Name,
        [string]$HubRoot
    )
    if ([string]::IsNullOrWhiteSpace($HubRoot)) {
        $HubRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
    }
    $pins = Import-DevHubYamlFile (Join-Path $HubRoot 'machine\pins.yaml')
    $key = "packages.$Name"
    if ($pins.ContainsKey($key)) { return [string]$pins[$key] }
    return $null
}
