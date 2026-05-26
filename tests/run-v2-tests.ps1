[CmdletBinding()]
param()

$ErrorActionPreference = "Stop"

$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$skillRoot = Join-Path $repoRoot "skills\global-memory"
$scriptsRoot = Join-Path $skillRoot "scripts"
$tmpRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("global-memory-v2-tests-" + [guid]::NewGuid().ToString("N"))
$projectPath = Join-Path $tmpRoot "fictional-project"
$memoryRoot = Join-Path $tmpRoot "memory"
$hookLog = Join-Path $tmpRoot "graphify-hook.log"
$binRoot = Join-Path $tmpRoot "bin"
$oldPath = $env:PATH

function Assert-True {
    param([bool]$Condition, [string]$Message)
    if (-not $Condition) { throw $Message }
}

function Assert-False {
    param([bool]$Condition, [string]$Message)
    if ($Condition) { throw $Message }
}

function Assert-Contains {
    param([string]$Text, [string]$Expected, [string]$Message)
    if ($Text -notlike "*$Expected*") {
        throw "$Message`nExpected to find: $Expected`nActual: $Text"
    }
}

function Assert-NotContains {
    param([string]$Text, [string]$Needle, [string]$Message)
    if ($Text -like "*$Needle*") {
        throw "$Message`nUnexpected text: $Needle`nActual: $Text"
    }
}

function Run-Script {
    param([string]$Path, [string[]]$Arguments)
    $oldPreference = $ErrorActionPreference
    try {
        $ErrorActionPreference = "Continue"
        $output = & powershell -NoProfile -ExecutionPolicy Bypass -File $Path @Arguments 2>&1
        return @{
            ExitCode = $LASTEXITCODE
            Output = ($output | Out-String)
        }
    } finally {
        $ErrorActionPreference = $oldPreference
    }
}

