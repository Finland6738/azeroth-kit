-- Domain "spells": what the client knows of a spell, auras, and what a unit casts, with the objects that count its time. Facts Q1 to Q3, V22, V23, V25
-- and V26 of docs/client-facts.md.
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
--   Mock.AuraRows()            the containers that were made; Mock.AuraButtons(row): the buttons of one that show an aura, { button, aura }, in order. Of an
--                              aura they look at isHarmful, sourceUnit ("player": yours), spellId, dispelName, icon, applications and duration (in seconds)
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

-- What draws the auras of a unit by itself (V25, V26): a container, and the buttons it makes and fills, also where an addon cannot read them -------------
--
-- Its lines are not worked out: a button is beside the one before it, and one that does not fit is not taken to the next line. What nobody knows to be
-- allowed in a fight, or while auras are hidden, makes the test fail: to make one, to turn it on or off, a group, a layout.
local ui = Mock.ui
local records = ui.records
local BATCH = 10
local GROUP = { maxFrameCount = true, initializeFrame = true, candidateFilters = true, layout = true }
local CANDIDATES = { includeSpellIDs = true, excludeSpellIDs = true, includeDispelTypes = true, excludeDispelTypes = true }
local LAYOUT = { elementSpacing = true, groupSpacing = true, layoutIndex = true, elementWidth = true, elementHeight = true }
local WORDS = { HELPFUL = true, HARMFUL = true, PLAYER = true, ["!PLAYER"] = true }
local STYLE = { PreserveAsset = 3, CustomAsset = 4 }

local rows, inside = {}, false
local function byClient(fn, ...)
	local before = inside
	inside = true
	fn(...)
	inside = before
end

-- V26: while auras are hidden an addon cannot touch a button, nor what is in it (the last is the stricter reading).
local function denied(record)
	while record do
		if record.auraButton then return true end
		record = records[record.parent]
	end
	return false
end
function ui.rec(widget, method)
	local record = records[widget]
	if not record then error(method .. ": call it on a widget, with a colon", 3) end
	if not inside and secretNow() and denied(record) then
		error(method .. ": Auras cannot be accessed when secret while tainted by '" .. (Mock.addonName or "?") .. "'", 3)
	end
	return record
end

local container = ui.kind("AuraContainer", { ui.Frame }, { "AuraContainer" })
local button = ui.kind("AuraButton", { ui.types.Button.kind }, { "AuraButton" })
local c, b = container.methods, button.methods

local function quiet(what)
	if secretNow() then Mock.Record("AuraContainer: " .. what .. " in a fight, or while auras are hidden") end
