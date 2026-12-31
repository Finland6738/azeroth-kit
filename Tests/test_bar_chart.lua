-- BarChart (UI/Charts/BarChart and its parts): the columns and the bars that lie. What every component does is in test_components.lua; the legend,
-- the tooltip and the wait that it holds are in test_chart_legend.lua.
local ns, Kit, W, TEXTS, saved, prefixes = nil, nil, nil, {}, {}, 0
local grown, groups = {}, {}

local function load()
	prefixes = prefixes + 1
	saved = {}
	ns = { KitSettings = { name = "Example Addon", prefix = "ExampleBars" .. prefixes, path = "Interface\\AddOns\\ExampleAddon\\",
		get = function(key) return saved[key] end, set = function(key, value) saved[key] = value end, watch = function() end,
		text = function(key) return TEXTS[key] end } }
	Mock.LoadList("Kit.xml", "ExampleAddon", ns)
	Mock.LoadFamily("UI/Charts/Charts.xml", "ExampleAddon", ns)
	Kit = ns.Kit
	W = Kit.Widgets
end

-- What grows at the entry, and the groups that move it.
local function watch()
	grown, groups = {}, {}
	local Motion = Kit.Motion
	local real = Motion.Grow
	Motion.Grow = function(region, ...)
		if not region.watched then
			region.watched = true
			local make = region.CreateAnimationGroup
			region.CreateAnimationGroup = function(self, ...)
				local group = make(self, ...)
				groups[#groups + 1] = group
				return group
			end
		end
		local moves = real(region, ...)
		grown[#grown + 1] = { region, ... }
		grown[#grown].moves = moves
		return moves
	end
end

local function playing()
	local n = 0
	for _, group in ipairs(groups) do
		if group:IsPlaying() then n = n + 1 end
	end
	return n
end

local function put(widget)
	widget:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 10, -10)
	return widget
end

local function chart(options)
	options.width = options.width or 400
	options.height = options.height or 200
	return put(W.BarChart(UIParent, options))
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

local function painted(have, token, note)
	local r, g, b = Kit.Theme.Colour(token)
	near(have[1], r, 1e-6, note or token)
	near(have[2], g, 1e-6, note or token)
	near(have[3], b, 1e-6, note or token)
end

local function colour(region) return Mock.Look(region).vertexColor end

-- The columns that are drawn, in order.
local function bars(one)
	local out = {}
	for i = 1, one.kit.bars.count do out[i] = one.kit.bars.bars[i] end
	return out
end

-- Those of the series `i`.
local function of(one, i)
	local out = {}
	for _, bar in ipairs(bars(one)) do
		if bar.series == i then out[#out + 1] = bar end
	end
	return out
end

local function corners(bar)
	local out = {}
	for _, piece in ipairs(bar.pieces) do
		if piece.corner then out[#out + 1] = piece end
	end
	return out
end

-- Where the round corners are: "top", "bottom", "left", "right".
local function round(bar)
	local where = {}
	for _, piece in ipairs(corners(bar)) do
		if bar.upright then
			where[piece.y + piece.tall >= bar.y + bar.tall and "top" or "bottom"] = true
		else
			where[piece.x + piece.wide >= bar.x + bar.wide and "right" or "left"] = true
		end
	end
	return where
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

-- Three days of two series.
local function two()
	return { { text = "You", points = { { y = 10, text = "Mon" }, { y = 40, text = "Tue" }, { y = 25, text = "Wed" } } },
		{ text = "Other", points = { 30, 20, 100 } } }
end

local function piles()
	return { { text = "Quests", points = { { y = 10, text = "Mon" }, { y = 20, text = "Tue" } } },
		{ text = "Kills", points = { 30, -15 } }, { text = "Dungeons", points = { 5, 25 } } }
end

describe("a chart of columns", function()
	before_boot(function() TEXTS = {} load() end)

	it("draws a column for each value, side by side, from the line of zero, in the colour of its series", function()
		local one = chart({ series = two() })
		local g = one.kit.geometry
		eq(one.kit.bars.count, 6)
		local zero = g.y(0)
		eq(zero, 0)
		for i, bar in ipairs(of(one, 1)) do
			eq(bar.y, 0)
			near(bar.tall, g.y(one.kit.columns[i].values[1]), 1)
			truthy(bar.wide <= 24 and bar.wide >= 1)
			painted(colour(bar.pieces[1].texture), "series-1")
		end
		painted(colour(of(one, 2)[1].pieces[1].texture), "series-2")
		for i, bar in ipairs(of(one, 1)) do
			local beside = of(one, 2)[i]
			eq(beside.x, bar.x + bar.wide + 2, "two points of ground between the two of a day")
		end
		truthy(of(one, 1)[2].x > of(one, 2)[1].x + of(one, 2)[1].wide + 1, "the days apart")
		deepEq(labels(one.kit.xLabels), { "Wed", "Tue", "Mon" }, "every word, from the last back")
		deepEq(labels(one.kit.legend), { "You", "Other" })
		deepEq(labels(one.kit.yLabels), { "0", "50", "100" })
		eq(#shownOf(one.kit.lines), 0)
		truthy(one.kit.zero:IsShown())
		eq(#shownOf(one.kit.names), 0, "no name at the end of a column")
		-- the mark of a column in the legend is a square
		eq(one.kit.keys[1]:GetWidth(), one.kit.keys[1]:GetHeight())
		deepEq(Mock.errors, {})
	end)

	it("is at most 24 wide, however much room there is", function()
		local one = chart({ series = { { points = { 1, 2 } } }, width = 900 })
		for _, bar in ipairs(bars(one)) do eq(bar.wide, 24) end
	end)

	it("is round only at the end of the value, and square on the zero; under zero it goes down, round at the bottom", function()
		local one = chart({ series = { { points = { 50, -50 } } } })
		local up, down = bars(one)[1], bars(one)[2]
		deepEq(round(up), { top = true })
		deepEq(round(down), { bottom = true })
		eq(#corners(up), 2)
		local zero = one.kit.geometry.y(0)
		truthy(zero > 0 and zero < one.kit.geometry.tall)
		near(up.y, zero, 1)
		near(down.y + down.tall, zero, 1)
		truthy(one.kit.zero:IsShown())
		local _, _, _, _, y = one.kit.zero:GetPoint(1)
		near(y, zero, 1)
		-- every piece of a column lies inside it, and none on another
		local area = 0
		for _, piece in ipairs(up.pieces) do
			truthy(piece.x >= up.x and piece.x + piece.wide <= up.x + up.wide and piece.y >= up.y and piece.y + piece.tall <= up.y + up.tall)
			area = area + piece.wide * piece.tall
		end
		eq(area, up.wide * up.tall)
	end)

	it("takes the radius of a column from the theme: with none every corner is square", function()
		Kit.ThemeData.radius.column = 0
		local one = chart({ series = { { points = { 50 } } } })
		eq(#corners(bars(one)[1]), 0)
		eq(#bars(one)[1].pieces, 1)
	end)

	it("keeps zero on the scale whatever `min`, `max` and `atLeast` say, unless the points go from a value to another", function()
		local one = chart({ series = { { points = { 20, 30 } } }, min = 10, atLeast = 15 })
		eq(one.kit.geometry.y(0), 0)
		eq(bars(one)[1].y, 0)
		one:Release()
		one = chart({ series = { { points = { -20, -30 } } }, max = -10, atMost = -15 })
		near(one.kit.geometry.y(0), one.kit.geometry.tall, 0.01)
		near(bars(one)[1].y + bars(one)[1].tall, one.kit.geometry.tall, 1)
	end)

	it("draws a zero a point high, found under the pointer, and all zeros without an error", function()
		local one = chart({ series = { { text = "A", points = { { y = 0, text = "Mon" }, 10 } } } })
		local zero = bars(one)[1]
		eq(zero.tall, 1)
		eq(#corners(zero), 0)
		hover(one, zero.x + 1, 0)
		deepEq(tip(), { "Mon", "A: 0" })
		one:Set("series", { { points = { 0, 0, 0 } } })
		eq(one.kit.bars.count, 3)
		for _, bar in ipairs(bars(one)) do eq(bar.tall, 1) end
		deepEq(Mock.errors, {})
	end)

	it("puts one column alone in the middle", function()
		local one = chart({ series = { { points = { 7 } } } })
		local bar = bars(one)[1]
		eq(bar.wide, 24)
		near(bar.x + bar.wide / 2, one.kit.geometry.wide / 2, 1)
		one:Set("series", { { points = { { x = _G.time(), y = 7 } } } })
		one:Set("scale", "time")
		near(bars(one)[1].x + bars(one)[1].wide / 2, one.kit.geometry.wide / 2, 1)
		deepEq(Mock.errors, {})
	end)

	it("says `empty` when no series has a value, also with goals", function()
		local one = chart({ series = two(), empty = "Nothing yet", lines = { { value = 5, text = "Goal" } } })
		for _, series in ipairs({ {}, { { points = { false, false } } }, { { points = { Mock.Secret(3) } } } }) do
			one:Set("series", series)
			truthy(one.kit.empty:IsShown())
			eq(one.kit.empty:GetText(), "Nothing yet")
			eq(one.kit.bars.count, 0)
			eq(#shownOf(one.kit.bars.rects), 0)
			eq(#shownOf(one.kit.bars.corners), 0)
			falsy(one.kit.zero:IsShown())
		end
		deepEq(Mock.errors, {})
	end)

	it("leaves out what the game hides and what is not a number, without reading it", function()
		local secret = Mock.Secret(50)
		local one = chart({ series = { { text = Mock.Secret("name"), points = { 1, secret, 3, 0 / 0, math.huge, "6", { y = secret }, 9 } } } })
		eq(one.kit.bars.count, 3)
		deepEq(Mock.errors, {})
	end)

	it("with more x than room draws near ones as one, never thinner than a point, the furthest from zero of each side", function()
		local points = {}
		for i = 1, 500 do points[i] = math.sin(i / 7) * 10 end
		points[123], points[321] = 99, -77
		local one = chart({ series = { { points = points } }, width = 200 })
		local g = one.kit.geometry
		truthy(one.kit.bars.count > 20 and one.kit.bars.count < 2 * g.wide, one.kit.bars.count .. " for " .. g.wide)
		local highest, lowest = 0, g.tall
		for _, bar in ipairs(bars(one)) do
			truthy(bar.wide >= 1 and bar.tall >= 1)
			truthy(bar.x >= -1 and bar.x + bar.wide <= g.wide + 1)
			highest, lowest = math.max(highest, bar.y + bar.tall), math.min(lowest, bar.y)
		end
		near(highest, g.y(99), 1.5)
		near(lowest, g.y(-77), 1.5)
		-- the pointer still says one x
		hover(one, g.wide / 2)
		eq(#tip(), 1)
		-- and a chart with hardly any room draws what it can, without a freeze
		for _, size in ipairs({ { 1, 1 }, { 30, 20 }, { 60, 400 } }) do
			one:Set({ width = size[1], height = size[2] })
			for _, bar in ipairs(bars(one)) do truthy(bar.wide >= 1 and bar.tall >= 1) end
		end
		deepEq(Mock.errors, {})
	end)

	it("with more x than room keeps the tallest pile, and of a range the lowest and the highest", function()
		local a, b, from = {}, {}, {}
		for i = 1, 300 do
			a[i], b[i] = 1, 2
			from[i] = { from = 10 - i % 3, to = 12 + i % 5 }
		end
		a[150], b[150] = 40, 50
		from[77] = { from = 2, to = 30 }
		local one = chart({ series = { { points = a }, { points = b } }, stacked = true, width = 120 })
		local high = 0
		for _, bar in ipairs(bars(one)) do high = math.max(high, bar.y + bar.tall) end
		near(high, one.kit.geometry.y(90), 1.5)
		truthy(one.kit.bars.count < 200)
		one:Set({ stacked = false, range = true, series = { { points = from } } })
		local low, top = math.huge, 0
		for _, bar in ipairs(bars(one)) do low, top = math.min(low, bar.y), math.max(top, bar.y + bar.tall) end
		near(low, one.kit.geometry.y(2), 1.5)
		near(top, one.kit.geometry.y(30), 1.5)
		deepEq(Mock.errors, {})
	end)
end)

describe("columns one on the other", function()
	before_boot(function() TEXTS = {} load() end)

	it("pile up over zero and down under it, apart, with two points of ground, round only at the ends", function()
		local one = chart({ series = piles(), stacked = true })
		local g = one.kit.geometry
		eq(one.kit.bars.count, 6)
		local quests, kills, dungeons = of(one, 1), of(one, 2), of(one, 3)
		eq(quests[1].x, kills[1].x)
		eq(kills[1].x, dungeons[1].x)
		-- Monday: 10, 30 and 5 one on the other
		near(quests[1].y, 0 + g.y(0), 1)
		near(kills[1].y, quests[1].y + quests[1].tall + 2, 1)
		near(dungeons[1].y, kills[1].y + kills[1].tall + 2, 1)
		near(dungeons[1].y + dungeons[1].tall, g.y(45), 1)
		deepEq(round(quests[1]), {})
		deepEq(round(kills[1]), {})
		deepEq(round(dungeons[1]), { top = true })
		-- Tuesday: -15 under zero, the others over it
		near(kills[2].y + kills[2].tall, g.y(0) - 2, 1)
		near(kills[2].y, g.y(-15), 1)
		deepEq(round(kills[2]), { bottom = true })
		near(dungeons[2].y + dungeons[2].tall, g.y(45), 1)
		deepEq(Mock.errors, {})
	end)

	it("widen the scale to what is drawn, not to the values alone", function()
		local one = chart({ series = { { points = { 60 } }, { points = { 70 } } } })
		deepEq(labels(one.kit.yLabels), { "0", "20", "40", "60", "80" })
		one:Set("stacked", true)
		deepEq(labels(one.kit.yLabels), { "0", "50", "100", "150" })
	end)

	it("skip a zero, which the tooltip still says", function()
		local one = chart({ series = { { text = "A", points = { 4 } }, { text = "B", points = { 0 } } }, stacked = true })
		eq(one.kit.bars.count, 1)
		deepEq(round(bars(one)[1]), { top = true })
		hover(one, bars(one)[1].x + 2)
		deepEq(tip(), { "A: 4", "B: 0" })
	end)

	it("say their total under the pointer only with the word of the addon, and never over a hole", function()
		local secret = Mock.Secret(9)
		local series = { { text = "A", points = { 1, 2, 3 } }, { text = "B", points = { 4, secret, false } }, { text = "C", points = { 5, 6, 7 } } }
		local one = chart({ series = series, stacked = true })
		local first = of(one, 1)
		hover(one, first[1].x + 2)
		deepEq(tip(), { "A: 1", "B: 4", "C: 5" }, "no word, no total")
		TEXTS.KIT_TOTAL = "Total"
		one:Set("series", series)
		hover(one, of(one, 1)[2].x + 2)
		hover(one, of(one, 1)[1].x + 2)
		deepEq(tip(), { "A: 1", "B: 4", "C: 5", "Total: 10" })
		for i = 2, 3 do
			hover(one, of(one, 1)[i].x + 2)
			local said = tip()
			eq(#said, 2, "the hidden and the missing are not said, nor added")
			eq(said[1], "A: " .. i)
		end
		-- what stands on the hole is drawn on what is known
		local c, a = of(one, 3)[2], of(one, 1)[2]
		near(c.y, a.y + a.tall + 2, 1)
		eq(of(one, 2)[2], nil)
		deepEq(Mock.errors, {})
	end)

	it("stand in groups side by side, each a pile", function()
		local series = { { points = { 40, 50 }, group = "you" }, { points = { 10, 12 }, group = "you" },
			{ points = { 55, 60 }, group = "all" }, { points = { 30, 26 }, group = "all" } }
		local one = chart({ series = series, stacked = true })
		eq(one.kit.bars.count, 8)
		local a, b, c, d = of(one, 1)[1], of(one, 2)[1], of(one, 3)[1], of(one, 4)[1]
		eq(a.x, b.x)
		eq(c.x, d.x)
		eq(c.x, a.x + a.wide + 2)
		near(d.y, c.y + c.tall + 2, 1)
		-- with a hole in one pile the other still has its total
		TEXTS.KIT_TOTAL = "Total"
		series[2].points[1] = false
		one:Set("series", series)
		hover(one, of(one, 1)[1].x + 2)
		for _, line in ipairs(tip()) do falsy(line:find("Total"), "two piles have no one total") end
		-- without `stacked` a group says nothing: each series has its own place
		one:Set("stacked", false)
		truthy(of(one, 2)[1].x > of(one, 1)[1].x)
		deepEq(Mock.errors, {})
	end)
end)

describe("columns from a value to another", function()
	before_boot(function() TEXTS = {} load() end)

	it("go from the lower to the higher, round at both ends, and the scale need not hold zero", function()
		local one = chart({ series = { { text = "Hours", points = { { from = 18, to = 22, text = "Mon" }, { from = 23, to = 19 }, { from = 20 }, 5 } } },
			range = true })
		local g = one.kit.geometry
		eq(one.kit.bars.count, 2, "one without both ends is a hole, and so is a number alone")
		local a, b = bars(one)[1], bars(one)[2]
		near(a.y, g.y(18), 1)
		near(a.y + a.tall, g.y(22), 1)
		near(b.y, g.y(19), 1)
		near(b.y + b.tall, g.y(23), 1)
		deepEq(round(a), { top = true, bottom = true })
		falsy(labels(one.kit.yLabels)[1] == "0", "zero is not asked")
		hover(one, a.x + 2)
		deepEq(tip(), { "Mon", "Hours: 18 \226\128\147 22" })
		hover(one, b.x + 2)
		deepEq(tip(), { "Hours: 23 \226\128\147 19" }, "as it was given")
		one:Set({ min = 0, max = 24, step = 6 })
		eq(one.kit.geometry.y(0), 0)
		deepEq(labels(one.kit.yLabels), { "0", "6", "12", "18", "24" })
		deepEq(Mock.errors, {})
	end)

	it("of the same two values is a point high, and writes no number at its end", function()
		local one = chart({ series = { { points = { { from = 5, to = 5 }, { from = -3, to = -1 } } } }, range = true, values = true })
		eq(bars(one)[1].tall, 1)
		eq(#shownOf(one.kit.said), 0)
		deepEq(Mock.errors, {})
	end)

	it("keeps zero out when all is over it, and takes a line with numbers", function()
		local one = chart({ series = { { points = { { from = 100, to = 120 }, { from = 130, to = 140 } } },
			{ points = { 110, 135 }, line = true } }, range = true })
		truthy(one.kit.geometry.y(100) < 2)
		eq(#shownOf(one.kit.lines), 1)
		deepEq(Mock.errors, {})
	end)
end)

describe("bars that lie", function()
	before_boot(function() TEXTS = {} load() end)

	local function ranking()
		local words = { "A very long name of a creature that goes on and on", "Mirella", "Valcor" }
		local values = { 910, 840, 620 }
		local out = {}
		for i = 1, 3 do out[i] = { y = values[i], text = words[i] } end
		return { { text = "Damage", points = out } }
	end

	it("are the same drawing with the axes changed over: the first at the top, the names at the left, cut", function()
		local one = chart({ series = ranking(), variant = "bars" })
		local g = one.kit.geometry
		local a, b, c = bars(one)[1], bars(one)[2], bars(one)[3]
		truthy(a.y > b.y and b.y > c.y, "from the top")
		for _, bar in ipairs(bars(one)) do
			falsy(bar.upright)
			eq(bar.x, 0)
			deepEq(round(bar), { right = true })
			truthy(bar.tall <= 24 and bar.tall >= 1)
		end
		near(a.wide, g.x(910), 1)
		near(c.wide, g.x(620), 1)
		local names = labels(one.kit.yLabels)
		eq(#names, 3)
		local long = one.kit.yLabels[1]
		truthy(long:GetWidth() <= 400 / 3 + 1)
		truthy(long:IsTruncated())
		truthy(#labels(one.kit.xLabels) >= 2, "the values under it")
		falsy(one.kit.zero:GetHeight() < 10, "the line of zero goes up")
		deepEq(Mock.errors, {})
	end)

	it("go left under zero, round at that end, and stack one after the other", function()
		local one = chart({ series = { { points = { 30, -30 } }, { points = { 20, -20 } } }, variant = "bars", stacked = true })
		local g = one.kit.geometry
		local a, b = of(one, 1), of(one, 2)
		deepEq(round(a[1]), {})
		deepEq(round(b[1]), { right = true })
		deepEq(round(b[2]), { left = true })
		near(b[1].x, a[1].x + a[1].wide + 2, 1)
		near(a[2].x + a[2].wide, g.x(0), 1)
		near(b[2].x + b[2].wide, a[2].x - 2, 1)
	end)

	it("pass words over when the rows are lower than a word, and draw many x as one", function()
		local points = {}
		for i = 1, 200 do points[i] = { y = i, text = "Name " .. i } end
		local one = chart({ series = { { points = points } }, variant = "bars", height = 100 })
		truthy(#labels(one.kit.yLabels) < 20)
		truthy(one.kit.bars.count < 100)
		for _, bar in ipairs(bars(one)) do truthy(bar.tall >= 1 and bar.wide >= 1) end
		deepEq(Mock.errors, {})
	end)

	it("have their goals upright and their numbers past their ends", function()
		local one = chart({ series = ranking(), variant = "bars", values = true, lines = { { value = 700, text = "Goal" } } })
		truthy(#shownOf(one.kit.ground.dashes) > 3)
		eq(one.kit.ground.dashes[1]:GetWidth(), one.kit.ground.dashes[1]:GetWidth())
		truthy(one.kit.ground.dashes[1]:GetHeight() > one.kit.ground.dashes[1]:GetWidth(), "upright")
		deepEq(labels(one.kit.said), { "910", "840", "620" })
		for i, label in ipairs(shownOf(one.kit.said)) do
			local bar = bars(one)[i]
			near(label:GetLeft() - one.kit.plot:GetLeft(), bar.x + bar.wide + 4, 1.5)
			truthy(label:GetRight() <= one:GetRight() + 0.5, "inside the chart")
		end
		deepEq(Mock.errors, {})
	end)

	it("says under the pointer the values of the row, and puts the tooltip at the end of the bar", function()
		local one = chart({ series = ranking(), variant = "bars" })
		local bar = bars(one)[2]
		hover(one, 5, bar.y + bar.tall / 2)
		deepEq(tip(), { "Mirella", "Damage: 840" })
		local _, _, _, x = one.kit.point:GetPoint(1)
		near(x, bar.x + bar.wide, 1.5)
		truthy(one.kit.band:IsShown())
		Mock.Unhover(one.kit.hover)
		eq(#tip(), 0)
		falsy(one.kit.band:IsShown())
	end)

	it("take a line, which goes down the rows", function()
		local one = chart({ series = { { points = { 30, 20, 40 } }, { points = { 25, 25, 25 }, line = true } }, variant = "bars" })
		local lines = shownOf(one.kit.lines)
		eq(#lines, 2)
		local start, finish = Mock.Look(lines[1]).startPoint, Mock.Look(lines[1]).endPoint
		near(start[3], finish[3], 0.01, "one value, so upright")
		truthy(start[4] > finish[4], "the first at the top")
		deepEq(Mock.errors, {})
	end)
end)

describe("a line over the columns", function()
	before_boot(function() TEXTS = {} load() end)

	local function combo()
		return { { text = "You", points = { { y = 620, text = "Mon" }, { y = 710, text = "Tue" }, { y = 680, text = "Wed" } } },
			{ text = "Average", line = true, token = "series-2", points = { 600, 640, 690 } } }
	end

	it("goes from the middle of a column to the middle of the next, on the same scale, with a ground around it", function()
		local one = chart({ series = combo() })
		local g = one.kit.geometry
		eq(one.kit.bars.count, 3, "the line is no column")
		local lines = shownOf(one.kit.lines)
		eq(#lines, 2)
		eq(#shownOf(one.kit.drawer.halos), 2)
		painted(colour(one.kit.drawer.halos[1]), "surface-1")
		local bar = bars(one)[1]
		near(Mock.Look(lines[1]).startPoint[3], bar.x + bar.wide / 2, 1.5)
		near(Mock.Look(lines[1]).startPoint[4], g.y(600), 0.01)
		near(Mock.Look(lines[2]).endPoint[4], g.y(690), 0.01)
		eq(#shownOf(one.kit.points), 3, "a mark on each point")
		-- in the legend the line has its line, the columns their square
		eq(one.kit.keys[1]:GetWidth(), one.kit.keys[1]:GetHeight())
		truthy(one.kit.keys[2]:GetWidth() > one.kit.keys[2]:GetHeight())
		hover(one, bar.x + 2, 5)
		deepEq(tip(), { "Mon", "You: 620", "Average: 600" })
		deepEq(Mock.errors, {})
	end)

	it("stands over piles, and alone draws no column", function()
		local one = chart({ series = { { points = { 12, 18 } }, { points = { 8, 10 } }, { points = { 25, 25 }, line = true } }, stacked = true })
		eq(one.kit.bars.count, 4)
		eq(#shownOf(one.kit.lines), 1)
		one:Set({ stacked = false, series = { { points = { 3, 4, 5 }, line = true } } })
		eq(one.kit.bars.count, 0)
		eq(#shownOf(one.kit.lines), 2)
		eq(one.kit.geometry.y(0), 0, "zero still held")
		deepEq(Mock.errors, {})
	end)

	it("breaks at a hole and keeps a value alone as a dot", function()
		local one = chart({ series = { { points = { 1, 2, 3, 4 } }, { points = { 5, false, 6, 7 }, line = true } } })
		eq(#shownOf(one.kit.lines), 1)
		eq(#shownOf(one.kit.dots), 1)
	end)

	it("is on the scale of time with the columns at their moments, a day missing leaving its room", function()
		local day = _G.time({ year = 2026, month = 12, day = 1, hour = 0 })
		local points, more = {}, {}
		for i, d in ipairs({ 0, 1, 2, 5, 6 }) do
			points[i] = { x = day + d * 86400, y = 10 + i }
			more[i] = { x = day + d * 86400, y = 12 }
		end
		local one = chart({ series = { { points = points }, { points = more, line = true } }, scale = "time", width = 500 })
		local g = one.kit.geometry
		local x = {}
		for i, bar in ipairs(bars(one)) do x[i] = bar.x + bar.wide / 2 end
		eq(#x, 5)
		near(x[2] - x[1], x[3] - x[2], 1.5)
		near(x[4] - x[3], 3 * (x[2] - x[1]), 3)
		truthy(x[1] > 0 and x[5] < g.wide)
		truthy(#labels(one.kit.xLabels) > 0)
		for _, bar in ipairs(bars(one)) do truthy(bar.x >= 0 and bar.x + bar.wide <= g.wide + 1) end
		near(Mock.Look(shownOf(one.kit.lines)[1]).startPoint[3], x[1], 1.5)
		hover(one, x[4])
		truthy(tip()[1]:find("12%-06") or tip()[1]:find("06"), "its date: " .. tostring(tip()[1]))
		deepEq(Mock.errors, {})
	end)
end)

describe("the colour of a column by its value", function()
	before_boot(function() TEXTS = {} load() end)

	local function money()
		return { { id = "gain", text = "Gain", points = { 40, -15, 22 } } }
	end

	it("is what `tokenOf` says, and it is told the value, the series and the x", function()
		local told = {}
		local one = chart({ series = money(), tokenOf = function(value, id, x)
			told[#told + 1] = { value, id, x }
			return value < 0 and "danger" or "success"
		end })
		painted(colour(bars(one)[1].pieces[1].texture), "success")
		painted(colour(bars(one)[2].pieces[1].texture), "danger")
		painted(colour(bars(one)[3].pieces[1].texture), "success")
		deepEq(told[2], { -15, "gain", 2 })
		-- the legend has the colour of the series
		painted(colour(one.kit.keys[1]), "series-1")
	end)

	it("is that of the series when it says nothing, a token that there is not, or a value the game hides", function()
		for _, answer in ipairs({ function() end, function() return "no-such-token" end, function() return 7 end,
			function() return Mock.Secret("danger") end }) do
			local one = chart({ series = money(), tokenOf = answer })
			for _, bar in ipairs(bars(one)) do painted(colour(bar.pieces[1].texture), "series-1") end
			one:Release()
		end
		deepEq(Mock.errors, {})
	end)

	it("draws the chart when it raises, and the error goes to the game", function()
		local one = chart({ series = money(), tokenOf = function() error("boom") end })
		eq(one.kit.bars.count, 3)
		painted(colour(bars(one)[1].pieces[1].texture), "series-1")
		contains(Mock.errors[1].message, "boom")
		Mock.ClearErrors()
	end)

	it("is never asked of a value the game hides", function()
		local asked = 0
		local one = chart({ series = { { points = { Mock.Secret(1), 2 } } }, tokenOf = function() asked = asked + 1 end })
		eq(asked, 1)
		eq(one.kit.bars.count, 1)
		deepEq(Mock.errors, {})
	end)

	it("takes both ends of a range", function()
		local told
		chart({ series = { { points = { { from = 9, to = 4 } } } }, range = true, tokenOf = function(value, _, _, to) told = { value, to } end })
		deepEq(told, { 9, 4 })
	end)
end)

describe("the numbers at the ends", function()
	before_boot(function() TEXTS = {} load() end)

	it("are over each column, under one that goes down, inside the chart", function()
		local one = chart({ series = { { points = { 40, -15, 22, 0 } } }, values = true, format = function(value) return value .. " g" end })
		deepEq(labels(one.kit.said), { "40 g", "-15 g", "22 g", "0 g" })
		for i, label in ipairs(shownOf(one.kit.said)) do
			local bar = bars(one)[i]
			local low = label:GetBottom() - one.kit.plot:GetBottom()
			if i == 2 then
				truthy(low + label:GetHeight() <= bar.y + 0.5, "under its end")
			else
				truthy(low >= bar.y + bar.tall - 0.5, "over its end")
			end
			truthy(label:GetTop() <= one:GetTop() + 0.5 and label:GetBottom() >= one:GetBottom() - 0.5, "inside the chart")
		end
	end)

	it("are the total of a pile, and none over a hole", function()
		local one = chart({ series = { { points = { 1, 2 } }, { points = { 4, Mock.Secret(9) } } }, stacked = true, values = true })
		deepEq(labels(one.kit.said), { "5" })
		deepEq(Mock.errors, {})
	end)

	it("are left out where there is no room, and where x are drawn as one", function()
		local points = {}
		for i = 1, 60 do points[i] = 100000 + i end
		local one = chart({ series = { { points = points } }, values = true, width = 200 })
		eq(#shownOf(one.kit.said), 0)
		one:Set("series", { { points = { 1, 2 } } })
		eq(#shownOf(one.kit.said), 2)
		one:Set("values", false)
		eq(#shownOf(one.kit.said), 0)
	end)
end)

describe("the series that are hidden", function()
	before_boot(function() TEXTS = { KIT_ALL_HIDDEN = "Everything is hidden" } load() end)

	-- The part of the legend with these words.
	local function name(one, words)
		for i, label in ipairs(one.kit.legend) do
			if label:IsShown() and label:GetText() == words then return one.kit.legendPart.parts[i] end
		end
	end

	it("leave their place to the others, which keep their colours", function()
		local heard
		local one = chart({ series = two(), toggle = true, onChange = function(_, off) heard = off end })
		local wide = of(one, 2)[1].x
		Mock.Click(name(one, "You"))
		deepEq(heard, { "You" })
		eq(one.kit.bars.count, 3)
		painted(colour(of(one, 2)[1].pieces[1].texture), "series-2")
		truthy(of(one, 2)[1].x < wide, "it took the place")
		Mock.Click(name(one, "Other"))
		eq(one.kit.bars.count, 0)
		eq(one.kit.empty:GetText(), "Everything is hidden")
		deepEq(labels(one.kit.yLabels), { "0", "50", "100" }, "the scale of all")
		Mock.Click(name(one, "You"))
		eq(one.kit.bars.count, 3)
		falsy(one.kit.empty:IsShown())
		deepEq(Mock.errors, {})
	end)

	it("leave a line out too, and the pointer on a name makes the others faint", function()
		local series = two()
		series[2].line = true
		local one = chart({ series = series, toggle = true })
		Mock.Hover(name(one, "Other"))
		near(colour(bars(one)[1].pieces[1].texture)[4], Kit.ThemeData.veils.faint, 1e-6)
		near(colour(one.kit.lines[1])[4], 1, 1e-6)
		near(colour(one.kit.points[1])[4], 1, 1e-6)
		Mock.Unhover(name(one, "Other"))
		near(colour(bars(one)[1].pieces[1].texture)[4], 1, 1e-6)
		Mock.Hover(name(one, "You"))
		near(colour(bars(one)[1].pieces[1].texture)[4], 1, 1e-6)
		near(colour(one.kit.lines[1])[4], Kit.ThemeData.veils.faint, 1e-6)
		near(colour(one.kit.points[1])[4], Kit.ThemeData.veils.faint, 1e-6)
		Mock.Unhover(name(one, "You"))
		Mock.Click(name(one, "Other"))
		eq(#shownOf(one.kit.lines), 0)
		eq(#shownOf(one.kit.points), 0)
		deepEq(Mock.errors, {})
	end)
end)

describe("what a chart of columns says under the pointer", function()
	before_boot(function() TEXTS = {} load() end)

	it("is all the values of the x nearest to it, with a layer over that x", function()
		local one = chart({ series = two() })
		local a = of(one, 1)
		hover(one, a[2].x + 1, 2)
		deepEq(tip(), { "Tue", "You: 40", "Other: 20" })
		truthy(one.kit.band:IsShown())
		local left = one.kit.band:GetLeft() - one.kit.plot:GetLeft()
		truthy(left <= a[2].x and left + one.kit.band:GetWidth() >= of(one, 2)[2].x + of(one, 2)[2].wide)
		eq(one.kit.band:GetHeight(), one.kit.geometry.tall)
		hover(one, one.kit.geometry.wide - 1)
		deepEq(tip(), { "Wed", "You: 25", "Other: 100" })
		Mock.Unhover(one.kit.hover)
		eq(#tip(), 0)
		falsy(one.kit.band:IsShown())
		deepEq(Mock.errors, {})
	end)

	it("is one column with `tip = \"point\"`, and nothing between them", function()
		local one = chart({ series = two(), tip = "point" })
		local bar = of(one, 2)[3]
		hover(one, bar.x + bar.wide / 2, bar.tall / 2)
		deepEq(tip(), { "Wed", "Other: 100" })
		truthy(one.kit.lit:IsShown())
		falsy(one.kit.band:IsShown())
		hover(one, bar.x + bar.wide / 2, one.kit.geometry.tall + 30)
		eq(#tip(), 0)
		falsy(one.kit.lit:IsShown())
		hover(one, 1, one.kit.geometry.tall - 1)
		eq(#tip(), 0)
	end)

	it("is the point of a line near the pointer, before the column under it", function()
		local series = two()
		series[2].line = true
		local one = chart({ series = series, tip = "point" })
		local g = one.kit.geometry
		local x = one.kit.along(one.kit.columns[2].x)
		hover(one, x, g.y(20) + 3)
		deepEq(tip(), { "Tue", "Other: 20" })
		eq(#shownOf(one.kit.marks), 1)
		hover(one, x, 4)
		deepEq(tip(), { "Tue", "You: 40" })
		eq(#shownOf(one.kit.marks), 0)
		deepEq(Mock.errors, {})
	end)

	it("takes the line of the addon under its own, and survives an error in it", function()
		local one = chart({ series = two(), tipText = function(at) return "Sum " .. #at.values end })
		hover(one, of(one, 1)[1].x + 1)
		deepEq(tip(), { "Mon", "You: 10", "Other: 30", "Sum 2" })
		one:Set("tipText", function() error("boom") end)
		hover(one, of(one, 1)[2].x + 1)
		deepEq(tip(), { "Tue", "You: 40", "Other: 20" })
		contains(Mock.errors[1].message, "boom")
		Mock.ClearErrors()
	end)

	it("waits, then draws", function()
		local one = chart({ series = {}, loading = true })
		eq(one.kit.bars.count, 0)
		truthy(one.kit.wait.skeleton)
		one:Set("progress", 0.5)
		truthy(one.kit.wait.bar)
		one:Set({ loading = false, series = two() })
		eq(one.kit.bars.count, 6)
		falsy(one.kit.wait.bar)
		deepEq(Mock.errors, {})
	end)
end)

describe("the entry of the columns", function()
	before_boot(function() TEXTS = {} load() watch() end)

	it("grows each column from its base, one after the other, once", function()
		local one = chart({ series = two() })
		eq(#grown > 0, true)
		for _, call in ipairs(grown) do truthy(call.moves) end
		truthy(playing() > 0)
		-- a day after the one before, and a series a little after the first
		local delay = {}
		for _, bar in ipairs(bars(one)) do
			for _, piece in ipairs(bar.pieces) do
				for _, call in ipairs(grown) do
					if call[1] == piece.texture then delay[bar] = call[5] end
				end
			end
		end
		local a, b = of(one, 1), of(one, 2)
		truthy(delay[a[2]] > delay[a[1]] and delay[a[3]] > delay[a[2]] and delay[b[1]] > delay[a[1]])
		truthy(delay[b[3]] <= Kit.ThemeData.motion.grow.most * 1.5)
		-- they are at their size already: the animation only draws the way there
		truthy(a[1].pieces[1].texture:GetHeight() > 1)
		Mock.Advance(2)
		eq(playing(), 0)
		local count = #grown
		one:Set("series", piles())
		one:Set("width", 500)
		Kit.Settings.Set("theme", "aurora")
		eq(#grown, count, "never again")
	end)

	it("goes from the line of zero: a column under it downwards, a lying bar to its side", function()
		local one = chart({ series = { { points = { 30, -20 } } } })
		local zero = one.kit.geometry.y(0)
		local points = {}
		for _, call in ipairs(grown) do points[call[1]] = { point = call[2], y = call[4] } end
		for _, piece in ipairs(bars(one)[1].pieces) do
			eq(points[piece.texture].point, "BOTTOM")
			near(piece.y + points[piece.texture].y, zero, 1)
		end
		for _, piece in ipairs(bars(one)[2].pieces) do
			eq(points[piece.texture].point, "TOP")
			near(piece.y + piece.tall + points[piece.texture].y, zero, 1)
		end
		one:Release()
		watch()
		one = chart({ series = { { points = { 30, -20 } } }, variant = "bars" })
		local sides = {}
		for _, call in ipairs(grown) do sides[call[2]] = true end
		deepEq(sides, { LEFT = true, RIGHT = true })
	end)

	it("is not there with the animations off, and does not come later", function()
		Kit.Settings.Set("animations", false)
		local one = chart({ series = two() })
		eq(playing(), 0)
		for _, call in ipairs(grown) do falsy(call.moves) end
		local count = #grown
		Kit.Settings.Set("animations", true)
		one:Set("series", piles())
		eq(#grown, count)
	end)

	it("waits until the chart is seen", function()
		local window = CreateFrame("Frame", nil, UIParent)
		window:SetSize(500, 300)
		window:SetPoint("CENTER")
		window:Hide()
		local one = W.BarChart(window, { series = two(), width = 400, height = 200 })
		one:SetPoint("TOPLEFT")
		eq(#grown, 0)
		window:Show()
		truthy(#grown > 0)
		local count = #grown
		window:Hide()
		window:Show()
		eq(#grown, count)
	end)

	it("comes with the first data, after waiting", function()
		local one = chart({ series = {}, loading = true })
		eq(#grown, 0)
		one:Set({ loading = false, series = two() })
		truthy(#grown > 0)
	end)

	it("released in the middle of it leaves nothing moving, and the next one grows again", function()
		local one = chart({ series = two() })
		truthy(playing() > 0)
		one:Release()
		eq(playing(), 0)
		local count = #grown
		local next = chart({ series = two() })
		truthy(#grown > count)
		truthy(next:IsShown())
		deepEq(Mock.errors, {})
	end)

	it("ends at once when the animations go off in the middle of it", function()
		chart({ series = two() })
		truthy(playing() > 0)
		Kit.Settings.Set("animations", false)
		eq(playing(), 0)
	end)
end)

describe("a chart of columns as it changes", function()
	before_boot(function() TEXTS = {} load() end)

	it("follows its size, its variant and the theme", function()
		local one = chart({ series = two() })
		local first = of(one, 1)[1].wide
		one:Set("width", 200)
		truthy(of(one, 1)[1].wide < first)
		one:Set("variant", "bars")
		falsy(bars(one)[1].upright)
		one:Set("variant", "columns")
		truthy(bars(one)[1].upright)
		for _, theme in ipairs(Kit.ThemeData.themes) do
			Kit.Settings.Set("theme", theme.id)
			painted(colour(of(one, 1)[1].pieces[1].texture), "series-1", theme.id)
			painted(colour(corners(of(one, 1)[1])[1].texture), "series-1", theme.id)
		end
		deepEq(Mock.errors, {})
	end)

	it("follows the anchors that size it", function()
		local window = CreateFrame("Frame", nil, UIParent)
		window:SetSize(500, 300)
		window:SetPoint("CENTER")
		local one = W.BarChart(window, { series = two() })
		one:SetPoint("TOPLEFT")
		one:SetPoint("BOTTOMRIGHT")
		local wide = one.kit.geometry.wide
		window:SetSize(300, 200)
		Mock.NextFrame()
		truthy(one.kit.geometry.wide < wide)
	end)

	it("released and used again is as a new one", function()
		local one = chart({ series = piles(), stacked = true, values = true, range = false, toggle = true, off = "Kills", text = "Title" })
		hover(one, of(one, 1)[1].x + 2)
		one:Release()
		local again = chart({ series = two() })
		eq(again.kit.bars.count, 6)
		eq(#shownOf(again.kit.said), 0)
		eq(#shownOf(again.kit.marks), 0)
		falsy(again.kit.band:IsShown())
		eq(#tip(), 0)
		deepEq(labels(again.kit.ground.titles), {})
		deepEq(Mock.errors, {})
	end)

	it("takes a scale of powers of ten from the lower edge, and one of names with zero in it", function()
		local one = chart({ series = { { points = { 10, 1000, 100000 } } }, scale = "log" })
		eq(one.kit.bars.count, 3)
		for _, bar in ipairs(bars(one)) do eq(bar.y, 0) end
		truthy(bars(one)[3].tall > bars(one)[2].tall)
		one:Set({ scale = "names", series = { { points = { 1, 2 } } }, format = function(value) return ({ "Member", "Officer" })[value] end })
		eq(one.kit.bars.count, 2)
		eq(bars(one)[1].y, 0)
		truthy(bars(one)[1].tall > 0)
		deepEq(Mock.errors, {})
	end)
end)

describe("the line chart that shares its parts", function()
	before_boot(function() TEXTS = {} load() end)

	it("colours its lines once at a drawing, and again only for a name that is or was pointed at", function()
		local series = { { text = "A", points = { 1, 2, 3 } }, { text = "B", points = { 3, 2, 1 } } }
		local one = put(W.LineChart(UIParent, { series = series, width = 400, height = 200, toggle = true }))
		local line, painted_ = one.kit.lines[1], 0
		for _, method in ipairs({ "SetVertexColor", "SetColorTexture" }) do
			local real = line[method]
			line[method] = function(self, ...)
				painted_ = painted_ + 1
				return real(self, ...)
			end
		end
		one:Set("series", series)
		eq(painted_, 1)
		local name = one.kit.legendPart.parts[2]
		Mock.Hover(name)
		painted_ = 0
		one:Set("series", series)
		truthy(painted_ > 1)
		near(colour(line)[4], Kit.ThemeData.veils.faint, 1e-6)
		Mock.Unhover(name)
		near(colour(line)[4], 1, 1e-6)
	end)
end)
