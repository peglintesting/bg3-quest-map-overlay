# Pack Quest Map Overlay into a .pak for BG3 Mod Manager
param(
    [string]$Root = (Split-Path -Parent $PSScriptRoot)
)

$ErrorActionPreference = "Stop"

$Source = Join-Path $Root "Mods\QuestMapOverlay"
$Staging = Join-Path $Root "build\pak_staging\Mods\QuestMapOverlay"
$ModsFolder = Join-Path $env:LOCALAPPDATA "Larian Studios\Baldur's Gate 3\Mods"
$DestPak = Join-Path $ModsFolder "QuestMapOverlay.pak"
$LooseFolder = Join-Path $ModsFolder "QuestMapOverlay"
$Divine = Join-Path $Root "tools\lslib\Packed\Tools\Divine.exe"

if (-not (Test-Path $Source)) {
    throw "Mod source not found: $Source"
}

Write-Host "Regenerating marker assets..."
& (Join-Path $Root "tools\generate_markers.ps1") -Root $Root

if (-not (Test-Path $Divine)) {
    Write-Host "Run tools\install_lslib.ps1 first."
    throw "Divine.exe not found at $Divine"
}

function Convert-LsxToLsf {
    param(
        [string]$LsxPath,
        [string]$LsfPath
    )
    & $Divine -g bg3 -a convert-resource -s $LsxPath -d $LsfPath -i lsx -o lsf | Out-Null
}

Write-Host "Building pak staging folder..."
if (Test-Path (Join-Path $Root "build\pak_staging")) {
    Remove-Item (Join-Path $Root "build\pak_staging") -Recurse -Force
}
New-Item -ItemType Directory -Force -Path $Staging | Out-Null

Get-ChildItem $Source -Recurse -File | ForEach-Object {
    $relative = $_.FullName.Substring($Source.Length).TrimStart('\')
    $destPath = Join-Path $Staging $relative
    $destDir = Split-Path $destPath -Parent
    if ($destDir -and -not (Test-Path $destDir)) {
        New-Item -ItemType Directory -Force -Path $destDir | Out-Null
    }

    if ($_.Extension -eq ".lsx") {
        $lsfPath = [System.IO.Path]::ChangeExtension($destPath, ".lsf")
        $convertOutput = & $Divine -g bg3 -a convert-resource -s $_.FullName -d $lsfPath -i lsx -o lsf 2>&1
        if ($LASTEXITCODE -ne 0 -or -not (Test-Path $lsfPath)) {
            throw "Failed to convert $($_.FullName): $convertOutput"
        }
        if ($_.Name -eq "meta.lsx") {
            Copy-Item $_.FullName $destPath -Force
        }
    }
    else {
        Copy-Item $_.FullName $destPath -Force
    }
}

New-Item -ItemType Directory -Force -Path $ModsFolder | Out-Null

if (Test-Path $LooseFolder) {
    Remove-Item $LooseFolder -Recurse -Force
    Write-Host "Removed loose folder: $LooseFolder"
}

if (Test-Path $DestPak) {
    Remove-Item $DestPak -Force
}

Write-Host "Creating pak from staging (LSF resources)..."
& $Divine -g bg3 -a create-package -s (Join-Path $Root "build\pak_staging") -d $DestPak -c lz4hc

if (-not (Test-Path $DestPak)) {
    throw "Failed to create pak at $DestPak"
}

Write-Host "Verifying pak contains meta.lsx..."
$list = (& $Divine -g bg3 -a list-package -s $DestPak 2>&1) -join "`n"
if ($list -notmatch "Mods/QuestMapOverlay/meta\.lsx") {
    throw "Pak verification failed: Mods/QuestMapOverlay/meta.lsx not found in package"
}
if ($list -notmatch "Story/Journal/Markers/.*\.lsf") {
    throw "Pak verification failed: Story/Journal/Markers/*.lsf not found in package"
}

$sizeKb = [math]::Round((Get-Item $DestPak).Length / 1KB, 1)
Write-Host ""
Write-Host "Created: $DestPak ($sizeKb KB)"
Write-Host ""
Write-Host "Next steps:"
Write-Host "  1. Open BG3 Mod Manager"
Write-Host "  2. Click Refresh"
Write-Host "  3. Select 'Public' in the campaign dropdown (top-left)"
Write-Host "  4. Active mods should show GustavX; Inactive should show Quest Map Overlay"
Write-Host "  5. Move Quest Map Overlay to Active, add BG3MCM, export load order"
