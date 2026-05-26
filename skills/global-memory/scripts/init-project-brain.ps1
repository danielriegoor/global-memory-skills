[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$ProjectPath,

    [string]$Slug,
    [string]$ProjectName,
    [string]$MemoryRoot = "$env:USERPROFILE\.codex\memories\global-memory",
    [switch]$InstallMissingTools,
    [switch]$BuildGraph,
    [switch]$InstallAutomation,
    [switch]$DryRun
)

$ErrorActionPreference = "Stop"

function New-Slug {
    param([Parameter(Mandatory = $true)][string]$Value)
    $slugValue = $Value.ToLowerInvariant() -replace "[^a-z0-9]+", "-"
    return $slugValue.Trim("-")
}

function Write-FileIfMissing {
    param([string]$Path, [string]$Content)
    if (-not (Test-Path -LiteralPath $Path)) {
        Set-Content -LiteralPath $Path -Value $Content -Encoding UTF8
        return "created"
    }
    return "exists"
}

$scriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$skillRoot = Split-Path -Parent $scriptRoot
$fullProjectPath = [System.IO.Path]::GetFullPath($ProjectPath)
if (-not (Test-Path -LiteralPath $fullProjectPath)) {
    throw "Project path not found: $fullProjectPath"
}

$leaf = Split-Path -Leaf $fullProjectPath
if ([string]::IsNullOrWhiteSpace($ProjectName)) { $ProjectName = $leaf }
if ([string]::IsNullOrWhiteSpace($Slug)) { $Slug = New-Slug $ProjectName }

$docsRoot = Join-Path $fullProjectPath "docs"
$aiContextPath = Join-Path $docsRoot "ai_context.md"
$obsidianRoot = Join-Path $docsRoot ".obsidian"
$obsidianWorkspace = Join-Path $obsidianRoot "workspace.json"
$obsidianGraph = Join-Path $obsidianRoot "graph.json"
$graphifyOut = Join-Path $fullProjectPath "graphify-out"
$projectMemoryScript = Join-Path $scriptRoot "init-project-memory.ps1"
$ensureToolsScript = Join-Path $scriptRoot "ensure-tools.ps1"
$automationScript = Join-Path $scriptRoot "install-automation.ps1"

$planned = @(
    "Project: $fullProjectPath",
    "Slug: $Slug",
    "Memory root: $MemoryRoot",
    "Ensure Graphify and Obsidian",
    "Create/update global project card",
    "Create docs/ai_context.md if missing",
    "Create docs/.obsidian minimal vault metadata",
    "Create graphify-out directory",
    $(if ($BuildGraph) { "Run graphify extract and merge into global graph" } else { "Skip graph build" }),
    $(if ($InstallAutomation) { "Install Graphify and global-memory git hooks" } else { "Skip automation install" })
)

if ($DryRun) {
    Write-Output "[dry-run] Global Memory v2 onboarding plan"
    $planned | ForEach-Object { Write-Output "- $_" }
    return
}

& $ensureToolsScript -InstallMissingTools:$InstallMissingTools
& $projectMemoryScript -ProjectPath $fullProjectPath -Slug $Slug -ProjectName $ProjectName -MemoryRoot $MemoryRoot

New-Item -ItemType Directory -Force -Path $docsRoot, $obsidianRoot, $graphifyOut | Out-Null

$aiTemplate = Get-Content -Raw -LiteralPath (Join-Path $skillRoot "templates\docs-ai-context.md")
$aiTemplate = $aiTemplate.Replace("- Name:", "- Name: $ProjectName")
$aiTemplate = $aiTemplate.Replace("- Graphify graph:", "- Graphify graph: graphify-out/graph.json")
Write-Output "AI context: $(Write-FileIfMissing $aiContextPath $aiTemplate) $aiContextPath"

$workspaceJson = @"
{
  "main": {
    "id": "global-memory-brain",
    "type": "split",
    "children": []
  },
  "lastOpenFiles": [
    "ai_context.md"
  ]
}
"@
$graphJson = @"
{
  "collapse-filter": true,
  "search": "",
  "showTags": true,
  "showAttachments": false,
  "hideUnresolved": false
}
"@
Write-Output "Obsidian workspace: $(Write-FileIfMissing $obsidianWorkspace $workspaceJson) $obsidianWorkspace"
Write-Output "Obsidian graph: $(Write-FileIfMissing $obsidianGraph $graphJson) $obsidianGraph"

if ($BuildGraph) {
    Push-Location $fullProjectPath
    try {
        graphify extract $fullProjectPath --out $fullProjectPath --global --as $Slug
    } finally {
        Pop-Location
    }
}

if ($InstallAutomation) {
    & $automationScript -ProjectPath $fullProjectPath -Slug $Slug -MemoryRoot $MemoryRoot
}

Write-Output "Global Memory v2 onboarding complete for $Slug"
