-- Composition: the frames of the units on the screen: yours, your target's, your focus's, the group's and the pets' (docs/look.md, "The frames on the
-- screen"). Lua 5.1. GPL-3.0. Written for the kit, from the drawing the owner approved. One set for each addon that uses it; without a call it makes
-- nothing.
--
--   Kit.UnitSet.Set("group", { on = true, columns = true })   what is shown and how, for "player", "target", "focus", "group" or "pets". The table is
--                              all that is wanted of it: it is read and not kept. The addon saves it, the kit does not
--   Kit.UnitSet.Get(id)        whether it is on, and what it is made of, for a report: { place, button, frame, bar } or { place, group }
--   Kit.UnitSet.Unlock()       each of those that are on is moved with the mouse or the arrows (Movable.lua). Gives false in a fight
--   Kit.UnitSet.Lock()         and stays where it is; a fight that begins locks too
--   Kit.UnitSet.Home(id)       back to its usual place; without `id`, all
--   Kit.UnitSet.Unlocked(), Kit.UnitSet.Changed   whether they are, and the signal that it changed
--   Kit.UnitSet.Waits()        whether something waits for the end of a fight, or is still to be made
--
-- Options of all: `on`; `width` and `height`; `name` false; `colours`, `number`, `format` and `lackingEdge` of a UnitFrame; `heals` and `lacking` of
-- Effects.lua: the kit has no list of spells. Of the player, the target and the focus: `casts` false, without the bar of the cast. Of the group:
-- `columns`, `solo` and `role` false (UnitGroup.lua). The pets are as large as the group says, and in rows or columns as it is.
--
-- While one is on, the frame of the game of the same unit is hidden; it is back when ours is off (Client.HideGame). What can be done only out of a fight is
-- one function, settle: what is not right yet is done when the fight ends. In a fight the client by itself shows and hides the target and the focus,
-- and puts the group in order; how a frame looks is changed at once.
local _, ns = ...
local Kit = ns.Kit
local Casts, Client, Effects, Movable, Registry = Kit.Casts, Kit.Client, Kit.Effects, Kit.Movable, Kit.Registry
local UnitGroup, Units, Widgets = Kit.UnitGroup, Kit.Units, Kit.Widgets

local UnitSet = { Changed = Kit.Signal.New() }
Kit.UnitSet = UnitSet

-- The usual places, from the drawing: the first three from the middle of the screen, the groups from its left edge.
local function left(from) return function() return from - UIParent:GetWidth() / 2 end end
local ITEMS = {
	player = { text = "KIT_PLACE_PLAYER", game = "player", home = function() return -60, -140 end },
	target = { text = "KIT_PLACE_TARGET", game = "target", home = function() return 245, -140 end },
	focus = { text = "KIT_PLACE_FOCUS", game = "focus", home = function() return 245, 10 end },
	group = { text = "KIT_PLACE_GROUP", game = "group", kind = "member",
		home = function() return left(20)(), UIParent:GetHeight() / 2 - 40 end },
	pets = { text = "KIT_PLACE_PETS", game = "pets", kind = "pet", home = function() return left(20)(), 80 - UIParent:GetHeight() / 2 end },
}
local ORDER = { "player", "target", "focus", "group", "pets" }

local ALL = { on = "boolean", width = "number", height = "number", name = "boolean", colours = "string", number = "string", ["format"] = "function",
	lackingEdge = "boolean", heals = "table", lacking = "table" }
local ALSO = {
	member = { columns = "boolean", solo = "boolean", role = "boolean" },
	pet = {},
	single = { casts = "boolean" },
}
local LOOK = { "colours", "number", "format", "lackingEdge" }
local WIDE, HIGH, BAR = 275, 86, 20          -- of a single frame, and the bar of the cast with what is between them

local items = {}     -- id -> { id, how, options, place, ... }
local listening, asked, waits

local settle

-- What was asked, without what the kit does not know.
local function known(id, options)
	local how, out = ITEMS[id], {}
	for name, value in pairs(options or {}) do
		local want = ALL[name] or ALSO[how.kind or "single"][name]
		if not want or type(value) ~= want then
			Client.Wrong(("UnitSet: %s of %s cannot be %s"):format(tostring(name), id, tostring(value)), 3)
		else
			out[name] = value
		end
	end
	return out
end

-- --- one alone -----------------------------------------------------------------------------------------------------------------------------

local function make(item)
	item.button = Client.UnitButton(item.place.holder)
	item.button:SetPoint("TOPLEFT")
	item.frame = Widgets.UnitFrame(item.button, { variant = "main" })
	item.frame:SetPoint("TOPLEFT")
	item.bar = Widgets.CastBar(item.button)
	item.bar:Under(item.frame)
end

-- What it looks like and whom it follows. Nothing of here is protected. `dressed`: the options it was really done for, said here and nowhere else.
local function dress(item)
	local options = item.options
	if not item.frame or item.dressed == options then return end
	item.dressed = options
	if not options.on then
		Units.Leave(item.frame)
		Effects.Leave(item.frame)
		Casts.Leave(item.bar)
		return
	end
	Registry.Pass(options, item.frame, unpack(LOOK))
	Units.Follow(item.frame, item.id, { without = options.name == false and { "text" } or nil })
	Effects.Follow(item.frame, item.id, { heals = options.heals, lacking = options.lacking })
	item.bar:SetShown(options.casts ~= false)
	if options.casts ~= false then Casts.Follow(item.bar, item.id) else Casts.Leave(item.bar) end
end

local function settleAlone(item)
	local options = item.options
	if options.on and not item.button then make(item) end
	dress(item)
	if not item.button then return end
	local width, height = options.width or WIDE, options.height or HIGH
	item.frame:Set({ width = width, height = height })
	item.button:SetSize(width, height)
	item.place:Size(width, height + (options.casts ~= false and BAR or 0))
	if item.id == "player" then
		item.button:SetAttribute("unit", "player")
		item.button:SetShown(options.on == true)
	else
		Client.WatchUnit(item.button, options.on and item.id or nil)
	end
end

-- --- a group ---------------------------------------------------------------------------------------------------------------------------------

-- The pets take their sizes and the way they lie from the group.
local function wanted(item)
	if item.how.kind ~= "pet" then return item.options end
	local group = items.group and items.group.options or {}
	local key = table.concat({ tostring(group.width), tostring(group.height), tostring(group.columns) }, " ")
	if item.of ~= item.options or item.key ~= key then
		item.of, item.key, item.wants = item.options, key, { solo = true }
		for name, value in pairs(item.options) do item.wants[name] = value end
		item.wants.width, item.wants.height, item.wants.columns = group.width, group.height, group.columns
	end
	return item.wants
end

local function settleGroup(item, people, highest)
	local on = item.options.on
	if on and not item.group then item.group = UnitGroup.New(item.place.holder, item.how.kind) end
	if not item.group then return end
	local options = wanted(item)
	if on then item.place:Size(UnitGroup.Room(item.how.kind, people, highest, options)) end
	item.group:Settle(on and options or nil, people, highest)
end

-- --- all of it, out of a fight ------------------------------------------------------------------------------------------------------------------

local function hideGame()
	for _, id in ipairs(ORDER) do
		local item, game = items[id], ITEMS[id].game
		if item then Client.HideGame(game, item.options.on == true) end
	end
	local own = items.player and items.player.options
	if own then Client.HideGame("casts", own.on == true and own.casts ~= false) end
end

settle = function()
	waits = Client.InCombat()
	if waits then return Client.AfterFight(UnitSet, settle) end
	local people, highest = UnitGroup.People()
	for _, id in ipairs(ORDER) do
		local item = items[id]
		if item then
			if item.how.kind then settleGroup(item, people, highest) else settleAlone(item) end
			if UnitSet.Unlocked() and item.place.unlocked ~= (item.options.on == true) then
				if item.options.on then item.place:Unlock() else item.place:Lock() end
			end
		end
	end
	hideGame()
end

-- Several events are one look, at the next frame.
local function soon()
	if asked then return end
	asked = true
	Client.NextFrame(function()
		asked = nil
		settle()
	end)
end

local function listen()
	if listening then return end
	listening = true
	-- somebody came or left; a fight ended, or effects can be read again; the game may have put its frames where it wants them
	for _, event in ipairs({ "GROUP_ROSTER_UPDATE", "PLAYER_REGEN_ENABLED", "ADDON_RESTRICTION_STATE_CHANGED", "PLAYER_ENTERING_WORLD",
		"EDIT_MODE_LAYOUTS_UPDATED" }) do
		pcall(Client.Listen, event, UnitSet, soon)
	end
	Client.Listen("PLAYER_REGEN_DISABLED", UnitSet, UnitSet.Lock)
end

-- --- for the addon -------------------------------------------------------------------------------------------------------------------------------

function UnitSet.Set(id, options)
	local how = ITEMS[id]
	if not how then return Client.Wrong("UnitSet: there is no " .. tostring(id), 2) end
	listen()
	local item = items[id]
	if not item then
		item = { id = id, how = how, place = Movable.New({ id = id, text = how.text, home = how.home }) }
		items[id] = item
	end
	item.options = known(id, options)
	if Client.InCombat() then
		if item.group and item.options.on then item.group:Dress(wanted(item)) end
		-- one that is turned off is seen until the end, and one that is not made yet has nothing to dress: both are done there
		if not how.kind and item.options.on then dress(item) end
	end
	settle()
end

function UnitSet.Get(id) return items[id] ~= nil and items[id].options.on == true, items[id] end

local unlocked = false

function UnitSet.Unlocked() return unlocked end

function UnitSet.Unlock()
	if Client.InCombat() then return false end
	unlocked = true
	for _, item in pairs(items) do
		if item.options.on then item.place:Unlock() end
	end
	UnitSet.Changed:Fire()
	return true
end

function UnitSet.Lock()
	if not unlocked then return end
	unlocked = false
	for _, item in pairs(items) do item.place:Lock() end
	UnitSet.Changed:Fire()
end

function UnitSet.Home(id)
	for _, one in ipairs(ORDER) do
		if items[one] and (id == nil or id == one) then items[one].place:Home() end
	end
end

function UnitSet.Waits()
	if waits then return true end
	for _, item in pairs(items) do
		if item.group and item.group.waits then return true end
	end
	return false
end
