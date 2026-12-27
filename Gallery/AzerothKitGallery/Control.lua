-- Whether a unit of the game is under a control, asked in the two ways there are, with what each gave as words for the report. The kind,
-- the spell and the time of a control are hidden (docs/client-facts.md, V7): whether there is one can be told, and the icon of its
-- spell goes to a texture as it is. Nothing hidden is compared.
local _, ns = ...
local Client = ns.Kit.Client

local Control = {}
ns.Control = Control

Control.FILTER = "HARMFUL|CROWD_CONTROL"

local function words(value)
	if Client.IsSecret(value) then return "secret " .. type(value) end
	if value == nil then return "nil" end
	return type(value) == "number" and "a number" or tostring(value)
end

-- A field of a table of the game; nothing when the table cannot be looked into.
local function field(data, key)
	local ok, value = pcall(function() return data[key] end)
	if ok then return value end
end

-- Calls `space.name(...)`. Gives what it says as words, and what it gave when it is a table that can be looked into.
local function call(space, name, ...)
	local api = _G[space]
	local fn = api and api[name]
	if type(fn) ~= "function" then return "not there" end
	local ok, got = pcall(fn, ...)
	if not ok then return "raised: " .. tostring(got) end
	if Client.IsSecret(got) then return "a secret " .. type(got) end
	if got == nil then return "nothing" end
	if type(got) ~= "table" then return words(got) end
	return "a table", got
end

local function byLoss(unit)
	local said, data = call("C_LossOfControl", "GetActiveLossOfControlDataByUnit", unit, 1)
	if not data then return said end
	local icon = field(data, "iconTexture")
	return ("a table: priority %s, locType %s, iconTexture %s"):format(words(field(data, "priority")), words(field(data, "locType")),
		words(icon)), data, icon
end

local function byAura(unit)
	local said, data = call("C_UnitAuras", "GetAuraDataByIndex", unit, 1, Control.FILTER)
	if not data then return said end
	local icon, instance = field(data, "icon"), field(data, "auraInstanceID")
	return ("a table: icon %s, auraInstanceID %s"):format(words(icon), words(instance)), data, icon, instance
end

-- What the other questions about the auras answer, for the report: how many the list holds, and the object of the time.
function Control.More(unit, instance)
	local said, list = call("C_UnitAuras", "GetUnitAuras", unit, Control.FILTER)
	if list then
		local ok, n = pcall(function() return #list end)
		said = ok and ("a list of " .. words(n)) or "a list that cannot be counted"
	end
	local time = "not asked"
	if instance ~= nil then
		local ok, got = pcall(function() return C_UnitAuras.GetAuraDuration(unit, instance) end)
		time = not ok and ("raised: " .. tostring(got)) or got == nil and "nothing" or ("a " .. type(got))
	end
	return "GetUnitAuras " .. said, "GetAuraDuration " .. time
end

-- nil when no way says there is a control; else { spell, loss, aura, instance }: the icon, and the words of each way.
function Control.Ask(unit)
	local loss, lossData, lossIcon = byLoss(unit)
	local aura, auraData, auraIcon, instance = byAura(unit)
	ns.Trace.Asked(loss, aura)
	if not (lossData or auraData) then return nil end
	local spell = auraIcon
	if spell == nil then spell = lossIcon end
	return { spell = spell, loss = loss, aura = aura, instance = instance }
end
