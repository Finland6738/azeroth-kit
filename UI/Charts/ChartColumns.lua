-- The columns of a chart, standing or lying: rectangles with their end round where it is asked, and how they grow at the entry. Lua 5.1.
-- GPL-3.0. Written for the kit. It is a part a chart holds, not a component. After ChartGround.lua.
--
--   local columns = Kit.ChartColumns.New(plot)     once, in `build`
--   columns:Begin()                                at each drawing, before the first Put
--   local bar = columns:Put(x, y, wide, tall, token, upright, low, high)
--                                                  one rectangle of the plot, from its lower left corner. `upright`: a column, else a bar that
--                                                  lies; `low`, `high`: round at the end of the lower values (under, or left) or of the higher.
--                                                  The chart writes on the bar what it needs: `series`, `base`, the line it grows from, and `down`
--   columns:End()                                  those of before that were not put again are taken away
--   columns:Fade(at)                               the opacity of each bar: at(bar)
--   columns:Enter(after)                           each grows from its base, `after(bar)` seconds from now (Motion.Grow)
--   columns:Clear()                                all of it away
--
-- A round end is the rectangle shortened, with two quarters of a disc and the piece between them: nothing lies on anything, so a faint column
-- is faint evenly, and a thin one stays clean (a picture cut in nine is drawn smaller than its place asks, G13 of docs/client-facts.md). The
-- radius is that of a `column` of the theme, at most half the width and no more than the column is long.
local _, ns = ...
-- This list may be in a folder of its own, with its own ns: it takes only the core of its version (ADR 0001, point 16).
if not (ns.Kit and ns.Kit.version == "1.1.0") then
	local found = not ns.Kit and "no core" or "the core of " .. tostring(ns.Kit.version or "an older kit")
	local function refuse() error("AzerothKit: this family is of 1.1.0 and this folder has " .. found
		.. " in ns.Kit. Set ns.Kit to the Kit of the core before its lists, with every external of the kit at one tag (ADR 0001, point 16)", 0) end
	ns.Kit = setmetatable({}, { __index = refuse, __newindex = refuse })
end
ns.Kit.Family("Charts", ns)
local Kit = ns.Kit
local Class, Motion, Theme = Kit.Class, Kit.Motion, Kit.Theme
local Ground = Kit.ChartGround

local Columns = Class.New("ChartColumns")
Kit.ChartColumns = Columns
Columns.GAP = 2   -- of ground between two fills that touch

-- the quarter of the disc each corner takes: left, right, top, bottom of the picture
local CORNERS = { topLeft = { 0, .5, 0, .5 }, topRight = { .5, 1, 0, .5 }, bottomLeft = { 0, .5, .5, 1 }, bottomRight = { .5, 1, .5, 1 } }
local LEAST = 2   -- under this radius a corner is not seen: it is left square

function Columns.New(plot)
	return Class.Object(Columns, { plot = plot, bars = {}, count = 0, rects = {}, corners = {}, usedRects = 0, usedCorners = 0 })
end

function Columns:Begin()
	self.count, self.usedRects, self.usedCorners = 0, 0, 0
end

local function place(self, texture, bar, x, y, wide, tall)
	texture:SetSize(wide, tall)
	texture:ClearAllPoints()
	texture:SetPoint("BOTTOMLEFT", self.plot, "BOTTOMLEFT", x, y)
	local pieces = bar.pieces
	bar.n = bar.n + 1
	local one = pieces[bar.n] or {}
	pieces[bar.n] = one
	one.texture, one.x, one.y, one.wide, one.tall = texture, x, y, wide, tall
end

local function rect(self, bar, x, y, wide, tall)
	if wide <= 0 or tall <= 0 then return end
	local plot = self.plot
	self.usedRects = self.usedRects + 1
	local texture = Ground.Take(self.rects, self.usedRects, function() return plot:CreateTexture(nil, "ARTWORK") end)
	Theme.Fill(texture, bar.token)
	place(self, texture, bar, x, y, wide, tall)
	bar.pieces[bar.n].corner = false
end

