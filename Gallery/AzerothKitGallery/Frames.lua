-- The look of the theme on frames that are not of the kit (/kitg frames), off at every start: the proof of ADR 0002, point 11.
--   1  the frame of a unit: a protected button for the player's own character, whose click makes them the target, in a fight too; beside it
--      made-up members, plain frames, as a party and a raid would be
--   2  bars made with the client alone, their fill square, round, or square and cut by a round mask: which of them the client draws well
--      when it is short is for the eye, in the game
--   3  a skin: the plate with the name of the zone, over the minimap of the game. One character sees it always, it holds nothing hidden or
--      protected, and the game writes on it all the time: its picture when the pointer comes and goes, its colour when the zone changes
-- How to do the same in an addon is in UI/README.md, "On a frame that is not of the kit".
--
-- What is of the game is written little: a transparent opacity on its two pictures, the font and the colour on its text. The ground and the
-- edge are our own. Nothing is put on its table, moved, resized or hidden, and Frames.Off gives back what the game wanted last.
-- Whatever is protected is made, placed, shown and hidden only out of a fight.
--
--   Frames.On()   Frames.Off()   Frames.on
--   Frames.Lines()   what the gallery saw, for the report: in English, with no name of anybody
local addonName, ns = ...
local Kit = ns.Kit
local Client, Settings, Theme, Widgets = Kit.Client, Kit.Settings, Kit.Theme, Kit.Widgets
local Live, Parts, L = ns.Live, ns.Parts, ns.L

local Frames = { on = false }
ns.Frames = Frames

local PLACE = { x = -150, y = 20, width = 500, height = 330 }
local COLUMN, TOP = 640, 270   -- where the units begin, from the middle of the screen: at the left of the window
local PAD, GAP = 6, 4
local SIZES = {
	md = { width = 180, height = 54, icon = 14, name = "label-medium", health = 22, high = 16, resource = 41, thin = 6 },
	sm = { width = 88, height = 34, icon = 10, name = "label-small", health = 21, high = 8 },
}
-- How much health each made-up member has, in hundredths: a full one, short ones, one that has none.
local PARTY, RAID = { 100, 63, 8, 0 }, { 100, 92, 74, 55, 40, 28, 15, 6, 2, 0 }
-- What a shield on some of them absorbs, by their place: a part of the health, and in each group one larger than the health.
local PARTY_SHIELDS, RAID_SHIELDS = { [2] = 25, [3] = 20 }, { [1] = 15, [3] = 30, [7] = 40 }
local RESOURCES = { MANA = "mana", RAGE = "rage", ENERGY = "energy", FOCUS = "energy" }

local saw = { clicks = {}, changes = {}, wrong = {}, back = {}, writes = 0, blocked = 0 }

local function say(text) print(L["PREFIX"]:format(text)) end

local function count(of, key) of[key] = (of[key] or 0) + 1 end

local function when() return Client.InCombat() and "in a fight" or "out of a fight" end

local function known(value)
	if Client.IsSecret(value) then return nil end
	return value
end

