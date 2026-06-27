# Quest Map Overlay — Act 1 MVP

Standalone Baldur's Gate 3 mod that labels Act 1 quest objectives, dialogue NPCs, story events, and optional content on the map. Full spoiler mode: all pins are visible from session start.

## Prerequisites

Install these separately (not included in this mod):

1. [BG3 Script Extender (BG3SE)](https://github.com/Norbyte/bg3se)
2. [BG3 Mod Manager](https://github.com/LaughingLeader/BG3ModManager)
3. [BG3MCM](https://www.nexusmods.com/baldursgate3/mods/9162) — in-game settings

## Quick Install

BG3 Mod Manager only detects **`.pak` files** with `Mods/YourModName/meta.lsx` inside the archive.

Run the fix script (repacks + configures Mod Manager):

```powershell
cd C:\Users\sam\bg3-quest-map-overlay
.\tools\fix_bg3mm.ps1
```

Or pack only:

```powershell
.\tools\pack.ps1
```

First-time setup only — if `Divine.exe` is missing:

```powershell
.\tools\install_lslib.ps1
.\tools\fix_bg3mm.ps1
```

Then in **BG3 Mod Manager**:

1. Click **Refresh** on the toolbar
2. Select **Public** in the **campaign dropdown** (top-left) — if this is blank, no mods will show
3. Look in **Inactive Mods** (right pane) for **Quest Map Overlay**
4. Double-click to move it to **Active Mods** (left pane)
5. Also activate **BG3MCM** if installed
6. Load order: **BG3SE** → **BG3MCM** → **Quest Map Overlay**
7. **Export** load order and launch the game

**Important:** GustavX (the base campaign) does not appear in Active/Inactive panes — that is normal. Only user `.pak` mods show there.

## Pack as .pak (release)

If you have [LSLib](https://github.com/Norbyte/lslib) installed:

```powershell
Divine.exe -g bg3 -a create-package -s "Mods\QuestMapOverlay" -d "$env:LOCALAPPDATA\Larian Studios\Baldur's Gate 3\Mods\QuestMapOverlay.pak"
```

Then enable the `.pak` in Mod Manager.

## In-Game Usage

| Control | Action |
|---------|--------|
| **MCM → Quest Map Overlay** | Toggle categories, master on/off, hide completed quests |
| **F9** (default) | Open searchable checklist overlay |
| **Map (M)** | Native map pins for all enabled categories |

### Categories

- **Quest** — main and side quest objectives
- **NPC** — story-relevant dialogue NPCs
- **Story** — one-off events and locations
- **Optional** — loot, secrets, easy-to-miss content

## Regenerate Map Markers

After editing `ScriptExtender/Lua/Data/act1_pins.lua`:

```powershell
.\tools\generate_markers.ps1
```

This rebuilds:

- `Story/Journal/marker_prototypes.lsx`
- `Public/QuestMapOverlay/Levels/*/World/_merged.lsx` (invisible anchor items)
- `Public/QuestMapOverlay/RootTemplates/_merged.lsx`

## Test Checklist

1. Start a **new game** → open map → pins visible in enabled categories
2. Toggle a category in MCM → pins appear/disappear without reload
3. Press **F9** → checklist shows all 80 Act 1 pins, search works
4. Visit **Emerald Grove** and **Goblin Camp** → pins near expected locations
5. Save/load → marker state persists

## Content Scope (Act 1 MVP)

- **80 total pins** across tutorial, wilderness, grove, goblin camp, mountain pass, and Underdark
- **77 map pins** + **3 checklist-only** (camp-only events: Raphael visit, camp nights, level-up reminder)
- NPC pins with character UUIDs follow moving NPCs when bound correctly

## Project Structure

```
Mods/QuestMapOverlay/
  meta.lsx
  MCM_blueprint.json
  Story/Journal/marker_prototypes.lsx
  Public/QuestMapOverlay/          # invisible map anchor items
  ScriptExtender/
    Config.json
    Lua/
      BootstrapServer.lua
      BootstrapClient.lua
      Server/MarkerController.lua
      Server/QuestSync.lua
      Client/MapOverlayUI.lua
      Data/act1_pins.lua
tools/
  generate_markers.ps1
  generate_markers.py
  pack.ps1
```

## Known Limitations

- Script-shown markers do not get vanilla quest hover tooltips — labels are in `DisplayName` and the F9 checklist
- Pin coordinates are curated approximations; some may need in-game tuning
- NPC UUIDs use root templates where available; incorrect UUIDs fall back to checklist-only distance
- Acts 2–3 not included in this MVP

## License

Scripts and data are original. Do not redistribute Larian game assets.
