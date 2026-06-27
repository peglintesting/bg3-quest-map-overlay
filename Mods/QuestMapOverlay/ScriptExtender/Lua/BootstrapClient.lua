local MCMBridge = Ext.Require("Shared/MCMBridge.lua")
local MapOverlayUI = Ext.Require("Client/MapOverlayUI.lua")

MapOverlayUI.Initialize()

MCMBridge.RegisterChecklistHotkey(function()
  MapOverlayUI.ToggleVisible()
end)

Ext.Events.SessionLoaded:Subscribe(function()
  Ext.OnNextTick(function()
    MCMBridge.RegisterChecklistHotkey(function()
      MapOverlayUI.ToggleVisible()
    end)
    MCMBridge.Log("Client bootstrap loaded")
  end)
end)
