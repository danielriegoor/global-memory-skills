[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$ProjectPath,

    [Parameter(Mandatory = $true)]
    [string]$Slug,

    [string]$MemoryRoot = "$env:USERPROFILE\.codex\memories\global-memory"
)

$ErrorActionPreference = "Stop"

$scriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$captureScript = Join-Path $scriptRoot "capture-session.ps1"

try {
    & $captureScript -ProjectSlug $Slug -ProjectPath $ProjectPath -MemoryRoot $MemoryRoot -FromGitCommit
} catch {
    $logRoot = Join-Path $MemoryRoot "logs"
    New-Item -ItemType Directory -Force -Path $logRoot | Out-Null
    $logPath = Join-Path $logRoot "global-memory-hook.log"
    Add-Content -LiteralPath $logPath -Value "$(Get-Date -Format o) $($_.Exception.Message)" -Encoding UTF8
}
