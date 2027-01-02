-- The data of a chart: its series, the points of each and the values to compare. Plain tables, nothing on the screen. Lua 5.1. GPL-3.0.
-- From LineChart.lua, where it was until the other charts needed it. After Options.lua.
--
-- What the game hides, and what is not a number, is a hole: it is left out here, once, so that nothing after this compares or adds up a value
-- it cannot read. A name or a word that is hidden is kept: it is only written.
local _, ns = ...
-- This list may be in a folder of its own, with its own ns: it takes only the core of its version (ADR 0001, point 16).
if not (ns.Kit and ns.Kit.version == "1.2.0") then
	local found = not ns.Kit and "no core" or "the core of " .. tostring(ns.Kit.version or "an older kit")
	local function refuse() error("AzerothKit: this family is of 1.2.0 and this folder has " .. found
		.. " in ns.Kit. Set ns.Kit to the Kit of the core before its lists, with every external of the kit at one tag (ADR 0001, point 16)", 0) end
	ns.Kit = setmetatable({}, { __index = refuse, __newindex = refuse })
end
ns.Kit.Family("Charts/LineChart", ns)
local Kit = ns.Kit
local D, Client, Options = Kit.ThemeData, Kit.Client, Kit.Options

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

-- What the addon's ask(...) says, when it is a token of the theme; else `usual`. An error in it goes to the game.
function Data.Token(ask, usual, ...)
	if not ask then return usual end
	local token
	Client.Call(function(...) token = ask(...) end, ...)
	if Client.IsSecret(token) or token == nil or Options.Wrong({ kind = "token" }, token) then return usual end
	return token
end

