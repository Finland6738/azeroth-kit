-- The areas of a chart of lines: what lies between the way of a line and another way, or an edge, cut into pieces with straight sides. Plain
-- numbers, but for Draw, which gives them to ChartFill.lua. Lua 5.1. GPL-3.0. Written for the kit, with the four cases of the drawing the owner
-- approved. After ChartPaths.lua.
--
-- A way is a list of { x, y } in the order of x, as ChartPaths.Way gives it; two points at one x are a step.
--
--   Kit.ChartAreas.Draw(fill, spec, drawn)         the areas of the series of `spec` (ChartLines.lua), on a ChartFill. drawn[i]: the `paths`
--                                                  of the series i, and `bases`, what each stands on in a pile
--   local pieces = Kit.ChartAreas.Between(way, base)   what lies between the two where both are: { x1, low1, high1, x2, low2, high2 } for each
--                                                  piece, from the left. Where they cross one piece ends and the next begins
--   local out = Kit.ChartAreas.Over(way, floor, up)    `way` where it is over `floor` (under it when `up` is false), and `floor` where it is not
--   local out = Kit.ChartAreas.Cut(way, from, to)      the part of a way from an x to another
--
-- As few pieces as the eye needs: those that go on straight are one, and there are never more than one for each point of the width. Where
-- there would be more, each piece is about two points wide, and takes the value nearest to the base: an area never goes over its line.
local _, ns = ...
local Kit = ns.Kit
local D, Theme = Kit.ThemeData, Kit.Theme

local Areas = {}
Kit.ChartAreas = Areas

local TINY = 1e-6    -- two x this near are one
local FLAT = 0.01    -- thinner than this there is nothing to fill
local NEAR = 0.05    -- how far in points a piece may be from what it takes the place of

-- --- two ways, side by side -------------------------------------------------------------------------------------------------

