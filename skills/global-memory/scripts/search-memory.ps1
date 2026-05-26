[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$Query,

    [int]$Limit = 20,
    [string]$Root = "$env:USERPROFILE\.codex\memories\global-memory"
)

$ErrorActionPreference = "Stop"

if ([string]::IsNullOrWhiteSpace($Query)) {
    throw "Query is required."
}

$pattern = "(?i)(access[_-]?token|api[_-]?key|\btoken\b|secret|password|private\s+key|service[_-]?role|database[_-]?url|webhook[_-]?token|cookie|bearer\s+[a-z0-9._-]+|\.env)"
if ($Query -match $pattern) {
    throw "Refusing to search for sensitive-looking content."
}

if (-not (Test-Path -LiteralPath $Root)) {
    throw "Memory root not found: $Root"
}

$rootFull = [System.IO.Path]::GetFullPath($Root).TrimEnd("\", "/")
$files = Get-ChildItem -LiteralPath $Root -Recurse -File -Filter "*.md"
$matches = $files | Select-String -SimpleMatch -Pattern $Query | Select-Object -First $Limit

foreach ($match in $matches) {
    $pathFull = [System.IO.Path]::GetFullPath($match.Path)
    if ($pathFull.StartsWith($rootFull, [System.StringComparison]::OrdinalIgnoreCase)) {
        $relative = $pathFull.Substring($rootFull.Length).TrimStart("\", "/")
    } else {
        $relative = $pathFull
    }
    "{0}:{1}: {2}" -f $relative, $match.LineNumber, $match.Line.Trim()
}