end
ui.types.AuraContainer = { kind = container }
ui.templates.CustomAuraContainerTemplate = {
	type = "AuraContainer",
	setup = function(record)
		quiet("made")
		record.unit, record.on, record.groups, record.order = "none", false, {}, {}
		rows[#rows + 1] = record.object
	end,
}

local function known(value, words, asked)
	for key in pairs(value or {}) do
		if not words[key] then error(asked .. ": the mock client does not know '" .. lua.tostring(key) .. "'", 3) end
	end
	return value
end
local function filterOf(text)
	local out = {}
	for word in lua.string.gmatch(text, "[^|]+") do
		if not WORDS[word] then error("an aura group: the mock client does not know the filter " .. word, 3) end
		out[word] = true
	end
	if not out.HELPFUL == not out.HARMFUL then error("an aura group: HELPFUL or HARMFUL", 3) end
	return out
end

local function fits(aura, group)
	local filter, only = group.filter, group.candidates or {}
	local yours = aura.sourceUnit == "player"
	if (aura.isHarmful == true) ~= (filter.HARMFUL == true) or filter.PLAYER and not yours or filter["!PLAYER"] and yours then return false end
	if only.includeSpellIDs and not only.includeSpellIDs[aura.spellId] or only.excludeSpellIDs and only.excludeSpellIDs[aura.spellId] then return false end
	local kind = aura.dispelName
	return not (only.includeDispelTypes and not only.includeDispelTypes[kind] or only.excludeDispelTypes and only.excludeDispelTypes[kind])
end

local function dress(record, aura)
	local parts = record.parts
	if parts.icon then parts.icon:SetTexture(secretNow() and aura.icon and Mock.Secret(aura.icon) or aura.icon) end
	if parts.count then
		local times = (aura.applications or 0) > 1 and lua.tostring(aura.applications) or ""
		parts.count:SetText(secretNow() and Mock.Secret(times) or times)
	end
	for _, one in ipairs(parts.kinds) do
		local colour = one.how.customDispelColorMap and one.how.customDispelColorMap[aura.dispelName]
		local picture = one.how.customDispelAssetMap and one.how.customDispelAssetMap[aura.dispelName]
		one.texture:SetShown(aura.dispelName ~= nil)
		if picture then
			one.texture:SetTexture(picture.asset)
			one.texture:SetTexCoord(picture.texCoords.left, picture.texCoords.right, picture.texCoords.top, picture.texCoords.bottom)
		end
		if colour then one.texture:SetVertexColor(colour.r, colour.g, colour.b) end
	end
	if parts.clock then
		parts.clock:SetCooldownFromDurationObject(newDuration(G.GetTime(), aura.duration), true)
		parts.clock:Show()
	end
end

local function fill(record)
	if not record.on or not ui.visible(record.object) then return end
	local groups, before = {}, nil
	for _, key in ipairs(record.order) do groups[#groups + 1] = record.groups[key] end
	lua.table.sort(groups, function(one, two) return (one.layout.layoutIndex or 0) < (two.layout.layoutIndex or 0) end)
	for _, group in ipairs(groups) do
		local taken = 0
		for _, aura in ipairs(group.on and auras[record.unit] or {}) do
			if taken < group.most and fits(aura, group) then
				taken = taken + 1
				if not group.buttons[taken] then group.more() end
				local one = group.buttons[taken]
				local its = records[one]
				its.aura = aura
				dress(its, aura)
				one:ClearAllPoints()
				if before then
					local x = group.layout.elementSpacing or 0
					if record.way < 0 then one:SetPoint("RIGHT", before, "LEFT", -x, 0) else one:SetPoint("LEFT", before, "RIGHT", x, 0) end
				else
					one:SetPoint(record.corner or "TOPLEFT", record.object)
				end
				one:Show()
				before = one
			end
		end
		for i = taken + 1, #group.buttons do
			records[group.buttons[i]].aura = nil
			group.buttons[i]:Hide()
		end
	end
end
local function refresh(record) byClient(fill, record) end

local function groupOf(self, key, method)
	local group = ui.rec(self, method).groups[key]
	if not group then error(method .. ": no group " .. lua.tostring(key), 3) end
	quiet(method)
	return group
end
function c.SetEnabled(self, on)
	local record = ui.rec(self, "SetEnabled")
	quiet("SetEnabled")
	record.on = ui.boolean(on)
	refresh(record)
end
function c.IsEnabled(self) return ui.rec(self, "IsEnabled").on end
function c.SetUnit(self, unit)
	local record = ui.rec(self, "SetUnit")
	record.unit = ui.text(unit, "SetUnit")
	refresh(record)
end
function c.GetUnit(self) return ui.rec(self, "GetUnit").unit end
function c.UpdateAllAuras(self) refresh(ui.rec(self, "UpdateAllAuras")) end
function c.SetFlowLayoutAnchorPoint(self, point)
	quiet("SetFlowLayoutAnchorPoint")
	ui.rec(self, "SetFlowLayoutAnchorPoint").corner = ui.text(point, "SetFlowLayoutAnchorPoint")
end
function c.SetFlowLayoutGrowthDirection(self, across, down)
	quiet("SetFlowLayoutGrowthDirection")
	ui.number(down, "SetFlowLayoutGrowthDirection")
	ui.rec(self, "SetFlowLayoutGrowthDirection").way = ui.number(across, "SetFlowLayoutGrowthDirection")
end
function c.SetFlowLayoutMaximumLineSize(self, size)
	quiet("SetFlowLayoutMaximumLineSize")
	ui.rec(self, "SetFlowLayoutMaximumLineSize").look.line = ui.number(size, "SetFlowLayoutMaximumLineSize")
end
function c.AddAuraGroup(self, key, filter, options)
	local record = ui.rec(self, "AddAuraGroup")
	quiet("AddAuraGroup")
	if record.groups[key] then error("AddAuraGroup: there is a group " .. lua.tostring(key), 2) end
	known(options, GROUP, "AddAuraGroup")
	known(options.candidateFilters, CANDIDATES, "AddAuraGroup")
	known(options.layout, LAYOUT, "AddAuraGroup")
	local group = { filter = filterOf(filter), candidates = options.candidateFilters, layout = options.layout or {}, on = true,
		most = options.maxFrameCount or lua.math.huge, buttons = {} }
	-- the client makes ten at once, so that how many there are tells nothing
	function group.more()
		for _ = 1, BATCH do
			local one, its = ui.create(button, nil, self)
			group.buttons[#group.buttons + 1] = one
			its.shown, its.reported, its.parts = false, false, { kinds = {} }
			if options.initializeFrame then byClient(Mock.Run, options.initializeFrame, one) end
			its.auraButton = true
		end
	end
	group.more()
	record.groups[key], record.order[#record.order + 1] = group, key
	refresh(record)
end
function c.SetAuraGroupFilterString(self, key, filter)
	groupOf(self, key, "SetAuraGroupFilterString").filter = filterOf(filter)
	refresh(records[self])
end
function c.SetAuraGroupCandidateFilters(self, key, filters)
	groupOf(self, key, "SetAuraGroupCandidateFilters").candidates = known(filters, CANDIDATES, "SetAuraGroupCandidateFilters")
	refresh(records[self])
end
function c.SetAuraGroupMaxFrameCount(self, key, most)
	groupOf(self, key, "SetAuraGroupMaxFrameCount").most = ui.number(most, "SetAuraGroupMaxFrameCount")
	refresh(records[self])
end
function c.SetAuraGroupLayout(self, key, layout)
	groupOf(self, key, "SetAuraGroupLayout").layout = known(layout, LAYOUT, "SetAuraGroupLayout")
	refresh(records[self])
end
function c.SetAuraGroupEnabled(self, key, on)
	groupOf(self, key, "SetAuraGroupEnabled").on = ui.boolean(on)
	refresh(records[self])
end

-- What an addon gives a button to draw with must be in the button.
local function within(self, thing, kind, method)
	local record, own = ui.rec(self, method), ui.widget(thing, kind, method)
	local up = own.parent
	while up and up ~= self do up = records[up].parent end
	if not up then error(method .. ": it must be in the button", 3) end
	return record.parts
end
function b.SetIcon(self, texture) within(self, texture, "Texture", "SetIcon").icon = texture end
-- The client writes how many times an effect is there: from two on, or as the formatter says.
function b.SetApplicationCount(self, text, options)
	local parts = within(self, text, "FontString", "SetApplicationCount")
	known(options, {}, "SetApplicationCount")
	parts.count = text
end
function b.SetDurationCooldown(self, clock) within(self, clock, "Cooldown", "SetDurationCooldown").clock = clock end
function b.AddDispelTypeTexture(self, texture, how)
	local kinds = within(self, texture, "Texture", "AddDispelTypeTexture").kinds
	known(how, { style = true, customDispelColorMap = true, customDispelAssetMap = true }, "AddDispelTypeTexture")
	if how.style ~= STYLE.PreserveAsset and how.style ~= STYLE.CustomAsset then error("AddDispelTypeTexture: this style is not in the mock client", 2) end
	for _, one in ipairs(kinds) do
		if one.texture == texture then error("AddDispelTypeTexture: this texture was given already", 2) end
	end
	kinds[#kinds + 1] = { texture = texture, how = how }
end

-- It hears its unit by itself, while it is on and seen; and looks again when it comes to be seen.
local ear = G.CreateFrame("Frame")
ear:RegisterEvent("UNIT_AURA")
ear:SetScript("OnEvent", function(_, _, unit)
	for _, row in ipairs(rows) do
		if records[row].unit == unit then refresh(records[row]) end
	end
end)
local run = ui.run
function ui.run(widget, name, ...)
	run(widget, name, ...)
	if name == "OnShow" and records[widget].kind == container then refresh(records[widget]) end
end

function Mock.AuraRows() return { lua.unpack(rows) } end
function Mock.AuraButtons(row)
	local out = {}
	for _, key in ipairs(records[row].order) do
		for _, one in ipairs(records[row].groups[key].buttons) do
			if records[one].aura and ui.visible(one) then out[#out + 1] = { button = one, aura = records[one].aura } end
		end
	end
	return out
end

G.AnchorUtil = { FlowDirection = { Left = -1, Right = 1, Up = 1, Down = -1 } }
Mock.Into("Enum", { CustomAuraButtonDispelTypeTextureStyle = Mock.Namespace("Enum.CustomAuraButtonDispelTypeTextureStyle", STYLE) })
