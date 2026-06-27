local Constants = Ext.Require("Shared/Constants.lua")
local MCMBridge = Ext.Require("Shared/MCMBridge.lua")
local Channels = Ext.Require("Shared/NetChannels.lua")

---@class QuestMapOverlay.MarkerController
local MarkerController = {}

local pinData = Ext.Require("Data/act1_pins.lua")
local pinsById = {}
local visiblePinIds = {}
local refreshScheduled = false

local function safeCall(fn, ...)
  if type(fn) ~= "function" then
    return false, nil
  end
  return pcall(fn, ...)
end

local function mapMarkerApiReady()
  return type(Osi.ShowMapMarker) == "function"
end

local function getPartyPlayers()
  local players = {}
  local seen = {}

  local function addPlayer(character)
    if character and character ~= "" and not seen[character] then
      seen[character] = true
      players[#players + 1] = character
    end
  end

  if Osi.DB_Avatars and Osi.DB_Avatars.Get then
    local ok, rows = safeCall(Osi.DB_Avatars.Get, Osi.DB_Avatars, nil)
    if ok and rows then
      for _, row in ipairs(rows) do
        addPlayer(row[1])
      end
    end
  end

  if #players == 0 and Osi.DB_Players and Osi.DB_Players.Get then
    local ok, rows = safeCall(Osi.DB_Players.Get, Osi.DB_Players, nil)
    if ok and rows then
      for _, row in ipairs(rows) do
        addPlayer(row[1])
      end
    end
  end

  if #players == 0 and Osi.DB_PartyMembers and Osi.DB_PartyMembers.Get then
    local ok, rows = safeCall(Osi.DB_PartyMembers.Get, Osi.DB_PartyMembers, nil)
    if ok and rows then
      for _, row in pairs(rows) do
        addPlayer(row[1])
      end
    end
  end

  return players
end

local function loadPins()
  pinsById = {}

  if type(pinData) ~= "table" or type(pinData.pins) ~= "table" then
    MCMBridge.Log("Failed to load pin data")
    return
  end

  for _, pin in ipairs(pinData.pins) do
    if pin.id and pin.label and pin.category then
      pinsById[pin.id] = pin
    end
  end

  MCMBridge.Log("Loaded " .. tostring(#pinData.pins) .. " pins")
end

local function shouldShowPin(pin)
  if not MCMBridge.IsOverlayEnabled() then
    return false
  end

  if not MCMBridge.IsCategoryEnabled(pin.category) then
    return false
  end

  if pin.mapPin == false then
    return false
  end

  if MCMBridge.ShouldHideCompleted() and pin.questId and pin.questId ~= "" then
    if type(Osi.QuestIsClosed) == "function" and Osi.QuestIsClosed(pin.questId) == 1 then
      return false
    end
  end

  return true
end

local function setMarkerVisible(pinId, show, players)
  if not mapMarkerApiReady() then
    return
  end

  local showValue = show and 1 or 0
  for _, player in ipairs(players) do
    safeCall(Osi.ShowMapMarker, player, pinId, showValue)
  end
end

local function scheduleRefresh()
  if refreshScheduled then
    return
  end
  refreshScheduled = true

  local delays = { 500, 2000, 5000, 15000, 30000 }
  for _, delayMs in ipairs(delays) do
    Ext.Timer.WaitFor(delayMs, function()
      MarkerController.RefreshAll()
    end)
  end
end

local function buildClientPayload()
  local payload = {
    pins = {},
    visibleIds = {},
  }

  for pinId, pin in pairs(pinsById) do
    payload.pins[#payload.pins + 1] = {
      id = pin.id,
      label = pin.label,
      category = pin.category,
      level = pin.level,
      x = pin.x,
      y = pin.y,
      z = pin.z,
      questId = pin.questId,
      priority = pin.priority or 99,
    }

    if visiblePinIds[pinId] then
      payload.visibleIds[#payload.visibleIds + 1] = pinId
    end
  end

  table.sort(payload.pins, function(a, b)
    if a.priority ~= b.priority then
      return a.priority < b.priority
    end
    return a.label < b.label
  end)

  return payload
end

function MarkerController.RefreshAll()
  if not mapMarkerApiReady() then
    MCMBridge.Log("ShowMapMarker not bound yet (type=" .. type(Osi.ShowMapMarker) .. ")")
    return
  end

  local players = getPartyPlayers()
  if #players == 0 then
    MCMBridge.Log("Skipping marker refresh; no avatars/players found yet")
    return
  end

  visiblePinIds = {}

  for pinId, pin in pairs(pinsById) do
    local show = shouldShowPin(pin)
    if show then
      visiblePinIds[pinId] = true
    end
    setMarkerVisible(pinId, show, players)
  end

  local payload = buildClientPayload()
  Channels.PinSync:Broadcast(payload)
  MCMBridge.Log(
    "Refreshed marker visibility ("
      .. tostring(#payload.pins)
      .. " pins, "
      .. tostring(#payload.visibleIds)
      .. " visible, "
      .. tostring(#players)
      .. " players)"
  )
end

function MarkerController.GetPin(pinId)
  return pinsById[pinId]
end

function MarkerController.Initialize()
  loadPins()

  Ext.Events.GameStateChanged:Subscribe(function(e)
    if e and e.ToState == "Running" then
      MCMBridge.Log("Server reached Running state; scheduling marker refresh")
      refreshScheduled = false
      scheduleRefresh()
      MarkerController.RefreshAll()
    end
  end)

  if Ext.Osiris and Ext.Osiris.RegisterListener then
    Ext.Osiris.RegisterListener("LevelGameplayStarted", 2, "after", function(levelName, _)
      MCMBridge.Log("LevelGameplayStarted: " .. tostring(levelName))
      refreshScheduled = false
      scheduleRefresh()
    end)

    Ext.Osiris.RegisterListener("SavegameLoaded", 0, "after", function()
      MCMBridge.Log("SavegameLoaded; scheduling marker refresh")
      refreshScheduled = false
      scheduleRefresh()
    end)
  end

  Ext.Events.SessionLoaded:Subscribe(function()
    loadPins()
    MCMBridge.Log("SessionLoaded (markers will refresh once server is Running)")
  end)

  MCMBridge.RegisterSettingListener(function(settingId, _)
    MCMBridge.Log("MCM setting changed: " .. tostring(settingId))
    MarkerController.RefreshAll()
  end)

  Channels.PinSync:SetHandler(function(payload)
    if payload and payload.request == "refresh" then
      MarkerController.RefreshAll()
    end
  end)
end

return MarkerController
