-- What the kit asks the addon (ADR 0001, point 6). Only the first folder has it: the second uses the Kit of the core.
local _, ns = ...

local function saved()
	ExampleAddonDB = _G.ExampleAddonDB or {}   -- nothing the first time
	return ExampleAddonDB
end

ns.KitSettings = {
	name = "Example Addon", prefix = "ExampleAddon", path = "Interface\\AddOns\\ExampleAddon\\Libs\\AzerothKit\\",
	get = function(key) return saved()[key] end,
	set = function(key, value) saved()[key] = value end,
	watch = function() end,
	text = function(key) return ns.L[key] end,
}
