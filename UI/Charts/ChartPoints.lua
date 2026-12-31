-- The shapes on the points of a line, which tell series apart without colour, each with the ground of the chart around it. Lua 5.1. GPL-3.0.
-- Written for the kit. It is a part a chart holds, not a component; the shapes are D.marks of ThemeData.lua. After ChartLines.lua, whose
-- marks it places.
--
--   local points = Kit.ChartPoints.New(parent, anchor, sublevel)   once: the shapes are made on `parent` and placed on the plot `anchor`, at
--                                                     `sublevel` of the layer over the lines; their ground is one under it
--   points:Begin()                                    at each drawing, before the first Put
--   points:Put(one, x, y, token, ringed)              a point of the series `one` at (x, y) of the plot, in the colour of `token`: its shape,
--                                                     a circle when it has none; `ringed` false leaves out the ground around it
--   points:End()                                      those of before that were not put again are taken away
--   points:Fade(at)                                   the opacity of each: at(one)
--   points:Rest()                                     all of it away
--   Kit.ChartPoints.Pointed(pool, i, plot, x, y, one, token, sublevel)   the mark under the pointer on a point of the series `one`: its
--                                                     shape, else a circle
--   Kit.ChartPoints.Spaced(run)                       of the points { x, y } of a run, those with room for a shape: the first, then each as
--                                                     far from the one before as APART, and always the last
local _, ns = ...
local Kit = ns.Kit
local D, Class, Theme = Kit.ThemeData, Kit.Class, Kit.Theme
local Ground, Lines = Kit.ChartGround, Kit.ChartLines

local Points = Class.New("ChartPoints")
Kit.ChartPoints = Points

local APART = 16   -- from a shape to the next along the line
local RING = 2     -- the ground around it, one point on each side
Points.APART = APART

function Points.New(parent, anchor, sublevel)
	return Class.Object(Points, { parent = parent, anchor = anchor, sublevel = sublevel, marks = {}, rings = {}, of = {}, tokens = {},
		count = 0, ringed = 0 })
end

function Points.Pointed(pool, i, plot, x, y, one, token, sublevel)
	local side = one.point and D.marks[one.point].side or Lines.MARK
	return Lines.Mark(pool, i, plot, x, y, side, token, sublevel, one.point)
end

function Points:Begin() self.count, self.ringed = 0, 0 end

function Points:Put(one, x, y, token, ringed)
	local shape = one.point or "circle"
	local side = D.marks[shape].side
	if ringed ~= false then
		self.ringed = self.ringed + 1
		Lines.Mark(self.rings, self.ringed, self.anchor, x, y, side + RING, "surface-1", self.sublevel - 1, shape, 1, self.parent)
	end
	self.count = self.count + 1
	Lines.Mark(self.marks, self.count, self.anchor, x, y, side, token, self.sublevel, shape, 1, self.parent)
	self.of[self.count], self.tokens[self.count] = one, token
end

function Points:End()
	Ground.Rest(self.rings, self.ringed + 1)
	Ground.Rest(self.marks, self.count + 1)
end

function Points:Fade(at)
	for i = 1, self.count do
		local one = self.of[i]
		Theme.Tint(self.marks[i], self.tokens[i], at(one))
	end
end

function Points:Rest()
	self:Begin()
	self:End()
end

function Points.Spaced(run)
	local out, last = {}, nil
	for _, one in ipairs(run) do
		if not last or math.abs(one.x - last.x) >= APART then
			out[#out + 1], last = one, one
		end
	end
	local final = run[#run]
	if last ~= final then
		-- the last takes the place of the one too near to it, but never that of the first
		if #out > 1 then out[#out] = final else out[#out + 1] = final end
	end
	return out
end
