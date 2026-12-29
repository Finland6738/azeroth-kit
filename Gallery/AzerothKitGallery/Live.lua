-- A bar of the gallery filled by the game: the drawing of Bar.lua with what the game says of a unit. The level, the classification, the
-- reaction, "taken by others" and the threat are never hidden in a way that changes them (docs/client-facts.md, V4 and V5): they give
-- the colour and the sign, and the level beside the player's own the colours of the square (Kit.LevelScale). Health and resource may be
-- hidden: they go to a StatusBar or a text as they are, and are never read, compared or used in a sum; a hidden greatest health gives marks the game places, a control the sign of Control.lua, and what a
-- shield absorbs, hidden for everybody, the white of Kit.Absorb. A trial of the look: the component is StatusBar (K3.9).
local _, ns = ...
local Absorb, Theme, Client, LevelScale = ns.Kit.Absorb, ns.Kit.Theme, ns.Kit.Client, ns.Kit.LevelScale
local Bar, L = ns.Bar, ns.L

local Live = {}
ns.Live = Live

-- What a function of the game says; nothing when it is not there or fails.
local function ask(name, ...)
	local fn = _G[name]
	if type(fn) ~= "function" then return end
	local ok, a, b = pcall(fn, ...)
	if ok then return a, b end
end

-- A value that may be looked at, or nil when the game hides it.
local function known(value)
	if Client.IsSecret(value) then return nil end
	return value
end

local function about(name, ...) return known((ask(name, ...))) end

-- Who says the colour, in the order of ADR 0004, point 15.
function Live.Tone(unit)
	if unit == "player" or about("UnitIsUnit", unit, "player") then return "self" end
	if about("UnitIsTapDenied", unit) and not about("UnitIsPlayer", unit) then return "tapped" end
	local reaction = about("UnitReaction", unit, "player")
	if reaction and reaction > 4 then return "ally" end
	local threat = ask("UnitThreatSituation", "player", unit)
	if Client.IsSecret(threat) then
		if about("UnitAffectingCombat", unit) and about("UnitAffectingCombat", "player") then return "hostile" end
	elseif threat ~= nil then
		return "hostile"
	end
	local pet = ask("UnitThreatSituation", "pet", unit)
	if not Client.IsSecret(pet) and pet ~= nil then return "hostile" end
	if not reaction then return "unknown" end
	return reaction < 4 and "hostile" or "neutral"
end

local THREAT = { [0] = "safe", "warning", "danger", "danger" }
local RESOURCE = { RAGE = "vital-rage", ENERGY = "vital-energy", FOCUS = "vital-energy" }

-- Whether there is a resource to draw. The greatest is hidden on creatures, but the present one is hidden only for who has that kind
-- of power (client-facts, V10, to try): a zero that can be read is a unit with none, and there is no empty strip under it.
local function resource(unit)
	local most = ask("UnitPowerMax", unit)
	if not Client.IsSecret(most) then return (most or 0) > 0 end
	local now = ask("UnitPower", unit)
	return Client.IsSecret(now) or (now or 0) > 0
end

local changes = {}   -- unit -> how many times its greatest health may have changed

-- The greatest health of `unit` may be another one: its marks are placed again at its next draw.
function Live.Changed(unit)
	if unit then changes[unit] = (changes[unit] or 0) + 1 end
end

-- Whether `unit` is a boss: of the world by its classification, else what UnitIsBossMob says (V14, read and not seen). Without that function, or
-- when it fails or is hidden, it is not known, and the classification alone decides. Asked once for each draw: the colour and the sign are of
-- the same answer.
function Live.Boss(unit)
	return about("UnitClassification", unit) == "worldboss" or about("UnitIsBossMob", unit) == true
end

-- A boss that can be fought has a colour of its own; a friendly one, or one taken by others, that of what it is to you (ADR 0004, point 26).
local BOSS = { hostile = "boss", neutral = "boss" }

