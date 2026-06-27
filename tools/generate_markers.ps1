# Generate Patch 8 journal marker files and level trigger anchors from act1_pins.lua
param(
    [string]$Root = (Split-Path -Parent $PSScriptRoot)
)

$ErrorActionPreference = "Stop"

$Mod = Join-Path $Root "Mods\QuestMapOverlay"
$PinsFile = Join-Path $Mod "ScriptExtender\Lua\Data\act1_pins.lua"
$MarkersDir = Join-Path $Mod "Story\Journal\Markers"
$LevelsRoot = Join-Path $Mod "Public\QuestMapOverlay\Levels"
$TriggerTemplateUuid = "15111ce4-12fc-4757-bb81-7c2c212e141a"

function Get-DeterministicUuid([string]$Seed) {
    $sha1 = [System.Security.Cryptography.SHA1]::Create()
    $bytes = [System.Text.Encoding]::UTF8.GetBytes($Seed)
    $hash = $sha1.ComputeHash($bytes)
    $guidBytes = New-Object byte[] 16
    [Array]::Copy($hash, $guidBytes, 16)
    $guidBytes[6] = ($guidBytes[6] -band 0x0F) -bor 0x50
    $guidBytes[8] = ($guidBytes[8] -band 0x3F) -bor 0x80
    return ([guid]::New($guidBytes)).ToString()
}

function Parse-Pins([string]$Content) {
    $pins = @()
    $current = $null

    foreach ($rawLine in $Content -split "`n") {
        $line = $rawLine.Trim()
        if ($line -eq "{") {
            $current = @{}
        }
        elseif ($line -eq "}," -or $line -eq "}") {
            if ($null -ne $current -and $current.Count -gt 0) {
                $pins += [pscustomobject]$current
            }
            $current = $null
        }
        elseif ($null -ne $current -and $line -match '=') {
            foreach ($part in ($line -split ',')) {
                $part = $part.Trim()
                if ($part -notmatch '^(\w+)\s*=\s*(.+)$') { continue }
                $key = $Matches[1]
                $value = $Matches[2].TrimEnd(',')
                if ($value -match '^"(.*)"$') {
                    $current[$key] = $Matches[1]
                }
                elseif ($value -eq "true") { $current[$key] = $true }
                elseif ($value -eq "false") { $current[$key] = $false }
                elseif ($value -match '^-?\d+\.\d+$') { $current[$key] = [double]$value }
                elseif ($value -match '^-?\d+$') { $current[$key] = [int]$value }
                else { $current[$key] = $value }
            }
        }
    }

    return $pins
}

function Escape-Xml([string]$Text) {
    return [System.Security.SecurityElement]::Escape($Text)
}

function Get-IconForCategory([string]$Category) {
    if ($Category -eq "quest") { return "QuestMarker" }
    return "LocationMarker"
}

function Get-TargetType($Pin) {
    if ($Pin.targetType) { return [string]$Pin.targetType }
    if ($Pin.targetUuid) { return "Character" }
    return "Trigger"
}

function Get-TargetUuid($Pin) {
    if ($Pin.targetUuid) { return [string]$Pin.targetUuid }
    return Get-DeterministicUuid "qmo-placement:$($Pin.id)"
}

function Remove-StaleGeneratedAssets {
    $legacyMarkerFile = Join-Path $Mod "Story\Journal\marker_prototypes.lsx"
    if (Test-Path $legacyMarkerFile) {
        Remove-Item $legacyMarkerFile -Force
    }

    $legacyRoot = Join-Path $Mod "Public\QuestMapOverlay\RootTemplates"
    if (Test-Path $legacyRoot) {
        Remove-Item $legacyRoot -Recurse -Force
    }

    if (Test-Path $MarkersDir) {
        Remove-Item $MarkersDir -Recurse -Force
    }

    if (Test-Path $LevelsRoot) {
        Get-ChildItem $LevelsRoot -Directory | ForEach-Object {
            $worldDir = Join-Path $_.FullName "World"
            if (Test-Path $worldDir) {
                Remove-Item $worldDir -Recurse -Force
            }
        }
    }
}

