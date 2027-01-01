-- The frame of a unit in the game (/kitg units), off at every start: the larger one of the player's own character, on a protected button whose
-- click makes them the target, in a fight too, filled by the game through Kit.Units; a window with made-up units in every state (Showcase.lua);
-- the bars of real casts (CastBars.lua); and the real effects on the player (OwnEffects.lua).
-- What only the game can say is asked with it: whether a health it hides takes the colour of a curve and a missing one is written, V17 to V21 of
-- docs/client-facts.md. The button is made, placed, shown and hidden only out of a fight.
--
--   UnitFrames.On()   UnitFrames.Off()   UnitFrames.on
--   UnitFrames.Lines()   what the gallery saw, for the report: in English, with no name of anybody
local addonName, ns = ...
local Kit = ns.Kit
local Client, Settings, Theme, Units, Widgets = Kit.Client, Kit.Settings, Kit.Theme, Kit.Units, Kit.Widgets
local CastBars, Live, OwnEffects, Showcase, L = ns.CastBars, ns.Live, ns.OwnEffects, ns.Showcase, ns.L

local UnitFrames = { on = false }
ns.UnitFrames = UnitFrames

local PLACE = { x = -55, y = 20, width = 560, height = 520 }
local LEFT, TOP = 640, 270   -- where the button is, from the middle of the screen: at the left of the window
local MINE = "player"

local saw = { clicks = {}, blocked = 0, feeds = 0 }
local button, frame, window, listening
local look = { colours = "relation", number = "both", casts = "on", lacking = "edge" }   -- what the buttons of the window chose

local function say(text) print(L["PREFIX"]:format(text)) end

local function count(of, key) of[key] = (of[key] or 0) + 1 end

local function chosen() return Client.Plain((Client.Ask("UnitIsUnit", "target", MINE))) and true or false end

-- --- your own ------------------------------------------------------------------------------------------------------------------

-- Also while it is off but still in sight: closed in a fight, the button stays until the fight ends.
local function fill(what)
	if not (frame and (UnitFrames.on or button:IsShown())) then return end
	if what == "feed" then
		Units.Give(frame, MINE, "health")
		Units.Give(frame, MINE, "resource")
	else
		Units.Give(frame, MINE)
		frame:Set({ colours = look.colours, number = look.number, chosen = chosen() })
	end
end

-- After a click, when the game has done its part.
local function clicked()
	local moment = Client.InCombat() and "in a fight" or "out of a fight"
	Client.NextFrame(function()
		count(saw.clicks, moment .. (chosen() and ", chosen" or ", not chosen"))
		fill()
	end)
end

local function make()
	button = CreateFrame("Button", "AzerothKitGalleryOwn", UIParent, "SecureUnitButtonTemplate")
	button:Hide()
	button:SetFrameStrata("MEDIUM")
	button:SetAttribute("unit", MINE)
	button:SetAttribute("type1", "target")
	button:RegisterForClicks("AnyUp")
	button:SetScript("PostClick", clicked)   -- the click itself is of the template: its OnClick is never replaced
	frame = Widgets.UnitFrame(button, { variant = "main" })
	frame:SetPoint("TOPLEFT")
	button:SetSize(frame:GetSize())
	CastBars.Put(button, frame)
	OwnEffects.Put(frame)
	OwnEffects.Edge(look.lacking == "edge")
end

-- What is protected goes where it has to be; in a fight, when the fight ends.
local function settle()
	if Client.InCombat() then
		if UnitFrames.on ~= (button ~= nil and button:IsShown()) then
			if UnitFrames.on then say(L["FRAMES_WAIT"]) end
			Client.AfterFight(UnitFrames, settle)
		end
		return
	end
	if UnitFrames.on then
		if not button then make() end
		button:ClearAllPoints()
		button:SetPoint("TOPLEFT", UIParent, "CENTER", -math.min(LEFT, UIParent:GetWidth() / 2 - 8), TOP)
		fill()
	end
	if button then
		button:SetShown(UnitFrames.on)
		CastBars.Show(UnitFrames.on and look.casts == "on")
		OwnEffects.Show(UnitFrames.on)
	end
end

-- --- the window ----------------------------------------------------------------------------------------------------------------

local buttons = {}

local function named()
	for _, one in ipairs(buttons) do one.button:Set("text", one.words(one.get())) end
end

