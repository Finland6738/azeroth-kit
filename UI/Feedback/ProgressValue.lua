-- What a Progress and a ProgressRing do alike with `value`, `max` and `format`. Lua 5.1. GPL-3.0. From Progress.lua, where it was until the ring
-- needed it. After Kit.xml.
--
--   local value, most = Kit.ProgressValue.Limits(options)   what the client is given: a value that can be read is inside its limits, a hidden one as
--                                                           it is. A `max` of nothing is 0 of 1
--   local words = Kit.ProgressValue.Words(options)          the words of `format`, or nothing; it gets hidden values as they are
--   local part = Kit.ProgressValue.Part(options)            how much of `max` it is, not held at 1; nothing when it cannot be known
local _, ns = ...
-- This list may be in a folder of its own, with its own ns: it takes only the core of its version (ADR 0001, point 16).
if not (ns.Kit and ns.Kit.version == "1.0.0") then
	local found = not ns.Kit and "no core" or "the core of " .. tostring(ns.Kit.version or "an older kit")
	local function refuse() error("AzerothKit: this family is of 1.0.0 and this folder has " .. found
		.. " in ns.Kit. Set ns.Kit to the Kit of the core before its lists, with every external of the kit at one tag (ADR 0001, point 16)", 0) end
	ns.Kit = setmetatable({}, { __index = refuse, __newindex = refuse })
end
ns.Kit.Family("Feedback/Progress", ns)
local Kit = ns.Kit
local Client = Kit.Client

local Value = {}
Kit.ProgressValue = Value

local function none(most) return most <= 0 or most == math.huge end

function Value.Limits(options)
	local value, most = options.value, options.max
	local secretValue, secretMost = Client.IsSecret(value), Client.IsSecret(most)
	if not secretMost and none(most) then return 0, 1 end
	if not secretValue then
		value = math.max(0, value)
		if not secretMost then value = math.min(value, most) end
	end
	return value, most
end

function Value.Words(options)
	local format, words = options.format, nil
	if not format then return end
	if Client.IsSecret(options.value) or Client.IsSecret(options.max) then
		-- arithmetic on a hidden value raises: then there are no words
		local ok, said = pcall(format, options.value, options.max)
		if ok then words = said end
	else
		Client.Call(function() words = format(options.value, options.max) end)
	end
	if Client.IsSecret(words) or type(words) == "string" or type(words) == "number" then return words end
end

function Value.Part(options)
	local value, most = options.value, options.max
	if Client.IsSecret(value) or Client.IsSecret(most) or none(most) then return end
	return math.max(value, 0) / most
end
