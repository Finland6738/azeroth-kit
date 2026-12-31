-- The numbers of a chart of points: its points, how large each bubble is, which lie over which, what is under the pointer and where the four
-- zones are. Plain tables, nothing on the screen. Lua 5.1. GPL-3.0. Written for the kit. After ChartData.lua.
--
--   Kit.ChartScatter.Points(list)               the points of a series, { x, y, size, text, id, n }: n is its place in the list. A point without
--                                               a value in x or in y, or with one the game hides, is left out: it has no place
--   Kit.ChartScatter.Top(series)                the greatest size there is, or nothing: that of every series, also a hidden one, so that hiding
--                                               one makes no other grow
--   Kit.ChartScatter.Radius(size, top, least, most)   the radius of a bubble: its AREA follows its size, and it is held between the two. Nothing
--                                               for a size of zero, under zero, or none: no bubble
--   Kit.ChartScatter.Depths(bubbles, most)      gives each bubble { x, y, r } its `depth`, so that of two that lie on each other the smaller has a
--                                               greater one. `bubbles` comes out in the order they are drawn: the larger first
--   Kit.ChartScatter.Find(dots, x, y)           the dot { x, y, r } at (x, y): of those within REACH, or within its own radius when it is
--                                               greater, the one with the smallest radius, then the nearest. Gives it and all at its place
--   Kit.ChartScatter.Zones(at, scale, wide, tall)   the four rectangles of the zones, { x, y, wide, tall, right, top, dark } from the lower left
--                                               corner; `at`: { x, y } of values, `scale`: { x = scale, y = scale, atX, atY }, the two places. A
--                                               parting out of its scale leaves only the side it is on; a zone with no width or height is not there
local _, ns = ...
local Kit = ns.Kit
local Client, Data = Kit.Client, Kit.ChartData
local number = Data.Number

local Scatter = {}
Kit.ChartScatter = Scatter

Scatter.REACH = 12        -- a point is pointed at from this far
local SAME = 0.5          -- two points this near are at one place

local function isTable(value) return not Client.IsSecret(value) and type(value) == "table" end

local function key(id)
	if not Client.IsSecret(id) and (type(id) == "string" or type(id) == "number") then return id end
end

function Scatter.Points(list)
	local out, last = {}, 0
	if not isTable(list) then return out end
	for place in pairs(list) do
		if type(place) == "number" and place >= 1 and place == math.floor(place) then last = math.max(last, place) end
	end
	for i = 1, last do
		local one = list[i]
		if isTable(one) then
			local x, y = number(one.x), number(one.y)
			if x and y then out[#out + 1] = { x = x, y = y, size = number(one.size), text = one.text, id = key(one.id), n = i } end
		end
	end
	return out
end

function Scatter.Top(series)
	local top
	for _, one in ipairs(series) do
		for _, point in ipairs(one.points) do
			local size = point.size
			if size and size > 0 and (not top or size > top) then top = size end
		end
	end
	return top
end

function Scatter.Radius(size, top, least, most)
	if not (size and top) or size <= 0 then return end
	-- the roots first: a ratio of a tiny size to a huge one is under the smallest number, and its root is not
	local r = most * math.sqrt(size) / math.sqrt(top)
	return math.min(math.max(r, least), most)
end

-- The larger first; of two alike, by series and then by place, so that the order is always the same.
local function larger(a, b)
	if a.r ~= b.r then return a.r > b.r end
	if a.series ~= b.series then return a.series < b.series end
	return a.n < b.n
end

function Scatter.Depths(bubbles, most)
	table.sort(bubbles, larger)
	for i, one in ipairs(bubbles) do
		local depth = 1
		for j = 1, i - 1 do
			local other = bubbles[j]
			if other.depth >= depth then
				local dx, dy, reach = one.x - other.x, one.y - other.y, one.r + other.r + 1
				if dx * dx + dy * dy < reach * reach then depth = other.depth + 1 end
			end
		end
		one.depth = math.min(depth, most)
	end
	return bubbles
end

function Scatter.Find(dots, x, y)
	local best, bestFar, bestSize
	local reach = Scatter.REACH
	for i = 1, #dots do
		local one = dots[i]
		local dx, dy = one.x - x, one.y - y
		local far = dx * dx + dy * dy
		local size = one.r or 0
		local within = math.max(size, reach)
		if far <= within * within then
			if not best or size < bestSize or size == bestSize and far < bestFar then best, bestFar, bestSize = one, far, size end
		end
	end
	if not best then return end
	local all = {}
	for i = 1, #dots do
		local one = dots[i]
		if math.abs(one.x - best.x) <= SAME and math.abs(one.y - best.y) <= SAME then all[#all + 1] = one end
	end
	return best, all
end

-- Where a parting is, along a side of `length`; before the low end of its scale it is at the start, past the high one at the end.
local function parting(value, scale, place, length)
	if value < scale.low then return 0 end
	if value > scale.high then return length end
	return place(value)
end

function Scatter.Zones(at, scale, wide, tall)
	local x, y = number(at.x), number(at.y)
	if not (x and y) then return {} end
	local px, py = parting(x, scale.x, scale.atX, wide), parting(y, scale.y, scale.atY, tall)
	local out = {}
	for _, one in ipairs({ { false, true }, { true, true }, { false, false }, { true, false } }) do
		local right, top = one[1], one[2]
		local zx, zy = right and px or 0, top and py or 0
		local zw, zh = right and wide - px or px, top and tall - py or py
		if zw >= 1 and zh >= 1 then
			out[#out + 1] = { x = zx, y = zy, wide = zw, tall = zh, right = right, top = top, dark = right == top }
		end
	end
	return out
end
