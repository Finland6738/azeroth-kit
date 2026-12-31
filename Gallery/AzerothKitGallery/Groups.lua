-- The frames of the units on the screen (/kitg groups), Kit.UnitSet over the real units, off at every start: yours with the bar of your cast, your
-- target's, your focus's, the group's (who is alone sees themselves) and the pets'. A window turns each on and off, puts the group in rows or in
-- columns, unlocks them to be moved, and puts them back; under the buttons there is a made-up party or a made-up raid of forty with its pets, because
-- one character has none. The places are kept in the saved variable, so they are there again after a /reload. What only the game can say is asked with
-- it: K11 to K18 of docs/client-facts.md.
--
--   Groups.On()   Groups.Off()   Groups.on
--   Groups.Lines()   what the gallery saw, for the report: in English, with no name of anybody
local addonName, ns = ...
local Kit = ns.Kit
local Client, UnitGroup, UnitSet, Widgets, L = Kit.Client, Kit.UnitGroup, Kit.UnitSet, Kit.Widgets, ns.L

local Groups = { on = false }
ns.Groups = Groups

-- The window lets the usual places of yours, the target's, the focus's and a party's be seen; with the made-up people it is as large as they are.
local SMALL, LARGE = { x = 150, y = 210, width = 480, height = 330 }, { x = 120, y = 60, width = 760, height = 600 }
local ORDER = { "player", "target", "focus", "group", "pets" }
local GAME = { "PlayerFrame", "PetFrame", "TargetFrame", "FocusFrame", "PartyFrame", "CompactRaidFrameContainer", "PlayerCastingBarFrame" }
local ROOM, MADE_UP = { 700, 540 }, { party = { 5, 3 }, raid = { 40, 9 } }   -- people and pets
local APART = 16   -- between the made-up group and its pets

-- What the buttons of the window chose. It is not kept: at every start all is as here.
local look = { player = true, target = true, focus = true, group = true, pets = true, columns = false, role = true, name = true,
	number = "none", colours = "relation", made = "none" }
local saw = { fights = 0, told = 0, blocked = 0 }
local window, stage, listening
local people, buttons = { member = {}, pet = {} }, {}

local function say(text) print(L["PREFIX"]:format(text)) end

-- --- the real ones ------------------------------------------------------------------------------------------------------------------------

local function show()
	for _, id in ipairs(ORDER) do
		local options = { on = Groups.on and look[id], number = look.number, colours = look.colours, name = look.name }
		if id == "player" or id == "target" or id == "focus" then options.number = nil end   -- as on the larger frame: now and in all
		if id == "group" then options.columns, options.role, options.solo = look.columns, look.role, true end
		UnitSet.Set(id, options)
	end
end

-- --- the made-up ones ---------------------------------------------------------------------------------------------------------------------------

local MEMBERS = {
	{ class = "warrior", resource = "rage", role = "tank", part = 1 }, { class = "priest", resource = "mana", role = "healer", part = .8, absorb = .15 },
	{ class = "mage", resource = "mana", role = "damage", part = .55, harmful = { "magic" } },
	{ class = "druid", resource = "energy", role = "damage", part = .35, incoming = .2 }, { class = "rogue", resource = "energy", role = "damage", part = .12 },
	{ class = "paladin", resource = "mana", role = "healer", part = .95 }, { class = "hunter", resource = "mana", role = "damage", part = .7, inRange = false },
	{ class = "shaman", resource = "mana", role = "healer", part = 0 }, { class = "warlock", resource = "mana", role = "damage", part = .6, harmful = { "curse", "poison" } },
}
local HEALTH = 4000