-- Each x of a way once, with the height it is reached at and the one it is left from: they differ at a step.
local function stops(way)
	local out = {}
	for _, one in ipairs(way) do
		local last = out[#out]
		if last and one.x - last.x <= TINY then
			last.out = one.y
		else
			out[#out + 1] = { x = one.x, into = one.y, out = one.y }
		end
	end
	return out
end

local function height(list, i, x)
	local a, b = list[i], list[i + 1]
	if x <= a.x + TINY then return a.out end
	if x >= b.x - TINY then return b.into end
	return a.out + (b.into - a.out) * (x - a.x) / (b.x - a.x)
end

-- { x, a, b } at each x where one of the two turns, as far as both go; two at one x where one of them has a step.
local function sections(way, base)
	local p, q, out = stops(way), stops(base), {}
	if #p < 2 or #q < 2 then return out end
	local from, to = math.max(p[1].x, q[1].x), math.min(p[#p].x, q[#q].x)
	if to - from <= TINY then return out end
	local i, j = 1, 1
	while p[i + 1].x <= from + TINY do i = i + 1 end
	while q[j + 1].x <= from + TINY do j = j + 1 end
	out[1] = { x = from, a = height(p, i, from), b = height(q, j, from) }
	while true do
		local x = math.min(p[i + 1].x, q[j + 1].x)
		local a, b = height(p, i, x), height(q, j, x)
		out[#out + 1] = { x = x, a = a, b = b }
		if x >= to - TINY then return out end
		if p[i + 1].x <= x + TINY then i = i + 1 end
		if q[j + 1].x <= x + TINY then j = j + 1 end
		local a2, b2 = height(p, i, x), height(q, j, x)
		if a2 ~= a or b2 ~= b then out[#out + 1] = { x = x, a = a2, b = b2 } end
	end
end

-- Where the two cross between two sections, when they do: x and height.
local function crossing(one, two)
	local d1, d2 = one.a - one.b, two.a - two.b
	if math.abs(d1) <= FLAT or math.abs(d2) <= FLAT or (d1 > 0) == (d2 > 0) then return end
	local t = d1 / (d1 - d2)
	return one.x + (two.x - one.x) * t, one.b + (two.b - one.b) * t
end

function Areas.Over(way, floor, up)
	local list, sign = sections(way, floor), up and 1 or -1
	local under = false
	for _, one in ipairs(list) do under = under or (one.a - one.b) * sign < -TINY end
	if not under then return way end
	local out = {}
	for i, one in ipairs(list) do
		local x, y
		if i > 1 and one.x - list[i - 1].x > TINY then x, y = crossing(list[i - 1], one) end
		if x then out[#out + 1] = { x = x, y = y } end
		out[#out + 1] = { x = one.x, y = (one.a - one.b) * sign >= 0 and one.a or one.b }
	end
	return out
end

function Areas.Cut(way, from, to)
	local list, out = stops(way), {}
	for i, one in ipairs(list) do
		local after = list[i + 1]
		if one.x < from - TINY then
			if after and after.x > from + TINY then out[1] = { x = from, y = height(list, i, from) } end
		elseif one.x <= to + TINY then
			if one.x > from + TINY and one.into ~= one.out then out[#out + 1] = { x = one.x, y = one.into } end
			out[#out + 1] = { x = one.x, y = one.out }
		end
		if after and one.x < to - TINY and after.x > to + TINY then out[#out + 1] = { x = to, y = height(list, i, to) } end
	end
	return out
end

-- --- the pieces -------------------------------------------------------------------------------------------------------------

-- Without the sections that lie on the straight line from one before them to one after: `least` and `most` are the slopes that still pass near
-- all that was left out.
local function fewer(list)
	local out, from = { list[1] }, list[1]
	local leastA, mostA, leastB, mostB = -math.huge, math.huge, -math.huge, math.huge
	for i = 2, #list do
		local one, after = list[i], list[i + 1]
		local dx = one.x - from.x
		local kept = not after or dx <= TINY or after.x - one.x <= TINY
		if not kept then
			leastA, mostA = math.max(leastA, (one.a - from.a - NEAR) / dx), math.min(mostA, (one.a - from.a + NEAR) / dx)
			leastB, mostB = math.max(leastB, (one.b - from.b - NEAR) / dx), math.min(mostB, (one.b - from.b + NEAR) / dx)
			local far = after.x - from.x
			local a, b = (after.a - from.a) / far, (after.b - from.b) / far
			kept = a < leastA or a > mostA or b < leastB or b > mostB
		end
		if kept then
			out[#out + 1], from = one, one
			leastA, mostA, leastB, mostB = -math.huge, math.huge, -math.huge, math.huge
		end
	end
	return out
end

-- `single`: where the two cross, only the larger of the two shapes.
local function piecesOf(list, single)
	local out = {}
	local function put(x1, a1, b1, x2, a2, b2)
		if x2 - x1 <= TINY then return end
		out[#out + 1] = { x1, math.min(a1, b1), math.max(a1, b1), x2, math.min(a2, b2), math.max(a2, b2) }
	end
	for i = 1, #list - 1 do
		local one, two = list[i], list[i + 1]
		local d1, d2 = math.abs(one.a - one.b), math.abs(two.a - two.b)
		if d1 > FLAT or d2 > FLAT then
			local x, y = nil, nil
			if two.x - one.x > TINY then x, y = crossing(one, two) end
			if not x then
				put(one.x, one.a, one.b, two.x, two.a, two.b)
			else
				if not single or d1 >= d2 then put(one.x, one.a, one.b, x, y, y) end
				if not single or d1 < d2 then put(x, y, y, two.x, two.a, two.b) end
			end
		end
	end
	return out
end

-- Pieces about two points wide in the place of thinner ones. At each edge between two of them stands what is sure in both: the lowest of the line
-- and the highest of the base, or the other way round; nothing where the line is on both sides of it.
local function gathered(list, width)
	local count = math.max(math.floor(width / 2), 1)
	local from, step, cells = list[1].x, width / count, {}
	local function see(i, a, b)
		local cell = cells[i]
		if not cell then
			cells[i] = { lowA = a, highA = a, lowB = b, highB = b }
			return
		end
		cell.lowA, cell.highA = math.min(cell.lowA, a), math.max(cell.highA, a)
		cell.lowB, cell.highB = math.min(cell.lowB, b), math.max(cell.highB, b)
	end
	local i = 1
	see(1, list[1].a, list[1].b)
	for n = 2, #list do
		local one, two = list[n - 1], list[n]
		while i < count and two.x > from + i * step do
			local t = (from + i * step - one.x) / (two.x - one.x)
			local a, b = one.a + (two.a - one.a) * t, one.b + (two.b - one.b) * t
			see(i, a, b)
			see(i + 1, a, b)
			i = i + 1
		end
		see(i, two.a, two.b)
	end
	local out = {}
	for edge = 0, count do
		local l, r = cells[edge] or cells[edge + 1], cells[edge + 1] or cells[edge]
		local lowA, highA = math.min(l.lowA, r.lowA), math.max(l.highA, r.highA)
		local lowB, highB = math.min(l.lowB, r.lowB), math.max(l.highB, r.highB)
		local a, b = lowA, highB
		if lowA < highB then a, b = highA, lowB end
		if lowA < highB and highA > lowB then
			a = (lowA + highA + lowB + highB) / 4
			b = a
		end
		out[edge + 1] = { x = from + edge * step, a = a, b = b }
	end
	return out, count == 1
end

function Areas.Between(way, base)
	local list = sections(way, base)
	if not list[1] then return {} end
	local width = list[#list].x - list[1].x
	if width < 1 then return {} end   -- the line, two points thick, covers it
	local out = piecesOf(fewer(list))
	if #out > width then out = piecesOf(gathered(list, width)) end
	return out
end

-- --- the areas of the series ------------------------------------------------------------------------------------------------

-- What the area of a line lies on: what is under it in its pile, the ways of the other line of its band, or an edge.
local function basesOf(spec, drawn, one, mine, r)
	if one.pile then return { mine.bases[r] } end
	if one.band then
		local out, other = {}, drawn[one.band]
		for n = 1, other and #other.runs or 0 do out[#out + 1] = other.paths[n] end
		return out
	end
	local way = mine.paths[r]
	local y = one.area == "top" and spec.high or one.area == "bottom" and 0 or spec.across(0)
	return { { { x = way[1].x, y = y }, { x = way[#way].x, y = y } } }
end

function Areas.Draw(fill, spec, drawn)
	local veils = D.veils
	fill:Begin()
	for i, one in ipairs(spec.series) do
		local mine = drawn[i]
		if mine and (one.pile or one.band or one.area) then
			local pieces = {}
			for r = 1, #mine.runs do
				if mine.paths[r] then
					for _, base in ipairs(basesOf(spec, drawn, one, mine, r)) do
						for _, piece in ipairs(Areas.Between(mine.paths[r], base)) do pieces[#pieces + 1] = piece end
					end
				end
			end
			local opacity, top, bottom = one.pile and veils.pile or veils.area, nil, nil
			if one.fade and not one.pile and Theme.Now("effects") then
				opacity = veils.areaStart
				for _, piece in ipairs(pieces) do
					top = math.max(top or piece[3], piece[3], piece[6])
					bottom = math.min(bottom or piece[2], piece[2], piece[5])
				end
			end
			for _, piece in ipairs(pieces) do fill:Put(one, one.token, opacity, piece, top, bottom) end
		end
	end
	fill:End()
end