local function corner(self, bar, which, x, y, radius)
	local plot = self.plot
	self.usedCorners = self.usedCorners + 1
	local texture = Ground.Take(self.corners, self.usedCorners, function()
		local made = plot:CreateTexture(nil, "ARTWORK")
		Theme.Shape(made, "circle")
		return made
	end)
	Theme.Tint(texture, bar.token)
	texture:SetTexCoord(unpack(CORNERS[which]))
	place(self, texture, bar, x, y, radius, radius)
	bar.pieces[bar.n].corner = true
end

local function whole(value) return math.floor(value + .5) end

function Columns:Put(x, y, wide, tall, token, upright, low, high)
	-- on whole points, or two pieces that touch would show a hair between them
	local right, top = whole(x + wide), whole(y + tall)
	x, y = whole(x), whole(y)
	wide, tall = math.max(right - x, 1), math.max(top - y, 1)
	self.count = self.count + 1
	local bar = self.bars[self.count] or { pieces = {} }
	self.bars[self.count] = bar
	bar.x, bar.y, bar.wide, bar.tall, bar.token, bar.upright, bar.n = x, y, wide, tall, token, upright, 0

	local thick, long = upright and wide or tall, upright and tall or wide
	local ends = (low and 1 or 0) + (high and 1 or 0)
	local radius = 0
	if ends > 0 then
		radius = math.floor(math.min(Theme.Radius("column", thick), thick / 2, long / ends))
		if radius < LEAST then radius = 0 end
	end
	local under, over = low and radius or 0, high and radius or 0
	if upright then
		rect(self, bar, x, y + under, wide, tall - under - over)
		if over > 0 then
			local at = y + tall - radius
			rect(self, bar, x + radius, at, wide - 2 * radius, radius)
			corner(self, bar, "topLeft", x, at, radius)
			corner(self, bar, "topRight", x + wide - radius, at, radius)
		end
		if under > 0 then
			rect(self, bar, x + radius, y, wide - 2 * radius, radius)
			corner(self, bar, "bottomLeft", x, y, radius)
			corner(self, bar, "bottomRight", x + wide - radius, y, radius)
		end
	else
		rect(self, bar, x + under, y, wide - under - over, tall)
		if over > 0 then
			local at = x + wide - radius
			rect(self, bar, at, y + radius, radius, tall - 2 * radius)
			corner(self, bar, "topRight", at, y + tall - radius, radius)
			corner(self, bar, "bottomRight", at, y, radius)
		end
		if under > 0 then
			rect(self, bar, x, y + radius, radius, tall - 2 * radius)
			corner(self, bar, "topLeft", x, y + tall - radius, radius)
			corner(self, bar, "bottomLeft", x, y, radius)
		end
	end
	for i = #bar.pieces, bar.n + 1, -1 do bar.pieces[i] = nil end
	return bar
end

-- What moved a piece that is not seen any more ends with it.
local function rest(pool, from)
	for i = from, #pool do Motion.Finish(pool[i]) end
	Ground.Rest(pool, from)
end

function Columns:End()
	rest(self.rects, self.usedRects + 1)
	rest(self.corners, self.usedCorners + 1)
	for i = #self.bars, self.count + 1, -1 do self.bars[i] = nil end
end

function Columns:Fade(at)
	for i = 1, self.count do
		local bar = self.bars[i]
		local opacity = at(bar)
		for _, piece in ipairs(bar.pieces) do
			if piece.corner then
				Theme.Tint(piece.texture, bar.token, opacity)
			else
				Theme.Fill(piece.texture, bar.token, opacity)
			end
		end
	end
end

-- A column grows upwards from its base, one that goes under zero downwards, and a bar that lies to its side.
function Columns:Enter(after)
	for i = 1, self.count do
		local bar = self.bars[i]
		local delay, base = after(bar), bar.base
		for _, piece in ipairs(bar.pieces) do
			local point, x, y = bar.down and "TOP" or "BOTTOM", 0, base - (bar.down and piece.y + piece.tall or piece.y)
			if not bar.upright then
				point, x, y = bar.down and "RIGHT" or "LEFT", base - (bar.down and piece.x + piece.wide or piece.x), 0
			end
			Motion.Grow(piece.texture, point, x, y, delay)
		end
	end
end

function Columns:Clear()
	self:Begin()
	self:End()
end
