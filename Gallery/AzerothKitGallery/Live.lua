-- A bar of the gallery filled by the game: the drawing of Bar.lua with what the game says of a unit. The level, the classification, the
-- reaction, "taken by others" and the threat are never hidden in a way that changes them (docs/client-facts.md, V4 and V5): they give
-- the colour, the square and the sign. Health and resource may be hidden: they go to a StatusBar or a text as they are, and are never
-- read, compared or used in a sum. A trial of the look: the component is StatusBar (K3.9).
local _, ns = ...
local Theme, Client = ns.Kit.Theme, ns.Kit.Client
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

-- What Bar.Draw is told of a unit. Signs of control, armour, resistance and protections are not there: the game hides them, or
-- lines 51 and 52 of the checks are not answered yet.
function Live.Case(unit)
	local tone = Live.Tone(unit)
	local class, level = about("UnitClassification", unit), about("UnitLevel", unit)
	local case = { live = true, tone = tone, level = "??" }
	if level and level > 0 and class ~= "worldboss" then case.level = tostring(level) end
	if class == "worldboss" then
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
	case.greatest = about("UnitHealthMax", unit) or 0
	local most = ask("UnitPowerMax", unit)
	if Client.IsSecret(most) or (most or 0) > 0 then
		local _, word = ask("UnitPowerType", unit)
		case.resource = { RESOURCE[known(word) or ""] or "vital-mana", 1 }
	end
	if tone == "hostile" then
		local threat = about("UnitThreatSituation", "player", unit)
		case.threat = threat and THREAT[threat] or nil
	end
	return case
end

local function statusBar(parent)
	local bar = CreateFrame("StatusBar", nil, parent)
	bar:SetStatusBarTexture(Client.WHITE)
	bar:SetFrameLevel(parent:GetFrameLevel() + 1)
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
	widget.name, widget.percent = words(widget, "label-medium"), words(widget, "number-small")
	return widget
end

local function write(text, size)
	Theme.Font(text, text.font, size)
	Theme.Text(text, "health-worth")
	text:SetShadowColor(Theme.Colour("vital-back"))
	text:SetShadowOffset(1, -1)
end

local function lay(bar, widget, y, height, token)
	bar:ClearAllPoints()
	bar:SetPoint("TOPLEFT", widget, "TOPLEFT", widget.box.x, -y)
	bar:SetSize(widget.box.length, height)
	Theme.Fill(bar:GetStatusBarTexture(), token)
	bar:Show()
end

-- Only the values that move: hidden or not, from the game to the thing that shows them.
function Live.Feed(widget)
	local unit, case = widget.unit, widget.case
	pcall(function()
		widget.health:SetMinMaxValues(0, UnitHealthMax(unit))
		widget.health:SetValue(UnitHealth(unit))
	end)
	if case.resource then
		pcall(function()
			widget.power:SetMinMaxValues(0, UnitPowerMax(unit))
			widget.power:SetValue(UnitPower(unit))
		end)
	end
	-- the game gives the part as a number that is hidden too; without it the percentage beside an enemy is not there
	local shown = (case.tone == "hostile" or case.tone == "neutral" or case.tone == "tapped") and pcall(function()
		widget.percent:SetFormattedText(L["PERCENT"], UnitHealthPercent(unit, true, CurveConstants.ScaleTo100))
	end)
	widget.percent:SetShown(shown)
end

-- Draws the bar of `unit` in the size "md" or "sm".
function Live.Draw(widget, unit, size)
	widget.unit, widget.case = unit, Live.Case(unit)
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
	widget.name:ClearAllPoints()
	widget.name:SetPoint("BOTTOMLEFT", widget, "TOPLEFT", box.side + 2, -box.y + 2)
	widget.name:SetText((ask("UnitName", unit)))   -- the game may hide it: it is shown, never kept
	widget.percent:ClearAllPoints()
	widget.percent:SetPoint("LEFT", widget, "TOPLEFT", box.right + box.percent, -box.middle)
	Live.Feed(widget)
	widget:Show()
end

-- --- what changes ------------------------------------------------------------------------------------------------------------------

-- Each event with what it asks for: the values only, the bar of its unit again, or every bar.
local EVENTS = { UNIT_HEALTH = "feed", UNIT_POWER_UPDATE = "feed", UNIT_MAXHEALTH = "unit", UNIT_MAXPOWER = "unit",
	UNIT_DISPLAYPOWER = "unit", UNIT_FLAGS = "unit", UNIT_CLASSIFICATION_CHANGED = "unit", UNIT_LEVEL = "unit",
	UNIT_FACTION = "all", PLAYER_FLAGS_CHANGED = "all", UNIT_NAME_UPDATE = "unit", UNIT_THREAT_LIST_UPDATE = "all", UNIT_THREAT_SITUATION_UPDATE = "all", PLAYER_TARGET_CHANGED = "all",
	PLAYER_REGEN_DISABLED = "all", PLAYER_REGEN_ENABLED = "all" }

local listening = {}   -- owner -> true

-- `fn(what, unit)` at each change, `what` "feed", "unit" or "all". Once for each owner.
function Live.Listen(owner, fn)
	if listening[owner] then return end
	listening[owner] = true
	for event, what in pairs(EVENTS) do
		pcall(Client.Listen, event, owner, function(_, unit) fn(what, unit) end)
	end
end
