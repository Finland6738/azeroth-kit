-- The base of the components: rows of which only those in sight are made (the object pool of ADR 0006), for a list and a table. Lua 5.1.
-- GPL-3.0. Written for the kit; that the rows are used again, and that the place stays when the data are given again, come from the lists
-- and tables of Azeroth Accord and Azeroth Unspoken, same owner, GPL-3.0. After Scroll.lua.
--
--   local rows = Kit.Rows.New(owner, pane, make, fill)   in a pane of Kit.Scroll, which it makes virtual. make(owner, parent) gives a row,
--                                                        a frame; fill(owner, row, index) shows the data `index` in it
--   rows:Set(count, height)       how many there are, each `height` high; those in sight are filled again
--   rows:Place(all)               the rows in sight where the pane says, after a scroll; with `all`, filled again
--   rows:Of(index)                the row that shows `index`, or nothing when it is not in sight
--   rows:Show(index)              scrolls until it is in sight
--   rows:Each(fn)                 fn(row, index) for those in sight
--   rows:Rest()                   all hidden
--   Kit.Rows.Next(count, from, by, free)   where the keyboard goes from `from`, `by` rows, among those free(index) says it can be on
-- All the rows are as high as each other. A row keeps its data while it is in sight, so a scroll of one row fills one.
local _, ns = ...
local Kit = ns.Kit
local Class = Kit.Class

local Rows = Class.New("Rows")
Kit.Rows = Rows

function Rows.New(owner, pane, make, fill)
	pane.virtual = true
	return Class.Object(Rows, { owner = owner, pane = pane, make = make, fill = fill, count = 0, height = 1, frames = {}, at = {} })
end

function Rows:Place(all)
	local pane, height = self.pane, self.height
	local high, offset = pane.high, pane:Offset()
	local slots = math.min(self.count, math.ceil(high / height) + 1)
	if slots ~= self.slots then all, self.slots = true, slots end
	local first = math.floor(offset / height) + 1
	local last = math.min(self.count, math.ceil((offset + high) / height))
	local seen = {}
	for index = first, last do
		local slot = (index - 1) % slots + 1
		local row = self.frames[slot]
		if not row then
			row = self.make(self.owner, pane.content)
			self.frames[slot] = row
		end
		seen[slot] = true
		row:SetSize(math.max(pane.content:GetWidth(), 1), height)
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", pane.content, "TOPLEFT", 0, -(index - 1) * height + offset)
		row:Show()
		if all or self.at[slot] ~= index then
			self.at[slot] = index
			self.fill(self.owner, row, index)
		end
	end
	for slot, row in ipairs(self.frames) do
		if not seen[slot] then
			self.at[slot] = nil
			row:Hide()
		end
	end
end

function Rows:Set(count, height)
	self.count, self.height = count, math.max(height, 1)
	self.pane:Length(count * self.height)
	self:Place(true)
end

function Rows:Of(index)
	for slot, at in pairs(self.at) do
		if at == index then return self.frames[slot] end
	end
end

function Rows:Show(index)
	self.pane:Reveal((index - 1) * self.height, index * self.height)
end

function Rows:Each(fn)
	for slot, row in ipairs(self.frames) do
		if self.at[slot] then fn(row, self.at[slot]) end
	end
end

function Rows:Rest()
	for slot, row in ipairs(self.frames) do
		self.at[slot] = nil
		row:Hide()
	end
	self.count, self.slots = 0, nil
end

function Rows.Next(count, from, by, free)
	if count < 1 then return nil end
	local step = by > 0 and 1 or -1
	local target = math.min(math.max(from + by, 1), count)
	for index = target, step > 0 and count or 1, step do
		if free(index) then return index end
	end
	for index = target - step, from + step, -step do
		if index >= 1 and index <= count and free(index) then return index end
	end
end
