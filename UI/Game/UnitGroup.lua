-- A group of frames of units (docs/look.md, "The frames on the screen"): the members of a party or of a raid, in lines of five, or their pets, in a group
-- of their own. Lua 5.1. GPL-3.0. Written for the kit, from the drawing the owner approved. A part of the frames of the units, not a component.
--
--   local group = Kit.UnitGroup.New(holder, "member" | "pet")   `holder`: a frame of the size of UnitGroup.Room, where the lines are
--   group:Settle(options, people, highest)   what has to be on the screen; without options nothing. Only out of a fight, and again when one ended or
--                              somebody came or left. More places than there are now are made over the next frames
--   group:Dress(options)       what the frames look like, in a fight too
--   group.waits                something is still to be made
--   UnitGroup.People()         how many are in the group, 1 for who is alone, and the highest group of the raid with somebody
--   UnitGroup.Size(people, options)       how large the frame of a member is, by how many they are, or as `width` and `height` say
--   UnitGroup.Room(kind, people, highest, options)   how large all of it is, and how many lines
--   UnitGroup.Place(kind, i, people, options)   where the place `i` is from the top left corner, to the right and down, and how large
--
-- options: `width`, `height`, `columns` (each five one under the other, the fives side by side; else each five in a row, the rows one under the other),
-- `solo` (who is in no group sees themselves), `role` and `name` (false: not shown), `heals` and `lacking` as in Effects.lua, and those of a UnitFrame:
-- `colours`, `number`, `format`, `lackingEdge`.
--
-- Who is where is said by the client, in a fight too (Client.UnitLine). In a raid a line is one of its groups and has its own place, also when a group
-- before it is empty: nobody's frame moves under the pointer because others left. The pets come one after the other.
--
-- Everything is made before it is needed: the lines of the groups with somebody and of the first one after them, five places each, with the frame and
-- the rows of effects of each place, also of one with nobody. A few milliseconds each: one place for each frame of the game. A group that somebody
-- enters in a fight, and has no line yet, is seen when the fight ends.
local _, ns = ...
local Kit = ns.Kit
local Class, Client, Effects, Registry, Units, Widgets = Kit.Class, Kit.Client, Kit.Effects, Kit.Registry, Kit.Units, Kit.Widgets

local UnitGroup = Class.New("UnitGroup")
Kit.UnitGroup = UnitGroup

local FIVE, LINES = 5, 8
local GAP, APART = 2, 6                       -- between two of a line, and between two lines
-- By how many they are: the frame of a member gets smaller, so that forty fit.
local SIZES = { { 5, 112, 72 }, { 10, 100, 66 }, { 20, 90, 58 }, { 40, 82, 50 } }
local PET = { part = .36, least = 17 }        -- the height of a pet, from that of a member
local LOOK = { "colours", "number", "format", "lackingEdge" }

-- --- how many, how large -------------------------------------------------------------------------------------------------------------------

function UnitGroup.People()
	local people = Client.Plain((Client.Ask("GetNumGroupMembers")), 0) or 0
	if people < 1 then return 1, 1 end
	if not Client.Plain((Client.Ask("IsInRaid"))) then return people, 1 end
	local highest = 1
	for i = 1, people do
		local group = Client.Plain(Client.Answers("GetRaidRosterInfo", i)[3])
		if type(group) == "number" and group > highest then highest = group end
	end
	return people, highest
end

