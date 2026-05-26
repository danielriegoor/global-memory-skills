[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$Title,

    [string]$Context = "",

    [Parameter(Mandatory = $true)]
    [string]$Decision,

    [string[]]$Consequences = @(),
    [string[]]$AppliesTo = @("future projects"),
    [string]$Source = "manual",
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
    $pattern = "(?i)(access[_-]?token|api[_-]?key|\btoken\b|secret|password|private\s+key|service[_-]?role|database[_-]?url|webhook[_-]?token|cookie|bearer\s+[a-z0-9._-]+|\.env)"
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
    Title = $Title
    Context = $Context
    Decision = $Decision
    Source = $Source
}.GetEnumerator()) {
    Assert-NoSensitiveText $pair.Value $pair.Key
}
foreach ($item in @($Consequences + $AppliesTo)) {
    Assert-NoSensitiveText $item "list item"
}

$memoryRoot = Join-Path $env:USERPROFILE ".codex\memories\global-memory"
$skillRoot = Join-Path $env:USERPROFILE ".codex\skills\global-memory"
$templatePath = Join-Path $skillRoot "templates\decision.md"
$date = Get-Date -Format "yyyy-MM-dd"
$safeTitle = New-Slug $Title
$decisionsRoot = Join-Path $memoryRoot "decisions"
$targetPath = Join-Path $decisionsRoot "$date-$safeTitle.md"

$content = Get-Content -Raw -LiteralPath $templatePath
$content = $content.Replace("{{TITLE}}", $Title)
$content = $content.Replace("{{DATE}}", $date)
$content = $content.Replace("{{CONTEXT}}", $(if ($Context) { $Context } else { "Not recorded." }))
$content = $content.Replace("{{DECISION}}", $Decision)
$content = $content.Replace("- {{CONSEQUENCES}}", (Format-ListText $Consequences))
$content = $content.Replace("- {{APPLIES_TO}}", (Format-ListText $AppliesTo))
$content = $content.Replace("- {{SOURCE}}", "- $Source")

if ($DryRun) {
    Write-Output "[dry-run] Would write decision: $targetPath"
    Write-Output $content
    return
}

New-Item -ItemType Directory -Force -Path $decisionsRoot | Out-Null
Set-Content -LiteralPath $targetPath -Value $content -Encoding UTF8
Write-Output "Wrote decision: $targetPath"