function Write-MarkerFiles($Pins) {
    $mapPins = $Pins | Where-Object { $_.mapPin -ne $false }
    New-Item -ItemType Directory -Force -Path $MarkersDir | Out-Null

    foreach ($pin in $mapPins) {
        $markerGuid = Get-DeterministicUuid "qmo-marker:$($pin.id)"
        $label = Escape-Xml ([string]$pin.label)
        $level = [string]$pin.level
        $targetType = Get-TargetType $pin
        $targetUuid = Get-TargetUuid $pin
        $icon = Get-IconForCategory $pin.category
        $outPath = Join-Path $MarkersDir "$markerGuid.lsx"

        $content = @"
<?xml version="1.0" encoding="UTF-8"?>
<save>
    <version major="4" minor="8" revision="0" build="500" />
    <region id="Markers">
        <node id="root">
            <children>
                <node id="Marker">
                    <attribute id="DisplayText" type="LSString" value="$label" />
                    <attribute id="Guid" type="guid" value="$markerGuid" />
                    <attribute id="MarkerID" type="FixedString" value="$($pin.id)" />
                    <attribute id="MarkerIcon" type="FixedString" value="$icon" />
                    <attribute id="MarkerLevel" type="FixedString" value="$level" />
                    <attribute id="MarkerTargetObjectType" type="FixedString" value="$targetType" />
                    <attribute id="MarkerTargetObjectUUID" type="FixedString" value="$targetUuid" />
                    <attribute id="Radius" type="int32" value="0" />
                </node>
            </children>
        </node>
    </region>
</save>
"@
        Set-Content -Path $outPath -Value $content -Encoding UTF8
    }

    Write-Host "Wrote $($mapPins.Count) marker files to $MarkersDir"
}

function Write-TriggerPlacements($Pins) {
    $placementPins = $Pins | Where-Object { -not $_.targetUuid -and $_.mapPin -ne $false }
    $byLevel = $placementPins | Group-Object -Property level

    foreach ($group in $byLevel) {
        $level = $group.Name
        $nodes = foreach ($pin in $group.Group) {
            $placementUuid = Get-DeterministicUuid "qmo-placement:$($pin.id)"
            $name = "QMO_$($pin.id)"
            @"
                <node id="GameObjects">
                    <attribute id="Flag" type="int32" value="1" />
                    <attribute id="LevelName" type="FixedString" value="$level" />
                    <attribute id="MapKey" type="FixedString" value="$placementUuid" />
                    <attribute id="Name" type="LSString" value="$name" />
                    <attribute id="TemplateName" type="FixedString" value="$TriggerTemplateUuid" />
                    <attribute id="Type" type="FixedString" value="trigger" />
                    <children>
                        <node id="FadeChildren" />
                        <node id="LayerList">
                            <children>
                                <node id="Layers">
                                    <children>
                                        <node id="Object">
                                            <attribute id="MapKey" type="FixedString" value="$level" />
                                        </node>
                                    </children>
                                </node>
                            </children>
                        </node>
                        <node id="Transform">
                            <attribute id="Position" type="fvec3" value="$($pin.x) $($pin.y) $($pin.z)" />
                            <attribute id="RotationQuat" type="fvec4" value="0 0 0 1" />
                            <attribute id="Scale" type="float" value="1" />
                        </node>
                    </children>
                </node>
"@
        }

        $outPath = Join-Path $LevelsRoot "$level\Triggers\_merged.lsx"
        $dir = Split-Path $outPath -Parent
        New-Item -ItemType Directory -Force -Path $dir | Out-Null
        $content = @"
<?xml version="1.0" encoding="UTF-8"?>
<save>
    <version major="4" minor="8" revision="0" build="500" />
    <region id="Templates">
        <node id="Templates">
            <children>
$($nodes -join "`n")
            </children>
        </node>
    </region>
</save>
"@
        Set-Content -Path $outPath -Value $content -Encoding UTF8
        Write-Host "Wrote $($group.Count) trigger anchors to $outPath"
    }
}

if (-not (Test-Path $PinsFile)) {
    throw "Pin data not found: $PinsFile"
}

$pins = Parse-Pins (Get-Content $PinsFile -Raw)
if ($pins.Count -eq 0) {
    throw "No pins parsed from act1_pins.lua"
}

Remove-StaleGeneratedAssets
Write-MarkerFiles $pins
Write-TriggerPlacements $pins
Write-Host "Generated assets for $($pins.Count) total pins"
