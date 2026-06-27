local Constants = Ext.Require("Shared/Constants.lua")

---@class QuestMapOverlay.MCMBridge
local MCMBridge = {}

local function mcmAvailable()
    return MCM ~= nil and MCM.Get ~= nil
end

function MCMBridge.Get(settingId, default)
    if not mcmAvailable() then
        return default
    end

    local value = MCM.Get(settingId, Constants.MOD_UUID)
    if value == nil then
        return default
    end

    return value
end

function MCMBridge.IsOverlayEnabled()
    return MCMBridge.Get(Constants.MCM.ENABLED, true) == true
end

function MCMBridge.IsCategoryEnabled(category)
    if not MCMBridge.IsOverlayEnabled() then
        return false
    end

    local settingByCategory = {
        [Constants.CATEGORIES.QUEST] = Constants.MCM.CATEGORY_QUEST,
        [Constants.CATEGORIES.NPC] = Constants.MCM.CATEGORY_NPC,
        [Constants.CATEGORIES.STORY] = Constants.MCM.CATEGORY_STORY,
        [Constants.CATEGORIES.OPTIONAL] = Constants.MCM.CATEGORY_OPTIONAL,
    }

    local settingId = settingByCategory[category]
    if not settingId then
        return true
    end

    return MCMBridge.Get(settingId, true) == true
end

function MCMBridge.ShouldHideCompleted()
    return MCMBridge.Get(Constants.MCM.HIDE_COMPLETED, false) == true
end

function MCMBridge.ShouldClearFogOfWar()
    return MCMBridge.Get(Constants.MCM.CLEAR_FOG, true) == true
end

function MCMBridge.IsDebugLoggingEnabled()
    return MCMBridge.Get(Constants.MCM.DEBUG_LOGGING, false) == true
end

function MCMBridge.Log(message)
    if MCMBridge.IsDebugLoggingEnabled() then
        _P("[QuestMapOverlay] " .. tostring(message))
    end
end

function MCMBridge.RegisterSettingListener(callback)
    if not mcmAvailable() then
        return
    end

    local event = Ext.ModEvents
        and Ext.ModEvents.BG3MCM
        and Ext.ModEvents.BG3MCM.MCM_Setting_Saved

    if not event then
        return
    end

    event:Subscribe(function(payload)
        if payload and payload.modUUID == Constants.MOD_UUID then
            callback(payload.settingId, payload.value)
        end
    end)
end

function MCMBridge.RegisterChecklistHotkey(callback)
    if not mcmAvailable() or not MCM.Keybinding or not MCM.Keybinding.SetCallback then
        return
    end

    MCM.Keybinding.SetCallback(Constants.MCM.CHECKLIST_HOTKEY, callback, Constants.MOD_UUID)
end

return MCMBridge
