-- The family Charts: LineChart, what it does beside what every component does (test_components.lua).
local ns, Kit, W, prefixes = nil, nil, nil, 0

local function load(style)
	prefixes = prefixes + 1
	local saved = {}
	ns = { KitSettings = { name = "Example Addon", prefix = "ExampleCharts" .. prefixes, style = style, path = "Interface\\AddOns\\ExampleAddon\\",
		get = function(key) return saved[key] end, set = function(key, value) saved[key] = value end, watch = function() end,
		text = function() end } }
	Mock.LoadList("Kit.xml", "ExampleAddon", ns)
	Mock.LoadFamily("UI/Charts/Charts.xml", "ExampleAddon", ns)
	Kit = ns.Kit
	W = Kit.Widgets
end

local function put(widget)
	widget:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 10, -10)
	return widget
end

local function painted(have, token)
	local r, g, b = Kit.Theme.Colour(token)
	near(have[1], r, 1e-6, token)
	near(have[2], g, 1e-6, token)
	near(have[3], b, 1e-6, token)
end

local function chart(options)
	options.width = options.width or 400
	options.height = options.height or 200
	return put(W.LineChart(UIParent, options))
end

local function shownOf(pool)
	local out = {}
	for _, one in ipairs(pool) do
		if one:IsShown() then out[#out + 1] = one end
	end
	return out
end

local function start(line) return Mock.Look(line).startPoint end
local function finish(line) return Mock.Look(line).endPoint end

local function labels(pool)
	local out = {}
	for _, one in ipairs(shownOf(pool)) do out[#out + 1] = one:GetText() end
	return out
end

-- Puts the pointer on the chart, at the x of a column.
local function hover(one, x)
	if not one.kit.hover:IsMouseOver() then Mock.Hover(one.kit.hover) end
	local plot = one.kit.plot
	local scale = plot:GetEffectiveScale()
	Mock.MoveMouse((plot:GetLeft() + x) * scale, (plot:GetBottom() + 5) * scale)
	Mock.NextFrame()
end

local function week()
	return { { text = "You", points = { { y = 10, text = "Mon" }, { y = 40, text = "Tue" }, { y = 25, text = "Wed" } } },
		{ text = "Other", points = { 30, 20, 100 } } }
end

describe("a line chart", function()
	before_boot(function() load() end)

	it("draws a line between each two points in the colour of its series, with the values from 0 in round steps", function()
		local one = chart({ series = week() })
		local lines = shownOf(one.kit.lines)
		eq(#lines, 4)
		local g = one.kit.geometry
		near(start(lines[1])[3], 0, 0.01)
		near(finish(lines[2])[3], g.wide, 0.01)
		near(start(lines[1])[4], g.tall * 0.1, 0.01)
		near(finish(lines[3])[4], g.tall * 0.2, 0.01)
		painted(Mock.Look(lines[1]).vertexColor, "series-1")
		painted(Mock.Look(lines[3]).vertexColor, "series-2")
		eq(Mock.Look(lines[1]).thickness, 2)
		deepEq(labels(one.kit.yLabels), { "0", "50", "100" })
		deepEq(labels(one.kit.xLabels), { "Wed", "Tue", "Mon" })
		deepEq(labels(one.kit.names), { "Other", "You" }, "the higher end first")
		deepEq(labels(one.kit.legend), { "You", "Other" })
		eq(#shownOf(one.kit.grid), 3)
		eq(#shownOf(one.kit.dots), 0)
	end)

	it("goes below zero, holds `min` and `max`, and writes the values with `format`", function()
		local one = chart({ series = { { points = { -30, 20 } } } })
		deepEq(labels(one.kit.yLabels), { "-40", "-20", "0", "20" })
		near(start(shownOf(one.kit.lines)[1])[4], one.kit.geometry.tall * (10 / 60), 0.01)
		one:Set({ min = 0, max = 10, format = function(value) return value .. "%" end })
		deepEq(labels(one.kit.yLabels), { "0%", "5%", "10%" })
		local line = shownOf(one.kit.lines)[1]
		eq(start(line)[4], 0, "what is under stays on the edge")
		near(finish(line)[4], one.kit.geometry.tall, 0.01)
		one:Set({ min = 5, max = 5 })
		eq(one.kit.geometry.y(5), 0)
		truthy(one.kit.geometry.y(6) > 0)
	end)

	it("draws equal values, one point as a dot, and holes as breaks", function()
		local one = chart({ series = { { points = { 7, 7, 7 } } } })
		eq(#shownOf(one.kit.lines), 2)
		near(start(one.kit.lines[1])[4], finish(one.kit.lines[2])[4], 0.01)
		truthy(start(one.kit.lines[1])[4] > 0)
		one:Set("series", { { points = { 5 } } })
		eq(#shownOf(one.kit.lines), 0)
		eq(#shownOf(one.kit.dots), 1)
		one:Set("series", { { points = { 1, 2, false, 4, nil, 6, 7 } } })
		eq(#shownOf(one.kit.lines), 2, "1 to 2 and 6 to 7")
		eq(#shownOf(one.kit.dots), 1, "4 is alone")
		one:Set("series", { { points = { 0, 0 } } })
		eq(one.kit.geometry.y(0), 0)
		one:Set("series", { { points = { { x = 10, y = 1 }, { x = 0, y = 2 }, { x = 30 } } } })
		near(start(one.kit.lines[1])[3], 0, 0.01, "in the order of x")
		near(finish(one.kit.lines[1])[3], one.kit.geometry.wide / 3, 0.01)
	end)

	it("leaves out what the game hides and what is not a number, without reading it", function()
		local secret = Mock.Secret(50)
		local one = chart({ series = { { text = Mock.Secret("name"), points = { 1, secret, 3, 0 / 0, math.huge, "6", { y = secret },
			{ x = secret, y = 2 }, 9, 10 } } } })
		eq(#shownOf(one.kit.lines), 1, "9 to 10")
		eq(#shownOf(one.kit.dots), 2)
		truthy(issecretvalue(one.kit.names[1]:GetText()))
		one:Set("series", { { points = { secret } } })
		truthy(one.kit.plot:IsShown() == false)
		deepEq(Mock.errors, {})
	end)

	it("says `empty` when there is nothing to draw, and draws nothing", function()
		local one = chart({ series = week(), empty = "Nothing yet" })
		falsy(one.kit.empty:IsShown())
		one:Set("series", {})
		truthy(one.kit.empty:IsShown())
		eq(one.kit.empty:GetText(), "Nothing yet")
		eq(#shownOf(one.kit.lines), 0)
		eq(#shownOf(one.kit.legend), 0)
		eq(#shownOf(one.kit.yLabels), 0)
		one:Set("series", week())
		falsy(one.kit.empty:IsShown())
		eq(#shownOf(one.kit.lines), 4)
	end)

	it("with more points than room draws the least and the greatest of each part, with no more lines than room", function()
		local points = {}
		for i = 1, 5000 do points[i] = i % 100 end
		points[2500] = 1000
		points[2501] = -1000
		local one = chart({ series = { { points = points } } })
		local lines = shownOf(one.kit.lines)
		truthy(#lines <= one.kit.geometry.wide + 2, #lines)
		local most, least = 0, 1e9
		for _, line in ipairs(lines) do
			most, least = math.max(most, finish(line)[4]), math.min(least, finish(line)[4])
		end
		near(most, one.kit.geometry.tall, 0.01, "the peak is there")
		near(least, 0, 0.01, "and the lowest")
		local made = #one.kit.lines
		one:Set("series", { { points = { 1, 2 } } })
		eq(#shownOf(one.kit.lines), 1)
		one:Set("series", { { points = points } })
		eq(#one.kit.lines, made, "the lines are used again")
	end)

	it("shows the values under the pointer, of the nearest x, and hides them when it leaves", function()
		local one = chart({ series = week() })
		hover(one, one.kit.geometry.wide - 1)
		truthy(one.kit.guide:IsShown())
		eq(one.kit.at, 3)
		local marks = shownOf(one.kit.marks)
		eq(#marks, 2)
		hover(one, one.kit.geometry.wide / 2 + 2)
		eq(one.kit.at, 2)
		local texts = {}
		for _, frame in ipairs({ UIParent:GetChildren() }) do
			if frame.kitTip and frame:IsShown() then
				for _, fs in ipairs(frame.kitTip.texts) do
					if fs:IsShown() then texts[#texts + 1] = fs:GetText() end
				end
			end
		end
		deepEq(texts, { "Tue", "You: 40", "Other: 20" })
		-- data given again while the pointer is there: still on it
		one:Set("series", week())
		eq(one.kit.at, 2)
		Mock.Unhover(one.kit.hover)
		Mock.NextFrame()
		falsy(one.kit.guide:IsShown())
		eq(#shownOf(one.kit.marks), 0)
		local shown = 0
		for _, frame in ipairs({ UIParent:GetChildren() }) do
			if frame.kitTip and frame:IsShown() then shown = shown + 1 end
		end
		eq(shown, 0)
	end)

	it("takes the colours of the theme, also with the palettes for colour blindness, and its size", function()
		local one = chart({ series = week() })
		local before = { unpack(Mock.Look(one.kit.lines[1]).vertexColor) }
		Kit.Settings.Set("theme", "comet")
		painted(Mock.Look(one.kit.lines[1]).vertexColor, "series-1")
		Kit.Settings.Set("palette", "red-green")
		painted(Mock.Look(one.kit.lines[3]).vertexColor, "series-2")
		Kit.Settings.Set("textSize", 130)
		Kit.Settings.Set("scale", 150)
		eq(one:GetWidth(), 400)
		truthy(before)
		one:Set({ width = 200 })
		truthy(one.kit.geometry.wide < 200)
		deepEq(Mock.errors, {})
	end)

	it("takes away what it says of the pointer when its window is hidden", function()
		local one = chart({ series = week() })
		hover(one, 1)
		one:Hide()
		one:Show()
		falsy(one.kit.guide:IsShown())
		eq(#shownOf(one.kit.marks), 0)
		eq(one.kit.hover:GetScript("OnUpdate"), nil)
	end)

	it("is released from under the pointer, and begins anew", function()
		local one = chart({ series = week(), empty = "Nothing" })
		hover(one, 1)
		one:Release()
		local again = put(W.LineChart(UIParent))
		eq(again, one)
		eq(#shownOf(again.kit.lines), 0)
		eq(#shownOf(again.kit.marks), 0)
		falsy(again.kit.guide:IsShown())
		falsy(again.kit.empty:IsShown())
		eq(again:GetWidth(), 360)
		deepEq(Mock.errors, {})
	end)
end)

-- --- the nine cases of K3.24, on the ground every chart with axes shares (test_chart_ground.lua) ----------------------------

local TEXTS = { KIT_TIME_DAY = "%d/%m" }

local function tip()
	local out = {}
	for _, frame in ipairs({ UIParent:GetChildren() }) do
		if frame.kitTip and frame:IsShown() then
			for _, fs in ipairs(frame.kitTip.texts) do
				if fs:IsShown() then out[#out + 1] = fs:GetText() end
			end
		end
	end
	return out
end

describe("a line chart on the ground of the charts", function()
	before_boot(function()
		load()
		ns.KitSettings.text = function(key) return TEXTS[key] end
	end)

	local function days(...)
		local names, points = { "Mon", "Tue", "Wed", "Thu" }, {}
		for i, value in ipairs({ ... }) do points[i] = { y = value, text = names[i] } end
		return { { text = "You", points = points } }
	end

	it("`atLeast` and `atMost`: the ends it has at the least, which a value beyond still widens", function()
		local one = chart({ series = days(620, 710, 910), atLeast = 400, atMost = 1200 })
		deepEq(labels(one.kit.yLabels), { "400", "600", "800", "1000", "1200" })
		near(start(one.kit.lines[1])[4], one.kit.geometry.tall * 220 / 800, 0.01)
		one:Set("series", days(300, 1300, 910))
		local lines, tall = shownOf(one.kit.lines), one.kit.geometry.tall
		truthy(start(lines[1])[4] > 0 or labels(one.kit.yLabels)[1] == "300", "the least is on the axis")
		truthy(finish(lines[1])[4] <= tall and one.kit.ground.left.high >= 1300)
	end)

	it("`step`: what lies between two lines, thinned when there would be hundreds", function()
		local one = chart({ series = days(620, 710, 910), step = 250 })
		deepEq(labels(one.kit.yLabels), { "0", "250", "500", "750", "1000" })
		eq(#shownOf(one.kit.grid), 5)
		one:Set("step", 1)
		truthy(#shownOf(one.kit.grid) <= 14, #shownOf(one.kit.grid))
		eq(#shownOf(one.kit.grid), #shownOf(one.kit.yLabels))
	end)

	it("`scale` log: each power as far as the next, zero on the lower edge with its true number under the pointer", function()
		local one = chart({ series = days(100, 1000, 10000, 0), scale = "log" })
		local lines, tall = shownOf(one.kit.lines), one.kit.geometry.tall
		near(start(lines[1])[4], 0, 0.01)
		near(finish(lines[1])[4], tall / 2, 0.01)
		near(finish(lines[2])[4], tall, 0.01)
		eq(finish(lines[3])[4], 0)
		hover(one, one.kit.geometry.wide - 1)
		deepEq(tip(), { "Thu", "You: 0" })
	end)

	it("`scale` names: the names of the addon on the axis and under the pointer", function()
		local ranks = { "Bronze", "Silver", "Gold" }
		local one = chart({ series = days(1, 2, 3), scale = "names", format = function(value) return ranks[value] end })
		deepEq(labels(one.kit.yLabels), ranks)
		near(start(one.kit.lines[1])[4], 0, 0.01)
		hover(one, 1)
		deepEq(tip(), { "Mon", "You: Bronze" })
	end)

	it("`scale` time: x is a moment, its dates are written, a missing day leaves its room", function()
		local points = {}
		for _, day in ipairs({ 1, 2, 3, 6 }) do points[#points + 1] = { x = time({ year = 2026, month = 12, day = day, hour = 0 }), y = day } end
		local one = chart({ series = { { text = "Online", points = points } }, scale = "time" })
		local lines, wide = shownOf(one.kit.lines), one.kit.geometry.wide
		near(finish(lines[1])[3], wide / 5, 0.01)
		near(start(lines[3])[3], wide * 2 / 5, 0.01)
		near(finish(lines[3])[3], wide, 0.01)
		deepEq(labels(one.kit.xLabels), { "06/12", "05/12", "04/12", "03/12", "02/12", "01/12" })
		hover(one, wide / 5)
		deepEq(tip(), { "02/12", "Online: 2" })
	end)

	it("`xText`, `yText`, `text` and `note`: the names of the axes, the title and its second line, also with nothing to draw", function()
		local one = chart({ series = days(1, 2), xText = "Day", yText = "Damage", text = "Your damage", note = "This week", empty = "Nothing yet" })
		local ground = one.kit.ground
		deepEq(labels(ground.titles), { "Your damage", "This week" })
		deepEq(labels(ground.bottomName), { "Day" })
		deepEq(labels(ground.leftName), { "Damage" })
		truthy(ground.bottomName[1]:GetBottom() >= one.kit.legend[1]:GetTop() - 0.01, "the legend is under it")
		one:Set("series", {})
		deepEq(labels(ground.titles), { "Your damage", "This week" })
		deepEq(labels(ground.leftName), {})
		eq(one.kit.empty:GetText(), "Nothing yet")
		one:Set("series", days(1, 2))
		deepEq(labels(ground.leftName), { "Damage" })
	end)

	it("`lines`: goals with their name at the end and their number in the legend, never in a colour of a series", function()
		local one = chart({ series = days(620, 710, 910), lines = { { value = 1500, text = "Goal" } } })
		deepEq(labels(one.kit.names), { "Goal", "You" })
		deepEq(labels(one.kit.legend), { "You", "Goal: 1500" })
		truthy(one.kit.ground.left.high >= 1500, "it is on the axis")
		painted(Mock.Look(shownOf(one.kit.ground.dashes)[1]).vertexColor, "text-2")
		painted(Mock.Look(one.kit.keys[2]).vertexColor, "text-2")
		hover(one, 1)
		deepEq(tip(), { "Mon", "You: 620" }, "a goal is no value of the day")
		one:Set("lines", {})
		eq(#shownOf(one.kit.ground.dashes), 0)
		deepEq(labels(one.kit.legend), { "You" })
	end)

	it("all of them, with every theme, size and width, and released", function()
		local one = chart({ series = days(620, 710, 910), text = "Your damage", note = "This week", xText = "Day", yText = "Damage",
			lines = { { value = 750, text = "Goal" } }, step = 100, atLeast = 400 })
		for _, theme in ipairs({ "aurora", "comet", "nebula" }) do
			Kit.Settings.Set("theme", theme)
			for _, size in ipairs({ 115, 130, 100 }) do
				Kit.Settings.Set("textSize", size)
				painted(Mock.Look(shownOf(one.kit.ground.dashes)[1]).vertexColor, "text-2")
				for _, width in ipairs({ 40, 200, 700 }) do one:Set("width", width) end
			end
		end
		local made = #one.kit.ground.dashes
		one:Set("width", 300)
		truthy(#shownOf(one.kit.ground.dashes) < made)
		one:Release()
		local again = chart({ series = days(1, 2) })
		eq(again, one)
		local ground = again.kit.ground
		eq(#shownOf(ground.titles) + #shownOf(ground.leftName) + #shownOf(ground.bottomName) + #shownOf(ground.dashes), 0)
		deepEq(Mock.errors, {})
	end)
end)
