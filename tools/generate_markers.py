#!/usr/bin/env python3
"""Generate marker_prototypes.lsx and level anchor placements from act1_pins.lua."""

from __future__ import annotations

import hashlib
import html
import re
import uuid
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MOD = ROOT / "Mods" / "QuestMapOverlay"
PINS_FILE = MOD / "ScriptExtender" / "Lua" / "Data" / "act1_pins.lua"
MARKERS_OUT = MOD / "Story" / "Journal" / "marker_prototypes.lsx"
ROOT_TEMPLATE_OUT = MOD / "Public" / "QuestMapOverlay" / "RootTemplates" / "_merged.lsx"

ANCHOR_TEMPLATE_UUID = "b1e2c3d4-e5f6-7890-abcd-ef1234567801"


def deterministic_uuid(seed: str) -> str:
    digest = hashlib.sha1(seed.encode("utf-8")).hexdigest()
    return str(uuid.UUID(digest[:32]))


def parse_pins(content: str) -> list[dict]:
    pins: list[dict] = []
    current: dict | None = None

    for raw_line in content.splitlines():
        line = raw_line.strip()
        if line.startswith("{"):
            current = {}
        elif line.startswith("}") and current is not None:
            pins.append(current)
            current = None
        elif current is not None and "=" in line:
            for part in line.split(","):
                part = part.strip()
                if "=" not in part:
                    continue
                key, value = part.split("=", 1)
                key = key.strip()
                value = value.strip().rstrip(",")
                if value.startswith('"') and value.endswith('"'):
                    value = value[1:-1]
                elif value == "true":
                    value = True
                elif value == "false":
                    value = False
                elif re.fullmatch(r"-?\d+\.?\d*", value):
                    value = float(value) if "." in value else int(value)
                current[key] = value

    return pins


def icon_for_category(category: str) -> str:
    return "Quest" if category == "quest" else "LocationMarker"


def target_type_for_pin(pin: dict) -> str:
    if pin.get("targetType"):
        return str(pin["targetType"])
    if pin.get("targetUuid"):
        return "Character"
    return "Item"


def target_uuid_for_pin(pin: dict) -> str:
    if pin.get("targetUuid"):
        return str(pin["targetUuid"])
    placement_uuid = pin.get("placementUuid") or deterministic_uuid(f"qmo-placement:{pin['id']}")
    return placement_uuid


def marker_node(pin: dict) -> str:
    marker_id = pin["id"]
    label = html.escape(str(pin["label"]), quote=True)
    level = pin.get("level", "")
    category = pin.get("category", "quest")
    target_type = target_type_for_pin(pin)
    target_uuid = target_uuid_for_pin(pin)
    icon = icon_for_category(category)

    return f"""            <node id="Marker">
                <attribute id="MarkerID" type="FixedString" value="{marker_id}" />
                <attribute id="MarkerLevel" type="FixedString" value="{level}" />
                <attribute id="MarkerTargetObjectUUID" type="FixedString" value="{target_uuid}" />
                <attribute id="MarkerTargetObjectType" type="FixedString" value="{target_type}" />
                <attribute id="MarkerIcon" type="FixedString" value="{icon}" />
                <attribute id="DisplayText" type="LSString" value="{label}" />
            </node>"""


def placement_node(pin: dict) -> str:
    placement_uuid = pin.get("placementUuid") or deterministic_uuid(f"qmo-placement:{pin['id']}")
    level = pin["level"]
    x, y, z = pin["x"], pin["y"], pin["z"]
    name = f"QMO_{pin['id']}"

    return f"""                <node id="GameObject">
                    <attribute id="MapKey" type="FixedString" value="{placement_uuid}" />
                    <attribute id="Name" type="LSString" value="{name}" />
                    <attribute id="Type" type="FixedString" value="item" />
                    <attribute id="TemplateName" type="FixedString" value="{ANCHOR_TEMPLATE_UUID}" />
                    <attribute id="LevelName" type="FixedString" value="{level}" />
                    <children>
                        <node id="Transform">
                            <attribute id="Position" type="fvec3" value="{x} {y} {z}" />
                            <attribute id="RotationQuat" type="fvec4" value="0 0 0 1" />
                            <attribute id="Scale" type="float" value="1" />
                        </node>
                    </children>
                </node>"""