-- A button that goes to the next of `values`.
local function choice(parent, values, words, get, set)
	local one = { words = words, get = get }
	one.button = Widgets.Button(parent, { text = words(get()), onClick = function()
		local now, at = get(), 0
		for i, value in ipairs(values) do
			if value == now then at = i end
		end
		set(values[at % #values + 1])
		named()
	end })
	buttons[#buttons + 1] = one
	return one.button
end

local function own(parent, key, values)
	return choice(parent, values, function(value) return L["UNITS_" .. key .. "_" .. value] end, function() return look[key] end,
		function(value)
			look[key] = value
			fill()
			if key == "casts" then CastBars.Show(value == "on") end
			if key == "lacking" then OwnEffects.Edge(value == "edge") end
		end)
end

local function setting(parent, key, values, words)
	return choice(parent, values, words, function() return Settings.Get(key) end, function(value) Settings.Set(key, value) end)
end

local function makeWindow()
	Settings.Set("window.gallery-units", PLACE)
	window = Widgets.Window(UIParent, { id = "gallery-units", title = L["UNITS_TITLE"], minWidth = 420, minHeight = 300,
		onClose = function() UnitFrames.Off() end })
	local content, themes, names = window:Content(), {}, {}
	for i, theme in ipairs(Kit.ThemeData.themes) do themes[i], names[theme.id] = theme.id, theme.name end
	local area = Widgets.ScrollArea(content, { children = {
		Widgets.Layout(content, { variant = "flow", gap = "sm", width = PLACE.width - 60, children = {
			own(content, "colours", { "relation", "class", "wounds" }), own(content, "number", { "both", "missing", "current", "none" }),
			own(content, "casts", { "on", "off" }), own(content, "lacking", { "edge", "icon" }),
			setting(content, "harmIcons", Kit.ThemeData.choices.harmIcons.values, function(value)
				return L["KIT_HARM_ICONS"] .. ": " .. L["KIT_HARM_ICONS_" .. value:upper()]
			end),
			setting(content, "theme", themes, function(value) return L["THEME"] .. ": " .. names[value] end),
			setting(content, "palette", Kit.ThemeData.palettes, function(value) return L["KIT_PALETTE"] .. ": " .. L["PALETTE_" .. value] end),
			setting(content, "highContrast", { false, true }, function(value) return L["TOGGLE_highContrast"]:format(L[value and "ON" or "OFF"]) end),
		} }),
		Showcase.examples.UnitFrame(content), Showcase.examples.CastBar(content) } })
	area:SetPoint("TOPLEFT")
	area:SetPoint("BOTTOMRIGHT")
end

-- --- on and off -----------------------------------------------------------------------------------------------------------------

local function listen()
	if listening then return end
	listening = true
	Live.Listen(UnitFrames, function(what, unit)
		if what ~= "aura" and (unit == nil or unit == MINE) then
			if what == "feed" then saw.feeds = saw.feeds + 1 end
			fill(what)
		end
	end)
	Theme.Changed:Listen(UnitFrames, function()
		if UnitFrames.on then named() end
	end)
	for _, event in ipairs({ "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN" }) do
		Client.Listen(event, UnitFrames, function(_, who) if who == addonName then saw.blocked = saw.blocked + 1 end end)
	end
end

function UnitFrames.On()
	if UnitFrames.on then return end
	UnitFrames.on = true
	listen()
	if not window then makeWindow() end
	window:Open()
	named()
	settle()
end

function UnitFrames.Off()
	if not UnitFrames.on then return end
	UnitFrames.on = false
	window:Close()
	settle()
end

-- --- for the report ----------------------------------------------------------------------------------------------------------------

local function kind(value)
	if value == nil then return "nothing" end
	return Client.IsSecret(value) and "hidden" or "readable"
end

-- What the game answers of a health on the curve of the kit, and whether a texture takes that colour (V17 and V18).
local function curve()
	local made = Kit.WoundScale.Curve()
	if not made then return "this client makes no curve" end
	local ok, r, g, b = pcall(function() return UnitHealthPercent(MINE, true, made):GetRGB() end)
	if not ok or r == nil then return "a curve, and no colour from it" end
	saw.probe = saw.probe or button and button:CreateTexture()
	if not saw.probe then return "the colour is " .. kind(r) end
	saw.probe:Hide()
	return ("the colour is %s, a texture %s it"):format(kind(r), pcall(Client.Colour, saw.probe, r, g, b, 1) and "takes" or "refuses")
end

function UnitFrames.Lines()
	if not listening then return {} end
	local clicks = {}
	for key, times in pairs(saw.clicks) do clicks[#clicks + 1] = key .. " " .. times end
	table.sort(clicks)
	local missing, util = Client.Ask("UnitHealthMissing", MINE, true), _G.C_StringUtil
	local near, looked = Client.Ask("UnitInRange", MINE)
	local far, measured = Client.Ask("UnitDistanceSquared", MINE)
	local out = {
		"own frame: " .. (button and "protected " .. tostring(Client.Protected(button)) or "not made") .. "; clicks: "
			.. (#clicks > 0 and table.concat(clicks, "; ") or "none"),
		"health on a curve: " .. curve(),
		"missing health: " .. kind(missing) .. ", written " .. (missing == nil and "never" or kind(Client.Missing(missing))) .. ", the calls that know a zero "
			.. (util and util.TruncateWhenZero and util.WrapString and "are there" or "are NOT there"),
		"in range, of yourself: " .. kind(near) .. ", looked at: " .. (Client.IsSecret(looked) and "hidden" or tostring(looked))
			.. "; distance: " .. kind(far) .. ", measured: " .. (Client.IsSecret(measured) and "hidden" or tostring(measured))
			.. "; seen: " .. kind((Client.Ask("UnitIsVisible", MINE))),
		"actions the game blocked: " .. saw.blocked,
		"changes of your health or resource heard: " .. saw.feeds,
	}
	for _, part in ipairs({ OwnEffects, CastBars }) do
		for _, one in ipairs(part.Lines()) do out[#out + 1] = one end
	end
	return out
end
