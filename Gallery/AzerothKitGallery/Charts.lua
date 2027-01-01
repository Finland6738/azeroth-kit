-- What the page of the components shows of the family Charts beside every option: one small chart for each case the owner approved, with data an
-- addon could have and its name over it. Made-up numbers, no name of a person, a realm or a guild. After Showcase.lua.
local _, ns = ...
local Widgets = ns.Kit.Widgets
local Showcase, L = ns.Showcase, ns.L

local WIDE, TALL = 360, 200
local DAMAGE = { 620, 710, 680, 790, 840, 910, 880 }
local AVERAGE = { 540, 600, 560, 650, 690, 760, 720 }
local BEST = { 700, 780, 760, 860, 930, 1010, 980 }
local HEALING = { 210, 260, 240, 310, 280, 350, 330 }

local function list(text)
	local out = {}
	for one in text:gmatch("[^|]+") do out[#out + 1] = one end
	return out
end

-- The values with a word of `words` under each.
local function points(values, words)
	local out = {}
	for i, value in ipairs(values) do out[i] = { y = value, text = words[i] } end
	return out
end

local function week() return { { text = L["CHART_YOU"], points = points(DAMAGE, list(L["DATA_DAYS"])) } } end

-- Three lines of a week, for what a legend and a tooltip do with more than one.
local function three()
	local days = list(L["DATA_DAYS"])
	return { { id = "you", text = L["CHART_YOU"], points = points(DAMAGE, days) },
		{ id = "average", text = L["CHART_AVERAGE"], points = points(AVERAGE, days) },
		{ id = "best", text = L["CHART_BEST"], points = points(BEST, days) } }
end

-- What was gathered each day, of two kinds, and the line of the addon under them in the tooltip.
local function gold()
	local days = list(L["DATA_DAYS"])
	return { { text = L["CHART_QUESTS"], points = points({ 12, 18, 9, 22, 14, 30, 26 }, days) },
		{ text = L["CHART_KILLS"], points = points({ 8, 10, 12, 9, 16, 21, 18 }, days) } }
end

local function total(at)
	local sum = 0
	for _, one in ipairs(at.values) do sum = sum + one.value end
	return L["CHART_TOTAL"]:format(sum)
end

-- How many are online on each day of a month: four days without a number, and one that is not there at all.
local function month()
	local out = {}
	for day = 1, 30 do
		if day ~= 22 then
			local known = day < 12 or day > 15
			out[#out + 1] = { x = _G.time({ year = 2026, month = 12, day = day, hour = 0 }), y = known and 38 + (day * 17) % 23 - day % 5 or nil }
		end
	end
	return { { text = L["CHART_ONLINE"], points = out } }
end

-- The options of each case, which are its name on the page, and the chart.
local CASES = {
	{ { "atLeast", "atMost" }, function() return { series = week(), atLeast = 400, atMost = 1200 } end },
	{ { "step", "100" }, function() return { series = week(), step = 100 } end },
	{ { "scale", "log" }, function()
		return { series = { { text = L["CHART_HEALTH"], points = points({ 320, 1800, 9200, 41000, 450000 }, list(L["CHART_CREATURES"])) } }, scale = "log" }
	end },
	{ { "scale", "names" }, function()
		local ranks = list(L["CHART_RANKS"])
		return { series = { { text = L["CHART_RANK"], points = points({ 1, 2, 2, 3, 3, 4 }, list(L["CHART_MONTHS"])) } }, scale = "names",
			format = function(value) return ranks[value] end }
	end },
	{ { "scale", "time" }, function() return { series = month(), scale = "time" } end },
	{ { "xText", "yText" }, function() return { series = week(), xText = L["CHART_DAY"], yText = L["CHART_DAMAGE"] } end },
	{ { "text" }, function() return { series = week(), text = L["CHART_TITLE"] } end },
	{ { "text", "note" }, function() return { series = week(), text = L["CHART_TITLE"], note = L["CHART_NOTE"] } end },
	{ { "lines" }, function() return { series = week(), lines = { { value = 750, text = L["CHART_GOAL"] } } } end },
	{ { "legend", "top" }, function() return { series = three(), legend = "top" } end },
	{ { "legend", "left" }, function() return { series = three(), legend = "left" } end },
	{ { "legend", "right" }, function() return { series = three(), legend = "right" } end },
	{ { "toggle" }, function() return { series = three(), toggle = true, off = "average" } end },
	{ { "legendValues" }, function() return { series = three(), legendValues = true } end },
	{ { "tip", "point" }, function() return { series = three(), tip = "point" } end },
	{ { "tipText" }, function() return { series = gold(), tipText = total } end },
	{ { "loading" }, function() return { series = {}, loading = true } end },
	{ { "loading", "progress" }, function() return { series = {}, loading = true, progress = 0.62 } end },
}

-- --- more lines -------------------------------------------------------------------------------------------------------------

local SPIKY = { 620, 910, 640, 900, 630, 940, 700 }
local HOLE, WIDE_HOLE = { 620, 710, false, 790, 840, 600, 880 }, { 620, 710, false, false, false, 910, 880 }

local function line(values, more)
	local one = { text = L["CHART_YOU"], points = points(values, list(L["DATA_DAYS"])) }
	for key, value in pairs(more or {}) do one[key] = value end
	return { one }
end

-- The three lines of a week, each with what `more` says of it.
local function marked(...)
	local out = three()
	for i, more in ipairs({ ... }) do
		for key, value in pairs(more) do out[i][key] = value end
	end
	return out
end

local function shaped() return marked({ point = "diamond" }, { point = "triangle" }, { point = "star" }) end

-- A colour for what is under and what is over a number of damage, and for the part of a line that goes down.
local function byValue(value) return value < 700 and "danger" or "success" end
local function downward(value, _, _, to) return to < value and "danger" or nil end

-- A row of a table has one small line, on a frame of its own that the table keeps for that row.
local function sparkRow(_, frame)
	frame.spark = Widgets.LineChart(frame, { variant = "spark", series = {} })
end

local function sparkFill(_, frame, datum, _, places)
	local place = places.trend
	frame.spark:ClearAllPoints()
	frame.spark:SetPoint("LEFT", frame, "LEFT", place.left, 0)
	frame.spark:Set({ width = place.width, height = 20, min = 0, max = 1000, series = { { text = datum.who, points = datum.points } } })
end

local function sparks(parent)
	local roles, rows = list(L["CHART_ROLES"]), {}
	for i, values in ipairs({ DAMAGE, SPIKY, BEST, HOLE }) do
		rows[i] = { id = i, who = roles[i], last = values[#values], points = values }
	end
	return Widgets.Table(parent, { width = WIDE, visibleRows = 4, rows = rows, makeRow = sparkRow, fillRow = sparkFill, onChange = function() end,
		columns = { { id = "who", title = L["CHART_WHO"], width = 90 },
			{ id = "trend", title = L["CHART_TREND"], text = function() end, sortable = false },
			{ id = "last", title = L["CHART_LAST"], width = 70, align = "end" } } })
end

local MORE = {
	{ { "curve", "smooth" }, function() return { series = line(SPIKY), curve = "smooth" } end },
	{ { "curve", "step" }, function() return { series = line(DAMAGE), curve = "step" } end },
	{ { "dash" }, function() return { series = marked({}, { dash = true }, { dash = "dots" }) } end },
	{ { "gaps", "tokenBetween" }, function() return { series = line(HOLE, { gaps = 2 }), tokenBetween = downward } end },
	{ { "gaps" }, function() return { series = line(WIDE_HOLE, { gaps = 2 }) } end },
	{ { "point" }, function() return { series = shaped() } end },
	{ { "point", "legend" }, function()
		return { series = marked({ point = "circle" }, { point = "square" }, { point = "diamond" }), legend = "right", legendValues = true }
	end },
	{ { "point", "tip" }, function() return { series = shaped(), curve = "smooth" } end },
	{ { "tokenOf" }, function() return { series = line(SPIKY), tokenOf = byValue } end },
	{ { "entry", "even" }, function() return { series = shaped(), entry = "even" } end },
	{ { "entry", "slowing" }, function() return { series = shaped(), entry = "slowing" } end },
	{ { "variant", "spark" }, make = sparks },
}
for _, case in ipairs(MORE) do CASES[#CASES + 1] = case end

-- --- columns and bars -------------------------------------------------------------------------------------------------------

-- A series of the week for each { words, values } given, with what `more` says of it.
local function series(...)
	local days, out = list(L["DATA_DAYS"]), {}
	for i, one in ipairs({ ... }) do
		out[i] = { text = L[one[1]], points = points(one[2], days) }
		for key, value in pairs(one[3] or {}) do out[i][key] = value end
	end
	return out
end

local QUESTS, KILLS = { 12, 18, 9, 22, 14, 30, 26 }, { 8, 10, 12, 9, 16, 21, 18 }
local function kinds() return { "CHART_QUESTS", QUESTS }, { "CHART_KILLS", KILLS } end
local function both() return series({ "CHART_DAMAGE_DONE", DAMAGE }, { "CHART_HEALING", HEALING }) end

local function ranking()
	return { series = { { text = L["CHART_DAMAGE"], points = points({ 910, 840, 790, 620, 480, 310 }, list(L["CHART_ROLES"])) } },
		variant = "bars", values = true }
end

-- Two piles for each of five days: what you did, and what the group did.
local function groups()
	return series({ "CHART_YOU_DAMAGE", { 40, 52, 48, 60, 58 }, { group = "you" } },
		{ "CHART_YOU_HEALING", { 12, 10, 18, 14, 20 }, { group = "you" } },
		{ "CHART_GROUP_DAMAGE", { 55, 60, 51, 70, 66 }, { group = "group" } },
		{ "CHART_GROUP_HEALING", { 30, 26, 34, 28, 38 }, { group = "group" } })
end

-- From which hour to which one played, each day.
local function hours()
	local days, out = list(L["DATA_DAYS"]), {}
	for i, one in ipairs({ { 18, 22 }, { 20, 23 }, { 19, 21 }, { 21, 24 }, { 17, 23 }, { 10, 23 }, { 9, 20 } }) do
		out[i] = { from = one[1], to = one[2], text = days[i] }
	end
	return { series = { { text = L["CHART_PLAYED"], points = out } }, range = true, min = 0, max = 24, step = 6,
		format = function(value) return value .. ":00" end }
end

-- Ten days, the fifth without anybody, with the average over them.
local function days()
	local there, average = {}, {}
	for i, value in ipairs({ 38, 44, 41, 52, false, 36, 49, 58, 55, 61 }) do
		local x = _G.time({ year = 2026, month = 12, day = i, hour = 0 })
		there[i] = { x = x, y = value or nil }
		average[i] = { x = x, y = 40 + i * 2 }
	end
	return { { text = L["CHART_ONLINE"], points = there }, { text = L["CHART_AVERAGE"], points = average, line = true } }
end

local function gained()
	return { series = series({ "CHART_GAIN", { 40, -15, 22, -30, 55, 70, -8 } }), values = true,
		tokenOf = function(value) return value < 0 and "danger" or "success" end }
end

-- --- areas ------------------------------------------------------------------------------------------------------------------

local GAINED = { 20, 45, -10, -30, 15, 60, 48 }
local function gain(...) return { series = series({ "CHART_GAIN", GAINED, { area = ... } }), curve = "smooth" } end

-- How many were online, between the fewest and the most of the day: the band is not filled down to zero.
local function between()
	return series({ "CHART_MOST", { 34, 36, 35, 40, 44, 43, 47 }, { id = "most", band = "least", token = "series-1" } },
		{ "CHART_AVERAGE", { 28, 30, 29, 33, 36, 37, 39 }, { token = "series-4" } },
		{ "CHART_LEAST", { 22, 25, 24, 27, 30, 31, 33 }, { id = "least", token = "series-1" } })
end

local function together()
	return series({ "CHART_TANKS", { 4, 5, 5, 6, 6, 8, 8 } }, { "CHART_HEALERS", { 6, 6, 7, 8, 9, 12, 11 } },
		{ "CHART_FIGHTERS", { 14, 16, 15, 20, 22, 32, 30 } })
end

local AREAS = {
	{ { "area", "zero" }, function() return gain("zero") end },
	{ { "area", "bottom" }, function() return gain("bottom") end },
	{ { "area", "top" }, function() return gain("top") end },
	{ { "band" }, function() return { series = between(), curve = "smooth" } end },
	{ { "stacked" }, function() return { series = together(), stacked = true } end },
	{ { "fade" }, function() return { series = line(DAMAGE, { fade = true }), curve = "smooth" } end },
}
for _, case in ipairs(AREAS) do CASES[#CASES + 1] = case end

local BARS = {
	{ { "variant", "columns" }, function() return { series = both() } end },
	{ { "variant", "bars" }, ranking },
	{ { "stacked" }, function() local quests, kills = kinds()
		return { series = series(quests, kills, { "CHART_EXPLORING", { 3, 2, 4, 1, 5, 8, 6 } }), stacked = true } end },
	{ { "stacked", "group" }, function() return { series = groups(), stacked = true } end },
	{ { "range" }, hours },
	{ { "line" }, function()
		return { series = series({ "CHART_YOU", DAMAGE }, { "CHART_AVERAGE", { 600, 640, 690, 720, 760, 780, 800 }, { line = true } }) }
	end },
	{ { "stacked", "line" }, function()
		local quests, kills = kinds()
		return { series = series(quests, kills, { "CHART_GOAL", { 25, 25, 25, 30, 30, 45, 45 }, { line = true, token = "text-1" } }),
			stacked = true }
	end },
	{ { "line", "scale", "time" }, function() return { series = days(), scale = "time" } end },
	{ { "tokenOf", "values" }, gained },
	{ { "entry" }, function() return { series = both() } end },
}

-- --- round ones --------------------------------------------------------------------------------------------------------------

-- The parts of a whole, with the words of a list of the texts.
local function parts(key, ...) return points({ ... }, list(L[key])) end
local function sources() return { { text = L["CHART_GAIN"], points = parts("CHART_SOURCES", 520, 310, 260, 150) } } end
local function whole() return { series = sources(), middleText = L["CHART_GOLD"] } end
local function roles() return { variant = "pie", series = { { text = L["CHART_ONLINE"], points = parts("CHART_THREE_ROLES", 8, 12, 40) } } } end

local function weeks()
	return { variant = "rings", series = { { text = L["CHART_THIS_WEEK"], points = parts("CHART_THREE_ROLES", 45, 30, 25) },
		{ text = L["CHART_LAST_WEEK"], points = parts("CHART_THREE_ROLES", 25, 35, 40) } } }
end

local function schools()
	return { variant = "polar", series = { { text = L["CHART_DAMAGE_DONE"], points = parts("CHART_SCHOOLS", 75, 40, 55, 90, 30) } } }
end

local function measures()
	return { variant = "radar", max = 100, series = { { text = L["CHART_YOU"], points = parts("CHART_MEASURES", 85, 40, 60, 70, 90, 55) },
		{ text = L["CHART_GROUP_AVERAGE"], points = parts("CHART_MEASURES", 60, 55, 65, 50, 70, 65), point = "diamond" } } }
end

local ROUND = {
	{ { "variant", "ring", "middleText" }, whole },
	{ { "variant", "pie" }, roles },
	{ { "variant", "rings" }, weeks },
	{ { "empty" }, function() return { series = {}, empty = L["CHART_NO_DATA"] } end },
}
local WEBS = { { { "variant", "polar" }, schools }, { { "variant", "radar" }, measures } }
local HALVES = { { { "value", "text" }, make = function(parent)
	return Widgets.ProgressRing(parent, { value = 72, text = L["CHART_REPUTATION"] })
end } }

-- --- points, bubbles and the heatmap ---------------------------------------------------------------------------------------

-- A point for each { minutes, experience, gold }, with the name of a dungeon of a list of the texts.
local function runs(values)
	local names, out = list(L["CHART_DUNGEONS"]), {}
	for i, one in ipairs(values) do out[i] = { x = one[1], y = one[2], size = one[3], text = names[i] } end
	return out
end

local MINE = { { 12, 300, 30 }, { 18, 420, 60 }, { 24, 520, 120 }, { 29, 610, 90 }, { 35, 480, 45 }, { 44, 700, 20 } }
local THEIRS = { { 15, 480, 40 }, { 22, 650, 80 }, { 27, 600, 25 }, { 33, 820, 150 }, { 41, 900, 70 } }

local function plot(more)
	local out = { xText = L["CHART_MINUTES"], yText = L["CHART_EXPERIENCE"], sizeText = L["CHART_REWARD"] }
	for key, value in pairs(more) do out[key] = value end
	return out
end

local function mine() return { { text = L["CHART_DUNGEON"], points = runs(MINE) } } end
local function ours()
	return { { id = "you", text = L["CHART_YOU"], points = runs(MINE) }, { id = "group", text = L["CHART_GROUP_AVERAGE"], points = runs(THEIRS) } }
end

local function zones()
	local names = list(L["CHART_ZONES"])
	return { x = 25, y = 500, topLeft = names[1], topRight = names[2], bottomLeft = names[3], bottomRight = names[4] }
end

-- How many were online at each hour of each day; two hours of Wednesday without a number.
local function online()
	local out = {}
	for day, name in ipairs(list(L["DATA_DAYS"])) do
		local hours = {}
		for hour = 0, 23 do
			local value = math.max(30 - math.abs(hour - 21) * 3, 0) + (day >= 6 and 10 or 0) + (day * 7 + hour * 3) % 6
			if day == 3 and (hour == 4 or hour == 5) then value = nil end
			hours[hour + 1] = { x = hour, y = value, text = ("%02d"):format(hour) }
		end
		out[day] = { text = name, points = hours }
	end
	return out
end

local POINTS = {
	{ { "variant", "points" }, function() return plot({ series = ours() }) end },
	{ { "variant", "bubbles" }, function() return plot({ variant = "bubbles", series = mine() }) end },
	{ { "tokenOf" }, function()
		return plot({ variant = "bubbles", series = mine(),
			tokenOf = function(_, _, _, size) return size >= 80 and "accent" or "text-3" end })
	end },
	{ { "zones" }, function() return plot({ series = mine(), zones = zones() }) end },
}
local GRIDS = { { { "variant", "grid" }, function() return { series = online(), xText = L["CHART_HOUR"] } end } }

-- Each case of a component on the page, under its name.
local function cases(component, all)
	local out = {}
	for i, case in ipairs(all) do
		local name = table.concat(case[1], " ")
		out[i] = { component .. " " .. name, function(parent)
			local shown
			if case.make then
				shown = case.make(parent)
			else
				local options = case[2]()
				options.width, options.height = WIDE, TALL
				shown = Widgets[component](parent, options)
			end
			return Widgets.Layout(parent, { variant = "column", gap = "xs", children = {
				Widgets.Text(parent, { variant = "caption", size = "sm", text = name }), shown } })
		end }
	end
	Showcase.more[component] = out
end
cases("LineChart", CASES)
cases("BarChart", BARS)
cases("DonutChart", ROUND)
cases("RadarChart", WEBS)
cases("ProgressRing", HALVES)
cases("ScatterPlot", POINTS)
cases("Heatmap", GRIDS)

-- What only the game can say of the bubbles and of the grid: the thin ring around a bubble at any size, and whether the space between two cells
-- stays the same when a cell is not a whole number of pixels.
function Showcase.NamedBubbles(parent)
	return Widgets.ScatterPlot(parent, plot({ variant = "bubbles", series = ours(), zones = zones(), width = 460, height = 250 }))
end

function Showcase.NamedGrid(parent)
	return Widgets.Heatmap(parent, { series = online(), width = 460, height = 200 })
end

-- What only the game can say of a round chart: whether its edges are smooth, its middle empty, and its pieces without a hair between them. A
-- ring, for the rim, the hole and the ground between two parts, and a pie, whose pieces are thinnest at the centre.
function Showcase.NamedRing(parent)
	local options = whole()
	options.width, options.height = 460, 240
	return Widgets.DonutChart(parent, options)
end

function Showcase.NamedPie(parent)
	local options = roles()
	options.width, options.height = 460, 200
	return Widgets.DonutChart(parent, options)
end

-- What only the game can say of a chart of columns: their round ends, and how they grow one after the other.
function Showcase.NamedBars(parent)
	return Widgets.BarChart(parent, { width = 460, height = 260, series = series(kinds()), stacked = true, values = true,
		text = L["CHART_TITLE_DONE"] })
end

-- What only the game can say of the lines: whether what is beyond the sheet of the entry is cut away, and how curve, dashes and shapes look.
function Showcase.NamedLines(parent)
	return Widgets.LineChart(parent, { width = 460, height = 260, series = marked({ point = "diamond" }, { point = "triangle", dash = true },
		{ point = "star" }), curve = "smooth", entry = "slowing" })
end

-- And of the small lines: whether a press on one still chooses the row under it.
Showcase.NamedSparks = sparks

-- What only the game can say of the areas: whether their pieces touch without a hair or a double line between them. Steep, wide and half
-- transparent, where it would be seen best; under it the one that fades.
function Showcase.NamedAreas(parent)
	return Widgets.LineChart(parent, { width = 460, height = 230, series = series({ "CHART_TANKS", { 10, 60, 15, 70, 20, 65, 30 } },
		{ "CHART_HEALERS", { 40, 12, 55, 10, 50, 15, 45 } }), stacked = true, curve = "smooth" })
end

function Showcase.NamedFade(parent)
	return Widgets.LineChart(parent, { width = 460, height = 190, series = line(SPIKY, { fade = true }), curve = "smooth", min = 0 })
end

-- What only the game can say of them: a text that goes up along the side, and a line made of dashes.
function Showcase.NamedChart(parent)
	return Widgets.LineChart(parent, { width = 460, height = 260, series = week(), text = L["CHART_TITLE"], note = L["CHART_NOTE"],
		xText = L["CHART_DAY"], yText = L["CHART_DAMAGE"], lines = { { value = 750, text = L["CHART_GOAL"] } } })
end
