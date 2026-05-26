[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$ProjectSlug,

    [Parameter(Mandatory = $true)]
    [string]$Title,

    [string]$Scope = "manual",
    [string]$Objective = "",
    [string]$Outcome = "",
    [string[]]$Decisions = @(),
    [string[]]$FilesOrAreas = @(),
    [string[]]$Verification = @(),
    [string[]]$NextSteps = @(),
    [switch]$DryRun
)

$ErrorActionPreference = "Stop"

function New-Slug {
    param([Parameter(Mandatory = $true)][string]$Value)
    $slugValue = $Value.ToLowerInvariant() -replace "[^a-z0-9]+", "-"
    return $slugValue.Trim("-")
}

function Assert-NoSensitiveText {
    param([string]$Text, [string]$Field)
    if ([string]::IsNullOrWhiteSpace($Text)) { return }
    $pattern = "(?i)(access[_-]?token|api[_-]?key|secret|password|private\s+key|service[_-]?role|database[_-]?url|webhook[_-]?token|cookie|bearer\s+[a-z0-9._-]+|\.env)"
    if ($Text -match $pattern) {
        throw "Refusing to write sensitive-looking content from field '$Field'."
    }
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

$memoryRoot = Join-Path $env:USERPROFILE ".codex\memories\global-memory"
$skillRoot = Join-Path $env:USERPROFILE ".codex\skills\global-memory"
$templatePath = Join-Path $skillRoot "templates\session-summary.md"
$date = Get-Date -Format "yyyy-MM-dd"
$safeProjectSlug = New-Slug $ProjectSlug
$safeTitle = New-Slug $Title
$sessionRoot = Join-Path $memoryRoot "sessions\$safeProjectSlug"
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
