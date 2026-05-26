[CmdletBinding()]
param(
    [switch]$InstallMissingTools,
    [switch]$CheckOnly,
    [string]$GraphifyCommandName = "graphify",
    [switch]$SkipObsidianCheck
)

$ErrorActionPreference = "Stop"

function Find-Graphify {
    param([string]$CommandName)
    $command = Get-Command $CommandName -ErrorAction SilentlyContinue
    if (-not $command) { return $null }
    $versionOutput = ""
    try {
        $versionOutput = (& $CommandName --version 2>$null | Out-String).Trim()
    } catch {
        $versionOutput = "version unknown"
    }
    return [pscustomobject]@{
        Found = $true
        Command = $command.Source
        Version = $versionOutput
    }
}

function Find-Obsidian {
    $command = Get-Command obsidian -ErrorAction SilentlyContinue
    if ($command) {
        return [pscustomobject]@{ Found = $true; Source = $command.Source; Method = "PATH" }
    }

    $candidates = @(
        (Join-Path $env:LOCALAPPDATA "Programs\Obsidian\Obsidian.exe"),
        (Join-Path $env:LOCALAPPDATA "Programs\Obsidian"),
        (Join-Path $env:APPDATA "obsidian"),
        (Join-Path $env:ProgramFiles "Obsidian\Obsidian.exe")
    )
    foreach ($candidate in $candidates) {
        if ($candidate -and (Test-Path -LiteralPath $candidate)) {
            return [pscustomobject]@{ Found = $true; Source = $candidate; Method = "filesystem" }
        }
    }

    $winget = Get-Command winget -ErrorAction SilentlyContinue
    if ($winget) {
        try {
            $wingetOutput = winget list --id Obsidian.Obsidian --accept-source-agreements 2>$null | Out-String
            if ($wingetOutput -match "Obsidian\.Obsidian") {
                return [pscustomobject]@{ Found = $true; Source = "Obsidian.Obsidian"; Method = "winget" }
            }
        } catch {
            # Keep filesystem/PATH detection authoritative; winget is best-effort.
        }
    }

    return $null
}

$graphify = Find-Graphify $GraphifyCommandName
if (-not $graphify -and $InstallMissingTools) {
    Write-Output "Graphify not found. Installing graphifyy with pip..."
    python -m pip install --user graphifyy
    $graphify = Find-Graphify $GraphifyCommandName
}
if (-not $graphify) {
    throw "Graphify not found. Re-run with -InstallMissingTools or install graphifyy manually."
}

Write-Output "Graphify: found ($($graphify.Version)) at $($graphify.Command)"

if (-not $SkipObsidianCheck) {
    $obsidian = Find-Obsidian
    if (-not $obsidian -and $InstallMissingTools) {
        $winget = Get-Command winget -ErrorAction SilentlyContinue
        if (-not $winget) {
            throw "Obsidian not found and winget is unavailable for installation."
        }
        Write-Output "Obsidian not found. Installing Obsidian.Obsidian with winget..."
        winget install --id Obsidian.Obsidian --accept-package-agreements --accept-source-agreements
        $obsidian = Find-Obsidian
    }
    if (-not $obsidian) {
        throw "Obsidian not found. Re-run with -InstallMissingTools or install Obsidian manually."
    }
    Write-Output "Obsidian: found via $($obsidian.Method) at $($obsidian.Source)"
}

if ($CheckOnly) {
    Write-Output "Tool check complete."
}