-- The points of a series in the order of x: { x, y (nil for a hole), text, id, token }, the last two as the addon gave them, for a chart whose
-- points have a name and a colour of their own. With `range` a point goes from a value to another, { from, to }:
-- y is the first and `to` the second, and without one of the two it is a hole.
local function pointsOf(list, range)
	local out, last = {}, 0
	if not isTable(list) then return out end
	for key in pairs(list) do
		if type(key) == "number" and key >= 1 and key == math.floor(key) then last = math.max(last, key) end
	end
	local placed = false
	for i = 1, last do
		local one, x, y, to, text, id, token = list[i], i, nil, nil, nil, nil, nil
		if isTable(one) then
			if one.x ~= nil then x, placed = number(one.x), true end
			text, id, token = one.text, one.id, one.token
			if range then
				y, to = number(one.from), number(one.to)
				if not (y and to) then y, to = nil, nil end
			else
				y = number(one.y)
			end
		elseif not range then
			y = number(one)
		end
		if x then out[#out + 1] = { x = x, y = y, to = to, text = text, n = i, id = id, token = token } end
	end
	if placed then table.sort(out, function(a, b) if a.x == b.x then return a.n < b.n end return a.x < b.x end) end
	return out
end

-- What a series is called by, for the addon and for the choice of the player: its `id`, else its name, else its place. A name the game hides,
-- or one of another series, is not one: then it is the place.
local function keyOf(one, place, used)
	local key = one.id
	if Client.IsSecret(key) or type(key) ~= "string" and type(key) ~= "number" then key = one.text end
	if Client.IsSecret(key) or type(key) ~= "string" and type(key) ~= "number" or used[key] then key = place end
	used[key] = true
	return key
end

-- A word that says which pile of a chart of columns a series is in: a text or a number, as `id`.
local function groupOf(one)
	local group = one.group
	if not Client.IsSecret(group) and (type(group) == "string" or type(group) == "number") then return group end
end

-- How a line of the series is drawn: `dash` (true, or "dots"), `gaps` (the longest hole in x joined with dots) and `point` (a shape of
-- D.marks). What is none of these is left out, and the line is drawn as without it.
local function lineOf(one)
	local dash, point, gaps = one.dash, one.point, number(one.gaps)
	if Client.IsSecret(dash) then dash = nil end
	if dash == true then dash = "dashes" elseif dash ~= "dashes" and dash ~= "dots" then dash = nil end
	if Client.IsSecret(point) or type(point) ~= "string" or not D.marks[point] then point = nil end
	if gaps and gaps <= 0 then gaps = nil end
	return dash, gaps, point
end

-- What a chart of lines fills for the series: `area`, from its line to "zero" (or true), to the "bottom" or to the "top" of the plot; `band`, to
-- the line of another series, by what that one is called; `fade`, weaker downwards, to zero when nothing else is said.
local EDGES = { zero = true, bottom = true, top = true }
local function areaOf(one)
	local area, band, fade = one.area, one.band, one.fade
	if Client.IsSecret(area) then area = nil end
	if area == true then area = "zero" elseif type(area) ~= "string" or not EDGES[area] then area = nil end
	if Client.IsSecret(band) or type(band) ~= "string" and type(band) ~= "number" then band = nil end
	fade = not Client.IsSecret(fade) and fade == true or nil
	return area or fade and "zero" or nil, band, fade
end

-- `band` is the place of the other series from now on, and both lines are the `border` of a band. One that names nobody, or itself, is none.
local function bandsOf(series)
	local places = {}
	for i, one in ipairs(series) do places[one.key] = i end
	for i, one in ipairs(series) do
		local other = one.band ~= nil and places[one.band] or nil
		if other == i then other = nil end
		one.band = other
		if other then one.border, series[other].border = true, true end
	end
end

-- The option `series` of the component `name`: { key, text, token, points, line, group, dash, gaps, point, area, band, fade, border } for each, its
-- colour chosen by its place when it says none; and the columns, every x there is, in order: { x, text, values, ends }, where values[i] is that
-- of the series i. A series with `line = true` is drawn as a line by a chart of columns, `group` names its pile. With `range` the points of the
-- others go from a value to another: values[i] is the first and ends[i] the second. A chart whose points are not at the x of a column gives
-- `read(points)`, which gives its points in its own way; then there are no columns.
function Data.Series(list, name, range, read)
	local series, columns, byX, used = {}, {}, {}, {}
	for i, one in ipairs(list or {}) do
		if isTable(one) then
			local token = one.token
			if token == nil or Options.Wrong({ kind = "token" }, token) then token = "series-" .. (#series % SERIES + 1) end
			local line = not Client.IsSecret(one.line) and one.line == true
			local points = read and read(one.points) or pointsOf(one.points, range and not line)
			local index = #series + 1
			local dash, gaps, point = lineOf(one)
			local area, band, fade = areaOf(one)
			series[index] = { key = keyOf(one, index, used), text = one.text, token = token, points = points, line = line, group = groupOf(one),
				dash = dash, gaps = gaps, point = point, area = area, band = band, fade = fade }
			for _, point in ipairs(read and {} or points) do
				local column = byX[point.x]
				if not column then
					column = { x = point.x, values = {}, ends = {} }
					byX[point.x] = column
					columns[#columns + 1] = column
				end
				if column.text == nil and shown(point.text) then column.text = point.text end
				column.values[index], column.ends[index] = point.y, point.to
			end
		else
			Client.Wrong(("%s: the series %d is not a table"):format(name, i), 3)
		end
	end
	table.sort(columns, function(a, b) return a.x < b.x end)
	bandsOf(series)
	return series, columns
end

-- The series that are drawn, those `off` does not name (a key, or a list of them: the choice of the player); and off[i], true for the series i
-- that is not. What is not drawn keeps its place, and so its colour.
function Data.Visible(series, off)
	local named = {}
	if isTable(off) then
		for _, key in ipairs(off) do named[key] = true end
	elseif off ~= nil and not Client.IsSecret(off) then
		named[off] = true
	end
	local visible, gone = {}, {}
	for i, one in ipairs(series) do
		if named[one.key] then gone[i] = true else visible[#visible + 1] = one end
	end
	return visible, gone
end

-- The last value of a series, for the legend: a hole is passed over. Nothing when it has none.
function Data.Last(one)
	for i = #one.points, 1, -1 do
		local y = one.points[i].y
		if y then return y end
	end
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