-- --- the player's own level ----------------------------------------------------------------------------------------------------------
-- Read once for each change and never for each bar. When it cannot be read it is asked again at the next bar.

local listening = {}   -- owner -> its function (Live.Listen)
local own, heard = nil, false

-- `given`: the new level the event brought, because UnitLevel may still say the old one. Gives whether it is another one.
local function readOwn(given)
	local before = own
	own = known(given)
	if type(own) ~= "number" or own < 1 then own = about("UnitLevel", "player") end
	return own ~= before
end

local function ownMayChange(given)
	if not readOwn(given) then return end
	for _, fn in pairs(listening) do fn("all") end
end

local function hearOwn()
	if heard then return end
	heard = true
	pcall(Client.Listen, "PLAYER_LEVEL_CHANGED", Live, function(_, _, new) ownMayChange(new) end)
	pcall(Client.Listen, "PLAYER_ENTERING_WORLD", Live, function() ownMayChange() end)
end

local function ownLevel()
	hearOwn()
	if own == nil then readOwn() end
	return own
end

-- What Bar.Draw is told of a unit. Signs of armour, resistance and protections are not there: the game hides them, or line 51 of the
-- checks is not answered yet.
function Live.Case(unit)
	local tone, boss = Live.Tone(unit), Live.Boss(unit)
	if boss then tone = BOSS[tone] or tone end
	local class, level = about("UnitClassification", unit), about("UnitLevel", unit)
	if tone == "self" then level = ownLevel() end
	-- a boss of the world is "??" also where the game gives a number
	local case = { live = true, tone = tone, level = "??",
		difference = LevelScale.Difference(class == "worldboss" and LevelScale.UNKNOWN or level, ownLevel()) }
	if level and level > 0 and class ~= "worldboss" then case.level = tostring(level) end
	if boss then
		case.who = "boss"
	elseif about("UnitIsPlayer", unit) then
		case.who = "player"
		-- flagged for PvP, or in a fight of everybody against everybody (proposed: the same flag)
		local flag = ask("UnitIsPVP", unit)
		if about("UnitIsPVPFreeForAll", unit) then
			case.who = "pvp"
		elseif Client.IsSecret(flag) then
			case.flagHidden, case.flag = true, flag
		elseif flag then
			case.who = "pvp"
		end
	elseif class == "rare" or class == "rareelite" then
		case.who = "rare"
	elseif class == "elite" then
		case.who = "elite"
	end
	-- hidden for every other unit, player or creature (V3); these can have more than 100,000
	case.greatest, case.key = ask("UnitHealthMax", unit), unit .. " " .. (changes[unit] or 0)
	case.large = class == "elite" or class == "rareelite" or boss or not (level and level > 0)
	local control = ns.Control.Ask(unit)
	if control then case.loss, case.spell = "unknown", control.spell end
	if resource(unit) then
		local _, word = ask("UnitPowerType", unit)
		case.resource = { RESOURCE[known(word) or ""] or "vital-mana", 1 }
	end
	if tone == "hostile" or tone == "boss" then
		local threat = about("UnitThreatSituation", "player", unit)
		case.threat = threat and THREAT[threat] or nil
	end
	return case
end

local function statusBar(parent)
	local bar = CreateFrame("StatusBar", nil, parent)
	bar:SetStatusBarTexture(Client.WHITE)
	bar:GetStatusBarTexture():SetDrawLayer("ARTWORK", Absorb.LAYER)   -- under the white and the marks, also should the layers be merged
	return bar
end

local function words(widget, font)
	local text = widget.over:CreateFontString(nil, "OVERLAY")
	text.font = font
	return text
end

function Live.New(parent)
	local widget = Bar.New(parent)
	widget.health, widget.power = statusBar(widget), statusBar(widget)
	widget.absorb = Absorb.New(widget.health)
	widget.name, widget.percent = words(widget, "label-medium"), words(widget, "number-small")
	widget.now, widget.left = words(widget, "bar-number"), words(widget, "bar-number")
	return widget
