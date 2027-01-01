-- Heatmap (UI/Charts/Heatmap and its parts): a grid whose colour says how much. What every component does is in test_components.lua.
local ns, Kit, W, TEXTS, saved, prefixes = nil, nil, nil, {}, {}, 0

local function load()
	prefixes = prefixes + 1
	saved = {}
	ns = { KitSettings = { name = "Example Addon", prefix = "ExampleHeatmap" .. prefixes, path = "Interface\\AddOns\\ExampleAddon\\",
		get = function(key) return saved[key] end, set = function(key, value) saved[key] = value end, watch = function() end,
		text = function(key) return TEXTS[key] end } }
	Mock.LoadList("Kit.xml", "ExampleAddon", ns)
	Mock.LoadFamily("UI/Charts/Charts.xml", "ExampleAddon", ns)
	Kit = ns.Kit
	W = Kit.Widgets
end

local function chart(options)
	options.width = options.width or 400
	options.height = options.height or 200
	local widget = W.Heatmap(UIParent, options)
	widget:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 10, -10)
	return widget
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

local function alpha(texture) return Mock.Look(texture).vertexColor[4] end

local function painted(texture, token)
	local r, g, b = Kit.Theme.Colour(token)
	local have = Mock.Look(texture).vertexColor
	near(have[1], r, 1e-6, token)
	near(have[2], g, 1e-6, token)
	near(have[3], b, 1e-6, token)
end

-- The middle of the cell of that column and row of the grid as it is drawn, from the lower left corner of the plot.
local function middle(one, c, r)
	local g, grid = one.kit.geometry, one.kit.cells
	return (c - .5) * g.wide / grid.line, g.tall - (r - .5) * g.tall / grid.high
end

local function hover(one, x, y)
	if not one.kit.hover:IsMouseOver() then Mock.Hover(one.kit.hover) end
	local plot = one.kit.plot
	local scale = plot:GetEffectiveScale()
	Mock.MoveMouse((plot:GetLeft() + x) * scale, (plot:GetBottom() + y) * scale)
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

local function week()
	return { { id = "mon", text = "Mon", points = { { x = 1, y = 0, text = "00" }, { x = 2, y = 5, text = "06" }, { x = 3, y = 10, text = "12" } } },
		{ id = "tue", text = "Tue", points = { { x = 1, y = 2 }, { x = 2 }, { x = 3, y = 20 } } } }
end

local function rows(n, m, value)
	local series = {}
	for r = 1, n do
		local points = {}
		for c = 1, m do points[c] = { x = c, y = value and value(r, c) or r * c, text = "c" .. c } end
		series[r] = { text = "r" .. r, points = points }
	end
	return series
end

