---@class QuestMapOverlay.Constants
local Constants = {}

Constants.MOD_UUID = "a7b3c4d5-e6f7-4890-abcd-ef1234567890"
Constants.MOD_TABLE = "QuestMapOverlay"

Constants.CATEGORIES = {
    QUEST = "quest",
    NPC = "npc",
    STORY = "story",
    OPTIONAL = "optional",
}

Constants.NET = {
    PIN_SYNC = "QuestMapOverlay_PinSync",
}

Constants.MCM = {
    ENABLED = "overlay_enabled",
    CATEGORY_QUEST = "category_quest",
    CATEGORY_NPC = "category_npc",
    CATEGORY_STORY = "category_story",
    CATEGORY_OPTIONAL = "category_optional",
    HIDE_COMPLETED = "hide_completed",
    CHECKLIST_HOTKEY = "checklist_hotkey",
    DEBUG_LOGGING = "debug_logging",
    CLEAR_FOG = "clear_fog_of_war",
}

return Constants
