-- What the page of the components shows of the family Charts beside every option: one small chart for each case the owner approved, with data an
-- addon could have and its name over it. Made-up numbers, no name of a person, a realm or a guild. After Showcase.lua.
local _, ns = ...
local Widgets = ns.Kit.Widgets
local Showcase, L = ns.Showcase, ns.L

local WIDE, TALL = 360, 200
local DAMAGE = { 620, 710, 680, 790, 840, 910, 880 }
local AVERAGE = { 540, 600, 560, 650, 690, 760, 720 }
local BEST = { 700, 780, 760, 860, 930, 1010, 980 }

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

local more = {}
for i, case in ipairs(CASES) do
	local name = table.concat(case[1], " ")
	more[i] = { "LineChart " .. name, function(parent)
		local options = case[2]()
		options.width, options.height = WIDE, TALL
		return Widgets.Layout(parent, { variant = "column", gap = "xs", children = {
			Widgets.Text(parent, { variant = "caption", size = "sm", text = name }), Widgets.LineChart(parent, options) } })
	end }
end
Showcase.more.LineChart = more

-- What only the game can say of them: a text that goes up along the side, and a line made of dashes.
function Showcase.NamedChart(parent)
	return Widgets.LineChart(parent, { width = 460, height = 260, series = week(), text = L["CHART_TITLE"], note = L["CHART_NOTE"],
		xText = L["CHART_DAY"], yText = L["CHART_DAMAGE"], lines = { { value = 750, text = L["CHART_GOAL"] } } })
end