describe("a heatmap", function()
	before_boot(function() load() end)

	it("has a row for each series, the first at the top, and a column for each x, with their words", function()
		local one = chart({ series = week(), xText = "Hour", yText = "Day" })
		eq(#one.kit.cells, 6)
		deepEq(labels(one.kit.yLabels), { "Mon", "Tue" })
		deepEq(labels(one.kit.xLabels), { "12", "06", "00" })
		eq(one.kit.ground.leftName[1]:GetText(), "Day")
		eq(one.kit.ground.bottomName[1]:GetText(), "Hour")
		local first = one.kit.backs[1]
		local plot = one.kit.plot
		truthy(first:GetTop() > one.kit.backs[4]:GetTop())
		truthy(first:GetLeft() >= plot:GetLeft() and first:GetTop() <= plot:GetTop() + 0.01)
		deepEq(Mock.errors, {})
	end)

	it("paints each cell from faint to full, from zero to the greatest", function()
		local one = chart({ series = week() })
		local veils = Kit.ThemeData.veils
		near(alpha(one.kit.fronts[1]), veils.heatLeast, 1e-6, "zero")
		near(alpha(one.kit.fronts[2]), veils.heatLeast + (veils.heatMost - veils.heatLeast) * .25, 1e-6, "a quarter")
		near(alpha(one.kit.fronts[6]), veils.heatMost, 1e-6, "the greatest")
		painted(one.kit.fronts[1], "series-1")
		painted(one.kit.backs[1], "surface-2")
	end)

	it("takes another colour, and ends that are held", function()
		local one = chart({ series = week(), token = "danger", min = 5, max = 10 })
		local veils = Kit.ThemeData.veils
		painted(one.kit.fronts[6], "danger")
		near(alpha(one.kit.fronts[1]), veils.heatLeast, 1e-6, "under the least")
		near(alpha(one.kit.fronts[6]), veils.heatMost, 1e-6, "over the greatest")
		deepEq(labels(one.kit.ramp.words), { "5", "10" })
		one:Set("max", 1)
		near(alpha(one.kit.fronts[1]), veils.heatLeast, 1e-6)
		near(alpha(one.kit.fronts[6]), veils.heatMost, 1e-6)
		deepEq(Mock.errors, {})
	end)

	it("starts from the least value when it is under zero", function()
		local one = chart({ series = rows(1, 3, function(_, c) return c * 10 - 20 end) })
		local veils = Kit.ThemeData.veils
		near(alpha(one.kit.fronts[1]), veils.heatLeast, 1e-6)
		near(alpha(one.kit.fronts[2]), (veils.heatLeast + veils.heatMost) / 2, 1e-6)
		near(alpha(one.kit.fronts[3]), veils.heatMost, 1e-6)
		deepEq(labels(one.kit.ramp.words), { "-10", "10" })
	end)

	it("shows a cell with no value as another thing than zero: a short line and no colour", function()
		local one = chart({ series = week() })
		falsy(one.kit.backs[5]:IsShown())
		falsy(one.kit.fronts[5]:IsShown())
		truthy(one.kit.dashes[5]:IsShown())
		truthy(one.kit.backs[1]:IsShown())
		falsy(one.kit.dashes[1]:IsShown())
		painted(one.kit.dashes[5], "text-3")
	end)

	it("has the same for a value the game hides, and reads none of it", function()
		local one = chart({ series = { { text = Mock.Secret("Mon"), points = { { x = 1, y = Mock.Secret(5), text = Mock.Secret("00") }, { x = 2, y = 3 },
			{ x = 3, y = 0 / 0 }, { x = 4, y = math.huge }, { x = Mock.Secret(9), y = 1 }, Mock.Secret(4) } } } })
		-- a point whose x is hidden has no column; one that is hidden whole has its place and no value
		eq(#one.kit.cells, 5)
		eq(#shownOf(one.kit.dashes), 4)
		eq(#shownOf(one.kit.fronts), 1)
		local x, y = middle(one, 1, 1)
		hover(one, x, y)
		-- the hidden words are handed to the tooltip, which the client draws
		eq(#tip(), 2)
		deepEq(Mock.errors, {})
	end)

	it("has one cell, one row, one column and values that are all equal", function()
		for _, series in ipairs({ rows(1, 1), rows(1, 5), rows(5, 1), rows(3, 3, function() return 4 end), rows(2, 2, function() return 0 end),
			rows(2, 2, function() return -3 end), rows(1, 2, function(_, c) return c == 1 and 1e300 or -1e300 end) }) do
			local one = chart({ series = series })
			local g = one.kit.geometry
			for _, texture in ipairs(shownOf(one.kit.fronts)) do
				truthy(alpha(texture) >= Kit.ThemeData.veils.heatLeast - 1e-6 and alpha(texture) <= Kit.ThemeData.veils.heatMost + 1e-6)
				truthy(texture:GetWidth() > 0 and texture:GetWidth() <= g.wide + .01)
				truthy(texture:GetHeight() > 0 and texture:GetHeight() <= g.tall + .01)
			end
			one:Release()
		end
		deepEq(Mock.errors, {})
	end)

	it("says it has nothing in place of the grid, with the words of `empty`", function()
		for _, series in ipairs({ {}, { { points = {} } }, { { points = { { x = 1 }, { x = 2 } } } }, { { points = { { x = 1, y = Mock.Secret(2) } } } } }) do
			local one = chart({ series = series, empty = "Nothing yet" })
			eq(one.kit.empty:GetText(), "Nothing yet")
			eq(one.kit.geometry, nil)
			eq(#shownOf(one.kit.backs), 0)
			eq(#shownOf(one.kit.ramp.words), 0)
			falsy(one.kit.hover:IsShown())
			one:Release()
		end
		deepEq(Mock.errors, {})
	end)

	it("leaves names out in even steps when the cells are narrow, and cuts what does not fit", function()
		local one = chart({ series = rows(30, 24), width = 300, height = 200 })
		local across = labels(one.kit.xLabels)
		truthy(#across > 1 and #across < 24)
		local at = {}
		for i, word in ipairs(across) do at[i] = tonumber(word:sub(2)) end
		for i = 2, #at do eq(at[i - 1] - at[i], at[1] - at[2], "even steps") end
		local down = labels(one.kit.yLabels)
		truthy(#down > 1 and #down < 30)
		for i = 2, #down do
			eq(tonumber(down[i]:sub(2)) - tonumber(down[i - 1]:sub(2)), tonumber(down[2]:sub(2)) - 1, "even steps")
		end
		local long = chart({ series = { { text = ("a very long name "):rep(10), points = { { y = 1, text = ("long "):rep(20) } } } } })
		truthy(long.kit.yLabels[1]:GetWidth() <= 400 / 3 + 1)
		truthy(long.kit.xLabels[1]:GetWidth() <= long.kit.geometry.wide)
		deepEq(Mock.errors, {})
	end)

	it("draws as one the cells next to each other when there is less room than cells, with the value furthest from zero", function()
		local series = rows(2, 500, function(r, c) return r == 1 and c == 250 and 1000 or 1 end)
		local one = chart({ series = series, width = 200, height = 120 })
		local grid = one.kit.cells
		truthy(grid.across > 1 and #grid < 1000)
		truthy(#grid * 1 <= 2 * math.ceil(500 / grid.across))
		local greatest = 0
		for _, cell in ipairs(grid) do
			if cell.value == 1000 then greatest = greatest + 1; eq(cell.column, 250); eq(cell.row, 1) end
		end
		eq(greatest, 1)
		local g = one.kit.geometry
		for _, texture in ipairs(shownOf(one.kit.backs)) do
			truthy(texture:GetLeft() >= one.kit.plot:GetLeft() - 1 and texture:GetRight() <= one.kit.plot:GetLeft() + g.wide + 1)
		end
		deepEq(Mock.errors, {})
	end)

	it("has square cells, all of one side, in any room, also when cells are drawn as one", function()
		local cases = { { series = week() }, { series = week(), width = 120, height = 400 }, { series = week(), width = 900, height = 100 },
			{ series = week(), legend = "left", xText = "Hour", yText = "Day", text = "Title" }, { series = week(), legend = "right" },
			{ series = rows(1, 5) }, { series = rows(5, 1) }, { series = rows(7, 24), width = 460 }, { series = rows(7, 24), width = 40, height = 30 },
			{ series = rows(2, 500), width = 200, height = 120 }, { series = rows(500, 3) }, { series = rows(301, 500), width = 200, height = 120 } }
		for n, options in ipairs(cases) do
			local one = chart(options)
			local g, grid, plot = one.kit.geometry, one.kit.cells, one.kit.plot
			local side = g.wide / grid.line
			near(g.tall, grid.high * side, 1e-6, "case " .. n)
			local size
			for _, texture in ipairs(shownOf(one.kit.backs)) do
				size = size or texture:GetWidth()
				near(texture:GetWidth(), size, 1e-6, "case " .. n)
				near(texture:GetHeight(), size, 1e-6, "case " .. n)
				truthy(texture:GetLeft() >= plot:GetLeft() - .01 and texture:GetRight() <= plot:GetRight() + .01, "in the plot, across: " .. n)
				truthy(texture:GetBottom() >= plot:GetBottom() - .01 and texture:GetTop() <= plot:GetTop() + .01, "in the plot, down: " .. n)
			end
			truthy(size and size <= side, "case " .. n)
			truthy(plot:GetLeft() >= one:GetLeft() and plot:GetRight() <= one:GetRight() + .01, "in the chart: " .. n)
			one:Release()
		end
		deepEq(Mock.errors, {})
	end)

	it("has its words beside the squares and is in the middle of the room", function()
		local one = chart({ series = week(), width = 600, height = 200, legend = "none", text = "Title", xText = "a long name of the hours", yText = "Day" })
		local g, plot, ground = one.kit.geometry, one.kit.plot, one.kit.ground
		for c = 1, 3 do
			local back, word = one.kit.backs[c], one.kit.xLabels[4 - c]
			near((word:GetLeft() + word:GetRight()) / 2, (back:GetLeft() + back:GetRight()) / 2, 1.01, "column " .. c)
		end
		for r = 1, 2 do
			local back, word = one.kit.backs[3 * r - 2], one.kit.yLabels[r]
			near((word:GetTop() + word:GetBottom()) / 2, (back:GetTop() + back:GetBottom()) / 2, .01, "row " .. r)
			truthy(word:GetRight() <= back:GetLeft() and back:GetLeft() - word:GetRight() < 10, "beside the grid")
		end
		truthy(plot:GetLeft() - one:GetLeft() > 100 and one:GetRight() - plot:GetRight() > 100)
		truthy(ground.titles[1]:GetLeft() < plot:GetLeft() - 50, "the title stays")
		truthy(ground.bottomName[1]:GetWidth() >= ground.bottomName[1]:GetStringWidth() - .01, "not cut at the grid")
		truthy(ground.leftName[1]:GetLeft() > one:GetLeft() + 50, "the name goes with its words")
		deepEq(Mock.errors, {})
		one:Release()
		local grouped = chart({ series = rows(300, 500), width = 300, height = 200 })
		local grid, side = grouped.kit.cells, grouped.kit.geometry.wide / grouped.kit.cells.line
		local word = grouped.kit.xLabels[1]
		near((word:GetLeft() + word:GetRight()) / 2, grouped.kit.plot:GetLeft() + 499.5 * side / grid.across, word:GetWidth() / 2 + .01)
		local first = grouped.kit.yLabels[1]
		near(grouped.kit.plot:GetTop() - (first:GetTop() + first:GetBottom()) / 2, .5 * side / grid.down, .01)
		deepEq(Mock.errors, {})
	end)

	it("is drawn in a very small room", function()
		local one = chart({ series = rows(7, 24), width = 40, height = 30 })
		truthy(one.kit.geometry)
		deepEq(Mock.errors, {})
		one:Set({ width = 1, height = 1 })
		deepEq(Mock.errors, {})
	end)

	it("lights the cell under the pointer and says its column, its row and its value", function()
		local told
		local one = chart({ series = week(), format = function(v) return v .. " g" end, tipText = function(at) told = at return "More" end })
		local x, y = middle(one, 3, 2)
		hover(one, x, y)
		deepEq(tip(), { "12", "Tue: 20 g", "More" })
		truthy(one.kit.lit:IsShown())
		eq(told.x, 3)
		eq(told.values[1].id, "tue")
		eq(told.values[1].value, 20)
		x, y = middle(one, 2, 2)
		hover(one, x, y)
		eq(tip()[2], "Tue: \226\128\147")
		Mock.Unhover(one.kit.hover)
		deepEq(tip(), {})
		falsy(one.kit.lit:IsShown())
	end)

	it("says what is drawn of cells that are drawn as one", function()
		local one = chart({ series = rows(1, 500, function(_, c) return c == 3 and 9 or 1 end), width = 200 })
		hover(one, 1, one.kit.geometry.tall / 2)
		deepEq(tip(), { "c3", "r1: 9" })
	end)

	it("does not look again while the pointer does not move, and says nothing with tip none", function()
		local one = chart({ series = week() })
		local x, y = middle(one, 1, 1)
		hover(one, x, y)
		local searched, real = 0, Kit.ChartCells.At
		Kit.ChartCells.At = function(...)
			searched = searched + 1
			return real(...)
		end
		Mock.NextFrame()
		Mock.NextFrame()
		eq(searched, 0)
		Kit.ChartCells.At = real
		local quiet = chart({ series = week(), tip = "none" })
		falsy(quiet.kit.hover:IsShown())
	end)

	it("has the scale of its colour where the legend goes, with the least and the greatest written", function()
		for _, side in ipairs({ "bottom", "top", "left", "right" }) do
			local one = chart({ series = week(), legend = side })
			deepEq(labels(one.kit.ramp.words), { "0", "20" })
			eq(#shownOf(one.kit.ramp.fronts), 5)
			local veils = Kit.ThemeData.veils
			near(alpha(one.kit.ramp.fronts[1]), veils.heatLeast, 1e-6)
			near(alpha(one.kit.ramp.fronts[5]), veils.heatMost, 1e-6)
			for _, front in ipairs(shownOf(one.kit.ramp.fronts)) do
				truthy(front:GetLeft() >= one:GetLeft() - .01 and front:GetRight() <= one:GetRight() + .01, side)
				truthy(front:GetBottom() >= one:GetBottom() - .01 and front:GetTop() <= one:GetTop() + .01, side)
				local plot = one.kit.plot
				truthy(front:GetBottom() >= plot:GetTop() - .01 or front:GetTop() <= plot:GetBottom() + .01
					or front:GetRight() <= plot:GetLeft() + .01 or front:GetLeft() >= plot:GetRight() - .01, "beside the plot: " .. side)
			end
			one:Release()
		end
		local none = chart({ series = week(), legend = "none" })
		eq(#shownOf(none.kit.ramp.fronts), 0)
		eq(#shownOf(none.kit.ramp.words), 0)
	end)

	it("puts its scale under it when a side has no room, with shorter steps in a narrow chart", function()
		local one = chart({ series = week(), legend = "right", height = 60 })
		eq(one.kit.ramp.side, "bottom")
		one:Set({ legend = "bottom", width = 60, height = 120 })
		truthy(one.kit.ramp.long < 16)
		deepEq(Mock.errors, {})
	end)

	it("takes its pieces back with less data, and works again after a release", function()
		local one = chart({ series = rows(4, 6) })
		one:Set("series", week())
		eq(#shownOf(one.kit.backs), 5)
		eq(#shownOf(one.kit.dashes), 1)
		one:Set("series", {})
		eq(#shownOf(one.kit.backs), 0)
		eq(#shownOf(one.kit.dashes), 0)
		one:Set("series", week())
		one:Release()
		local again = chart({ series = rows(1, 1) })
		eq(again, one, "used again")
		eq(#shownOf(again.kit.backs), 1)
		eq(#shownOf(again.kit.dashes), 0)
		deepEq(Mock.errors, {})
	end)

	it("waits for its data with a bar, and keeps its title", function()
		TEXTS.KIT_LOADING = "Loading"
		local one = chart({ series = week(), loading = true, text = "Title" })
		TEXTS.KIT_LOADING = nil
		truthy(one.kit.wait.skeleton)
		eq(#shownOf(one.kit.backs), 0)
		eq(one.kit.ground.titles[1]:GetText(), "Title")
		one:Set("loading", false)
		eq(#shownOf(one.kit.backs), 5)
		falsy(one.kit.wait.skeleton)
	end)

	it("takes the colours of another theme and the size of its room", function()
		local one = chart({ series = week() })
		local wide = one.kit.geometry.wide
		Kit.Settings.Set("theme", "aurora")
		painted(one.kit.fronts[6], "series-1")
		painted(one.kit.backs[1], "surface-2")
		one:Set({ width = 600, height = 300 })
		truthy(one.kit.geometry.wide > wide)
		near(one.kit.plot:GetWidth(), one.kit.geometry.wide, .01)
		deepEq(Mock.errors, {})
		Kit.Settings.Set("theme", "nebula")
	end)
end)

describe("the numbers of a heatmap", function()
	before_boot(function() load() end)

	it("say how strong a value is between the ends", function()
		local S = Kit.ChartCells.Strength
		eq(S(5, 0, 10), .5)
		eq(S(-5, 0, 10), 0)
		eq(S(50, 0, 10), 1)
		eq(S(0, 0, 0), 0)
		eq(S(4, 3, 3), 1)
		near(S(0, -1e308, 1e308), .5, 1e-9)
	end)

	it("give the ends: zero and the greatest, or the least under zero, or what is held", function()
		local E = Kit.ChartCells.Ends
		deepEq({ E(3, 9) }, { 0, 9 })
		deepEq({ E(-3, 9) }, { -3, 9 })
		deepEq({ E(-9, -3) }, { -9, 0 })
		deepEq({ E(3, 9, 2, 5) }, { 2, 5 })
		deepEq({ E(3, 9, 12) }, { 12, 12 })
	end)

	it("find the cell under a point, and none outside", function()
		local grid = Kit.ChartCells.Grid({ { values = { 1, 2 } }, { values = { 3, 4 } }, { values = { 5, 6 } } }, 2, 1, 1)
		local cell = Kit.ChartCells.At(grid, 0, 100, 300, 100)
		eq(cell.value, 1, "top left")
		eq(Kit.ChartCells.At(grid, 300, 0, 300, 100).value, 6, "bottom right")
		eq(Kit.ChartCells.At(grid, 301, 0, 300, 100), nil)
		eq(Kit.ChartCells.At(grid, -1, 0, 300, 100), nil)
		eq(Kit.ChartCells.At(grid, 10, 101, 300, 100), nil)
	end)

	it("fit square cells in a room", function()
		local F = Kit.ChartCells.Fit
		deepEq({ F(24, 7, 480, 210) }, { 480, 140, 20, 1, 1 })
		deepEq({ F(3, 2, 300, 100) }, { 150, 100, 50, 1, 1 })
		deepEq({ F(48, 2, 72, 100) }, { 72, 6, 3, 2, 1 })
	end)

	it("draw as one what has less than three points of room", function()
		eq(Kit.ChartCells.Step(24, 400), 1)
		eq(Kit.ChartCells.Step(24, 72), 1)
		eq(Kit.ChartCells.Step(24, 71), 2)
		eq(Kit.ChartCells.Step(500, 0), 1500)
	end)
end)
