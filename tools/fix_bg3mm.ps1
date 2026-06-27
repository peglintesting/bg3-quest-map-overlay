# Fix common BG3 Mod Manager detection issues for Quest Map Overlay
$ErrorActionPreference = "Stop"

$Root = Split-Path -Parent $PSScriptRoot
$MmData = Join-Path $env:USERPROFILE "Desktop\BG3ModManager_Latest\Data"
$Orders = Join-Path $env:USERPROFILE "Desktop\BG3ModManager_Latest\Orders"
$AppDataSettings = Join-Path $env:APPDATA "BG3ModManager\Settings"

Write-Host "=== BG3 Mod Manager Fix ===" -ForegroundColor Cyan

# 1. Repack mod with correct Mods/QuestMapOverlay/ structure
Write-Host "`n[1/4] Repacking QuestMapOverlay.pak..."
& (Join-Path $Root "tools\pack.ps1") -Root $Root

# 2. Fix Mod Manager settings paths
Write-Host "`n[2/4] Updating Mod Manager settings..."
$settings = @{
  GameDataPath = "C:/Program Files (x86)/Steam/steamapps/common/Baldurs Gate 3/Data"
  GameExecutablePath = "C:/Program Files (x86)/Steam/steamapps/common/Baldurs Gate 3/bin/bg3.exe"
  AppDataModsPath = ($env:LOCALAPPDATA -replace '\\', '/') + "/Larian Studios/Baldur's Gate 3/Mods"
  AppDataProfilesPath = ($env:LOCALAPPDATA -replace '\\', '/') + "/Larian Studios/Baldur's Gate 3/PlayerProfiles"
  LogEnabled = $true
  EnableLogging = $true
  LastOrder = "Current"
  ExtenderSettings = @{
    CreateConsole = $true
    LogFailedCompile = $true
    LogCompile = $true
    LogDirectory = "Big Fat Logs"
    LogRuntime = $true
    DisableStoryMerge = $false
    ShowPerfWarnings = $true
    InsanityCheck = $true
  }
  ExtenderUpdaterSettings = @{}
  Window = @{ X = 100.0; Y = 100.0; Width = 1200.0; Height = 800.0 }
  Confirmations = @{}
  LastUpdateCheck = 1782505471
  LastImportDirectoryPath = "C:/Users/sam/Downloads"
  LastLoadedOrderFilePath = ($env:LOCALAPPDATA -replace '\\', '/') + "/Larian Studios/Baldur's Gate 3/PlayerProfiles/Public/modsettings.lsx"
}
$json = $settings | ConvertTo-Json -Depth 6
Set-Content -Path (Join-Path $MmData "settings.json") -Value $json -Encoding UTF8
New-Item -ItemType Directory -Force -Path $AppDataSettings | Out-Null
Set-Content -Path (Join-Path $AppDataSettings "settings.json") -Value $json -Encoding UTF8

# 3. Ensure Current load order exists
Write-Host "`n[3/4] Ensuring Current.json load order..."
New-Item -ItemType Directory -Force -Path $Orders | Out-Null
@'
{
  "Order": [
    {
      "UUID": "cb555efe-2d9e-131f-8195-a89329d218ea",
      "Name": "GustavX"
    },
    {
      "UUID": "eb263453-0cc2-4f0c-2375-f4e0f60e8a12",
      "Name": "No Press Any Key Menu MCM"
    },
    {
      "UUID": "755a8a72-407f-4f0d-9a33-274ac0f0b53d",
      "Name": "Mod Configuration Menu"
    },
    {
      "UUID": "a7b3c4d5-e6f7-4890-abcd-ef1234567890",
      "Name": "Quest Map Overlay"
    }
  ]
}
'@ | Set-Content -Path (Join-Path $Orders "Current.json") -Encoding UTF8

# 4. Verify pak structure
Write-Host "`n[4/4] Verifying pak..."
$divine = Join-Path $Root "tools\lslib\Packed\Tools\Divine.exe"
$pak = Join-Path $env:LOCALAPPDATA "Larian Studios\Baldur's Gate 3\Mods\QuestMapOverlay.pak"
$list = (& $divine -g bg3 -a list-package -s $pak 2>&1) -join "`n"
if ($list -notmatch "Mods/QuestMapOverlay/meta\.lsx") {
  throw "Pak still missing Mods/QuestMapOverlay/meta.lsx"
}

Write-Host "`nDone. Open BG3 Mod Manager and:" -ForegroundColor Green
Write-Host "  1. Click Refresh (toolbar)"
Write-Host "  2. Top-left dropdown: select 'Public'"
Write-Host "  3. RIGHT pane (Inactive Mods): you should see 'Quest Map Overlay'"
Write-Host "  4. Double-click it to move to LEFT pane (Active Mods)"
Write-Host "  5. Export load order to game"
Write-Host ""
Write-Host "Note: GustavX (base game) may not appear in either pane - that is normal."
Write-Host "Only user mods like Quest Map Overlay show in Inactive/Active lists."
