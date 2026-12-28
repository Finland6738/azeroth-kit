-- The base of the components: rows of which only those in sight are made (the object pool of ADR 0006), for a list and a table. Lua 5.1.
-- GPL-3.0. Written for the kit; that the rows are used again, and that the place stays when the data are given again, come from the lists
-- and tables of Azeroth Accord and Azeroth Unspoken, same owner, GPL-3.0. After Scroll.lua.
--
--   local rows = Kit.Rows.New(owner, pane, make, fill)   in a pane of Kit.Scroll, which it makes virtual. make(owner, parent) gives a row,
--                                                        a frame; fill(owner, row, index) shows the data `index` in it
--   rows:Set(count, height, heights)   how many there are, each `height` high; those in sight are filled again. When they are not all alike,
--                                 `heights` is the list of them, none under `height` (a line of a menu with a note)
--   rows:Place(all)               the rows in sight where the pane says, after a scroll; with `all`, filled again
--   rows:Of(index)                the row that shows `index`, or nothing when it is not in sight
--   rows:Show(index)              scrolls until it is in sight
--   rows:Each(fn)                 fn(row, index) for those in sight
--   rows:Rest()                   all hidden
--   Kit.Rows.Next(count, from, by, free)   where the keyboard goes from `from`, `by` rows, among those free(index) says it can be on
-- A row keeps its data while it is in sight, so a scroll of one row fills one.
local _, ns = ...
local Kit = ns.Kit
local Class = Kit.Class

local Rows = Class.New("Rows")
Kit.Rows = Rows

function Rows.New(owner, pane, make, fill)
	pane.virtual = true
	return Class.Object(Rows, { owner = owner, pane = pane, make = make, fill = fill, count = 0, height = 1, frames = {}, at = {} })
end

-- How far the top of the row `index` is from the first one.
function Rows:Top(index) return self.tops and self.tops[index] or (index - 1) * self.height end

-- The row that lies `points` under the top of the first one.
local function at(self, points)
	if not self.tops then return math.floor(points / self.height) + 1 end
	local low, high = 1, self.count
	while low < high do
		local middle = math.ceil((low + high) / 2)
		if self.tops[middle] <= points then low = middle else high = middle - 1 end
	end
	return low
end

function Rows:Place(all)
	local pane, height = self.pane, self.height
	local high, offset = pane.high, pane:Offset()
	local slots = math.min(self.count, math.ceil(high / height) + 1)
	if slots ~= self.slots then all, self.slots = true, slots end
	local first = at(self, offset)
	local seen = {}
	for index = first, self.count do
		local top = self:Top(index)
		if top >= offset + high then break end
		local slot = (index - 1) % slots + 1
		local row = self.frames[slot]
		if not row then
			row = self.make(self.owner, pane.content)
			self.frames[slot] = row
		end
		seen[slot] = true
		row:SetSize(math.max(pane.content:GetWidth(), 1), self:Top(index + 1) - top)
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", pane.content, "TOPLEFT", 0, offset - top)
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

function Rows:Set(count, height, heights)
	self.count, self.height, self.tops = count, math.max(height, 1), nil
	if heights then
		local tops = { 0 }
		for i = 1, count do tops[i + 1] = tops[i] + heights[i] end
		self.tops = tops
	end
	self.pane:Length(self:Top(count + 1))
	self:Place(true)
end

function Rows:Of(index)
	for slot, at in pairs(self.at) do
		if at == index then return self.frames[slot] end
	end
end

function Rows:Show(index)
	self.pane:Reveal(self:Top(index), self:Top(index + 1))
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
	self.count, self.slots, self.tops = 0, nil, nil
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
