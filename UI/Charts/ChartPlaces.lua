-- Where the x of a chart of columns are: each with as much room as the others, or where its moment is; which of them are drawn together when
-- there is less room than their columns need; and a point of the drawing, for columns and for bars that lie. Lua 5.1. GPL-3.0. Written for the
-- kit. After ChartScale.lua.
--
--   Kit.ChartPlaces.Even(axis, columns, lying, length, apart)   the scale of places (ChartScale.lua) along `length`: the first at the left,
--                                                               or for bars that lie at the top. It says in axis.apart how far words are
--   Kit.ChartPlaces.Moments(columns, lying, length, apart)      that of time, with half the nearest two left at each end
--   local x, y = Kit.ChartPlaces.Screen(chart, a, c)            `a` along the x, from the left or from the top; `c` along the values.
--                                                               `chart`: { lying, geometry }
--   local groups, of, slot = Kit.ChartPlaces.Groups(chart, lanes, length, gap)
--       the x that are drawn together: { n, centre, columns = the indexes } for each; of[index] the group of that x; slot the room of one.
--       `chart`: { columns, along }; `lanes`: how many columns an x has side by side; `gap`: the points between two that touch
local _, ns = ...
local Kit = ns.Kit
local Scale = Kit.ChartScale

local Places = {}
Kit.ChartPlaces = Places

local WORD = 28                          -- the least room of a word under a column, before words are passed over

-- Each x has as much room as the others, in their order: the first at the left, or for bars that lie at the top.
function Places.Even(axis, columns, lying, length, apart)
	local n, index, ticks = #columns, {}, {}
	local slot = length / n
	-- the words at the left are all written: only every so many are given when a row is lower than a word
	local every = lying and math.max(math.ceil(apart / slot), 1) or 1
	for i, column in ipairs(columns) do
		index[column.x] = i
		if (i - 1) % every == 0 then ticks[#ticks + 1] = column end
	end
	if not lying then axis.apart = math.max(math.floor(slot), WORD) end
	return { ticks = ticks,
		Over = function(points)
			return function(x)
				local at = (index[x] - .5) * points / n
				return lying and points - at or at
			end
		end }
end

-- The same where the x is a moment, with half the nearest two of them left at each end.
function Places.Moments(columns, lying, length, apart)
	local first, last, pad = columns[1].x, columns[#columns].x, 0
	if #columns > 1 then
		local least = math.huge
		for i = 2, #columns do least = math.min(least, columns[i].x - columns[i - 1].x) end
		pad = least / 2
	end
	local scale = Scale.Time({ { x = first - pad }, { x = last + pad } }, length, apart)
	if lying then
		local over = scale.Over
		scale.Over = function(points)
			local at = over(points)
			return function(x) return points - at(x) end
		end
	end
	return scale
end

-- `a` along the x, from the left or from the top; `c` along the values. They are x and y of the plot, changed over for bars that lie.
function Places.Screen(kit, a, c)
	if kit.lying then return c, kit.geometry.tall - a end
	return a, c
end

-- The x drawn together: one for each, or what is near when an x has less room than its columns.
function Places.Groups(kit, lanes, length, gap)
	local at, slot = {}, length
	for i, column in ipairs(kit.columns) do
		at[i] = kit.along(column.x)
		if i > 1 then slot = math.min(slot, at[i] - at[i - 1]) end
	end
	local k = math.max(lanes, 1)
	local need = k + (k - 1) * gap + 1
	local groups, of = {}, {}
	local near = #kit.columns > 1 and slot < need - .01
	if near then slot = need end
	local bucket
	for i = 1, #kit.columns do
		local one = near and math.floor(at[i] / need) or i
		if one ~= bucket then
			bucket = one
			groups[#groups + 1] = { n = #groups + 1, centre = near and (one + .5) * need or at[i], columns = {} }
		end
		local group = groups[#groups]
		group.columns[#group.columns + 1] = i
		of[i] = group
	end
	return groups, of, slot
end
