-- The bubbles of a chart: each a disc half transparent with a ring of the ground around it, the smaller ones over the larger ones, and the shape
-- of its series in its middle when there is more than one to tell apart. Lua 5.1. GPL-3.0. Written for the kit. It is a part a chart holds, not a
-- component; the shapes are D.marks of ThemeData.lua. After ChartScatter.lua.
--
--   local bubbles = Kit.ChartBubbles.New(plot)    once, in `build`
--   bubbles:Draw(list)                            those of ChartScatter.Depths, in their order: { x, y, r, depth, token, mark, of }.
--                                                 `mark`: the shape in its middle, or nothing; `of`: the series it is of
--   bubbles:Fade(at)                              the opacity of each: at(of)
--   bubbles:Lit(one)                              a ring of the colour of the texts around the bubble `one`; nothing: none
--   bubbles:Rest()                                all of it away
--
-- The ring takes the drawing of a round thing nearest to its side, which follows the data: a circle at every side a bubble has, its line of
-- 1.4 to 2.25 points (docs/client-facts.md, G13).
-- A disc has no frame of its own: the order is that of the layers and sublevels of the plot, two for each depth (the disc, then its ring), so the
-- chart needs no more levels of frames than any other. MOST is how many depths there are: more bubbles lying on each other than that share the top.
local _, ns = ...
local Kit = ns.Kit
local D, Class, Theme, Head = Kit.ThemeData, Kit.Class, Kit.Theme, Kit.ChartHead
local take, rest = Head.Take, Head.Rest

local Bubbles = Class.New("ChartBubbles")
Kit.ChartBubbles = Bubbles

local RING = 1            -- the ground around a disc, on each side
local MARK = 8            -- the widest shape in the middle of a bubble
local ARTWORK = 16        -- the sublevels of the layer of the drawing, -8 to 7; then those of the layer over it, under the goals
Bubbles.MOST = 11

-- The layer and sublevel of the step `slot` of the order, from 1.
local function at(slot)
	if slot <= ARTWORK then return "ARTWORK", slot - 9 end
	return "OVERLAY", slot - ARTWORK - 9
end

function Bubbles.New(plot)
	return Class.Object(Bubbles, { plot = plot, discs = {}, rings = {}, marks = {}, of = {}, count = 0, marked = 0 })
end

local function piece(self, pool, i, slot, x, y, side)
	local plot = self.plot
	local layer, sublevel = at(slot)
	local one = take(pool, i, function() return plot:CreateTexture(nil, layer, nil, sublevel) end)
	one:SetDrawLayer(layer, sublevel)
	one:SetSize(side, side)
	one:ClearAllPoints()
	one:SetPoint("CENTER", plot, "BOTTOMLEFT", x, y)
	return one
end

-- The shape of a series is in the colour of the ground, to be read on the disc.
local function mark(self, i, one, side, opacity)
	local texture = piece(self, self.marks, i, 2 * one.depth, one.x, one.y, side)
	Theme.Mark(texture, one.mark, "surface-1", opacity)
	return texture
end

function Bubbles:Draw(list)
	local count, marked = 0, 0
	for i, one in ipairs(list) do
		count = i
		local side = 2 * one.r
		local disc = piece(self, self.discs, i, 2 * one.depth - 1, one.x, one.y, side)
		Theme.Shape(disc, "circle")
		Theme.Tint(disc, one.token, D.veils.bubble)
		local ring = piece(self, self.rings, i, 2 * one.depth, one.x, one.y, side + 2 * RING)
		Theme.Shape(ring, "ring2", "bubble", side + 2 * RING)
		Theme.Tint(ring, "surface-1", D.veils.bubble)
		local what = { one = one.of, token = one.token, disc = disc, ring = ring }
		if one.mark and side >= MARK + 2 * RING then
			marked = marked + 1
			what.mark, what.side, what.shape = mark(self, marked, one, math.min(MARK, D.marks[one.mark].side), 1), side, one.mark
		end
		self.of[i] = what
	end
	self.count, self.marked = count, marked
	rest(self.discs, count + 1)
	rest(self.rings, count + 1)
	rest(self.marks, marked + 1)
end

function Bubbles:Fade(part)
	for i = 1, self.count do
		local what = self.of[i]
		local strength = part(what.one)
		Theme.Tint(what.disc, what.token, D.veils.bubble * strength)
		Theme.Tint(what.ring, "surface-1", D.veils.bubble * strength)
		if what.mark then Theme.Mark(what.mark, what.shape, "surface-1", strength) end
	end
end

function Bubbles:Lit(one)
	local lit = self.lit
	if not one then
		if lit then lit:Hide() end
		return
	end
	if not lit then
		lit = self.plot:CreateTexture(nil, "OVERLAY", nil, 5)
		self.lit = lit
	end
	local side = 2 * one.r + 2 * RING + 2
	Theme.Shape(lit, "ring2", "bubble", side)
	Theme.Tint(lit, "text-1")
	lit:SetSize(side, side)
	lit:ClearAllPoints()
	lit:SetPoint("CENTER", self.plot, "BOTTOMLEFT", one.x, one.y)
	lit:Show()
end

function Bubbles:Rest()
	self.count, self.marked, self.of = 0, 0, {}
	rest(self.discs, 1)
	rest(self.rings, 1)
	rest(self.marks, 1)
	self:Lit(nil)
end
