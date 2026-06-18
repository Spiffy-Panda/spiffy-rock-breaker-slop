<#
.SYNOPSIS
    Export BreakerClone to the web build at build/web/.

.DESCRIPTION
    Runs a headless Web export of src/ into build/web/. Anchors to the repo
    root from this script's location, so it works from any CWD.

    IMPORTANT: must be pointed at a NON-MONO Godot 4.6.1 build. The .NET/mono
    editor build refuses Web export in Godot 4 (see DEV-LOG.md). The project is
    pure GDScript, so a standard build exports it with no code changes.

    After exporting, serve it with the preview launcher (.claude/launch.json
    config "breaker-web") or: py utils/python/serve_web.py 8060

.PARAMETER Godot
    Path to a non-mono Godot 4.6.1 executable (use godot_console.exe on Windows
    for stdout). Defaults to the GODOT_STD env var if set.

.EXAMPLE
    # GODOT_STD is set, so no -Godot needed:
    powershell -ExecutionPolicy Bypass -File utils/powershell/export_web.ps1
.EXAMPLE
    powershell -File utils/powershell/export_web.ps1 -Godot "C:\path\to\Godot_v4.6.1-stable_win64_console.exe"
#>
param(
    [string]$Godot = $env:GODOT_STD
)

$ErrorActionPreference = "Stop"
$RepoRoot = (Get-Item $PSScriptRoot).Parent.Parent.FullName
$Src = Join-Path $RepoRoot "src"
$Out = Join-Path $RepoRoot "build\web"

if (-not $Godot) {
    Write-Error "Pass -Godot <path to non-mono Godot 4.6.1 exe>, or set `$env:GODOT_STD."
    exit 1
}
if (-not (Test-Path $Godot)) {
    Write-Error "Godot executable not found: $Godot"
    exit 1
}

New-Item -ItemType Directory -Force -Path $Out | Out-Null
Write-Host "Exporting Web preset from $Src -> $Out using $Godot"
& $Godot --headless --path $Src --export-release "Web"
$code = $LASTEXITCODE

# Copy static extras (balance projection page, etc.) into the served build so
# they survive a re-export. Source of truth is web_extras/ (tracked in git).
$Extras = Join-Path $RepoRoot "web_extras"
if (Test-Path $Extras) {
    Copy-Item -Path (Join-Path $Extras "*") -Destination $Out -Recurse -Force
    Write-Host "Copied web_extras/ -> $Out"
}

Write-Host "--- build/web contents ---"
Get-ChildItem $Out -ErrorAction SilentlyContinue | Select-Object Name, Length | Format-Table

if ($code -ne 0) {
    Write-Error "Export failed (exit $code). If the error mentions C#/.NET, you are using a mono build - use a non-mono one."
    exit $code
}
Write-Host "Done. Serve with: py utils/python/serve_web.py 8060   (or the 'breaker-web' preview)"
