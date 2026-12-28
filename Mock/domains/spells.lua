-- Domain "spells": what the client knows of a spell, auras, and what a unit casts. Facts Q1 to Q3 of docs/client-facts.md.
--
-- Gives the tests:
--   Mock.Spell(id, fields)     name, icon, originalIcon, castTime, minRange, maxRange. Mock.Spell(id, false) takes it away
--   Mock.Auras(unit, list)     the auras of a unit, each as the client gives it (a table: name, spellId, isHarmful, ...)
--   Mock.AurasSecret(on)       reading auras raises, as in a fight (it does also while the mock client is in combat)
--   Mock.Cast(unit, fields)    name, text, icon, start, finish (milliseconds), tradeskill, castID, notInterruptible,
--                              spellID. Mock.Cast(unit) ends it
local Mock, G, H = ...
local lua = H.lua
local type, error, ipairs, pairs, tonumber = lua.type, lua.error, lua.ipairs, lua.pairs, lua.tonumber
local match = lua.string.match

local spells, auras, casts = {}, {}, {}
local hidden = false

local SPELL = { name = true, icon = true, originalIcon = true, castTime = true, minRange = true, maxRange = true }
local CAST = { name = true, text = true, icon = true, start = true, finish = true, tradeskill = true, castID = true,
	notInterruptible = true, spellID = true }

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

function Mock.Cast(unit, fields) casts[unit] = fields and check(fields, CAST, "Mock.Cast") or nil end
-- Q3: nothing for who casts nothing. Then: name, text, icon, start, end, a recipe, castID, not interruptible, spell, the
-- number of the bar, delay.
function G.UnitCastingInfo(unit)
	local one = casts[unit]
	if not one then return end
	return one.name, one.text or one.name, one.icon, one.start, one.finish, one.tradeskill == true, one.castID,
		one.notInterruptible == true, one.spellID, nil, 0
end
