-- Domain "spells": what the client knows of a spell, auras, and what a unit casts, with the objects that count its time. Facts Q1 to Q3, V22 and V23
-- of docs/client-facts.md.
--
-- Gives the tests:
--   Mock.Spell(id, fields)     name, icon, originalIcon, castTime, minRange, maxRange. Mock.Spell(id, false) takes it away
--   Mock.Auras(unit, list)     the auras of a unit, each as the client gives it (a table: name, spellId, isHarmful, ...)
--   Mock.AurasSecret(on)       reading auras raises, as in a fight (it does also while the mock client is in combat)
--   Mock.Cast(unit, fields)    name, text, icon, start, finish (milliseconds), tradeskill, castID, notInterruptible,
--                              spellID. Mock.Cast(unit) ends it
--                              channel = true: it is a channel. notInterruptible = "unknown": the client gives nil there.
--                              secret = true: all of it is hidden, but whether it is a recipe. duration = false: the client has no duration
--                              object for it; "secret": the object itself is hidden, and nothing takes it
--   Mock.OnDuration(object)    what is left of a duration object, in seconds, whatever it hides
local Mock, G, H = ...
local lua = H.lua
local type, error, ipairs, pairs, tonumber = lua.type, lua.error, lua.ipairs, lua.pairs, lua.tonumber
local match = lua.string.match

local spells, auras, casts = {}, {}, {}
local hidden = false

local SPELL = { name = true, icon = true, originalIcon = true, castTime = true, minRange = true, maxRange = true }
local CAST = { name = true, text = true, icon = true, start = true, finish = true, tradeskill = true, castID = true,
	notInterruptible = true, spellID = true, channel = true, secret = true, duration = true }

local function check(fields, known, asked)
	for field in pairs(fields) do
		if not known[field] then error(asked .. ": no field '" .. lua.tostring(field) .. "'", 3) end
	end
	return fields
end

function Mock.Spell(id, fields)
	if type(id) ~= "number" then error("Mock.Spell: the number of a spell", 2) end
	spells[id] = fields ~= false and check(fields, SPELL, "Mock.Spell") or nil
end

-- A spell given as a number, "spell:123", a link or its name (Q1).
local function find(value)
	if type(value) == "number" then return value, spells[value] end
	if type(value) ~= "string" then error("Usage: C_Spell (spellIdentifier)", 3) end
	local id = tonumber(match(value, "spell:(%d+)") or value)
	if id then return id, spells[id] end
	for number, one in pairs(spells) do
		if one.name == value then return number, one end
	end
end

Mock.Into("C_Spell", {
	GetSpellName = function(value)
		local _, one = find(value)
		if one then return one.name end
	end,
	GetSpellInfo = function(value)
		local id, one = find(value)
		if one then
			return { name = one.name, iconID = one.icon, originalIconID = one.originalIcon or one.icon, castTime = one.castTime,
				minRange = one.minRange, maxRange = one.maxRange, spellID = id }
		end
	end,
	GetSpellTexture = function(value)
		local _, one = find(value)
		if one then return one.icon, one.originalIcon or one.icon end
	end,
})

function Mock.Auras(unit, list) auras[unit] = list end
function Mock.AurasSecret(on) hidden = on ~= false end

local function secretNow() return hidden or G.InCombatLockdown() end
Mock.Into("C_Secrets", { ShouldAurasBeSecret = function() return secretNow() end })
Mock.Into("C_UnitAuras", {
	-- Q2, V6: the index counts the helpful ones, or the harmful ones.
	GetAuraDataByIndex = function(unit, index, filter)
		if secretNow() then
			error("Auras cannot be accessed when secret while tainted by '" .. (Mock.addonName or "?") .. "'", 2)
		end
		filter = filter or "HELPFUL"
		if filter ~= "HELPFUL" and filter ~= "HARMFUL" then
			error("C_UnitAuras.GetAuraDataByIndex: the mock client knows the filters HELPFUL and HARMFUL", 2)
		end
		local seen = 0
		for _, aura in ipairs(auras[unit] or {}) do
			if (aura.isHarmful == true) == (filter == "HARMFUL") then
				seen = seen + 1
				if seen == index then return G.CopyTable(aura) end
			end
		end
		return nil
	end,
})

-- Time that the client counts (V22): an object with no text, no size and no place, which others are given ------------------------------------------

local durations = lua.setmetatable({}, { __mode = "k" })   -- object -> { from, long, secret }
local methods = {}
local prototype = lua.newproxy(true)
local meta = lua.getmetatable(prototype)
meta.__tostring = function() return "LuaDurationObject: mock" end
meta.__metatable = false
meta.__index = function(_, key)
	if methods[key] then return methods[key] end
	error("a duration object has no method '" .. lua.tostring(key) .. "' in the mock client: add it with its source", 2)
end

local function newDuration(from, long, secret)
	local object = lua.newproxy(prototype)
	durations[object] = { from = from or 0, long = long or 0, secret = secret }
	return object
end
local function left(object)
	local one = durations[object]
	return lua.math.min(lua.math.max(one.from + one.long - G.GetTime(), 0), one.long)
