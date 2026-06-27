Mods = Mods or {}
Mods.QuestMapOverlay = Mods.QuestMapOverlay or {}

local MarkerController = Ext.Require("Server/MarkerController.lua")
local QuestSync = Ext.Require("Server/QuestSync.lua")
local FogReveal = Ext.Require("Server/FogReveal.lua")
local MCMBridge = Ext.Require("Shared/MCMBridge.lua")

MarkerController.Initialize()
QuestSync.Initialize()
FogReveal.Initialize()

Ext.Events.SessionLoaded:Subscribe(function()
  MCMBridge.Log("Server bootstrap loaded")
end)