local function told(kind, i, names)
	local one = MEMBERS[(i - 1) % #MEMBERS + 1]
	local value = math.floor(HEALTH * one.part)
	local options = { power = i == 1 and "self" or "ally", value = value, max = HEALTH, class = one.class, colours = look.colours, number = look.number,
		resource = one.resource, resourceValue = 60, resourceMax = 100, dead = one.part == 0, text = look.name and names[(i - 1) % #names + 1] or nil }
	if kind == "member" then
		options.role = look.role and one.role or nil
		options.absorb, options.incoming = one.absorb and one.absorb * HEALTH, one.incoming and one.incoming * HEALTH
		options.inRange, options.harmful, options.chosen = one.inRange, one.harmful, i == 3
	end
	return options
end

local GIVEN = { "power", "value", "max", "class", "colours", "number", "resource", "resourceValue", "resourceMax", "dead", "text", "role", "absorb", "incoming",
	"inRange", "harmful", "chosen", "width", "height" }

-- Lays `n` of a kind, `top` under the top of the stage, as large and as far from each other as the real ones of a group of `all`.
local function lay(kind, n, all, top)
	local names, options = {}, { columns = look.columns }
	for word in L["FRAMES_NAMES"]:gmatch("[^|]+") do names[#names + 1] = word end
	for i = 1, math.max(n, #people[kind]) do
		local frame = people[kind][i]
		if i <= n then
			if not frame then
				frame = Widgets.UnitFrame(stage, { variant = kind })
				people[kind][i] = frame
			end
			local given, x, y = told(kind, i, names), UnitGroup.Place(kind, i, all, options)
			given.width, given.height = select(3, UnitGroup.Place(kind, i, all, options))
			Kit.Registry.Pass(given, frame, unpack(GIVEN))
			frame:ClearAllPoints()
			frame:SetPoint("TOPLEFT", x, -top - y)
		end
		frame:SetShown(i <= n)
	end
end

local function madeUp()
	local how = MADE_UP[look.made] or { 0, 0 }
	local all = math.max(how[1], 1)
	local _, height = UnitGroup.Room("member", all, math.ceil(all / 5), { columns = look.columns })
	lay("member", how[1], all, 0)
	lay("pet", how[2], all, height + APART)
end

-- --- the window -----------------------------------------------------------------------------------------------------------------------------------

local function named()
	for _, one in ipairs(buttons) do one.button:Set("text", one.words()) end
end

local function button(parent, words, press)
	local one = { words = words }
	one.button = Widgets.Button(parent, { text = words(), onClick = function()
		press()
		named()
	end })
	buttons[#buttons + 1] = one
	return one.button
end

-- A button that goes to the next of `values`.
local function choice(parent, key, values)
	return button(parent, function() return L["GROUPS_" .. key .. "_" .. tostring(look[key])] end, function()
		local at = 0
		for i, value in ipairs(values) do
			if value == look[key] then at = i end
		end
		look[key] = values[at % #values + 1]
		if key == "made" then Kit.Settings.Set("window.gallery-groups", look.made == "none" and SMALL or LARGE) end
		show()
		madeUp()
	end)
end

local function flag(parent, id)
	return button(parent, function() return L["KIT_PLACE_" .. id:upper()] .. ": " .. L[look[id] and "ON" or "OFF"] end, function()
		look[id] = not look[id]
		show()
	end)
end

local function makeWindow()
	Kit.Settings.Set("window.gallery-groups", look.made == "none" and SMALL or LARGE)
	window = Widgets.Window(UIParent, { id = "gallery-groups", title = L["GROUPS_TITLE"], minWidth = 420, minHeight = 300,
		onClose = function() Groups.Off() end })
	local content, which = window:Content(), {}
	for i, id in ipairs(ORDER) do which[i] = flag(content, id) end
	stage = CreateFrame("Frame", nil, content)
	stage:SetSize(unpack(ROOM))
	local function flow(children) return Widgets.Layout(content, { variant = "flow", gap = "sm", width = SMALL.width - 60, children = children }) end
	local area = Widgets.ScrollArea(content, { children = {
		flow({ button(content, function() return L[UnitSet.Unlocked() and "GROUPS_LOCK" or "GROUPS_UNLOCK"] end, function()
			if UnitSet.Unlocked() then UnitSet.Lock() elseif not UnitSet.Unlock() then say(L["GROUPS_FIGHT"]) end
		end), button(content, function() return L["GROUPS_HOME"] end, function() UnitSet.Home() end) }),
		flow(which),
		flow({ choice(content, "columns", { false, true }), choice(content, "role", { true, false }), choice(content, "name", { true, false }),
			choice(content, "number", { "none", "missing", "current", "both" }), choice(content, "colours", { "relation", "class", "wounds" }),
			choice(content, "made", { "none", "party", "raid" }) }),
		Widgets.Text(content, { variant = "caption", text = L["GROUPS_MADE_UP"] }), stage } })
	area:SetPoint("TOPLEFT")
	area:SetPoint("BOTTOMRIGHT")
end

-- --- on and off -------------------------------------------------------------------------------------------------------------------------------------

local function seen(name)
	local frame = _G[name]
	return type(frame) == "table" and frame.IsVisible and (frame:IsVisible() and "seen" or "not seen") or "not there"
end

local function gameSeen()
	local out = {}
	for i, name in ipairs(GAME) do out[i] = name .. " " .. seen(name) end
	return table.concat(out, ", ")
end

local function listen()
	if listening then return end
	listening = true
	UnitSet.Changed:Listen(Groups, named)
	Client.Listen("PLAYER_REGEN_DISABLED", Groups, function()
		if Groups.on then saw.fights = saw.fights + 1 end
	end)
	Client.Listen("PLAYER_REGEN_ENABLED", Groups, function()
		if not Groups.on and window then Client.NextFrame(function() saw.after = gameSeen() end) end
	end)
	for _, event in ipairs({ "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN" }) do
		Client.Listen(event, Groups, function(_, who) if who == addonName then saw.blocked = saw.blocked + 1 end end)
	end
end

-- Whether an attribute is told again when it is given the value it had (K11), on a frame of the gallery's own.
local function attribute()
	local frame = CreateFrame("Frame")
	frame:SetScript("OnAttributeChanged", function() saw.told = saw.told + 1 end)
	frame:SetAttribute("unit", "player")
	frame:SetAttribute("unit", "player")
end

function Groups.On()
	if Groups.on then return end
	Groups.on = true
	if not listening then attribute() end
	listen()
	saw.before = saw.before or gameSeen()
	if not window then makeWindow() end
	window:Open()
	if Client.InCombat() then say(L["GROUPS_WAIT"]) end
	show()
	madeUp()
	named()
end

function Groups.Off()
	if not Groups.on then return end
	Groups.on = false
	window:Close()
	UnitSet.Lock()
	show()
	if not Client.InCombat() then saw.after = gameSeen() end
end

-- --- for the report --------------------------------------------------------------------------------------------------------------------------------

local function alone(id)
	local _, item = UnitSet.Get(id)
	if not (item and item.button) then return id .. ": not made" end
	return ("%s: %s, %s, %s"):format(id, Client.Protected(item.button) and "protected" or "NOT protected", item.button:IsVisible() and "seen" or "not seen",
		Kit.Settings.Get("frame." .. id) and "moved" or "in its usual place")
end

local function together(id)
	local _, item = UnitSet.Get(id)
	if not (item and item.group) then return id .. ": not made" end
	local filled, made, rows, waiting = 0, 0, 0, 0
	for _, seat in ipairs(item.group.seats) do
		if seat.unit then filled = filled + 1 end
		if seat.frame then
			made, rows = made + 1, rows + (seat.frame.kit.effects:Made())
			if seat.frame.kit.effects.waits then waiting = waiting + 1 end
		end
	end
	return ("%s: %d lines, %d places made, %d with somebody, %d rows of effects, %d still wait, %s"):format(id, #item.group.lines, made, filled, rows, waiting,
		Kit.Settings.Get("frame." .. id) and "moved" or "in its usual place")
end

function Groups.Lines()
	if not listening then return {} end
	local out = {}
	for _, id in ipairs(ORDER) do out[#out + 1] = (id == "group" or id == "pets") and together(id) or alone(id) end
	out[#out + 1] = "frames of the game before: " .. saw.before
	out[#out + 1] = "frames of the game now, ours " .. (Groups.on and "on: " or "off: ") .. gameSeen()
	if saw.after then out[#out + 1] = "frames of the game after ours were off: " .. saw.after end
	out[#out + 1] = ("an attribute given twice is told %d times; fights meanwhile: %d; %s; actions the game blocked: %d"):format(saw.told, saw.fights,
		UnitSet.Unlocked() and "unlocked" or "locked", saw.blocked)
	return out
end
