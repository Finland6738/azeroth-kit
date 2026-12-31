-- The data of a chart: its series, the points of each and the values to compare. Plain tables, nothing on the screen. Lua 5.1. GPL-3.0.
-- From LineChart.lua, where it was until the other charts needed it. After Options.lua.
--
-- What the game hides, and what is not a number, is a hole: it is left out here, once, so that nothing after this compares or adds up a value
-- it cannot read. A name or a word that is hidden is kept: it is only written.
local _, ns = ...
local Kit = ns.Kit
local Client, Options = Kit.Client, Kit.Options

local Data = {}
Kit.ChartData = Data

local SERIES = 6   -- the colours of ThemeData, series-1 to series-6

local function isTable(value) return not Client.IsSecret(value) and type(value) == "table" end

-- `value` when it is a number that can be read and drawn.
local function number(value)
	if not Client.IsSecret(value) and type(value) == "number" and value == value and value > -math.huge and value < math.huge then
		return value
	end
end
Data.Number = number

-- Whether there is something to write, hidden or not.
local function shown(value) return Client.IsSecret(value) or value ~= nil end
Data.Shown = shown

-- The points of a series in the order of x: { x, y (nil for a hole), text }.
local function pointsOf(list)
	local out, last = {}, 0
	if not isTable(list) then return out end
	for key in pairs(list) do
		if type(key) == "number" and key >= 1 and key == math.floor(key) then last = math.max(last, key) end
	end
	local placed = false
	for i = 1, last do
		local one, x, y, text = list[i], i, nil, nil
		if isTable(one) then
			if one.x ~= nil then x, placed = number(one.x), true end
			y, text = number(one.y), one.text
		else
			y = number(one)
		end
		if x then out[#out + 1] = { x = x, y = y, text = text, n = i } end
	end
	if placed then table.sort(out, function(a, b) if a.x == b.x then return a.n < b.n end return a.x < b.x end) end
	return out
end

-- The option `series` of the component `name`: { text, token, points } for each, its colour chosen by its place when it says none; and the
-- columns, every x there is, in order: { x, text, values }, where values[i] is that of the series i.
function Data.Series(list, name)
	local series, columns, byX = {}, {}, {}
	for i, one in ipairs(list or {}) do
		if isTable(one) then
			local token = one.token
			if token == nil or Options.Wrong({ kind = "token" }, token) then token = "series-" .. (#series % SERIES + 1) end
			local points = pointsOf(one.points)
			local index = #series + 1
			series[index] = { text = one.text, token = token, points = points }
			for _, point in ipairs(points) do
				local column = byX[point.x]
				if not column then
					column = { x = point.x, values = {} }
					byX[point.x] = column
					columns[#columns + 1] = column
				end
				if column.text == nil and shown(point.text) then column.text = point.text end
				column.values[index] = point.y
			end
		else
			Client.Wrong(("%s: the series %d is not a table"):format(name, i), 3)
		end
	end
	table.sort(columns, function(a, b) return a.x < b.x end)
	return series, columns
end

-- The option `lines` of the component `name`: the goals, { value, text } for each. One whose value is hidden or is no number has no place.
function Data.Goals(list, name)
	local out = {}
	for i, one in ipairs(list or {}) do
		if not isTable(one) then
			Client.Wrong(("%s: the line %d is not a table"):format(name, i), 3)
		elseif number(one.value) then
			out[#out + 1] = { value = one.value, text = one.text }
		end
	end
	return out
end

-- `range` with `value` in it: { least, most, above }, where `above` is the least value over zero, for a scale of powers of ten.
function Data.Widen(range, value)
	range.least, range.most = math.min(range.least or value, value), math.max(range.most or value, value)
	if value > 0 and value < (range.above or math.huge) then range.above = value end
	return range
end

-- The range of the values of `series`, and of the goals. Nothing when no series has a value: a goal alone is no chart.
function Data.Range(series, goals)
	local least, most, above
	for _, one in ipairs(series) do
		for _, point in ipairs(one.points) do
			local y = point.y
			if y then
				least, most = math.min(least or y, y), math.max(most or y, y)
				if y > 0 and (not above or y < above) then above = y end
			end
		end
	end
	if not least then return end
	local range = { least = least, most = most, above = above }
	for _, goal in ipairs(goals or {}) do Data.Widen(range, goal.value) end
	return range
end
