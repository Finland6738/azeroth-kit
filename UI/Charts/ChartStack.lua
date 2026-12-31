-- The lines of a chart that stand one on the other (`stacked` of a LineChart): where each point is, what each line stands on, and what goes on
-- the scale. The piles are those of ChartPiles.lua, as in a chart of columns: what is over zero goes up and what is under goes down, apart;
-- `group` names a pile; a series with `line = true` stands in none. Plain numbers. Lua 5.1. GPL-3.0. Written for the kit. After ChartAreas.lua and
-- ChartPiles.lua.
--
--   Kit.ChartStack.Options(options)              the options the scale of the values asks: those of columns when it is stacked
--   Kit.ChartStack.Range(kit, visible, gone, goals)     the range of what is drawn. `kit`: { options, series, columns } of the chart
--   local drawn, lanes = Kit.ChartStack.Series(kit, gone)
--                             the series as they are drawn. One in a pile is a copy with `pile`, its `place` there, and a point for each x of the
--                             chart: { x, y = the height of its line, value, from = what it stands on, side = "up" or "down" }, a hole with no `y`
--   local value, at = Kit.ChartStack.At(kit, i, index)  the value of the series i at the column `index`, and the value where its point is
--   local way, base = Kit.ChartStack.Way(one, run, spec)     the way of a run of a series in a pile, and that of what it stands on
--
-- **Two borders never cross because of the curve.** Each border, the sum of a series and of those under it, is a curve through its own sums,
-- which never leaves the two it joins; where it would go under the border before it, it follows that one. The way of a line is its
-- border, and that is also what the next series stands on: the same numbers, so nothing is between them.
--
-- An x where a series has no value is a hole for it, also when it has no point there: the others stand on what is left, as columns do. Between
-- an x where a series is over zero and one where it is under, it goes straight from its place in one side of the pile to that in the other.
local _, ns = ...
local Kit = ns.Kit
local Data, Paths, Areas, Piles = Kit.ChartData, Kit.ChartPaths, Kit.ChartAreas, Kit.ChartPiles

local Stack = {}
Kit.ChartStack = Stack

local TINY = 1e-6

function Stack.Options(options) return options.stacked and Piles.Held(options) or options end

function Stack.Range(kit, visible, gone, goals)
	if kit.options.stacked then return Piles.Values(kit, gone, true, nil, goals) end
	return Data.Range(visible, goals)
end

-- --- the points -------------------------------------------------------------------------------------------------------------

-- A zero has no side of its own: it is where the value before it is, else the one after it, or a line under zero would jump up to touch it.
local function sides(points, levels, n)
	local side
	local function settle(from, to, step)
		side = nil
		for c = from, to, step do
			local point = points[c]
			if not point.y then
				side = nil
			elseif point.side then
				side = point.side
			elseif side then
				point.side = side
				if side == "down" then point.from, point.y = levels[c].down[n], levels[c].down[n] end
			end
		end
	end
	settle(1, #points, 1)
	settle(#points, 1, -1)
	for _, point in ipairs(points) do
		if point.y and not point.side then point.side = "up" end
	end
end

function Stack.Series(kit, gone)
	if not kit.options.stacked then return kit.series, {} end
	local out, lanes = {}, Piles.Lanes(kit.series, gone, true)
	for i, one in ipairs(kit.series) do out[i] = one end
	for _, lane in ipairs(lanes) do
		-- levels[c].up[n]: how high the pile goes at the column c with the first n of its series
		local pile = { count = #lane, levels = {}, under = false }
		for n, i in ipairs(lane) do
			local copy = {}
			for key, value in pairs(kit.series[i]) do copy[key] = value end
			copy.points, copy.pile, copy.place = {}, pile, n
			out[i] = copy
		end
		for c, column in ipairs(kit.columns) do
			local parts, next, level = Piles.Pile(column, lane, true), 1, { x = column.x, up = { [0] = 0 }, down = { [0] = 0 } }
			pile.levels[c] = level
			for n, i in ipairs(lane) do
				local part, point = parts[next], { x = column.x, text = column.text, n = c }
				level.up[n], level.down[n] = level.up[n - 1], level.down[n - 1]
				if part and part.i == i then
					next = next + 1
					point.value, point.from, point.y = part.value, part.from, part.to
					if part.value > 0 then point.side = "up" elseif part.value < 0 then point.side = "down" end
					if part.value >= 0 then level.up[n] = part.to else level.down[n], pile.under = part.to, true end
				end
				out[i].points[c] = point
			end
		end
		for n, i in ipairs(lane) do sides(out[i].points, pile.levels, n) end
	end
	return out, lanes
end

function Stack.At(kit, i, index)
	local one = kit.drawn[i]
	if one.pile then
		local point = one.points[index]
		return point.value, point.y
	end
	local value = kit.columns[index].values[i]
	return value, value
end

-- --- the ways ---------------------------------------------------------------------------------------------------------------

-- The borders of a pile, for one drawing: borders.up[n] is over the first n series, borders.up[0] the line of zero.
local function bordersOf(pile, spec)
	if pile.drawing == spec then return pile.borders end
	local levels, zero = pile.levels, spec.across(0)
	local flat = { { x = spec.along(levels[1].x), y = zero }, { x = spec.along(levels[#levels].x), y = zero } }
	local out = { up = { [0] = flat }, down = { [0] = flat } }
	for side, list in pairs(out) do
		for n = 1, pile.count do
			if side == "down" and not pile.under then
				list[n] = flat
			else
				local run = {}
				for c, level in ipairs(levels) do run[c] = { x = spec.along(level.x), y = spec.across(level[side][n]) } end
				if #run > spec.length then run = Paths.Thinned(run) end
				list[n] = Areas.Over(Paths.Way(run, spec.curve), list[n - 1], side == "up")
			end
		end
	end
	pile.drawing, pile.borders = spec, out
	return out
end

local function append(way, more)
	local last, first = way[#way], more[1]
	local same = last and first and math.abs(last.x - first.x) <= TINY and math.abs(last.y - first.y) <= TINY
	for i = same and 2 or 1, #more do way[#way + 1] = { x = more[i].x, y = more[i].y } end
end

function Stack.Way(one, run, spec)
	local borders, n = bordersOf(one.pile, spec), one.place
	local way, base = {}, {}
	local k = 1
	while k < #run do
		local a, last = run[k], k + 1
		if run[last].side == a.side then
			while run[last + 1] and run[last + 1].side == a.side do last = last + 1 end
			append(way, Areas.Cut(borders[a.side][n], a.x, run[last].x))
			append(base, Areas.Cut(borders[a.side][n - 1], a.x, run[last].x))
		else
			local b = run[last]
			append(way, Paths.Way({ a, b }, spec.curve))
			append(base, Paths.Way({ { x = a.x, y = a.from }, { x = b.x, y = b.from } }, spec.curve))
		end
		k = last
	end
	-- which two points of the run each piece lies between, as ChartPaths.Way says it
	k = 1
	for i = 2, #way do
		while k < #run - 1 and run[k + 1].x < way[i].x - TINY do k = k + 1 end
		way[i].k = k
	end
	return way, base
end