end
local function maybe(one, value) return one.secret and Mock.Secret(value) or value end
function methods.SetTimeFromStart(self, start, long)
	Mock.ui.number(start, "SetTimeFromStart")
	Mock.ui.number(long, "SetTimeFromStart")
	durations[self].from, durations[self].long = start, long
end
function methods.GetRemainingDuration(self) return maybe(durations[self], left(self)) end
function methods.HasSecretValues(self) return durations[self].secret == true end
function Mock.OnDuration(object) return left(object) end
-- What is given an object: a hidden one is refused to the code of an addon (its documentation: only where nothing is tainted). A guess.
function Mock.TakesDuration(object, asked)
	if G.issecretvalue(object) then error(asked .. ": a secret value is not allowed for tainted code", 3) end
	if type(object) ~= "userdata" or not durations[object] then error(asked .. ": a duration object expected", 3) end
end

-- V23: what writes the time that is left on a text, by itself: nobody else can where it is hidden.
local function newFormatter()
	local rules
	return {
		SetBreakpoints = function(_, list)
			local before
			for _, rule in ipairs(list) do
				if type(rule.threshold) ~= "number" or type(rule.format) ~= "string" then error("SetBreakpoints: a threshold and a format", 2) end
				if before and rule.threshold <= before then error("SetBreakpoints: each threshold above the one before", 2) end
				before = rule.threshold
			end
			rules = list
		end,
		Write = function(number)   -- of the mock alone
			local found
			for _, rule in ipairs(rules or error("a formatter without breakpoints", 2)) do
				if number >= rule.threshold then found = rule end
			end
			return lua.string.format(found.format, number)
		end,
	}
end

local bindings = {}
local function write(one)
	if not one.text or not one.duration then return end
	local time, state = left(one.duration), durations[one.duration]
	local words = time == 0 and (one.expired or "") or one.formatter.Write(time)
	one.text:SetText(maybe(state, words))
end
local function newBinding()
	local one = { every = 0, due = 0, on = false }
	bindings[#bindings + 1] = one
	return {
		SetFontString = function(_, text) one.text = text end,
		SetFormatter = function(_, formatter) one.formatter = formatter end,
		SetUpdateInterval = function(_, seconds) one.every = Mock.ui.number(seconds, "SetUpdateInterval") end,
		SetExpiredText = function(_, words) one.expired = words end,
		SetZeroDurationText = function(_, words) one.zero = words end,
		SetDuration = function(_, duration)
			Mock.TakesDuration(duration, "SetDuration")
			one.duration = duration
		end,
		SetEnabled = function(_, on) one.on = on end,
		UpdateFontString = function() write(one) end,
	}
end
Mock.OnFrame(function()
	for _, one in ipairs(bindings) do
		if one.on and G.GetTime() >= one.due then
			one.due = G.GetTime() + one.every
			write(one)
		end
	end
end)

Mock.Into("C_DurationUtil", { CreateDuration = function() return newDuration() end, CreateDurationTextBinding = newBinding })
Mock.Into("C_StringUtil", { CreateNumericRuleFormatter = newFormatter })
Mock.Into("Enum", {
	StatusBarTimerDirection = Mock.Namespace("Enum.StatusBarTimerDirection", { ElapsedTime = 0, RemainingTime = 1 }),
})

-- Casts ------------------------------------------------------------------------------------------------------------------------------------

function Mock.Cast(unit, fields) casts[unit] = fields and check(fields, CAST, "Mock.Cast") or nil end

local function casting(unit, channel)
	local one = casts[unit]
	if one and (one.channel == true) == channel then return one end
end
local function hide(one, value)
	if one.secret and value ~= nil then return Mock.Secret(value) end
	return value
end
local function lock(one)
	if one.notInterruptible == "unknown" then return nil end
	return hide(one, one.notInterruptible == true)
end

-- Q3: nothing for who casts nothing. Then: name, text, icon, start, end, a recipe, castID, not interruptible, spell, the
-- number of the bar, delay.
function G.UnitCastingInfo(unit)
	local one = casting(unit, false)
	if not one then return end
	return hide(one, one.name), hide(one, one.text or one.name), hide(one, one.icon), hide(one, one.start), hide(one, one.finish),
		one.tradeskill == true, hide(one, one.castID), lock(one), hide(one, one.spellID), nil, hide(one, 0)
end
-- Name, text, icon, start, end, a recipe, not interruptible, spell, whether it has stages, how many, the number of the bar.
function G.UnitChannelInfo(unit)
	local one = casting(unit, true)
	if not one then return end
	return hide(one, one.name), hide(one, one.text or one.name), hide(one, one.icon), hide(one, one.start), hide(one, one.finish),
		one.tradeskill == true, lock(one), hide(one, one.spellID), false, 0, nil
end

-- V22: another object at each question, with the time as hidden as the rest.
local function durationOf(unit, channel)
	local one = casting(unit, channel)
	if not one or one.duration == false then return end
	if one.duration == "secret" then return Mock.Secret({}) end
	return newDuration(one.start / 1000, (one.finish - one.start) / 1000, one.secret)
end
function G.UnitCastingDuration(unit) return durationOf(unit, false) end
function G.UnitChannelDuration(unit) return durationOf(unit, true) end