try {
    New-Item -ItemType Directory -Force $projectPath, $memoryRoot, $binRoot | Out-Null
    Set-Content -LiteralPath (Join-Path $projectPath "README.md") -Value "# Fictional Project" -Encoding UTF8
    Set-Content -LiteralPath (Join-Path $projectPath "package.json") -Value '{"scripts":{"test":"echo ok"}}' -Encoding UTF8
    git -C $projectPath init | Out-Null
    git -C $projectPath config user.name "Global Memory Test" | Out-Null
    git -C $projectPath config user.email "global-memory-test@example.invalid" | Out-Null
    git -C $projectPath add README.md package.json | Out-Null
    git -C $projectPath commit -m "initial" | Out-Null

    $fakeGraphify = Join-Path $binRoot "graphify.cmd"
    Set-Content -LiteralPath $fakeGraphify -Value @"
@echo off
echo graphify %*>>"$hookLog"
if "%1"=="--version" echo graphify 0.8.17
if "%1"=="extract" mkdir "%~4\graphify-out" 2>NUL & echo {"nodes":[],"links":[]}>"%~4\graphify-out\graph.json"
exit /b 0
"@ -Encoding ASCII
    $env:PATH = "$binRoot;$oldPath"

    $initBrain = Join-Path $scriptsRoot "init-project-brain.ps1"
    $ensureTools = Join-Path $scriptsRoot "ensure-tools.ps1"
    $installAutomation = Join-Path $scriptsRoot "install-automation.ps1"
    $hookScript = Join-Path $scriptsRoot "global-memory-hook.ps1"
    foreach ($required in @($initBrain, $ensureTools, $installAutomation, $hookScript)) {
        Assert-True (Test-Path -LiteralPath $required) "Missing v2 script: $required"
    }

    $dry = Run-Script $initBrain @(
        "-ProjectPath", $projectPath,
        "-Slug", "fictional-project",
        "-MemoryRoot", $memoryRoot,
        "-DryRun"
    )
    Assert-True ($dry.ExitCode -eq 0) "Dry-run should succeed. $($dry.Output)"
    Assert-False (Test-Path (Join-Path $projectPath "docs\ai_context.md")) "Dry-run wrote docs/ai_context.md"
    Assert-False (Test-Path (Join-Path $memoryRoot "projects\fictional-project.md")) "Dry-run wrote project memory"

    $apply = Run-Script $initBrain @(
        "-ProjectPath", $projectPath,
        "-Slug", "fictional-project",
        "-MemoryRoot", $memoryRoot
    )
    Assert-True ($apply.ExitCode -eq 0) "Apply should succeed. $($apply.Output)"
    Assert-True (Test-Path (Join-Path $projectPath "docs\ai_context.md")) "Missing docs/ai_context.md"
    Assert-True (Test-Path (Join-Path $projectPath "docs\.obsidian\workspace.json")) "Missing Obsidian workspace"
    Assert-True (Test-Path (Join-Path $memoryRoot "projects\fictional-project.md")) "Missing project memory card"

    $buildGraph = Run-Script $initBrain @(
        "-ProjectPath", $projectPath,
        "-Slug", "fictional-project",
        "-MemoryRoot", $memoryRoot,
        "-BuildGraph"
    )
    Assert-True ($buildGraph.ExitCode -eq 0) "BuildGraph should call graphify successfully. $($buildGraph.Output)"
    Assert-True (Test-Path (Join-Path $projectPath "graphify-out\graph.json")) "BuildGraph should create graphify-out/graph.json"
    Assert-Contains (Get-Content -Raw -LiteralPath $hookLog) "graphify extract" "BuildGraph should invoke graphify extract"

    $tools = Run-Script $ensureTools @("-CheckOnly")
    Assert-True ($tools.ExitCode -eq 0) "ensure-tools -CheckOnly should succeed when fake graphify exists. $($tools.Output)"
    Assert-Contains $tools.Output "Graphify" "Tool report should mention Graphify"

    $missingTools = Run-Script $ensureTools @(
        "-CheckOnly",
        "-GraphifyCommandName", "definitely-missing-graphify",
        "-SkipObsidianCheck"
    )
    Assert-True ($missingTools.ExitCode -ne 0) "ensure-tools should fail clearly when a required tool is missing"
    Assert-Contains $missingTools.Output "Graphify not found" "Missing Graphify error should be clear"

    $automation = Run-Script $installAutomation @(
        "-ProjectPath", $projectPath,
        "-Slug", "fictional-project",
        "-MemoryRoot", $memoryRoot
    )
    Assert-True ($automation.ExitCode -eq 0) "install-automation should succeed. $($automation.Output)"
    $postCommit = Get-Content -Raw -LiteralPath (Join-Path $projectPath ".git\hooks\post-commit")
    Assert-Contains $postCommit "global-memory-hook.ps1" "post-commit hook should call global-memory-hook"
    $automation2 = Run-Script $installAutomation @(
        "-ProjectPath", $projectPath,
        "-Slug", "fictional-project",
        "-MemoryRoot", $memoryRoot
    )
    Assert-True ($automation2.ExitCode -eq 0) "install-automation should be idempotent. $($automation2.Output)"
    $postCommit2 = Get-Content -Raw -LiteralPath (Join-Path $projectPath ".git\hooks\post-commit")
    Assert-True (([regex]::Matches($postCommit2, "global-memory-hook.ps1")).Count -eq 1) "post-commit hook was duplicated"

    Set-Content -LiteralPath (Join-Path $projectPath "src.txt") -Value "safe change" -Encoding UTF8
    Set-Content -LiteralPath (Join-Path $projectPath ".env") -Value "SHOULD_NOT_APPEAR_IN_MEMORY" -Encoding UTF8
    git -C $projectPath add src.txt .env | Out-Null
    git -C $projectPath commit -m "add safe and secret files" | Out-Null
    $sessionFiles = Get-ChildItem -LiteralPath (Join-Path $memoryRoot "sessions\fictional-project") -Filter "*.md"
    Assert-True ($sessionFiles.Count -gt 0) "Expected automatic session capture"
    $sessionText = ($sessionFiles | Sort-Object LastWriteTime | Select-Object -Last 1 | Get-Content -Raw)
    Assert-Contains $sessionText "src.txt" "Session should include safe changed file"
    Assert-NotContains $sessionText "- .env" "Session should not include sensitive path"
    Assert-NotContains $sessionText "SHOULD_NOT_APPEAR_IN_MEMORY" "Session should not include diff content"

    $badSession = Run-Script (Join-Path $scriptsRoot "capture-session.ps1") @(
        "-ProjectSlug", "fictional-project",
        "-Title", "secret token test",
        "-Objective", "token abc",
        "-DryRun"
    )
    Assert-True ($badSession.ExitCode -ne 0) "capture-session should refuse sensitive text"

    $badSearch = Run-Script (Join-Path $scriptsRoot "search-memory.ps1") @(
        "-Query", ".env",
        "-Root", $memoryRoot
    )
    Assert-True ($badSearch.ExitCode -ne 0) "search-memory should refuse sensitive query"

    Write-Output "v2 tests passed"
}
finally {
    $env:PATH = $oldPath
    if (Test-Path -LiteralPath $tmpRoot) {
        Remove-Item -LiteralPath $tmpRoot -Recurse -Force
    }
}