end

local function write(text, size, token)
	Theme.Font(text, text.font, size)
	Theme.Text(text, token or "health-worth")
	text:SetShadowColor(Theme.Colour("vital-back"))
	text:SetShadowOffset(1, -1)
end

local function lay(bar, widget, y, height, token)
	bar:SetFrameLevel(widget:GetFrameLevel() + 1)
	bar:ClearAllPoints()
	bar:SetPoint("TOPLEFT", widget, "TOPLEFT", widget.box.x, -y)
	bar:SetSize(widget.box.length, height)
	Theme.Fill(bar:GetStatusBarTexture(), token)
	bar:Show()
end

-- Whether the bar is yours or your target's, which alone have the line of numbers. Asked by the nameplate: whether a unit is your
-- target can be hidden.
local function mine(widget, unit)
	if unit == "player" or unit == "target" then return true end
	local get = _G.C_NamePlate and C_NamePlate.GetNamePlateForUnit
	if not get then return false end
	for _, one in ipairs({ "player", "target" }) do
		local ok, plate = pcall(get, one, false)
		if ok and plate ~= nil and plate == widget:GetParent() then return true end
	end
	return false
end

-- A number of the game, hidden or not, shortened and written by the game itself. When it refuses, there is no number.
local function number(text, what, format, ...)
	local ok, why = pcall(function(...)
		local parts = {}
		for i = 1, select("#", ...) do parts[i] = AbbreviateNumbers((select(i, ...))) end
		text:SetFormattedText(format, unpack(parts))
	end, ...)
	text:SetShown(ok)
	ns.Trace.Text(what, ok, why)
end

local function line(widget)
	local unit, case = widget.unit, widget.case
	if not case.numbers then
		widget.now:Hide()
		widget.left:Hide()
		return
	end
	pcall(function() number(widget.now, "health", L["HEALTH_OF"], UnitHealth(unit), UnitHealthMax(unit)) end)
	if case.resource then
		pcall(function() number(widget.left, "resource", L["AMOUNT"], UnitPower(unit)) end)
	else
		widget.left:Hide()
	end
end

-- Only the values that move: hidden or not, from the game to the thing that shows them.
function Live.Feed(widget)
	local unit, case = widget.unit, widget.case
	pcall(function()
		widget.health:SetMinMaxValues(0, UnitHealthMax(unit))
		widget.health:SetValue(UnitHealth(unit))
	end)
	if not pcall(function() widget.absorb:Draw(widget.box.length, UnitHealthMax(unit), (ask("UnitGetTotalAbsorbs", unit))) end) then
		widget.absorb:Hide()
	end
	if case.resource then
		pcall(function()
			widget.power:SetMinMaxValues(0, UnitPowerMax(unit))
			widget.power:SetValue(UnitPower(unit))
		end)
	end
	-- the game gives the part as a number that is hidden too; without it the percentage beside an enemy is not there
	local shown = (case.tone == "hostile" or case.tone == "boss" or case.tone == "neutral" or case.tone == "tapped") and pcall(function()
		widget.percent:SetFormattedText(L["PERCENT"], UnitHealthPercent(unit, true, CurveConstants.ScaleTo100))
	end)
	widget.percent:SetShown(shown)
	line(widget)
end

