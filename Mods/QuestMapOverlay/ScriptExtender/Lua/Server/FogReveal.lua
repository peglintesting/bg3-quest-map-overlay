local Constants = Ext.Require("Shared/Constants.lua")
local MCMBridge = Ext.Require("Shared/MCMBridge.lua")

---@class QuestMapOverlay.FogReveal
local FogReveal = {}

local function applyFogSetting()
  if not Osi.ShroudRender then
    MCMBridge.Log("ShroudRender unavailable in this build")
    return
  end

  if MCMBridge.ShouldClearFogOfWar() then
    Osi.ShroudRender(0)
    MCMBridge.Log("Map shroud removed")
  else
    Osi.ShroudRender(1)
    MCMBridge.Log("Map shroud restored")
  end
end

local function scheduleApply()
  local delays = { 0, 500, 2000, 5000 }
  for _, delayMs in ipairs(delays) do
    Ext.Timer.WaitFor(delayMs, function()
      applyFogSetting()
    end)
  end
end

function FogReveal.Apply()
  applyFogSetting()
end

function FogReveal.Initialize()
  Ext.Events.SessionLoaded:Subscribe(function()
    scheduleApply()
  end)

  MCMBridge.RegisterSettingListener(function(settingId, _)
    if settingId == Constants.MCM.CLEAR_FOG then
      applyFogSetting()
    end
  end)
end

return FogReveal
