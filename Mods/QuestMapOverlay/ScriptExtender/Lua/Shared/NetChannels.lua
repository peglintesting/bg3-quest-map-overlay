local Constants = Ext.Require("Shared/Constants.lua")

local Channels = {}

Channels.PinSync = Ext.Net.CreateChannel(Constants.MOD_UUID, Constants.NET.PIN_SYNC)

return Channels