local function split(text)
	local out = {}
	for one in text:gmatch("[^|]+") do out[#out + 1] = one end
	return out
end

-- Whether a texture or a text has the colour of `token` now.
local function has(object, token, get)
	local r, g, b = object[get or "GetVertexColor"](object)
	local r2, g2, b2 = Theme.Colour(token)
	return math.abs(r - r2) + math.abs(g - g2) + math.abs(b - b2) < .02
end

-- --- 1. the frame of a unit -------------------------------------------------------------------------------------------------------------

-- Dresses `frame`, any frame of the addon, as that of a unit. Only what is painted on it and put in it: the frame itself, which may be
-- protected, is asked nothing.
local function dress(frame, size, power)
	local spec = SIZES[size]
	Parts.ground(frame, "compactWindow", "surface-1", "border")
	frame.icon = Theme.Tint(Theme.Icon(frame:CreateTexture(nil, "ARTWORK"), "person", spec.icon), "accent")
	frame.icon:SetPoint("TOPLEFT", PAD, -PAD)
	frame.name = Parts.label(frame, spec.name, "text-1", spec.width - 2 * PAD - spec.icon - GAP, size)
	frame.name:SetWordWrap(false)
	frame.name:SetPoint("LEFT", frame.icon, "RIGHT", GAP, 0)
	local wide = spec.width - 2 * PAD
	frame.health = Widgets.StatusBar(frame, { size = size, power = power, width = wide, height = spec.high })
	frame.health:SetPoint("TOPLEFT", PAD, -spec.health)
	if spec.resource then
		frame.resource = Widgets.StatusBar(frame, { variant = "resource", size = "sm", width = wide, height = spec.thin })
		frame.resource:SetPoint("TOPLEFT", PAD, -spec.resource)
	end
end

local function sized(frame, size, x, y)
	frame:SetSize(SIZES[size].width, SIZES[size].height)
	frame:SetPoint("TOPLEFT", UIParent, "CENTER", x, y)
end

local function left() return -math.min(COLUMN, UIParent:GetWidth() / 2 - 8) end

local own

local function call(name, ...)
	local fn = _G[name]
	if type(fn) ~= "function" then return end
	local ok, a, b = pcall(fn, ...)
	if ok then return a, b end
end

-- The number of the bar as the game gives it, hidden or not: nothing is computed with it.
local function asItIs(value) return value end

local function fill()
	if not (own and Frames.on) then return end
	local name = Client.UnitName("player")
	Theme.SetText(own.name, name)
	own.health:Set({ max = call("UnitHealthMax", "player"), value = call("UnitHealth", "player") })
	own.health:Set("absorb", (call("UnitGetTotalAbsorbs", "player")))   -- by its name: it may be nil
	local _, kind = call("UnitPowerType", "player")
	own.resource:Set({ power = RESOURCES[known(kind) or ""] or "mana", max = call("UnitPowerMax", "player"),
		value = call("UnitPower", "player") })
	local mine = known((call("UnitIsUnit", "target", "player"))) and true or false
	Theme.Tint(own.edge, mine and "accent" or "border")
	own.edge:SetPixels(mine and 2 or 1)
end

-- After a click, when the game has done its part: who is the target.
local function clicked()
	local moment = when()
	count(saw.clicks, moment)
	Client.NextFrame(function()
		local mine = call("UnitIsUnit", "target", "player")
		count(saw.clicks, moment .. (Client.IsSecret(mine) and ", hidden" or mine and ", chosen" or ", not chosen"))
		fill()
	end)
end

-- Protected from the start, with what it is anchored to: the screen, and never a window of ours, which could not be moved in a fight.
local function makeOwn()
	own = CreateFrame("Button", "AzerothKitGalleryUnit", UIParent, "SecureUnitButtonTemplate")
	own:Hide()
	own:SetFrameStrata("MEDIUM")
	own:SetAttribute("unit", "player")
	own:SetAttribute("type1", "target")
	own:RegisterForClicks("AnyUp")
	own:SetScript("PostClick", clicked)   -- the click itself is of the template: its OnClick is never replaced
	dress(own, "md", "self")
	own.health:Set("format", asItIs)
end

-- What is protected goes where it has to be; in a fight, when the fight ends.
local function settle()
	if Client.InCombat() then
		if Frames.on ~= (own ~= nil and own:IsShown()) then
			if Frames.on then say(L["FRAMES_WAIT"]) end
			Client.AfterFight(Frames, settle)
		end
		return
	end
	if Frames.on then
		if not own then makeOwn() end
		own:ClearAllPoints()
		sized(own, "md", left(), TOP)
		fill()
	end
	if own then own:SetShown(Frames.on) end
end

-- The made-up members: ordinary frames, which nobody can click.
local members

local function makeMembers()
	members = CreateFrame("Frame", nil, UIParent)
	members:SetFrameStrata("MEDIUM")
	members:SetAllPoints()
	members.list = {}
	local function add(size, x, y, name, health, shield)
		local one = CreateFrame("Frame", nil, members)
		sized(one, size, x, y)
		dress(one, size, "ally")
		Theme.SetText(one.name, name)
		one.health:Set({ max = 100, value = health, text = size == "md" and L["PERCENT"]:format(health) or nil,
			absorb = shield })
		if one.resource then one.resource:Set("value", health) end
		members.list[#members.list + 1] = one
	end
	local names = split(L["FRAMES_NAMES"])
	local x, y = left(), TOP - SIZES.md.height - 2 * PAD
	for i, health in ipairs(PARTY) do
		add("md", x, y, names[i], health, PARTY_SHIELDS[i])
		y = y - SIZES.md.height - GAP
	end
	y = y - PAD
	for i, health in ipairs(RAID) do
		add("sm", x + (i - 1) % 2 * (SIZES.sm.width + GAP), y - math.floor((i - 1) / 2) * (SIZES.sm.height + GAP), names[#PARTY + i], health,
			RAID_SHIELDS[i])
	end
end

-- --- 2. bars of the client alone --------------------------------------------------------------------------------------------------------

local LONG, HIGH, STEP = 96, 20, 156   -- a bar, and from one way to the next
local PARTS = { 100, 50, 8, 2 }
local shown = {}   -- the bars, for what is seen by itself

-- A bar with nothing of the kit but its colours, shapes and font. `way`: 1 square, 2 round, 3 a square fill under a round mask.
local function bar(parent, way, part, x, y)
	local one = CreateFrame("StatusBar", nil, parent)
	one:SetSize(LONG, HIGH)
	one:SetPoint("TOPLEFT", x, -y)
	one:SetStatusBarTexture(Client.WHITE)
	local kind = way == 1 and "bar" or "button"
	local back, front = one:CreateTexture(nil, "BACKGROUND"), one:GetStatusBarTexture()
	back:SetAllPoints()
	Theme.Tint(Theme.Shape(back, "fill", kind, HIGH), "vital-back")
	if way == 2 then
		Theme.Tint(Theme.Shape(front, "fill", kind, HIGH), "health-self")
	else
		Theme.Fill(front, "health-self")
	end
	if way == 3 then
		local mask = one:CreateMaskTexture()
		mask:SetAllPoints(one)
		Theme.Shape(mask, "fill", kind, HIGH)
		front:AddMaskTexture(mask)
	end
	-- after the paint: the client may show a short fill as a piece of its picture, and the first paint shows it whole
	one:SetMinMaxValues(0, 100)
	one:SetValue(part)
	Theme.Edge(one, kind, "health-edge", 1, HIGH)
	local words = Parts.label(one, "number-small", "text-1")
	words:SetPoint("LEFT", one, "RIGHT", GAP, 0)
	Theme.SetText(words, L["PERCENT"]:format(part))
	shown[#shown + 1] = { back = back, front = front, words = words }
end

local function bars(parent)
	local frame = CreateFrame("Frame", nil, parent)
	frame:SetSize(3 * STEP, 24 + #PARTS * (HIGH + 8))
	for way = 1, 3 do
		local x = (way - 1) * STEP
		local title = Parts.label(frame, "label-medium", "text-2", STEP - 8)
		title:SetPoint("TOPLEFT", x, 0)
		Theme.SetText(title, L["FRAMES_WAY_" .. way])
		for i, part in ipairs(PARTS) do bar(frame, way, part, x, 24 + (i - 1) * (HIGH + 8)) end
	end
	return frame
end

-- --- 3. the skin of a frame of the game -------------------------------------------------------------------------------------------------

local skin = { on = false }
local SCRIPTS = { "OnEnter", "OnLeave", "OnMouseDown", "OnMouseUp", "OnEnable", "OnDisable" }

-- The plate of the game: its button, its two pictures and its text. Nothing when this client has another one.
local function plate()
	local cluster, text = _G.MinimapCluster, _G.MinimapZoneText
	local button = type(cluster) == "table" and cluster.ZoneTextButton
	if type(button) ~= "table" or type(text) ~= "table" or button:IsForbidden() then return end
	if not (button.StateTexture and button.AddTexture) then return end
	return button, button.StateTexture, button.AddTexture, text
end

-- The game painted its button again: what it wants now is kept, and what it painted is transparent again.
local function painted()
	if not skin.on then return end
	local light = skin.light
	local now = light:GetAlpha()
	if now > 0 or not light:IsShown() then skin.lightWanted = now end   -- ours is a zero that is shown: the game never leaves one
	skin.picture:SetAlpha(0)
	light:SetAlpha(0)
	saw.writes = saw.writes + 1
end

-- The words of the game in a font that has their letters: the game writes them with its own call, which does not look.
local function spell() Theme.SetText(skin.text, skin.text:GetText()) end

-- The game wrote the name of the zone again, in the colour of that zone.
local function written()
	if not skin.on then return end
	skin.colour = { skin.text:GetTextColor() }
	spell()
	Theme.Again(skin.text)
	saw.writes = saw.writes + 1
end

-- The hooks stay for the session, since the client takes none away: with the skin off they do nothing.
local function make(button, picture, light, text)
	skin.button, skin.picture, skin.light, skin.text = button, picture, light, text
	-- what is ours is the child of its button, so it is seen and hidden with it, and is anchored to it
	skin.ground = button:CreateTexture(nil, "BACKGROUND", nil, -8)
	skin.ground:SetAllPoints()
	Theme.Tint(Theme.Shape(skin.ground, "fill", "compactWindow"), "surface-1")
	skin.edge = Theme.Edge(button, "compactWindow", "border")
	for _, script in ipairs(SCRIPTS) do button:HookScript(script, painted) end
	if type(_G.Minimap_Update) == "function" then hooksecurefunc("Minimap_Update", written) end
end

function skin.On()
	if skin.on then return true end
	local button, picture, light, text = plate()
	if not button then return false end
	if not skin.button then make(button, picture, light, text) end
	skin.font, skin.colour = text:GetFontObject(), { text:GetTextColor() }
	skin.pictureWanted, skin.lightWanted = picture:GetAlpha(), light:GetAlpha()
	skin.on = true
	picture:SetAlpha(0)
	light:SetAlpha(0)
	Theme.Text(Theme.Font(text, "label-small"), "text-1")
	spell()
	skin.ground:Show()
	skin.edge:Show()
	return true
end

-- As the game wanted it last, also where it wrote while the skin was on. Whether it is so is asked to the client.
function skin.Off()
	if not skin.on then return end
	skin.on = false
	local text, colour = skin.text, skin.colour
	skin.ground:Hide()
	skin.edge:Hide()
	Theme.Forget(text)
	text:SetFontObject(skin.font)
	text:SetTextColor(unpack(colour))
	skin.picture:SetAlpha(skin.pictureWanted)
	skin.light:SetAlpha(skin.lightWanted)
	local r, g, b = text:GetTextColor()
	local whole = text:GetFontObject() == skin.font and math.abs(r - colour[1]) + math.abs(g - colour[2]) + math.abs(b - colour[3]) < .02
		and math.abs(skin.picture:GetAlpha() - skin.pictureWanted) < .01 and math.abs(skin.light:GetAlpha() - skin.lightWanted) < .01
	count(saw.back, whole and "whole" or "NOT whole")
end

-- --- the window -------------------------------------------------------------------------------------------------------------------------

local window
local choices = {}   -- key -> { button, values, words }

local function label(key, value)
	if key == "highContrast" then return L["TOGGLE_highContrast"]:format(L[value and "ON" or "OFF"]) end
	if key == "palette" then return L["KIT_PALETTE"] .. ": " .. L["PALETTE_" .. value] end
	if key == "font" then return L["KIT_FONT"] .. ": " .. L["KIT_FONT_" .. value:upper()] end
	for _, theme in ipairs(Kit.ThemeData.themes) do
		if theme.id == value then return L["THEME"] .. ": " .. theme.name end
	end
end

local function named()
	for _, one in ipairs(choices) do one.button:Set("text", label(one.key, Settings.Get(one.key))) end
	choices.skin:Set("text", L[skin.on and "FRAMES_SKIN_OFF" or "FRAMES_SKIN_ON"])
end

-- A button that goes to the next value of a setting, and works in a fight: the window holds nothing protected.
local function choice(parent, key, values)
	local one = { key = key }
	one.button = Widgets.Button(parent, { text = label(key, Settings.Get(key)), onClick = function()
		local now, at = Settings.Get(key), 0
		for i, value in ipairs(values) do
			if value == now then at = i end
		end
		Settings.Set(key, values[at % #values + 1])
	end })
	choices[#choices + 1] = one
	return one.button
end

local function makeWindow()
	Settings.Set("window.gallery-frames", PLACE)
	window = Widgets.Window(UIParent, { id = "gallery-frames", title = L["FRAMES_TITLE"], minWidth = 420, minHeight = 260,
		onClose = function() Frames.Off() end })
	local content, themes = window:Content(), {}
	for i, theme in ipairs(Kit.ThemeData.themes) do themes[i] = theme.id end
	choices.skin = Widgets.Button(content, { text = L["FRAMES_SKIN_OFF"], onClick = function()
		if skin.on then skin.Off() elseif not skin.On() then say(L["FRAMES_NO_PLATE"]) end
		named()
	end })
	window:Set("children", { bars(content), Widgets.Layout(content, { variant = "flow", gap = "sm", children = {
		choice(content, "theme", themes), choice(content, "palette", { "standard", "red-green", "blue-yellow" }),
		choice(content, "highContrast", { false, true }), choice(content, "font", { "kit", "game", "readable" }), choices.skin } }) })
end

-- --- what is seen by itself ---------------------------------------------------------------------------------------------------------------

-- Which of the three have not the colours of the theme now.
local function wrong()
	local out = {}
	if own and own:IsShown() and not (has(own.back, "surface-1") and has(own.name, "text-1", "GetTextColor")) then out[1] = "unit" end
	for _, one in ipairs(shown) do
		if not (has(one.back, "vital-back") and has(one.front, "health-self") and has(one.words, "text-1", "GetTextColor")) then
			out[#out + 1] = "bars"
			break
		end
	end
	if skin.on and not (has(skin.ground, "surface-1") and has(skin.text, "text-1", "GetTextColor")) then out[#out + 1] = "skin" end
	return out
end

local listening

local function listen()
	if listening then return end
	listening = true
	Live.Listen(Frames, function(_, unit)
		if unit == nil or unit == "player" then fill() end
	end)
	Theme.Changed:Listen(Frames, function()
		if not Frames.on then return end
		named()
		local moment = when()
		count(saw.changes, moment)
		Client.NextFrame(function()
			for _, one in ipairs(Frames.on and wrong() or {}) do count(saw.wrong, one .. " " .. moment) end
		end)
	end)
	for _, event in ipairs({ "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN" }) do
		Client.Listen(event, Frames, function(_, who) if who == addonName then saw.blocked = saw.blocked + 1 end end)
	end
end

function Frames.On()
	if Frames.on then return end
	Frames.on = true
	listen()
	if not members then makeMembers() end
	if not window then makeWindow() end
	members:Show()
	window:Open()
	if not skin.On() then say(L["FRAMES_NO_PLATE"]) end
	named()
	settle()
end

function Frames.Off()
	if not Frames.on then return end
	Frames.on = false
	members:Hide()
	window:Close()
	skin.Off()
	settle()
end

local function told(of, none)
	local keys, out = {}, {}
	for key in pairs(of) do keys[#keys + 1] = key end
	table.sort(keys)
	for i, key in ipairs(keys) do out[i] = key .. " " .. of[key] end
	return #out > 0 and table.concat(out, "; ") or none
end

function Frames.Lines()
	if not listening then return {} end
	local file = skin.text and known((skin.text:GetFont())) or "?"
	return {
		"own frame: " .. (own and "protected " .. tostring(Client.Protected(own)) or "not made") .. "; clicks: " .. told(saw.clicks, "none"),
		"changes of the look: " .. told(saw.changes, "none") .. "; without the colours of the theme after one: " .. told(saw.wrong, "none"),
		"the plate of the zone: " .. (skin.button and ("protected %s, painted again by the game %d times, font now %s"):format(
			tostring(Client.Protected(skin.button)), saw.writes, tostring(file):match("[^\\/]+$") or "?") or "not in this client"),
		"given back to the game: " .. told(saw.back, "not yet") .. (skin.on and "; dressed now" or ""),
		"actions the game blocked: " .. saw.blocked,
	}
end
