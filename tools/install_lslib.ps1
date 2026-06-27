# One-time download of LSLib ExportTool (needed to create .pak files)
param(
    [string]$Root = (Split-Path -Parent $PSScriptRoot)
)

$ErrorActionPreference = "Stop"

$toolsDir = Join-Path $Root "tools\lslib"
$zip = Join-Path $toolsDir "ExportTool.zip"
$url = "https://github.com/Norbyte/lslib/releases/download/v1.20.4/ExportTool-v1.20.4.zip"

New-Item -ItemType Directory -Force -Path $toolsDir | Out-Null

Write-Host "Downloading LSLib ExportTool..."
Invoke-WebRequest -Uri $url -OutFile $zip -UseBasicParsing
Expand-Archive -Path $zip -DestinationPath $toolsDir -Force
Remove-Item $zip -Force

$divine = Join-Path $toolsDir "Packed\Tools\Divine.exe"
if (-not (Test-Path $divine)) {
    throw "Download completed but Divine.exe not found"
}

Write-Host "Installed: $divine"
Write-Host "Run tools\pack.ps1 to create QuestMapOverlay.pak"
