local MCMBridge = Ext.Require("Shared/MCMBridge.lua")
local MarkerController = Ext.Require("Server/MarkerController.lua")

---@class QuestMapOverlay.QuestSync
local QuestSync = {}

function QuestSync.Initialize()
  Ext.Osiris.RegisterListener("QuestUpdateUnlocked", 3, "after", function(_, _, _)
    if MCMBridge.ShouldHideCompleted() then
      MarkerController.RefreshAll()
    end
  end)
end

return QuestSync