def write_marker_prototypes(pins: list[dict]) -> None:
    map_pins = [p for p in pins if p.get("mapPin", True) is not False]
    nodes = "\n".join(marker_node(pin) for pin in map_pins)
    content = f"""<?xml version="1.0" encoding="UTF-8"?>
<save>
    <version major="4" minor="8" revision="0" build="500" />
    <region id="Markers">
        <node id="root">
            <children>
{nodes}
            </children>
        </node>
    </region>
</save>
"""
    MARKERS_OUT.parent.mkdir(parents=True, exist_ok=True)
    MARKERS_OUT.write_text(content, encoding="utf-8")
    print(f"Wrote {len(map_pins)} markers to {MARKERS_OUT}")


def write_root_template() -> None:
    content = f"""<?xml version="1.0" encoding="UTF-8"?>
<save>
    <version major="4" minor="8" revision="0" build="500" />
    <region id="Templates">
        <node id="root">
            <children>
                <node id="GameObjectTemplate">
                    <attribute id="MapKey" type="FixedString" value="{ANCHOR_TEMPLATE_UUID}" />
                    <attribute id="Name" type="LSString" value="QuestMapOverlay_MapAnchor" />
                    <attribute id="Type" type="FixedString" value="item" />
                    <attribute id="Icon" type="FixedString" value="Item_Icons_Surface_Hidden" />
                    <attribute id="Stats" type="FixedString" value="Empty" />
                    <attribute id="CanInteract" type="bool" value="false" />
                    <attribute id="IsVisible" type="bool" value="false" />
                </node>
            </children>
        </node>
    </region>
</save>
"""
    ROOT_TEMPLATE_OUT.parent.mkdir(parents=True, exist_ok=True)
    ROOT_TEMPLATE_OUT.write_text(content, encoding="utf-8")
    print(f"Wrote root template to {ROOT_TEMPLATE_OUT}")


def write_level_placements(pins: list[dict]) -> None:
    by_level: dict[str, list[dict]] = {}
    for pin in pins:
        if pin.get("targetUuid"):
            continue
        if pin.get("mapPin", True) is False:
            continue
        level = pin["level"]
        pin = dict(pin)
        pin["placementUuid"] = deterministic_uuid(f"qmo-placement:{pin['id']}")
        by_level.setdefault(level, []).append(pin)

    for level, level_pins in by_level.items():
        nodes = "\n".join(placement_node(pin) for pin in level_pins)
        out_path = MOD / "Public" / "QuestMapOverlay" / "Levels" / level / "World" / "_merged.lsx"
        content = f"""<?xml version="1.0" encoding="UTF-8"?>
<save>
    <version major="4" minor="8" revision="0" build="500" />
    <region id="World">
        <node id="root">
            <children>
                <node id="Objects">
                    <children>
{nodes}
                    </children>
                </node>
            </children>
        </node>
    </region>
</save>
"""
        out_path.parent.mkdir(parents=True, exist_ok=True)
        out_path.write_text(content, encoding="utf-8")
        print(f"Wrote {len(level_pins)} placements to {out_path}")


def main() -> None:
    if not PINS_FILE.exists():
        raise SystemExit(f"Pin data not found: {PINS_FILE}")

    pins = parse_pins(PINS_FILE.read_text(encoding="utf-8"))
    if not pins:
        raise SystemExit("No pins parsed from act1_pins.lua")

    write_root_template()
    write_level_placements(pins)
    write_marker_prototypes(pins)
    print(f"Generated assets for {len(pins)} total pins")


if __name__ == "__main__":
    main()
