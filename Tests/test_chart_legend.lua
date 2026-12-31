-- The legend, the tooltip and the wait of a chart (UI/Charts/ChartLegend, ChartTip, ChartWait), through LineChart, the first that holds them.
local ns, Kit, W, TEXTS, prefixes = nil, nil, nil, {}, 0

local function load()
	prefixes = prefixes + 1
	local saved = {}
	ns = { KitSettings = { name = "Example Addon", prefix = "ExampleLegend" .. prefixes, path = "Interface\\AddOns\\ExampleAddon\\",
		get = function(key) return saved[key] end, set = function(key, value) saved[key] = value end, watch = function() end,
		text = function(key) return TEXTS[key] end } }
	Mock.LoadList("Kit.xml", "ExampleAddon", ns)
	Mock.LoadFamily("UI/Charts/Charts.xml", "ExampleAddon", ns)
	Kit = ns.Kit
	W = Kit.Widgets
end

local function put(widget)
	widget:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 10, -10)
	return widget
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

local function labels(pool)
	local out = {}
	for _, one in ipairs(shownOf(pool)) do out[#out + 1] = one:GetText() end
	return out
end

local function painted(have, token)
	local r, g, b = Kit.Theme.Colour(token)
	near(have[1], r, 1e-6, token)
	near(have[2], g, 1e-6, token)
	near(have[3], b, 1e-6, token)
end

local function colour(region) return Mock.Look(region).vertexColor end

-- The part of the legend with these words.
local function name(one, words)
	for i, label in ipairs(one.kit.legend) do
		if label:IsShown() and label:GetText() == words then return one.kit.legendPart.parts[i], i end
	end
end

local function click(one, words) Mock.Click((name(one, words))) end

-- The lines of the plot in the colour of `token`.
local function lines(one, token)
	local out, r = {}, Kit.Theme.Colour(token)
	for _, line in ipairs(shownOf(one.kit.lines)) do
		if math.abs(colour(line)[1] - r) < 1e-6 then out[#out + 1] = line end
	end
	return out
end

-- Puts the pointer on the chart, at (x, y) of the plot.
local function hover(one, x, y)
	if not one.kit.hover:IsMouseOver() then Mock.Hover(one.kit.hover) end
	local plot = one.kit.plot
	local scale = plot:GetEffectiveScale()
	Mock.MoveMouse((plot:GetLeft() + x) * scale, (plot:GetBottom() + (y or 5)) * scale)
	Mock.NextFrame()
end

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

-- Two series of three days, the second much higher.
local function week()
	return { { text = "You", points = { { y = 10, text = "Mon" }, { y = 40, text = "Tue" }, { y = 25, text = "Wed" } } },
		{ text = "Other", points = { 300, 200, 1000 } } }
end

-- The edges of a region from those of the chart: left, right, top, bottom from its upper left corner.
local function box(one, region)
	return region:GetLeft() - one:GetLeft(), region:GetRight() - one:GetLeft(), one:GetTop() - region:GetTop(), one:GetTop() - region:GetBottom()
end

local function inside(one, region, note)
	local left, right, top, bottom = box(one, region)
	truthy(left >= -0.5 and top >= -0.5 and right <= one:GetWidth() + 0.5 and bottom <= one:GetHeight() + 0.5,
		(note or "") .. (" %.1f %.1f %.1f %.1f in %.0f x %.0f"):format(left, right, top, bottom, one:GetWidth(), one:GetHeight()))
end

describe("the legend of a chart", function()
	before_boot(function() TEXTS = {} load() end)

	it("is under the chart, or over it, or at a side, and the plot gives it the room", function()
		local one = chart({ series = week(), text = "Damage", note = "This week" })
		local plain = { wide = one.kit.geometry.wide, tall = one.kit.geometry.tall }
		local bottom = { box(one, one.kit.legend[1]) }
		truthy(bottom[4] <= 200.5 and bottom[3] > 150, "under")

		one:Set("legend", "top")
		local _, _, top1, bottom1 = box(one, one.kit.legend[1])
		local _, _, _, note = box(one, one.kit.ground.titles[2])
		local _, _, plotTop = box(one, one.kit.plot)
		truthy(top1 >= note - 0.5 and bottom1 <= plotTop, "under the title, over the plot")
		eq(one.kit.geometry.wide, plain.wide)
		near(one.kit.geometry.tall, plain.tall, 0.01)

		one:Set("legend", "left")
		local left1, right1 = box(one, one.kit.legend[1])
		local yLeft = box(one, one.kit.yLabels[1])
		truthy(left1 < 30 and right1 <= yLeft + 0.5, "before the words of the axis " .. left1 .. " " .. right1 .. " " .. yLeft)
		truthy(one.kit.geometry.wide < plain.wide and one.kit.geometry.tall > plain.tall)
		truthy(select(3, box(one, one.kit.legend[2])) > select(3, box(one, one.kit.legend[1])), "one under the other")

		one:Set("legend", "right")
		local far, _ = box(one, one.kit.legend[1])
		local _, plotRight = box(one, one.kit.plot)
		truthy(far > plotRight, "past the names at the end of the lines")
		for _, label in ipairs(shownOf(one.kit.legend)) do inside(one, label, "right") end

		one:Set("legend", "none")
		eq(#shownOf(one.kit.legend), 0)
		eq(#shownOf(one.kit.keys), 0)
		truthy(one.kit.geometry.tall > plain.tall)

		one:Set("legend", nil)
		near(one.kit.geometry.tall, plain.tall, 0.01)
		deepEq({ box(one, one.kit.legend[1]) }, bottom)
	end)

	it("a side legend with no room for one column goes under the chart", function()
		local series = {}
		for i = 1, 14 do series[i] = { text = "Series " .. i, points = { i, i + 1 } } end
		local one = chart({ series = series, legend = "right", height = 160 })
		local left1, _, top1 = box(one, one.kit.legend[1])
		local left2, _, top2 = box(one, one.kit.legend[2])
		truthy(left2 > left1 and math.abs(top1 - top2) < 0.5, "on a row")
		eq(#shownOf(one.kit.legend), 14)
		one:Set("height", 600)
		near(box(one, one.kit.legend[2]), (box(one, one.kit.legend[1])), 0.01)
		deepEq(Mock.errors, {})
	end)

	it("cuts a long name at a side, a third of the chart at the most, and gives more rows over and under", function()
		local long = ("a very long name "):rep(6)
		local series = { { text = long .. "1", points = { 1, 2 } }, { text = long .. "2", points = { 2, 3 } } }
		for _, side in ipairs({ "left", "right" }) do
			local one = chart({ series = series, legend = side, legendValues = true })
			for _, label in ipairs(shownOf(one.kit.legend)) do
				inside(one, label, side)
				truthy(label:GetWidth() <= 400 / 3)
				truthy(label:IsTruncated())
			end
			eq(#labels(one.kit.legend), 2)
			truthy(one.kit.geometry.wide > 100)
			one:Release()
		end
		for _, side in ipairs({ "top", "bottom" }) do
			local one = chart({ series = series, legend = side })
			local _, _, top1 = box(one, one.kit.legend[1])
			local _, _, top2 = box(one, one.kit.legend[2])
			truthy(top2 > top1 + 5, "a row each")
			for _, label in ipairs(shownOf(one.kit.legend)) do inside(one, label, side) end
			one:Release()
		end
	end)

	it("never asks less than nothing of a narrow or low chart", function()
		for _, side in ipairs({ "bottom", "top", "left", "right" }) do
			local one = chart({ series = week(), legend = side, legendValues = true, toggle = true, off = "Other", text = "Damage", yText = "Each" })
			for _, size in ipairs({ { 40, 20 }, { 1, 1 }, { 90, 60 }, { 700, 30 } }) do
				one:Set({ width = size[1], height = size[2] })
				truthy(one.kit.geometry.wide >= 1 and one.kit.geometry.tall >= 1, side)
				for _, label in ipairs(shownOf(one.kit.legend)) do truthy(label:GetWidth() >= 1) end
			end
			one:Release()
		end
		deepEq(Mock.errors, {})
	end)

	it("`legendValues` writes beside each name its last value, a hole passed over, and not one the game hides", function()
		local secret = Mock.Secret(99)
		local one = chart({ series = { { text = "A", points = { 1, 2, 3, false, secret } }, { text = "B", points = { false, false } },
			{ text = Mock.Secret("name"), points = { 7 } } }, legendValues = true, format = function(value) return value .. " g" end,
			lines = { { value = 2, text = "Goal" } } })
		local parts = one.kit.legendPart.parts
		eq(parts[1].kit.value:GetText(), "3 g")
		truthy(parts[2].kit.value == nil or not parts[2].kit.value:IsShown(), "no value, no number")
		eq(parts[3].kit.value:GetText(), "7 g")
		truthy(issecretvalue(one.kit.legend[3]:GetText()))
		eq(one.kit.legend[4]:GetText(), "Goal: 2 g", "a goal has its number already")
		truthy(parts[4].kit.value == nil or not parts[4].kit.value:IsShown())
		local numbers = colour(parts[1].kit.value) or { parts[1].kit.value:GetTextColor() }
		painted(numbers, "text-1")
		one:Set("format", function() return Mock.Secret("hidden") end)
		truthy(issecretvalue(parts[1].kit.value:GetText()))
		one:Set({ legendValues = false, format = nil })
		truthy(not parts[1].kit.value:IsShown())
		deepEq(Mock.errors, {})
	end)

	it("never cuts a number: without room it leaves it out", function()
		local one = chart({ series = { { text = "Gathered", points = { 123456789 } } }, legendValues = true, width = 60 })
		local value = one.kit.legendPart.parts[1].kit.value
		truthy(not value:IsShown())
		one:Set("width", 400)
		truthy(value:IsShown())
		eq(value:GetText(), "123456789")
		falsy(value:IsTruncated())
	end)

	it("without `toggle` the names take no mouse and no key, and hidden series are still hidden by `off`", function()
		local one = chart({ series = week() })
		local part = name(one, "You")
		raises(function() Mock.Click(part) end, "mouse is not enabled")
		local form = Kit.Keys.Form(UIParent)
		one:Set("form", form)
		falsy(form:Focus(), "nothing of it is a stop of Tab")
		one:Set("off", { "Other" })
		eq(#shownOf(one.kit.lines), 2)
		eq(#lines(one, "series-1"), 2)
		truthy(name(one, "Other"), "its name stays in the legend")
	end)
end)

describe("a name of the legend", function()
	before_boot(function() TEXTS = { KIT_ALL_HIDDEN = "All hidden" } load() end)

	it("hides its series and brings it back, the scale is that of what is drawn, and the others keep their colours", function()
		local heard = {}
		local one = chart({ series = week(), toggle = true, onChange = function(widget, off) heard[#heard + 1] = { widget, off } end })
		deepEq(labels(one.kit.yLabels), { "0", "500", "1000" })
		local _, edge = box(one, one.kit.plot)
		click(one, "Other")
		deepEq(heard[1][2], { "Other" })
		eq(heard[1][1], one)
		deepEq(one:Get("off"), { "Other" })
		deepEq(labels(one.kit.yLabels), { "0", "10", "20", "30", "40" })
		near(select(2, box(one, one.kit.plot)), edge, 0.01, "the room of the names at the right stays")
		eq(#shownOf(one.kit.lines), 2)
		painted(colour(one.kit.lines[1]), "series-1")
		deepEq(labels(one.kit.names), { "You" })
		-- the hidden name is struck through and weaker, with its own colour still
		local part = name(one, "Other")
		truthy(part.kit.strike:IsShown())
		near(select(4, one.kit.legend[2]:GetTextColor()), Kit.ThemeData.veils.off, 1e-6)
		painted(colour(one.kit.keys[2]), "series-2")
		click(one, "Other")
		deepEq(heard[2][2], {})
		truthy(not part.kit.strike:IsShown())
		eq(#shownOf(one.kit.lines), 4)
		deepEq(labels(one.kit.yLabels), { "0", "500", "1000" })
		click(one, "You")
		painted(colour(one.kit.lines[1]), "series-2")
		deepEq(Mock.errors, {})
	end)

	it("under the pointer leaves the others faint, and as before when it leaves", function()
		local one = chart({ series = week(), toggle = true, lines = { { value = 500, text = "Goal" } } })
		local part = name(one, "You")
		local faint = Kit.ThemeData.veils.faint
		Mock.Hover(part)
		for _, line in ipairs(lines(one, "series-1")) do near(line:GetAlpha(), 1, 1e-6) end
		for _, line in ipairs(lines(one, "series-2")) do near(line:GetAlpha(), faint, 1e-6) end
		near(select(4, one.kit.ground.ends[2]:GetTextColor()), faint, 1e-6, "its name at the end too")
		near(select(4, one.kit.ground.ends[1]:GetTextColor()), 1, 1e-6)
		near(part.kit.parts.layer:GetAlpha(), Kit.ThemeData.states.hover.layer, 0.5)
		-- a theme that changes keeps it
		Kit.Settings.Set("theme", "comet")
		near(lines(one, "series-2")[1]:GetAlpha(), faint, 1e-6)
		Mock.Unhover(part)
		for _, line in ipairs(shownOf(one.kit.lines)) do near(line:GetAlpha(), 1, 1e-6) end
		-- on a hidden one, and on a goal, nothing is faint
		click(one, "Other")
		Mock.Hover((name(one, "Other")))
		for _, line in ipairs(shownOf(one.kit.lines)) do near(line:GetAlpha(), 1, 1e-6) end
		Mock.Unhover((name(one, "Other")))
		local goal = name(one, "Goal: 500")
		raises(function() Mock.Click(goal) end, "mouse is not enabled")   -- a goal is no series
		truthy(#shownOf(one.kit.ground.dashes) > 0)
	end)

	it("keeps what is hidden through a change of theme and of size", function()
		local one = chart({ series = week(), toggle = true, legendValues = true, off = "Other" })
		Kit.Settings.Set("theme", "aurora")
		one:Set({ width = 320, height = 240 })
		local part = name(one, "Other")
		truthy(part.kit.strike:IsShown())
		near(select(4, one.kit.legend[2]:GetTextColor()), Kit.ThemeData.veils.off, 1e-6)
		near(colour(one.kit.keys[2]) and select(4, unpack(colour(one.kit.keys[2]))) or one.kit.keys[2]:GetAlpha(), Kit.ThemeData.veils.off, 1e-6)
		painted(colour(one.kit.keys[2]), "series-2")
		painted({ one.kit.legend[1]:GetTextColor() }, "text-2")
		eq(#shownOf(one.kit.lines), 2)
		painted(colour(one.kit.lines[1]), "series-1")
		deepEq(Mock.errors, {})
	end)

	it("all of them hidden: says it, keeps the legend and the scale, and brings them back", function()
		local one = chart({ series = week(), toggle = true, lines = { { value = 500, text = "Goal" } } })
		click(one, "You")
		click(one, "Other")
		eq(#shownOf(one.kit.lines) + #shownOf(one.kit.dots), 0)
		truthy(one.kit.empty:IsShown())
		eq(one.kit.empty:GetText(), "All hidden")
		truthy(one.kit.plot:IsShown())
		eq(#shownOf(one.kit.legend), 3)
		truthy(#shownOf(one.kit.ground.dashes) > 0, "the goal stays")
		deepEq(labels(one.kit.yLabels), { "0", "500", "1000" })
		hover(one, one.kit.geometry.wide / 2)
		deepEq(tip(), {})
		click(one, "You")
		falsy(one.kit.empty:IsShown())
		eq(#shownOf(one.kit.lines), 2)
		deepEq(Mock.errors, {})
	end)

	it("says nothing where the addon has no words for it, and breaks nothing", function()
		TEXTS = {}
		local one = chart({ series = week(), toggle = true, off = { "You", "Other" } })
		falsy(one.kit.empty:IsShown())
		eq(#shownOf(one.kit.lines), 0)
		deepEq(Mock.errors, {})
	end)

	it("the choice stays when new data come, by id, by name and by place, and with a series less", function()
		local one = chart({ toggle = true, series = { { id = "a", text = "You", points = { 1, 2 } }, { id = "b", text = "Other", points = { 3, 4 } } } })
		click(one, "Other")
		deepEq(one:Get("off"), { "b" })
		-- another name, the same id
		one:Set("series", { { id = "a", text = "You (2)", points = { 1, 2 } }, { id = "b", text = "Other (9)", points = { 30, 40 } } })
		eq(#shownOf(one.kit.lines), 1)
		painted(colour(one.kit.lines[1]), "series-1")
		truthy(name(one, "Other (9)").kit.strike:IsShown())
		-- one less: the hidden one is gone, and comes back hidden
		one:Set("series", { { id = "a", text = "You", points = { 1, 2 } } })
		eq(#shownOf(one.kit.lines), 1)
		deepEq(one:Get("off"), { "b" })
		one:Set("series", { { id = "a", text = "You", points = { 1, 2 } }, { id = "b", text = "Other", points = { 3, 4 } } })
		eq(#shownOf(one.kit.lines), 1)
		-- by name, and by place where the game hides the name; a name twice is the place for the second
		one:Set({ off = { "Gold" }, series = { { text = "Silver", points = { 1, 2 } }, { text = "Gold", points = { 3, 4 } } } })
		eq(#shownOf(one.kit.lines), 1)
		painted(colour(one.kit.lines[1]), "series-1")
		one:Set({ off = 1, series = { { text = Mock.Secret("name"), points = { 1, 2 } }, { text = "Gold", points = { 3, 4 } } } })
		painted(colour(one.kit.lines[1]), "series-2")
		one:Set({ off = { 2 }, series = { { text = "Gold", points = { 1, 2 } }, { text = "Gold", points = { 3, 4 } } } })
		eq(#shownOf(one.kit.lines), 1)
		painted(colour(one.kit.lines[1]), "series-1")
		deepEq(Mock.errors, {})
	end)

	it("is reached by the keyboard: one stop of Tab, the arrows move, Space hides", function()
		local parent = CreateFrame("Frame", nil, UIParent)
		parent:SetAllPoints()
		local form = Kit.Keys.Form(parent)
		local heard = 0
		local one = chart({ series = week(), toggle = true, form = form, onChange = function() heard = heard + 1 end,
			lines = { { value = 500, text = "Goal" } } })
		truthy(form:Focus())
		local you, other = name(one, "You"), name(one, "Other")
		truthy(you.kit.flags.focus)
		truthy(you.kit.parts.ring:IsShown(), "the ring of the kit")
		near(lines(one, "series-2")[1]:GetAlpha(), Kit.ThemeData.veils.faint, 1e-6, "as under the pointer")
		local function key(which)
			Mock.Key(which)
			Mock.NextFrame()
		end
		key("RIGHT")
		truthy(other.kit.flags.focus and not you.kit.flags.focus)
		key("RIGHT")
		truthy(you.kit.flags.focus, "round, and past the goal")
		key("UP")
		truthy(other.kit.flags.focus)
		key("SPACE")
		eq(heard, 1)
		eq(#shownOf(one.kit.lines), 2)
		truthy(other.kit.flags.focus, "the keyboard stays on it when the chart is drawn again")
		key("SPACE")
		eq(heard, 2)
		eq(#shownOf(one.kit.lines), 4)
		-- the next stop of Tab is not this one again
		local after = W.LineChart(parent, { series = week(), toggle = true, form = form, width = 300, height = 100 })
		after:SetPoint("TOPLEFT", parent, "TOPLEFT", 10, -300)
		key("TAB")
		truthy(after.kit.legendPart.parts[1].kit.flags.focus)
		falsy(one.kit.legendPart.parts[1].kit.flags.focus or one.kit.legendPart.parts[2].kit.flags.focus)
		one:Set("toggle", false)
		truthy(form:Focus(), "the other is still there")
		truthy(after.kit.legendPart.parts[1].kit.flags.focus)
		after:Set("series", {})
		falsy(form:Focus(), "with nothing to press there is no stop")
		deepEq(Mock.errors, {})
	end)
end)

describe("the tooltip of a chart", function()
	before_boot(function() TEXTS = { KIT_TIME_DAY = "%d/%m" } load() end)

	local function gaps()
		return { { text = "A", points = { { y = 10, text = "Mon" }, { y = false, text = "Tue" }, { y = 30, text = "Wed" } } },
			{ text = "B", points = { 10, 20, 30 } } }
	end

	it("`tip = \"all\"` is what it was: every series at that x, without the hidden ones", function()
		local one = chart({ series = gaps() })
		hover(one, 1)
		deepEq(tip(), { "Mon", "A: 10", "B: 10" })
		one:Set("off", "A")
		hover(one, 2)
		deepEq(tip(), { "Mon", "B: 10" })
		eq(#shownOf(one.kit.marks), 1)
		-- the pointer goes on the x of what is drawn: an x of a hidden series alone is not asked for
		one:Set("series", { { text = "A", points = { { x = 1, y = 1 }, { x = 5, y = 5 } } }, { text = "B", points = { { x = 1, y = 2 }, { x = 10, y = 3 } } } })
		hover(one, one.kit.geometry.x(5))
		eq(one.kit.columns[one.kit.at].x, 1)
		hover(one, one.kit.geometry.wide - 1)
		deepEq(tip(), { "B: 3" })
	end)

	it("`tip = \"point\"` says only the nearest point, both at one place, and nothing far from all", function()
		local one = chart({ series = gaps(), tip = "point" })
		local g = one.kit.geometry
		hover(one, 0, g.y(10) + 3)
		deepEq(tip(), { "Mon", "A: 10", "B: 10" }, "two at one place")
		eq(#shownOf(one.kit.marks), 2)
		falsy(one.kit.guide:IsShown())
		-- A has a hole on Tuesday
		hover(one, g.wide / 2 + 4, g.y(20))
		deepEq(tip(), { "Tue", "B: 20" })
		eq(#shownOf(one.kit.marks), 1)
		hover(one, g.wide / 2, g.y(20) + 40)
		deepEq(tip(), {})
		eq(#shownOf(one.kit.marks), 0)
		hover(one, g.wide, g.y(30))
		deepEq(tip(), { "Wed", "A: 30", "B: 30" })
		one:Set("off", "A")
		g = one.kit.geometry
		hover(one, g.wide, g.y(30))
		deepEq(tip(), { "Wed", "B: 30" }, "the data came under the pointer")
		Mock.Unhover(one.kit.hover)
		Mock.NextFrame()
		deepEq(tip(), {})
		eq(#shownOf(one.kit.marks), 0)
		deepEq(Mock.errors, {})
	end)

	it("finds a point among thousands, where the line is thinned", function()
		local points = {}
		for i = 1, 5000 do points[i] = i % 50 end
		points[2500] = 400
		local one = chart({ series = { { text = "A", points = points } }, tip = "point" })
		local g = one.kit.geometry
		hover(one, g.x(2500), g.y(400))
		deepEq(tip(), { "A: 400" })
	end)

	it("`tipText` adds the line of the addon, given what is under the pointer", function()
		local heard
		local one = chart({ series = gaps(), tipText = function(at)
			heard = at
			local sum = 0
			for _, value in ipairs(at.values) do sum = sum + value.value end
			return "Total: " .. sum
		end })
		hover(one, 1)
		deepEq(tip(), { "Mon", "A: 10", "B: 10", "Total: 20" })
		deepEq({ heard.x, heard.text }, { 1, "Mon" })
		deepEq(heard.values, { { id = "A", text = "A", value = 10 }, { id = "B", text = "B", value = 10 } })
		hover(one, one.kit.geometry.wide / 2)
		deepEq(tip(), { "Tue", "B: 20", "Total: 20" }, "a hole is left out")
		one:Set({ tipText = function() return "one\ntwo" end })
		hover(one, 1)
		deepEq(tip(), { "Mon", "A: 10", "B: 10", "one", "two" })
		one:Set("tipText", function() return { text = "careful", token = "warning" } end)
		hover(one, one.kit.geometry.wide / 2)
		deepEq(tip(), { "Tue", "B: 20", "careful" })
	end)

	it("`tipText` that gives nothing, a hidden text or an error: the chart says the rest", function()
		local one = chart({ series = gaps(), tipText = function() end })
		hover(one, 1)
		deepEq(tip(), { "Mon", "A: 10", "B: 10" })
		one:Set("tipText", function() return true end)
		hover(one, one.kit.geometry.wide / 2)
		deepEq(tip(), { "Tue", "B: 20" }, "what is no words is not written")
		local secret = Mock.Secret("hidden")
		one:Set("tipText", function() return secret end)
		hover(one, 1)
		eq(#tip(), 4)
		truthy(issecretvalue(tip()[4]))
		one:Set("tipText", function() error("wanted") end)
		hover(one, one.kit.geometry.wide / 2)
		deepEq(tip(), { "Tue", "B: 20" })
		truthy(#Mock.errors >= 1)
		contains(Mock.errors[1].message, "wanted")
		Mock.ClearErrors()
		truthy(one.kit.guide:IsShown())
	end)

	it("with a hidden name the line is written, not compared", function()
		local one = chart({ series = { { text = Mock.Secret("name"), points = { 1, 2 } } }, tip = "point" })
		hover(one, 0, one.kit.geometry.y(1))
		truthy(issecretvalue(tip()[1]))
		deepEq(Mock.errors, {})
	end)
end)

describe("a chart that waits", function()
	before_boot(function() TEXTS = { KIT_LOADING = "Gathering" } load() end)

	it("`loading` shows the words and a pulsing bar in place of the drawing, and the chart back after", function()
		local one = chart({ series = week(), text = "Damage", toggle = true, loading = true })
		eq(#shownOf(one.kit.lines) + #shownOf(one.kit.legend) + #shownOf(one.kit.yLabels), 0)
		falsy(one.kit.plot:IsShown())
		falsy(one.kit.hover:IsShown())
		deepEq(labels(one.kit.ground.titles), { "Damage" })
		local wait = one.kit.wait
		eq(wait.words:GetText(), "Gathering")
		truthy(wait.skeleton:IsShown())
		eq(wait.skeleton.kit.component.name, "Placeholder")
		inside(one, wait.words, "words")
		inside(one, wait.skeleton, "bar")
		truthy(select(3, box(one, wait.skeleton)) >= select(4, box(one, wait.words)), "under the words")
		eq(wait.skeleton:GetWidth(), 220)
		Kit.Settings.Set("animations", false)
		local still = wait.skeleton.kit.ground:GetAlpha()
		Mock.Advance(0.5)
		near(wait.skeleton.kit.ground:GetAlpha(), still, 1e-6, "no motion with the animations off")
		local skeleton = wait.skeleton
		one:Set("loading", false)
		eq(#shownOf(one.kit.lines), 4)
		falsy(wait.words:IsShown())
		truthy(skeleton.kit.released)
		eq(wait.skeleton, nil)
		deepEq(Mock.errors, {})
	end)

	it("`progress` is how far, with a bar of the kit, hidden too", function()
		local one = chart({ series = week(), loading = true, progress = 0.62 })
		local wait = one.kit.wait
		eq(wait.skeleton, nil)
		local bar = wait.bar
		eq(bar:Get("value"), 0.62)
		eq(bar:Get("max"), 1)
		one:Set("progress", 0.9)
		eq(wait.bar, bar)
		eq(bar:Get("value"), 0.9)
		one:Set("progress", Mock.Secret(0.5))
		truthy(issecretvalue(bar:Get("value")))
		one:Set("progress", nil)
		truthy(bar.kit.released)
		truthy(wait.skeleton:IsShown())
		one:Set("width", 80)
		eq(wait.skeleton:GetWidth(), 80, "never wider than the chart")
		raises(function() one:Set("progress", 2) end, "progress cannot be 2")
		deepEq(Mock.errors, {})
	end)

	it("says nothing without the words of the addon, waits with no data too, and is released clean", function()
		TEXTS = {}
		local one = chart({ series = {}, loading = true })
		falsy(one.kit.wait.words:IsShown())
		truthy(one.kit.wait.skeleton:IsShown())
		one:Release()
		local again = chart({ series = week() })
		eq(again, one)
		eq(again.kit.wait.skeleton, nil)
		falsy(again.kit.wait.words:IsShown())
		eq(#shownOf(again.kit.lines), 4)
		deepEq(Mock.errors, {})
	end)

	it("a released chart with all of these begins anew", function()
		local form = Kit.Keys.Form(UIParent)
		local one = chart({ series = week(), toggle = true, off = "You", legend = "left", legendValues = true, form = form, tip = "point",
			tipText = function() return "x" end })
		form:Focus()
		one:Release()
		falsy(form:Focus(), "out of the form")
		local again = chart({ series = week() })
		eq(again, one)
		eq(#shownOf(again.kit.lines), 4)
		for _, part in ipairs(shownOf(again.kit.legendPart.parts)) do
			truthy(part.kit.strike == nil or not part.kit.strike:IsShown())
			falsy(part.kit.value and part.kit.value:IsShown())
			raises(function() Mock.Click(part) end, "mouse is not enabled")
			falsy(part.kit.flags.focus or part.kit.flags.hover)
		end
		deepEq(labels(again.kit.legend), { "You", "Other" })
		near(select(4, again.kit.legend[1]:GetTextColor()), 1, 1e-6)
		deepEq(Mock.errors, {})
	end)
end)
