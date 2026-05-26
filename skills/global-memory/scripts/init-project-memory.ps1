[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$ProjectPath,

    [string]$Slug,
    [string]$ProjectName,
    [string]$MemoryRoot = "$env:USERPROFILE\.codex\memories\global-memory",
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

function Test-RelativePath {
    param([string]$Base, [string]$Child)
    return (Test-Path -LiteralPath (Join-Path $Base $Child))
}

$scriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$skillRoot = Split-Path -Parent $scriptRoot
$templatePath = Join-Path $skillRoot "templates\project-memory.md"
$projectsRoot = Join-Path $MemoryRoot "projects"
$indexPath = Join-Path $projectsRoot "index.md"

$fullProjectPath = [System.IO.Path]::GetFullPath($ProjectPath)
$leaf = Split-Path -Leaf $fullProjectPath
if ([string]::IsNullOrWhiteSpace($ProjectName)) { $ProjectName = $leaf }
if ([string]::IsNullOrWhiteSpace($Slug)) { $Slug = New-Slug $ProjectName }

Assert-NoSensitiveText $ProjectName "ProjectName"
Assert-NoSensitiveText $Slug "Slug"

$targetPath = Join-Path $projectsRoot "$Slug.md"
$date = Get-Date -Format "yyyy-MM-dd"

$localInstructions = @()
foreach ($candidate in @("AGENTS.md", "CLAUDE.md", "GEMINI.md")) {
    if (Test-RelativePath $fullProjectPath $candidate) { $localInstructions += $candidate }
}

$docs = @()
foreach ($candidate in @("docs", "README.md", "readme.md")) {
    if (Test-RelativePath $fullProjectPath $candidate) { $docs += $candidate }
}

$graphify = if (Test-RelativePath $fullProjectPath "graphify-out\graph.json") { "graphify-out/graph.json" } elseif (Test-RelativePath $fullProjectPath "graphify-out") { "graphify-out/" } else { "" }
$obsidian = if (Test-RelativePath $fullProjectPath ".obsidian") { ".obsidian/" } elseif (Test-RelativePath $fullProjectPath "docs\.obsidian") { "docs/.obsidian/" } else { "" }

$stackHints = @()
foreach ($candidate in @("package.json", "pyproject.toml", "requirements.txt", "Cargo.toml", "go.mod", "docker-compose.yml", "Dockerfile")) {
    if (Test-RelativePath $fullProjectPath $candidate) { $stackHints += $candidate }
}

$content = Get-Content -Raw -LiteralPath $templatePath
$content = $content.Replace("{{PROJECT_NAME}}", $ProjectName)
$content = $content.Replace("{{PROJECT_SLUG}}", $Slug)
$content = $content.Replace("{{PROJECT_PATH}}", $fullProjectPath)
$content = $content.Replace("{{DATE}}", $date)
$content = $content.Replace("- Local instructions:", "- Local instructions: " + (($localInstructions -join ", ") -replace "^$", "not detected"))
$content = $content.Replace("- Versioned docs:", "- Versioned docs: " + (($docs -join ", ") -replace "^$", "not detected"))
$content = $content.Replace("- Graphify graph:", "- Graphify graph: " + ($(if ($graphify) { $graphify } else { "not detected" })))
$content = $content.Replace("- Obsidian vault:", "- Obsidian vault: " + ($(if ($obsidian) { $obsidian } else { "not detected" })))
$content = $content.Replace("- Other context:", "- Other context: stack hints: " + (($stackHints -join ", ") -replace "^$", "not detected"))

if ($DryRun) {
    Write-Output "[dry-run] Would write project memory card: $targetPath"
    Write-Output $content
    return
}

New-Item -ItemType Directory -Force -Path $projectsRoot | Out-Null
Set-Content -LiteralPath $targetPath -Value $content -Encoding UTF8

if (-not (Test-Path -LiteralPath $indexPath)) {
    Set-Content -LiteralPath $indexPath -Value "# Project Index`n`n| Slug | Name | Path | Status | Notes |`n| --- | --- | --- | --- | --- |" -Encoding UTF8
}

$index = Get-Content -Raw -LiteralPath $indexPath
if ($index -notmatch [regex]::Escape("| $Slug |")) {
    Add-Content -LiteralPath $indexPath -Value "| $Slug | $ProjectName | $fullProjectPath | active | Created $date |" -Encoding UTF8
}

Write-Output "Wrote project memory card: $targetPath"
