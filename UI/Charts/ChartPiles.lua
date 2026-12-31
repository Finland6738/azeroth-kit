-- What a chart of columns piles up: the places side by side of one x, the parts of each pile and how far they go, what goes on the scale of the
-- values, and what is drawn when the columns of some x are drawn as one. Plain numbers, nothing on the screen. Lua 5.1. GPL-3.0. Written for
-- the kit. After ChartData.lua.
--
--   local lanes = Kit.ChartPiles.Lanes(series, gone, stacked)    the places side by side at one x, each the list of the series that stand in it
--   local pile = Kit.ChartPiles.Pile(column, lane, stacked, range)
--                             one pile at one x: { i = series, from, to, value } for each part, how high (`up`) and low (`down`) it goes,
--                             and `whole`: all of it is known
--   Kit.ChartPiles.Gathered(columns, group, lane, stacked, range)   the same for the x of `group` drawn as one: what goes furthest
--   Kit.ChartPiles.Values(chart, gone, stacked, range, goals)    every value that is drawn or goes on the scale, { least, most, above }, or
--                                                                nothing when the series have none. `chart`: { series, columns }
--   Kit.ChartPiles.Total(options, column, lanes)   the line of the total for the tooltip: only with one pile of more than one part, all of it
--                                                known, and when the addon has the word for it
--   Kit.ChartPiles.Held(options, range)                          the options of the scale of the values: its held ends never leave zero out
--
-- What the game hides, and what is not a number, is a hole, left out by ChartData: a pile with one is not whole, and nothing says its total.
local _, ns = ...
local Kit = ns.Kit
local Settings = Kit.Settings
local Data, Scale = Kit.ChartData, Kit.ChartScale
local number = Data.Number

local Piles = {}
Kit.ChartPiles = Piles

-- The places side by side at one x, each the list of the series that stand in it.
function Piles.Lanes(series, gone, stacked)
	local lanes, byKey = {}, {}
	for i, one in ipairs(series) do
		if not one.line and not gone[i] then
			local key = i
			if stacked then
				key = one.group
				if key == nil then key = false end
			end
			local lane = byKey[key]
			if not lane then
				lane = {}
				byKey[key] = lane
				lanes[#lanes + 1] = lane
			end
			lane[#lane + 1] = i
		end
	end
	return lanes
end

-- One pile at one x: { i = series, from, to, value } for each part, how high (`up`) and low (`down`) it goes, and whether all of it is known.
function Piles.Pile(column, lane, stacked, range)
	local out = { up = 0, down = 0, whole = true }
	for _, i in ipairs(lane) do
		local value = column.values[i]
		if value == nil then
			out.whole = false
		elseif range then
			out[#out + 1] = { i = i, from = value, to = column.ends[i], value = value }
		else
			local from = 0
			if stacked then from = value >= 0 and out.up or out.down end
			local to = from + value
			out[#out + 1] = { i = i, from = from, to = to, value = value }
			if value >= 0 then out.up = to else out.down = to end
		end
	end
	return out
end

-- The pile of a lane for some x drawn as one: what goes furthest.
function Piles.Gathered(columns, group, lane, stacked, range)
	if #group.columns == 1 then return Piles.Pile(columns[group.columns[1]], lane, stacked, range) end
	local out = { up = 0, down = 0, whole = false }
	local up, down, low, high
	for _, at in ipairs(group.columns) do
		local pile = Piles.Pile(columns[at], lane, stacked, range)
		if range then
			local part = pile[1]
			if part then
				low = math.min(low or part.from, part.from, part.to)
				high = math.max(high or part.to, part.from, part.to)
			end
		else
			if pile.up > (up and up.up or 0) or not up and pile[1] then up = pile end
			if pile.down < (down and down.down or 0) then down = pile end
		end
	end
	if range then
		if low then out[1] = { i = lane[1], from = low, to = high, value = low } end
		return out
	end
	for _, part in ipairs(up or out) do
		if part.value >= 0 then out[#out + 1] = part end
	end
	for _, part in ipairs(down or {}) do
		if part.value < 0 then out[#out + 1] = part end
	end
	out.up, out.down = up and up.up or 0, down and down.down or 0
	return out
end

-- Every value that is drawn or goes on the scale: { least, most, above }, nothing when the series have none. Columns hold zero.
function Piles.Values(kit, gone, stacked, range, goals)
	local out = {}
	for i, one in ipairs(kit.series) do
		if one.line and not gone[i] then
			for _, point in ipairs(one.points) do
				if point.y then Data.Widen(out, point.y) end
			end
		end
	end
	local lanes = Piles.Lanes(kit.series, gone, stacked)
	for _, column in ipairs(kit.columns) do
		for _, lane in ipairs(lanes) do
			for _, part in ipairs(Piles.Pile(column, lane, stacked, range)) do Data.Widen(Data.Widen(out, part.from), part.to) end
		end
	end
	if not out.least then return end
	if not range then Data.Widen(out, 0) end
	for _, goal in ipairs(goals) do Data.Widen(out, goal.value) end
	return out
end

function Piles.Total(options, column, lanes)
	if #lanes ~= 1 then return end
	local pile, word = Piles.Pile(column, lanes[1], true), Settings.Text("KIT_TOTAL")
	if pile.whole and #pile > 1 and Data.Shown(word) then return word .. ": " .. Scale.Words(options, pile.up + pile.down) end
end

-- The options of the scale of the values: the ends a chart of columns is held at never leave zero out.
function Piles.Held(options, range)
	local out = {}
	for _, name in ipairs({ "format", "scale", "step", "lines", "min", "max", "atLeast", "atMost" }) do out[name] = options[name] end
	if not range and options.scale ~= "log" then
		local low, high = number(options.min), number(options.max)
		out.min, out.max = low and math.min(low, 0), high and math.max(high, 0)
	end
	return out
end
