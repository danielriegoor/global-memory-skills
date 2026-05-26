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
$hookScript = Join-Path $scriptRoot "global-memory-hook.ps1"
$fullProjectPath = [System.IO.Path]::GetFullPath($ProjectPath)
if (-not (Test-Path -LiteralPath (Join-Path $fullProjectPath ".git"))) {
    throw "Project is not a git repository: $fullProjectPath"
}

$graphify = Get-Command graphify -ErrorAction SilentlyContinue
if ($graphify) {
    Push-Location $fullProjectPath
    try {
        graphify hook install | Out-String | Write-Output
    } finally {
        Pop-Location
    }
} else {
    Write-Output "Graphify not found; skipping graphify hook install."
}

$hooksRoot = Join-Path $fullProjectPath ".git\hooks"
New-Item -ItemType Directory -Force -Path $hooksRoot | Out-Null
$postCommit = Join-Path $hooksRoot "post-commit"
$begin = "# BEGIN global-memory"
$end = "# END global-memory"
$command = "powershell.exe -NoProfile -ExecutionPolicy Bypass -File `"$hookScript`" -ProjectPath `"$fullProjectPath`" -Slug `"$Slug`" -MemoryRoot `"$MemoryRoot`""
$block = @"
$begin
$command
$end
"@

$existing = ""
if (Test-Path -LiteralPath $postCommit) {
    $existing = Get-Content -Raw -LiteralPath $postCommit
}

$pattern = "(?s)" + [regex]::Escape($begin) + ".*?" + [regex]::Escape($end) + "\s*"
$updated = [regex]::Replace($existing, $pattern, "")
if ([string]::IsNullOrWhiteSpace($updated)) {
    $updated = "#!/bin/sh`n"
} elseif ($updated -notmatch "^#!") {
    $updated = "#!/bin/sh`n" + $updated
}
$updated = $updated.TrimEnd() + "`n" + $block.TrimEnd() + "`n"
Set-Content -LiteralPath $postCommit -Value $updated -Encoding ASCII

Write-Output "Installed global-memory post-commit hook: $postCommit"
