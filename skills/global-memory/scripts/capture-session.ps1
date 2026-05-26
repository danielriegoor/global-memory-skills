[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$ProjectSlug,

    [string]$Title = "",

    [string]$Scope = "manual",
    [string]$Objective = "",
    [string]$Outcome = "",
    [string[]]$Decisions = @(),
    [string[]]$FilesOrAreas = @(),
    [string[]]$Verification = @(),
    [string[]]$NextSteps = @(),
    [string]$MemoryRoot = "$env:USERPROFILE\.codex\memories\global-memory",
    [string]$ProjectPath = "",
    [string]$Commit = "HEAD",
    [switch]$FromGitCommit,
    [switch]$DryRun
)

$ErrorActionPreference = "Stop"

if (-not $FromGitCommit -and [string]::IsNullOrWhiteSpace($Title)) {
    throw "Title is required unless -FromGitCommit is used."
}

function New-Slug {
    param([Parameter(Mandatory = $true)][string]$Value)
    $slugValue = $Value.ToLowerInvariant() -replace "[^a-z0-9]+", "-"
    return $slugValue.Trim("-")
}

function Assert-NoSensitiveText {
    param([string]$Text, [string]$Field)
    if ([string]::IsNullOrWhiteSpace($Text)) { return }
    $pattern = "(?i)(access[_-]?token|api[_-]?key|\btoken\b|secret|password|private\s+key|service[_-]?role|database[_-]?url|webhook[_-]?token|cookie|bearer\s+[a-z0-9._-]+|\.env)"
    if ($Text -match $pattern) {
        throw "Refusing to write sensitive-looking content from field '$Field'."
    }
}

function Test-SensitiveText {
    param([string]$Text)
    if ([string]::IsNullOrWhiteSpace($Text)) { return $false }
    return ($Text -match "(?i)(access[_-]?token|api[_-]?key|\btoken\b|secret|password|private\s+key|service[_-]?role|database[_-]?url|webhook[_-]?token|cookie|bearer\s+[a-z0-9._-]+|\.env)")
}

function Protect-Text {
    param([string]$Text)
    if (Test-SensitiveText $Text) { return "[redacted sensitive-looking text]" }
    return $Text
}

function Test-SensitivePath {
    param([string]$Path)
    if ([string]::IsNullOrWhiteSpace($Path)) { return $true }
    return ($Path -match "(?i)(^|[\\/])\.env($|[\\/])|\.env\.|secret|credential|private[\\/_-]?key|token|password|dump|\.pem$|\.key$|\.pfx$|\.sqlite$|\.db$|\.log$")
}

function Format-ListText {
    param([string[]]$Items)
    $clean = @($Items | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
    if ($clean.Count -eq 0) { return "- none recorded" }
    return (($clean | ForEach-Object { "- $_" }) -join "`n")
}

foreach ($pair in @{
    ProjectSlug = $ProjectSlug
    Title = $Title
    Scope = $Scope
    Objective = $Objective
    Outcome = $Outcome
}.GetEnumerator()) {
    Assert-NoSensitiveText $pair.Value $pair.Key
}
foreach ($item in @($Decisions + $FilesOrAreas + $Verification + $NextSteps)) {
    Assert-NoSensitiveText $item "list item"
}

if ($FromGitCommit) {
    if ([string]::IsNullOrWhiteSpace($ProjectPath)) {
        throw "ProjectPath is required with -FromGitCommit."
    }
    $fullProjectPath = [System.IO.Path]::GetFullPath($ProjectPath)
    $resolvedCommit = (git -C $fullProjectPath rev-parse $Commit).Trim()
    $shortCommit = (git -C $fullProjectPath rev-parse --short $resolvedCommit).Trim()
    $branch = (git -C $fullProjectPath rev-parse --abbrev-ref HEAD).Trim()
    $message = Protect-Text ((git -C $fullProjectPath log -1 --pretty=%s $resolvedCommit) | Out-String).Trim()
    $changedFiles = @(git -C $fullProjectPath show --name-only --pretty=format: $resolvedCommit | Where-Object {
        -not [string]::IsNullOrWhiteSpace($_) -and -not (Test-SensitivePath $_)
    })
    $Title = "Git commit $shortCommit"
    $Scope = "auto git post-commit"
    $Objective = "Capture safe commit metadata for $ProjectSlug."
    $Outcome = "Commit $shortCommit on ${branch}: $message"
    $FilesOrAreas = $changedFiles
    $Verification = @("automatic metadata capture; no diff content stored")
    $NextSteps = @()
}

$scriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$skillRoot = Split-Path -Parent $scriptRoot
$templatePath = Join-Path $skillRoot "templates\session-summary.md"
$date = Get-Date -Format "yyyy-MM-dd"
$safeProjectSlug = New-Slug $ProjectSlug
$safeTitle = New-Slug $Title
$sessionRoot = Join-Path $MemoryRoot "sessions\$safeProjectSlug"
$targetPath = Join-Path $sessionRoot "$date-$safeTitle.md"

$content = Get-Content -Raw -LiteralPath $templatePath
$content = $content.Replace("{{TITLE}}", $Title)
$content = $content.Replace("{{PROJECT_SLUG}}", $safeProjectSlug)
$content = $content.Replace("{{DATE}}", $date)
$content = $content.Replace("{{SCOPE}}", $Scope)
$content = $content.Replace("{{OBJECTIVE}}", $(if ($Objective) { $Objective } else { "Not recorded." }))
$content = $content.Replace("{{OUTCOME}}", $(if ($Outcome) { $Outcome } else { "Not recorded." }))
$content = $content.Replace("- {{DECISIONS}}", (Format-ListText $Decisions))
$content = $content.Replace("- {{FILES_OR_AREAS}}", (Format-ListText $FilesOrAreas))
$content = $content.Replace("- {{VERIFICATION}}", (Format-ListText $Verification))
$content = $content.Replace("- {{NEXT_STEPS}}", (Format-ListText $NextSteps))

if ($DryRun) {
    Write-Output "[dry-run] Would write session summary: $targetPath"
    Write-Output $content
    return
}

New-Item -ItemType Directory -Force -Path $sessionRoot | Out-Null
Set-Content -LiteralPath $targetPath -Value $content -Encoding UTF8
Write-Output "Wrote session summary: $targetPath"