-- Draws the bar of `unit` in the size "md" or "sm".
function Live.Draw(widget, unit, size)
	widget.unit, widget.case = unit, Live.Case(unit)
	widget.case.numbers = mine(widget, unit)
	Bar.Draw(widget, widget.case, size)
	local box = widget.box
	lay(widget.health, widget, box.y, box.height, box.tone)
	if widget.case.resource then
		lay(widget.power, widget, box.resourceY, box.resource, widget.case.resource[1])
	else
		widget.power:Hide()
	end
	write(widget.name, size)
	write(widget.percent, size)
	ns.Bar.PutText(widget.name, widget, ns.Bar.Rows(box, { name = true }).name)
	local name, surname = ns.Kit.Client.UnitName(unit)   -- the game may hide them: they are shown, never kept
	if name ~= nil and surname ~= nil then
		widget.name:SetFormattedText(L["FULL_NAME"], name, surname)
	else
		widget.name:SetText(name)
	end
	widget.percent:ClearAllPoints()
	widget.percent:SetPoint("LEFT", widget, "TOPLEFT", box.right + box.percent, -box.middle)
	if box.line then
		for _, one in ipairs({ { widget.now, "health-worth", "TOPLEFT", box.x },
			{ widget.left, box.resourceText or "health-worth", "TOPRIGHT", box.x + box.length } }) do
			write(one[1], size, one[2])
			one[1]:SetShadowOffset(0, 0)   -- these have an outline
			one[1]:ClearAllPoints()
			one[1]:SetPoint(one[3], widget, "TOPLEFT", one[4], -box.line)
		end
	end
	Live.Feed(widget)
	widget:Show()
	ns.Trace.Bar(widget, unit)
end

-- A bar with a greatest health of the client's own making, hidden as that of another unit, full to its end: what the game places and
-- cuts is seen with nobody in sight. `health` and `absorb`, amounts of the same, are hidden too: with them the bar is not full, and has a
-- shield. Gives whether the client can make one.
function Live.Sample(widget, amount, size, health, absorb)
	if not _G.secretwrap then return false end
	widget.case = { live = true, tone = "hostile", level = "??", difference = math.huge, greatest = secretwrap(amount),
		key = "sample " .. amount, large = true }
	Bar.Draw(widget, widget.case, size)
	local box = widget.box
	lay(widget.health, widget, box.y, box.height, box.tone)
	widget.health:SetMinMaxValues(0, widget.case.greatest)
	widget.health:SetValue(secretwrap(health or amount))
	widget.absorb:Draw(box.length, widget.case.greatest, absorb and secretwrap(absorb))
	for _, one in ipairs({ widget.power, widget.percent, widget.now, widget.left }) do one:Hide() end
	widget:Show()
	return true
end

-- --- what changes ------------------------------------------------------------------------------------------------------------------

-- Each event with what it asks for: the values only, the bar of its unit again, every bar, or the control of its unit.
local EVENTS = { UNIT_HEALTH = "feed", UNIT_ABSORB_AMOUNT_CHANGED = "feed", UNIT_POWER_UPDATE = "feed", UNIT_MAXHEALTH = "unit", UNIT_MAXPOWER = "unit",
	UNIT_DISPLAYPOWER = "unit", UNIT_FLAGS = "unit", UNIT_CLASSIFICATION_CHANGED = "unit", UNIT_LEVEL = "unit",
	UNIT_FACTION = "all", PLAYER_FLAGS_CHANGED = "all", UNIT_NAME_UPDATE = "unit", UNIT_THREAT_LIST_UPDATE = "all", UNIT_THREAT_SITUATION_UPDATE = "all", PLAYER_TARGET_CHANGED = "all",
	PLAYER_REGEN_DISABLED = "all", PLAYER_REGEN_ENABLED = "all", UNIT_AURA = "aura" }

-- `fn(what, unit)` at each change, `what` "feed", "unit", "all" or "aura"; another level of the player is "all". Once for each owner.
function Live.Listen(owner, fn)
	if listening[owner] then return end
	listening[owner] = fn
	hearOwn()
	for event, what in pairs(EVENTS) do
		pcall(Client.Listen, event, owner, function(_, unit)
			if event == "UNIT_MAXHEALTH" then Live.Changed(unit) end
			if event == "PLAYER_TARGET_CHANGED" then Live.Changed("target") end
			fn(what, unit)
		end)
	end
end
