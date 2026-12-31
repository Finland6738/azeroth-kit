-- The ground, third file: what the client moves by itself in a fight, when an addon may not. The buttons of the units, their order in a group, and the
-- frames of the game that ours take the place of. Lua 5.1. GPL-3.0. Written for the kit, after Client.lua, to which it adds. Facts K11 to K18 of
-- docs/client-facts.md: read, not seen.
--
-- The button of a unit is protected: in a fight an addon cannot make one, show it, size it, move it or give it another unit. The client can, and what
-- it has to do is said before. So all of this is called only out of a fight; who calls looks at Client.InCombat() before, and nothing here waits:
--   Client.UnitButton(parent)            a button: a click with the left makes its unit the target, one with the right opens the menu of the unit
--   Client.WatchUnit(button, unit)       the client shows it while there is that unit, and hides it when there is none, in a fight too; without `unit`
--                                        it is hidden, and watched no more
--   Client.UnitLine(parent, pets, seated)   a line of at most five buttons, which the client gives to the members of a group, or to their pets, and
--                                        changes as they come and go, in a fight too. seated(button, unit) at every change, without `unit` for nobody
--     line.buttons                       the five, made at once: one made in a fight would be empty
--     line:Set(who, how)                 who is in it, as attributes of the client's header, and `how` = { x, y, width, height, gap, down }: where it is in
--                                        `parent`, how large a button is, what is between two, and whether one is under the other
--     line:Show(on)                      hidden, it hears nothing
--   Client.HideGame(what, on)            hides the frames of the game for "player", "casts", "target", "focus", "group" or "pets", and gives them
--                                        back
--
-- `seated` runs inside what the client does: in a fight nothing protected may be touched there.
local _, ns = ...
local Kit = ns.Kit
local Class, Client = Kit.Class, Kit.Client

local FIVE = 5

-- --- a button ------------------------------------------------------------------------------------------------------------------------

-- What a click does. The click itself is of the client's template: its script is never replaced.
local function answers(button)
	button:SetAttribute("type1", "target")
	button:SetAttribute("type2", "togglemenu")
	button:RegisterForClicks("AnyUp")
	return button
end

function Client.UnitButton(parent)
	local button = answers(CreateFrame("Button", nil, parent, "SecureUnitButtonTemplate"))
	button:Hide()
	return button
end

local watched = setmetatable({}, { __mode = "k" })

function Client.WatchUnit(button, unit)
	if unit then
		button:SetAttribute("unit", unit)
		if not watched[button] then _G.RegisterUnitWatch(button) end
	else
		if watched[button] then _G.UnregisterUnitWatch(button) end
		button:Hide()
	end
	watched[button] = unit ~= nil or nil
end

-- --- a line of a group ---------------------------------------------------------------------------------------------------------------

-- The client's group header makes its buttons when it has somebody to put on them, and at each change of an attribute looks again at who is there.
-- So all are changed together, and the last one, `startingIndex`, makes it look.
local Line = Class.New("UnitLine")

local function change(frame, attributes, first)
	frame:SetAttribute("_ignore", "kit")
	for name, value in pairs(attributes) do frame:SetAttribute(name, value) end
	frame:SetAttribute("_ignore", nil)
	frame:SetAttribute("startingIndex", first)
end

function Client.UnitLine(parent, pets, seated)
	-- First in nothing: it makes its buttons only while it is seen, and the player may have hidden the interface. Asked to begin five places before the
	-- first, it makes five for nobody.
	local frame = CreateFrame("Frame", nil, nil, pets and "SecureGroupPetHeaderTemplate" or "SecureGroupHeaderTemplate")
	local line = Class.Object(Line, { frame = frame, buttons = {} })
	frame:Show()
	change(frame, { template = "SecureUnitButtonTemplate", templateType = "Button", point = "LEFT", unitsPerColumn = FIVE, maxColumns = 1,
		minWidth = .1, minHeight = .1 }, 1 - FIVE)
	for i = 1, FIVE do
		local button = answers(frame:GetAttribute("child" .. i))
		line.buttons[i] = button
		button:HookScript("OnAttributeChanged", function(self, name, value)
			if name == "unit" then seated(self, value) end
		end)
	end
	frame:Hide()
	frame:SetParent(parent)
	return line
end

function Line:Set(who, how)
	local all = { point = how.down and "TOP" or "LEFT", xOffset = how.down and 0 or how.gap, yOffset = how.down and -how.gap or 0 }
	for name, value in pairs(who) do all[name] = value end
	self.frame:ClearAllPoints()
	self.frame:SetPoint("TOPLEFT", how.x, -how.y)
	for _, button in ipairs(self.buttons) do
		button:SetSize(how.width, how.height)
		button:ClearAllPoints()   -- the client adds its anchors to those of before
	end
	change(self.frame, all, who.startingIndex or 1)
end

function Line:Show(on) self.frame:SetShown(on) end

-- --- the frames of the game ------------------------------------------------------------------------------------------------------------

-- With PlayerFrame go what it holds: the pet's, and the bars of a class; with TargetFrame the combo points.
local GAME = { player = { "PlayerFrame" }, casts = { "PlayerCastingBarFrame" }, target = { "TargetFrame" }, focus = { "FocusFrame" },
	group = { "PartyFrame", "CompactRaidFrameContainer" }, pets = { "PetFrame" } }

local away           -- a frame that is never shown: what is in it is not seen, whatever the game does with it
local kept = {}      -- frame of the game -> where it was

-- The game shows and hides its frames by itself, so one that was only hidden would come back. It is put in ours, and nothing else of it is touched:
-- its events, its place and its size stay as the game has them. When the game took one back it is hidden again at the next call.
local function hide(frame)
	if not away then
		away = CreateFrame("Frame", nil, UIParent)
		away:Hide()
	end
	if frame:GetParent() == away then return end
	kept[frame] = { parent = frame:GetParent(), level = frame:GetFrameLevel(), strata = frame:GetFrameStrata() }
	frame:SetParent(away)
end

local function giveBack(frame)
	local was = kept[frame]
	kept[frame] = nil
	if not was or frame:GetParent() ~= away then return end   -- the game took it back already
	frame:SetParent(was.parent)
	if frame:GetFrameStrata() ~= was.strata then frame:SetFrameStrata(was.strata) end
	if frame:GetFrameLevel() ~= was.level then frame:SetFrameLevel(was.level) end
end

function Client.HideGame(what, on)
	for _, name in ipairs(GAME[what]) do
		local frame = _G[name]
		if type(frame) == "table" and frame.SetParent then
			if on then hide(frame) else giveBack(frame) end
		end
	end
end