function UnitGroup.Size(people, options)
	local usual = SIZES[#SIZES]
	for i = #SIZES, 1, -1 do
		if people <= SIZES[i][1] then usual = SIZES[i] end
	end
	return options.width or usual[2], options.height or usual[3]
end

local function sizeOf(kind, people, options)
	local width, height = UnitGroup.Size(people, options)
	if kind == "pet" then height = math.max(math.floor(height * PET.part + .5), PET.least) end
	return width, height
end

function UnitGroup.Room(kind, people, highest, options)
	local width, height = sizeOf(kind, people, options)
	local lines = kind == "pet" and math.ceil(people / FIVE) or highest
	lines = math.min(math.max(lines, 1), LINES)
	if options.columns then return lines * (width + APART) - APART, FIVE * (height + GAP) - GAP, lines end
	return FIVE * (width + GAP) - GAP, lines * (height + APART) - APART, lines
end

function UnitGroup.Place(kind, i, people, options)
	local width, height = sizeOf(kind, people, options)
	local line, place = math.floor((i - 1) / FIVE), (i - 1) % FIVE
	if options.columns then return line * (width + APART), place * (height + GAP), width, height end
	return place * (width + GAP), line * (height + APART), width, height
end

-- --- a place -------------------------------------------------------------------------------------------------------------------------------

local OWNERS = { { "^pet$", "player" }, { "^partypet(%d+)$", "party%1" }, { "^raidpet(%d+)$", "raid%1" } }

local function ownerOf(unit)
	for _, one in ipairs(OWNERS) do
		local owner, found = unit:gsub(one[1], one[2])
		if found > 0 then return owner end
	end
end

-- The frame of a place follows who is on it. One that is not made yet has nothing to do.
local function follow(seat)
	local frame, group = seat.frame, seat.group
	local options, unit = group.options, seat.unit
	if not frame then return end
	if not (unit and options) then
		Units.Leave(frame)
		if group.kind == "member" then Effects.Leave(frame) end
		return
	end
	local without = {}
	if options.role == false then without[#without + 1] = "role" end
	if options.name == false then without[#without + 1] = "text" end
	Units.Follow(frame, unit, { chosen = true, owner = group.kind == "pet" and ownerOf(unit) or nil, without = without })
	if group.kind == "member" then Effects.Follow(frame, unit, { heals = options.heals, lacking = options.lacking }) end
end

-- The rows of a place with nobody are made as for the player and then hidden: in a fight one can be given to another unit, and not be made. `ready`: they
-- are as they should be.
local function prepare(seat)
	if seat.ready or seat.unit or not seat.frame or seat.group.kind ~= "member" then return end
	seat.ready = seat.frame.kit.effects:Follow("player", seat.group.options.heals)
	seat.frame.kit.effects:Leave()
end

local function dress(seat)
	local group = seat.group
	if not seat.frame then
		seat.frame = Widgets.UnitFrame(seat.button, { variant = group.kind })
		seat.frame:SetPoint("TOPLEFT")
	end
	seat.frame:Set({ width = group.width, height = group.height })
	Registry.Pass(group.options, seat.frame, unpack(LOOK))
	follow(seat)
	seat.ready = false
	prepare(seat)
end

-- --- the group -----------------------------------------------------------------------------------------------------------------------------

function UnitGroup.New(holder, kind)
	return Class.Object(UnitGroup, { holder = holder, kind = kind, lines = {}, seats = {}, bare = {}, waits = false })
end

-- Who a line has: a group of the raid, and in the first a party, or who is alone; or five pets after the others.
local function who(self, i)
	local party = self.kind == "pet" or i == 1
	return { showRaid = true, showParty = party, showPlayer = party, showSolo = party and self.options.solo == true,
		groupFilter = self.kind == "member" and tostring(i) or nil, startingIndex = self.kind == "pet" and (i - 1) * FIVE + 1 or 1 }
end

local function addLine(self)
	local ofButton = {}
	local line = Client.UnitLine(self.holder, self.kind == "pet", function(button, unit)
		local seat = ofButton[button]
		if seat.unit == unit then return end   -- the same name: who it is now, those who follow it hear by themselves
		seat.unit, seat.ready = unit, false
		follow(seat)
	end)
	for _, button in ipairs(line.buttons) do
		local seat = { button = button, group = self }
		ofButton[button] = seat
		self.seats[#self.seats + 1], self.bare[#self.bare + 1] = seat, seat
	end
	self.lines[#self.lines + 1] = line
end

-- The frames of the places, one for each frame of the game: also in a fight, where only the rows of effects wait for its end.
local function work(self)
	if self.asked then return end
	self.asked = true
	Client.NextFrame(function()
		self.asked = nil
		local seat = self.options and table.remove(self.bare, 1)
		if seat then dress(seat) end
		self.waits = self.options ~= nil and self.bare[1] ~= nil
		if self.waits then work(self) end
	end)
end

function UnitGroup:Dress(options)
	self.options, self.dressed = options, options
	for _, seat in ipairs(self.seats) do
		if seat.frame then dress(seat) end
	end
end

function UnitGroup:Settle(options, people, highest)
	self.options = options
	if not options then
		for _, line in ipairs(self.lines) do line:Show(false) end
		for _, seat in ipairs(self.seats) do
			seat.unit = nil
			follow(seat)
		end
		return
	end
	local width, height = sizeOf(self.kind, people, options)
	local _, _, lines = UnitGroup.Room(self.kind, people, highest, options)
	if self.kind == "member" and highest < LINES and Client.Plain((Client.Ask("IsInRaid"))) then lines = highest + 1 end
	while #self.lines < lines do addLine(self) end
	local shape = table.concat({ width, height, tostring(options.columns == true), tostring(options.solo == true) }, " ")
	local resized = self.width ~= width or self.height ~= height
	self.width, self.height = width, height
	if resized or self.dressed ~= options then self:Dress(options) end
	for i, line in ipairs(self.lines) do
		if line.shape ~= shape then
			line.shape = shape
			local x, y = UnitGroup.Place(self.kind, (i - 1) * FIVE + 1, people, options)
			line:Set(who(self, i), { x = x, y = y, width = width, height = height, gap = GAP, down = options.columns == true })
		end
		line:Show(true)
	end
	for _, seat in ipairs(self.seats) do prepare(seat) end
	self.waits = self.bare[1] ~= nil
	if self.waits then work(self) end
end
