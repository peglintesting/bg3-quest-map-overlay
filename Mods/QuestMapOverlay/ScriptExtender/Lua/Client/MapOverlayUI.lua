local Constants = Ext.Require("Shared/Constants.lua")
local MCMBridge = Ext.Require("Shared/MCMBridge.lua")
local Channels = Ext.Require("Shared/NetChannels.lua")

---@class QuestMapOverlay.MapOverlayUI
local MapOverlayUI = {}

local uiState = {
  visible = false,
  search = "",
  pins = {},
  visibleIds = {},
}

local CATEGORY_LABELS = {
  [Constants.CATEGORIES.QUEST] = "Quest Objectives",
  [Constants.CATEGORIES.NPC] = "Dialogue NPCs",
  [Constants.CATEGORIES.STORY] = "Story Events",
  [Constants.CATEGORIES.OPTIONAL] = "Optional Content",
}

local CATEGORY_ORDER = {
  Constants.CATEGORIES.QUEST,
  Constants.CATEGORIES.NPC,
  Constants.CATEGORIES.STORY,
  Constants.CATEGORIES.OPTIONAL,
}

local function getPlayerPosition()
  local host = Osi.GetHostCharacter()
  if not host or host == "" then
    return nil
  end

  local x, y, z = Osi.GetPosition(host)
  if not x then
    return nil
  end

  return x, y, z
end

local function distanceToPin(pin)
  local px, py, pz = getPlayerPosition()
  if not px or not pin.x or not pin.y or not pin.z then
    return nil
  end

  local dx = px - pin.x
  local dy = py - pin.y
  local dz = pz - pin.z
  return math.sqrt(dx * dx + dy * dy + dz * dz)
end

local function pinMatchesSearch(pin, query)
  if query == "" then
    return true
  end

  local haystack = string.lower(
    tostring(pin.label or "")
      .. " "
      .. tostring(pin.level or "")
      .. " "
      .. tostring(pin.category or "")
  )
  return string.find(haystack, query, 1, true) ~= nil
end

local function isPinVisibleOnMap(pinId)
  for _, id in ipairs(uiState.visibleIds) do
    if id == pinId then
      return true
    end
  end
  return false
end

local function applyPayload(payload)
  if type(payload) ~= "table" then
    return
  end

  uiState.pins = payload.pins or {}
  uiState.visibleIds = payload.visibleIds or {}
end

local function renderCategory(category, query)
  local rows = {}

  for _, pin in ipairs(uiState.pins) do
    if pin.category == category and pinMatchesSearch(pin, query) then
      local dist = distanceToPin(pin)
      rows[#rows + 1] = {
        pin = pin,
        distance = dist or 999999,
      }
    end
  end

  if #rows == 0 then
    return
  end

  table.sort(rows, function(a, b)
    if a.distance ~= b.distance then
      return a.distance < b.distance
    end
    return a.pin.label < b.pin.label
  end)

  if Ext.ImGui.CollapsingHeader(CATEGORY_LABELS[category] .. " (" .. tostring(#rows) .. ")") then
    for _, row in ipairs(rows) do
      local pin = row.pin
      local distText = row.distance < 999999 and string.format(" [%.0fm]", row.distance) or ""
      local mapTag = isPinVisibleOnMap(pin.id) and "" or " (checklist only)"
      local label = pin.label .. distText .. mapTag

      if Ext.ImGui.Selectable(label, false) then
        Osi.ShowNotification(pin.label)
        MCMBridge.Log("Selected pin: " .. pin.id)
      end
    end
  end
end

local function renderOverlay()
  if not uiState.visible or not Ext.ImGui then
    return
  end

  Ext.ImGui.SetNextWindowBgAlpha(0.85)
  Ext.ImGui.SetNextWindowSize(520, 640, 1)

  local open = uiState.visible
  if Ext.ImGui.Begin("Quest Map Overlay — Act 1", open, 0) then
    if not MCMBridge.IsOverlayEnabled() then
      Ext.ImGui.TextColored(1.0, 0.6, 0.2, 1.0, "Overlay disabled in MCM")
    end

    Ext.ImGui.TextWrapped("Search all Act 1 objectives, NPCs, and story locations.")
    uiState.search = Ext.ImGui.InputText("Search", uiState.search) or uiState.search

    local query = string.lower(uiState.search or "")
    Ext.ImGui.Separator()

    for _, category in ipairs(CATEGORY_ORDER) do
      if MCMBridge.IsCategoryEnabled(category) then
        renderCategory(category, query)
      end
    end
  end
  Ext.ImGui.End()
end

function MapOverlayUI.ToggleVisible()
  uiState.visible = not uiState.visible
end

function MapOverlayUI.Initialize()
  Channels.PinSync:SetHandler(function(payload)
    applyPayload(payload)
  end)

  Ext.Events.SessionLoaded:Subscribe(function()
    Channels.PinSync:SendToServer({ request = "refresh" })
  end)

  if Ext.Events.Tick then
    Ext.Events.Tick:Subscribe(function()
      renderOverlay()
    end)
  end
end

return MapOverlayUI
