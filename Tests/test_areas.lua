-- Areas (UI/Charts/ChartAreas, ChartStack and ChartFill, through LineChart): under a line, between two, one on the other, and those that fade.
-- What is asked of a piece is read back from the picture that draws it. What every component does is in test_components.lua.
local ns, Kit, W, TEXTS, prefixes = nil, nil, nil, {}, 0

local function load()
	prefixes = prefixes + 1
	local saved = {}
	ns = { KitSettings = { name = "Example Addon", prefix = "ExampleAreas" .. prefixes, path = "Interface\\AddOns\\ExampleAddon\\",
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

local function one(points, extra)
	local series = { text = "You", points = points }
	for key, value in pairs(extra or {}) do series[key] = value end
	return { series }
end

local function area(points, where, options)
	options = options or {}
	options.series = one(points, { area = where or "zero" })
	return chart(options)
end

local function shownOf(pool)
	local out = {}
	for _, region in ipairs(pool or {}) do
		if region:IsShown() then out[#out + 1] = region end
	end
	return out
end

local function fills(drawer)
	local out = shownOf(drawer.fill and drawer.fill.plain)
	for _, texture in ipairs(shownOf(drawer.fill and drawer.fill.fading)) do out[#out + 1] = texture end
	return out
end

-- A piece as it is on the screen: where its corners are.
local function quad(texture)
	local _, _, _, x1, y1 = texture:GetPoint(1)
	local _, _, _, x2, y2 = texture:GetPoint(2)
	local c = Mock.Look(texture).corners
	for i = 1, 4 do eq(c[i][1], 0, "a corner moves up and down only") end
	return { x1 = x1, high1 = y2 + c[1][2], low1 = y1 + c[2][2], x2 = x2, high2 = y2 + c[3][2], low2 = y1 + c[4][2], of = texture }
end

local function quads(made, drawer)
	local out = {}
	for i, texture in ipairs(fills(drawer or made.kit.drawer)) do out[i] = quad(texture) end
	table.sort(out, function(a, b) return a.x1 < b.x1 end)
	return out
end

local function surface(list)
	local sum = 0
	for _, q in ipairs(list) do
		truthy(q.x2 > q.x1 and q.high1 >= q.low1 - 1e-9 and q.high2 >= q.low2 - 1e-9, "a piece has its corners in order")
		sum = sum + (q.x2 - q.x1) * (q.high1 - q.low1 + q.high2 - q.low2) / 2
	end
	return sum
end

local function is(region, token)
	local r, g, b = Kit.Theme.Colour(token)
	local have = Mock.Look(region).vertexColor
	return math.abs(have[1] - r) < 1e-6 and math.abs(have[2] - g) < 1e-6 and math.abs(have[3] - b) < 1e-6
end

local function alpha(region) return Mock.Look(region).vertexColor[4] end

-- What the lines of a chart are, from the left: { x1, y1, x2, y2 }.
local function segments(made)
	local out = {}
	for i, line in ipairs(shownOf(made.kit.lines)) do
		local a, b = Mock.Look(line).startPoint, Mock.Look(line).endPoint
		out[i] = { a[3], a[4], b[3], b[4] }
	end
	return out
end

-- The least and the greatest height of the lines at x.
local function heights(lines, x)
	local least, most
	for _, l in ipairs(lines) do
		if x >= l[1] - 1e-6 and x <= l[3] + 1e-6 then
			local ys = l[3] - l[1] > 1e-6 and { l[2] + (l[4] - l[2]) * (x - l[1]) / (l[3] - l[1]) } or { l[2], l[4] }
			for _, y in ipairs(ys) do least, most = math.min(least or y, y), math.max(most or y, y) end
		end
	end
	return least, most
end

-- Every piece lies between its base and the line of a chart with one line.
local function within(made, base, note)
	local lines = segments(made)
	for _, q in ipairs(quads(made)) do
		for step = 0, 8 do
			local t = step / 8
			local x = q.x1 + (q.x2 - q.x1) * t
			local low, high = q.low1 + (q.low2 - q.low1) * t, q.high1 + (q.high2 - q.high1) * t
			local least, most = heights(lines, x)
			truthy(least, note .. ": no area where there is no line, at " .. x)
			truthy(high <= math.max(most, base) + 0.06, note .. ": over the line at " .. x .. ": " .. high .. " over " .. most)
			truthy(low >= math.min(least, base) - 0.06, note .. ": under the line at " .. x .. ": " .. low .. " under " .. least)
		end
	end
end

local function hover(made, x)
	if not made.kit.hover:IsMouseOver() then Mock.Hover(made.kit.hover) end
	local plot = made.kit.plot
	local scale = plot:GetEffectiveScale()
	Mock.MoveMouse((plot:GetLeft() + x) * scale, (plot:GetBottom() + 5) * scale)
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

-- --- numbers ----------------------------------------------------------------------------------------------------------------

local function way(...)
	local out = {}
	for i, p in ipairs({ ... }) do out[i] = { x = p[1], y = p[2] } end
	return out
end

describe("what lies between two ways", function()
	before_boot(function() TEXTS = {} load() end)

	it("one piece where neither turns, and two shapes where they cross, at the exact place", function()
		local Areas = Kit.ChartAreas
		deepEq(Areas.Between(way({ 0, 10 }, { 40, 20 }), way({ 0, 0 }, { 40, 0 })), { { 0, 0, 10, 40, 0, 20 } })
		local cut = Areas.Between(way({ 0, 10 }, { 40, -30 }), way({ 0, 0 }, { 40, 0 }))
		deepEq(cut, { { 0, 0, 10, 10, 0, 0 }, { 10, 0, 0, 40, -30, 0 } })
		cut = Areas.Between(way({ 0, 0 }, { 40, 40 }), way({ 0, 40 }, { 40, 0 }))
		eq(#cut, 2)
		eq(cut[1][4], 20)
		eq(cut[1][5], 20)
	end)

	it("joins what goes on straight, stops where one of the two ends, and is nothing for ways that lie on each other", function()
		local Areas, long = Kit.ChartAreas, {}
		for i = 0, 100 do long[#long + 1] = { x = i * 4, y = 7 } end
		eq(#Areas.Between(long, way({ 0, 0 }, { 400, 0 })), 1)
		local part = Areas.Between(way({ 10, 5 }, { 30, 5 }), way({ 20, 0 }, { 60, 0 }))
		deepEq(part, { { 20, 0, 5, 30, 0, 5 } })
		eq(#Areas.Between(way({ 0, 5 }, { 10, 5 }), way({ 20, 0 }, { 60, 0 })), 0)
		eq(#Areas.Between(long, long), 0)
		eq(#Areas.Between(way({ 0, 5 }, { 0.5, 5 }), way({ 0, 0 }, { 9, 0 })), 0, "narrower than a point: its line covers it")
		eq(#Areas.Between({}, long), 0)
		eq(#Areas.Between(way({ 5, 5 }, { 5, 9 }), long), 0, "two points at one x")
	end)

	it("steps: the two sides of a step are two pieces, with nothing between them", function()
		local steps = Kit.ChartAreas.Between(way({ 0, 10 }, { 20, 10 }, { 20, 30 }, { 40, 30 }), way({ 0, 0 }, { 40, 0 }))
		deepEq(steps, { { 0, 0, 10, 20, 0, 10 }, { 20, 0, 30, 40, 0, 30 } })
	end)

	it("never more pieces than points of the width, and none beyond the line, however dense it is", function()
		local flat = way({ 0, 0 }, { 60, 0 })
		for _, count in ipairs({ 61, 200, 3000 }) do
			for _, low in ipairs({ 5, -40 }) do
				local dense = {}
				for i = 0, count do dense[i + 1] = { x = 60 * i / count, y = low + (i * 37) % 71 } end
				local cut = Kit.ChartAreas.Between(dense, flat)
				truthy(#cut <= 60, count .. ": " .. #cut)
				if low > 0 then truthy(#cut > 0) end
				for _, p in ipairs(cut) do
					for _, v in ipairs(dense) do
						if v.x >= p[1] and v.x <= p[4] and low > 0 then
							local t = (v.x - p[1]) / (p[4] - p[1])
							truthy(p[3] + (p[6] - p[3]) * t <= v.y + 0.06, "beyond at " .. v.x)
						end
					end
				end
			end
		end
	end)

	it("`Over` follows the floor where the way goes under it, `Cut` gives a part", function()
		local Areas = Kit.ChartAreas
		local floor, dip = way({ 0, 10 }, { 40, 10 }), way({ 0, 20 }, { 20, 0 }, { 40, 20 })
		deepEq(Areas.Over(dip, floor, true), way({ 0, 20 }, { 10, 10 }, { 20, 10 }, { 30, 10 }, { 40, 20 }))
		eq(Areas.Over(floor, way({ 0, 0 }, { 40, 0 }), true)[2].y, 10)
		eq(Areas.Over(dip, floor, false)[1].y, 10, "and under it for the other side")
		deepEq(Areas.Cut(dip, 10, 30), way({ 10, 10 }, { 20, 0 }, { 30, 10 }))
		deepEq(Areas.Cut(way({ 0, 1 }, { 10, 1 }, { 10, 5 }, { 20, 5 }, { 20, 9 }), 10, 20), way({ 10, 5 }, { 20, 5 }, { 20, 9 }),
			"from a step it begins where the step ends")
	end)
end)

-- --- under a line -----------------------------------------------------------------------------------------------------------

describe("the area under a line", function()
	before_boot(function() TEXTS = {} load() end)

	it("is not there without the option, and no part for it is made", function()
		local made = chart({ series = one({ 1, 5, 3 }) })
		isNil(made.kit.drawer.fill)
	end)

	it("lies under the lines and over the grid, in the colour of its series, weak, and its pieces share their edges", function()
		local made = area({ 10, 40, 20, 30 })
		local list, g = quads(made), made.kit.geometry
		eq(#list, 3)
		near(list[1].x1, 0, 1e-9)
		near(list[3].x2, g.wide, 1e-9)
		for i, q in ipairs(list) do
			truthy(is(q.of, "series-1"))
			near(alpha(q.of), Kit.ThemeData.veils.area, 1e-9)
			eq(q.low1, 0)
			eq(q.low2, 0)
			local look = Mock.Look(q.of)
			eq(look.layer, "BORDER")
			eq(look.sublevel, -1)
			isNil(look.sliceMargins, "never cut in nine")
			if i > 1 then
				-- the same number, not nearly the same: that is what leaves no line between them
				eq(q.x1, list[i - 1].x2)
				eq(q.high1, list[i - 1].high2)
				eq(q.low1, list[i - 1].low2)
			end
		end
		near(list[1].high1, g.y(10), 1e-9)
		near(list[1].high2, g.y(40), 1e-9)
		eq(Mock.Look(made.kit.lines[1]).layer, "ARTWORK")
		eq(Mock.Look(made.kit.grid[1]).layer, "BACKGROUND")
	end)

	it("to zero, a line that crosses it is two shapes, once and many times", function()
		local made = area({ 30, -10 })
		local list, g = quads(made), made.kit.geometry
		local zero = g.y(0)
		eq(#list, 2)
		near(list[1].x2, g.wide * 0.75, 1e-6)
		near(list[1].high2, zero, 1e-6)
		near(list[1].low2, zero, 1e-6)
		near(list[1].low1, zero, 1e-6)
		near(list[2].high2, zero, 1e-6)
		near(list[2].low2, g.y(-10), 1e-6)
		made:Set("series", one({ 10, -10, 10, -10, 10 }, { area = "zero" }))
		eq(#quads(made), 8)
		within(made, made.kit.geometry.y(0), "many")
		near(surface(quads(made)), g.wide * g.tall / 4, 0.1)
	end)

	it("all under zero it hangs from it, and touching it is no crossing", function()
		local made = area({ -10, -40, -20 })
		local zero = made.kit.geometry.y(0)
		near(zero, made.kit.geometry.tall, 1e-6)
		eq(#quads(made), 2)
		for _, q in ipairs(quads(made)) do near(q.high1, zero, 1e-6) near(q.high2, zero, 1e-6) end
		made:Set("series", one({ 10, 0, 10, 0, 0, 5 }, { area = "zero" }))
		eq(#quads(made), 4, "nothing where the line lies on zero")
	end)

	it("with zero out of the scale it goes to the nearest edge", function()
		local made = area({ 60, 80, 70 }, "zero", { min = 50, max = 100 })
		for _, q in ipairs(quads(made)) do eq(q.low1, 0) end
		made:Set({ min = -100, max = -50, series = one({ -60, -80, -70 }, { area = true }) })
		eq(#quads(made), 2)
		for _, q in ipairs(quads(made)) do near(q.high1, made.kit.geometry.tall, 1e-6) end
		made = area({ 1, 100, 1000 }, "zero", { scale = "log" })
		eq(quads(made)[2].low1, 0, "powers of ten have no zero")
	end)

	it("to the bottom and to the top, whatever is zero", function()
		local made = area({ 20, -20, 40 }, "bottom")
		local g = made.kit.geometry
		for _, q in ipairs(quads(made)) do eq(q.low1, 0) eq(q.low2, 0) end
		local under = surface(quads(made))
		made:Set("series", one({ 20, -20, 40 }, { area = "top" }))
		for _, q in ipairs(quads(made)) do near(q.high1, g.tall, 1e-9) near(q.high2, g.tall, 1e-9) end
		near(under + surface(quads(made)), g.wide * g.tall, 0.1)
	end)

	it("two points are one piece; one point, two at one x, and no value have none", function()
		local made = area({ 10, 20 })
		eq(#quads(made), 1)
		for _, points in ipairs({ { 5 }, { { x = 3, y = 1 }, { x = 3, y = 9 } }, { false, 4, false } }) do
			made:Set("series", one(points, { area = "zero" }))
			eq(#quads(made), 0)
		end
		made:Set("series", one({ { x = 1, y = 2 }, { x = 2, y = 2 }, { x = 2, y = 8 }, { x = 3, y = 8 } }, { area = "zero" }))
		eq(#quads(made), 2, "a step up at one x")
		made:Set({ series = one({}, { area = "zero" }) })
		eq(#quads(made), 0)
		deepEq(Mock.errors, {})
	end)

	it("a hole has no area under it: at the start, in the middle, at the end, joined with dots or not", function()
		for _, gaps in ipairs({ false, 5 }) do
			local made = chart({ series = one({ false, 10, 20, false, 20, 10, false, 5, false }, { area = "zero", gaps = gaps or nil }) })
			local list, g = quads(made), made.kit.geometry
			eq(#list, 2)
			near(list[1].x1, g.x(2), 1e-9)
			near(list[1].x2, g.x(3), 1e-9)
			near(list[2].x1, g.x(5), 1e-9)
			near(list[2].x2, g.x(6), 1e-9)
		end
	end)

	it("a value the game hides is a hole, never read", function()
		local made = area({ 10, 20, secretwrap(15), 20, 10 })
		eq(#quads(made), 2)
		near(quads(made)[2].x1, made.kit.geometry.x(4), 1e-9)
		made:Set("series", one({ 1, 2 }, { area = secretwrap("zero"), band = secretwrap("x"), fade = secretwrap(true) }))
		eq(#quads(made), 0)
		deepEq(Mock.errors, {})
	end)

	it("follows a curve and steps, and never goes beyond them", function()
		for _, curve in ipairs({ "smooth", "step", "straight" }) do
			for name, points in pairs({ spiky = { 0, 100, 0, 100, 3, 90 }, over = { 40, -30, -31, 80, 80, -5 }, slow = { 1, 2, 4, 8, 16, 32 } }) do
				local made = area(points, "zero", { curve = curve })
				truthy(#quads(made) > 0)
				within(made, made.kit.geometry.y(0), curve .. " " .. name)
			end
		end
		local made = area({ 10, 30, 20 }, "bottom", { curve = "step" })
		eq(#quads(made), 2)
		eq(quads(made)[1].high1, quads(made)[1].high2)
	end)

	it("with thousands of points it has at most one piece for each point of the width, and stays within the line", function()
		local many = {}
		for i = 1, 4000 do many[i] = 50 + (i * 37) % 101 end
		local made = area(many)
		truthy(#quads(made) > 10)
		truthy(#quads(made) <= made.kit.geometry.wide, #quads(made))
		within(made, 0, "dense")
		made:Set("curve", "smooth")
		truthy(#quads(made) <= made.kit.geometry.wide)
	end)

	it("fewer points at new data: the pieces that are not needed are hidden, and used again", function()
		local made = area({ 1, 5, 2, 6, 3, 7 })
		local before = #made.kit.drawer.fill.plain
		eq(before, 5)
		made:Set("series", one({ 1, 5 }, { area = "zero" }))
		eq(#quads(made), 1)
		made:Set("series", one({ 1, 5, 2, 6 }, { area = "zero" }))
		eq(#quads(made), 3)
		eq(#made.kit.drawer.fill.plain, before)
		made:Set("series", one({ 1, 5, 2, 6 }))
		eq(#quads(made), 0, "without the option it goes")
	end)

	it("takes a change of size and of theme, and a wrong word is no area", function()
		local made = area({ 10, 20, 5 })
		made:Set({ width = 250, height = 120 })
		near(quads(made)[2].x2, made.kit.geometry.wide, 1e-9)
		near(quads(made)[1].high2, made.kit.geometry.y(20), 1e-9)
		for _, theme in ipairs(Kit.ThemeData.themes) do
			Kit.Settings.Set("theme", theme.id)
			truthy(is(quads(made)[1].of, "series-1"), theme.id)
			near(alpha(quads(made)[1].of), 0.16, 1e-9)
		end
		for _, wrong in ipairs({ "left", 3, false, {} }) do
			made:Set("series", one({ 1, 2 }, { area = wrong }))
			eq(#quads(made), 0)
		end
		deepEq(Mock.errors, {})
	end)

	it("goes with its series: hidden with it, faint while another name is pointed at, and whole again", function()
		local made = chart({ toggle = true, series = { { id = "a", text = "A", points = { 1, 2 }, area = "zero" },
			{ id = "b", text = "B", points = { 3, 1 }, area = "zero" } } })
		eq(#quads(made), 2)
		made.kit.legendPart.told.over(made, "b")
		for _, q in ipairs(quads(made)) do near(alpha(q.of), is(q.of, "series-2") and 0.16 or 0.16 * 0.2, 1e-9) end
		made.kit.legendPart.told.over(made, nil)
		for _, q in ipairs(quads(made)) do near(alpha(q.of), 0.16, 1e-9) end
		made:Set("off", "a")
		eq(#quads(made), 1)
		truthy(is(quads(made)[1].of, "series-2"))
	end)

	it("released it leaves nothing, and a chart used again without areas has none", function()
		local made = area({ 1, 4, 2 })
		local fill = made.kit.drawer.fill
		made:Release()
		eq(#shownOf(fill.plain), 0)
		local again = chart({ series = one({ 1, 4, 2 }) })
		eq(again, made)
		eq(#quads(again), 0)
		again:Set("series", one({ 1, 4, 2 }, { area = "top" }))
		eq(#quads(again), 2)
		again:Set("loading", true)
		eq(#quads(again), 0)
	end)
end)

-- --- an area that fades -----------------------------------------------------------------------------------------------------

describe("an area that fades", function()
	before_boot(function() TEXTS = {} load() end)

	-- The opacity a piece has at each of its corners: 1 upper left, 2 lower left, 3 upper right, 4 lower right.
	local function strengths(texture)
		local look = Mock.Look(texture)
		local out = {}
		for i = 1, 4 do out[i] = alpha(texture) * (1 - look.texCoord[i * 2]) end
		return out
	end

	it("is strongest at its highest point and weakest at its lowest, and the same at one height in every piece", function()
		local made = chart({ series = one({ 10, 40, 20, 40 }, { fade = true }) })
		local list, g, veils = quads(made), made.kit.geometry, Kit.ThemeData.veils
		eq(#list, 3)
		eq(#shownOf(made.kit.drawer.fill.plain), 0)
		local top = g.y(40)
		local function expected(y) return veils.areaEnd + (veils.areaStart - veils.areaEnd) * y / top end
		for _, q in ipairs(list) do
			contains(Mock.Look(q.of).texture, "fade")
			truthy(is(q.of, "series-1"))
			local s = strengths(q.of)
			near(s[1], expected(q.high1), 1e-6)
			near(s[2], expected(q.low1), 1e-6)
			near(s[3], expected(q.high2), 1e-6)
			near(s[4], expected(q.low2), 1e-6)
		end
	end)

	it("fades to every end, for a band too, and is plain with the effects off", function()
		local made = chart({ series = one({ 10, 40, 20 }, { area = "top", fade = true }) })
		eq(#shownOf(made.kit.drawer.fill.fading), 2)
		Kit.Settings.Set("effects", false)
		eq(#shownOf(made.kit.drawer.fill.fading), 0)
		eq(#shownOf(made.kit.drawer.fill.plain), 2)
		near(alpha(quads(made)[1].of), 0.16, 1e-9)
		Kit.Settings.Set("effects", true)
		eq(#shownOf(made.kit.drawer.fill.fading), 2)
		eq(#shownOf(made.kit.drawer.fill.plain), 0)
		made:Set("series", { { id = "a", points = { 5, 6 }, band = "b", fade = true }, { id = "b", points = { 1, 2 } } })
		eq(#shownOf(made.kit.drawer.fill.fading), 1)
	end)
end)

-- --- a band -----------------------------------------------------------------------------------------------------------------

describe("a band between two lines", function()
	before_boot(function() TEXTS = {} load() end)

	local function band(high, low, options)
		options = options or {}
		options.series = { { id = "high", text = "High", points = high, band = "low" }, { text = "Mean", points = { 5, 5 } },
			{ id = "low", text = "Low", points = low } }
		return chart(options)
	end

	it("fills between them, once, and draws the two thin; the one in the middle is as always", function()
		local made = band({ 20, 30, 25 }, { 10, 12, 5 })
		local list, g = quads(made), made.kit.geometry
		eq(#list, 2)
		near(list[1].high1, g.y(20), 1e-9)
		near(list[1].low1, g.y(10), 1e-9)
		near(list[2].low2, g.y(5), 1e-9)
		truthy(is(list[1].of, "series-1"))
		local thick = {}
		for i, line in ipairs(shownOf(made.kit.lines)) do thick[i] = Mock.Look(line).thickness end
		deepEq(thick, { 1, 1, 2, 1, 1 })
	end)

	it("two lines that cross are two shapes, and two that touch have nothing at that point", function()
		local made = band({ 10, 20 }, { 20, 10 })
		local list = quads(made)
		eq(#list, 2)
		near(list[1].x2, made.kit.geometry.wide / 2, 1e-6)
		near(list[1].high2, made.kit.geometry.y(15), 1e-6)
		near(list[1].high2, list[1].low2, 1e-6)
		made = band({ 20, 10, 20 }, { 5, 10, 5 })
		eq(#quads(made), 2)
		near(quads(made)[1].high2, quads(made)[1].low2, 1e-6)
		eq(#quads(band({ 1, 2, 3 }, { 1, 2, 3 })), 0, "the same line has no band")
	end)

	it("where one of the two has a hole there is none", function()
		local made = band({ 20, false, 20, 20, 20 }, { 10, 10, 10, false, 10 })
		eq(#quads(made), 0)
		made = band({ 20, 20, 20, 20, 20, 20 }, { 10, 10, false, 10, secretwrap(3), 10 })
		local list = quads(made)
		eq(#list, 1)
		near(list[1].x2, made.kit.geometry.x(2), 1e-9)
	end)

	it("with different x each keeps its own points, and the band goes as far as both do", function()
		local made = band({ { x = 0, y = 20 }, { x = 10, y = 30 } }, { { x = 5, y = 10 }, { x = 8, y = 0 }, { x = 20, y = 12 } })
		local list, g = quads(made), made.kit.geometry
		eq(#list, 2)
		near(list[1].x1, g.x(5), 1e-6)
		near(list[1].high1, g.y(25), 1e-6)
		near(list[1].x2, g.x(8), 1e-6)
		near(list[2].x2, g.x(10), 1e-6)
		near(list[2].low2, g.y(2), 1e-6)
	end)

	it("needs both: with one hidden, a name nobody has or its own, there is none", function()
		local made = band({ 20, 30 }, { 10, 12 }, { off = "low" })
		eq(#quads(made), 0)
		made:Set("off", "high")
		eq(#quads(made), 0)
		made:Set("off", {})
		eq(#quads(made), 1)
		for _, name in ipairs({ "nobody", "a" }) do
			made:Set("series", { { id = "a", points = { 1, 2 }, band = name } })
			eq(#quads(made), 0)
			eq(Mock.Look(shownOf(made.kit.lines)[1]).thickness, 2)
		end
	end)

	it("follows the curve of both", function()
		local made = band({ 20, 40, 22, 41 }, { 10, 12, 2, 15 }, { curve = "smooth" })
		truthy(#quads(made) > 6)
		for _, q in ipairs(quads(made)) do truthy(q.high1 > q.low1 and q.high2 > q.low2) end
	end)
end)

-- --- one on the other -------------------------------------------------------------------------------------------------------

describe("stacked areas", function()
	before_boot(function() TEXTS = { KIT_TOTAL = "Total" } load() end)

	local function stack(lists, options)
		options = options or {}
		options.stacked = true
		options.series = {}
		for i, points in ipairs(lists) do options.series[i] = { id = "s" .. i, text = "S" .. i, points = points } end
		return chart(options)
	end

	-- The pieces of the series with this colour.
	local function of(made, token)
		local out = {}
		for _, q in ipairs(quads(made)) do
			if is(q.of, token) then out[#out + 1] = q end
		end
		return out
	end

	it("each stands on the one before it, on the scale of the sums, stronger than an area", function()
		local made = stack({ { 10, 20 }, { 5, 10 }, { 15, 30 } })
		local g = made.kit.geometry
		local first, second, third = of(made, "series-1"), of(made, "series-2"), of(made, "series-3")
		eq(#first + #second + #third, 3)
		eq(first[1].low1, 0)
		near(first[1].high2, g.y(20), 1e-6)
		near(second[1].low2, g.y(20), 1e-6)
		near(second[1].high2, g.y(30), 1e-6)
		near(third[1].high2, g.y(60), 1e-6)
		near(third[1].low1, g.y(15), 1e-6)
		near(alpha(first[1].of), Kit.ThemeData.veils.pile, 1e-9)
		eq(made.kit.yLabels[#shownOf(made.kit.yLabels)]:GetText(), "60")
		local lines = segments(made)
		near(lines[3][4], g.y(60), 1e-6, "the line of a series is on the top of what it adds")
	end)

	it("answers in the scale and in the total as stacked columns do", function()
		local lists = { { 10, -5, false, 8 }, { 5, 10, 3, -9 }, { -4, -6, 7, 2 } }
		local made = stack(lists)
		local series = {}
		for i, points in ipairs(lists) do series[i] = { id = "s" .. i, text = "S" .. i, points = points } end
		local bars = put(W.BarChart(UIParent, { width = 400, height = 200, stacked = true, series = series }))
		local function words(pool)
			local out = {}
			for i, fs in ipairs(shownOf(pool)) do out[i] = fs:GetText() end
			return out
		end
		deepEq(words(made.kit.yLabels), words(bars.kit.yLabels))
		hover(made, 0)
		deepEq(tip(), { "S1: 10", "S2: 5", "S3: -4", "Total: 11" })
		hover(made, made.kit.geometry.x(3))
		deepEq(tip(), { "S2: 3", "S3: 7" }, "a hole: nobody knows the total")
		made:Set({ min = 5, max = 8 })
		bars:Set({ min = 5, max = 8 })
		deepEq(words(made.kit.yLabels), words(bars.kit.yLabels), "a held end never leaves zero out")
	end)

	it("the marks under the pointer are at the height of the line, with the value of the series", function()
		local made = stack({ { 10, 20 }, { 5, 10 } })
		hover(made, made.kit.geometry.wide)
		local marks = shownOf(made.kit.marks)
		local _, _, _, _, y = marks[2]:GetPoint(1)
		near(y, made.kit.geometry.y(30), 1e-6)
		made:Set("tip", "point")
		local plot = made.kit.plot
		local scale = plot:GetEffectiveScale()
		Mock.MoveMouse((plot:GetLeft() + made.kit.geometry.wide - 2) * scale, (plot:GetBottom() + made.kit.geometry.y(30) - 2) * scale)
		Mock.NextFrame()
		deepEq(tip(), { "S2: 10" })
	end)

	it("a hole leaves the others on what is left, and an x that a series does not have is one", function()
		local made = stack({ { 10, false, 10, 10 }, { 5, 5, 5, 5 } })
		local g = made.kit.geometry
		eq(#of(made, "series-1"), 1)
		near(of(made, "series-1")[1].x1, g.x(3), 1e-6)
		local second = of(made, "series-2")
		near(second[1].low1, g.y(10), 1e-6)
		near(second[1].low2, 0, 1e-6)
		near(second[1].high2, g.y(5), 1e-6)
		made:Set("series", { { points = { { x = 1, y = 4 }, { x = 3, y = 4 } } }, { points = { { x = 1, y = 2 }, { x = 2, y = 2 }, { x = 3, y = 2 } } } })
		eq(#of(made, "series-1"), 0)
		truthy(#of(made, "series-2") > 0)
		made:Set("series", { { points = { 4, secretwrap(9), 4, 4 } }, { points = { 2, 2, 2, 2 } } })
		eq(#of(made, "series-1"), 1)
		deepEq(Mock.errors, {})
	end)

	it("what is under zero goes down, apart, and a series that crosses is two shapes", function()
		local made = stack({ { 10, 10 }, { -5, -10 }, { -5, -5 }, { 5, 5 } })
		local g = made.kit.geometry
		near(of(made, "series-2")[1].high2, g.y(0), 1e-6)
		near(of(made, "series-2")[1].low2, g.y(-10), 1e-6)
		near(of(made, "series-3")[1].high2, g.y(-10), 1e-6)
		near(of(made, "series-3")[1].low2, g.y(-15), 1e-6)
		near(of(made, "series-4")[1].low1, g.y(10), 1e-6)
		made = stack({ { 30, -10 } })
		eq(#quads(made), 2)
		near(quads(made)[1].x2, made.kit.geometry.wide * 0.75, 1e-6)
		made = stack({ { 20, 20, 20 }, { -5, 0, -5 } })
		for _, q in ipairs(of(made, "series-2")) do truthy(q.high1 <= made.kit.geometry.y(0) + 1e-6, "a zero stays on its side") end
	end)

	it("a hidden series leaves its place, and the scale is that of the others", function()
		local made = stack({ { 10, 20 }, { 5, 10 }, { 15, 30 } }, { toggle = true, off = "s2" })
		local g = made.kit.geometry
		eq(#of(made, "series-2"), 0)
		near(of(made, "series-3")[1].low2, g.y(20), 1e-6)
		near(of(made, "series-3")[1].high2, g.y(50), 1e-6)
		made:Set("off", { "s1", "s2", "s3" })
		eq(#quads(made), 0)
		deepEq(Mock.errors, {})
	end)

	it("two borders never cross because of a curve, and none leaves its own sums", function()
		local cases = { { { 100, 0, 100, 2, 90 }, { 0, 100, 1, 100, 0 }, { 1, 1, 1, 60, 1 } },
			{ { 0, 0, 80, 81, 10 }, { 0.5, 0.5, 0, 0.5, 0.5 }, { 50, 0, 0, 0, 50 } } }
		for _, curve in ipairs({ "smooth", "step", "straight" }) do
			for _, lists in ipairs(cases) do
				local made = stack(lists, { curve = curve })
				local spec = { along = made.kit.geometry.x, across = made.kit.geometry.y, length = 1000, curve = curve }
				local before
				for i, series in ipairs(made.kit.drawn) do
					local run = {}
					for c, p in ipairs(series.points) do run[c] = { x = spec.along(p.x), y = spec.across(p.y), side = p.side, from = spec.across(p.from) } end
					local path = Kit.ChartStack.Way(series, run, spec)
					for _, v in ipairs(path) do
						if v.k then
							local a, b = run[v.k].y, run[v.k + 1].y
							truthy(v.y >= math.min(a, b) - 0.02 and v.y <= math.max(a, b) + 0.02, curve .. i .. ": beyond its sums at " .. v.x)
						end
					end
					if before then
						for _, piece in ipairs(Kit.ChartAreas.Between(before, path)) do
							-- `before` is never over `path`: what lies between has the first as its lower side
							local at = (piece[1] + piece[4]) / 2
							local function mean(list)
								local cut = Kit.ChartAreas.Cut(list, at, at + 0.01)
								return cut[1].y
							end
							truthy(mean(before) <= mean(path) + 0.02, curve .. i .. ": crossed at " .. at)
						end
					end
					before = path
				end
			end
		end
	end)

	it("with thousands of points the borders still share their edges and the pieces stay few", function()
		local lists = { {}, {}, {} }
		for i = 1, 2500 do lists[1][i], lists[2][i], lists[3][i] = 10 + (i * 37) % 41, (i * 11) % 23, 5 + i % 7 end
		local made = stack(lists)
		local wide = made.kit.geometry.wide
		truthy(#quads(made) <= 3 * wide, #quads(made))
		for i = 1, 3 do truthy(#of(made, "series-" .. i) <= wide) end
		surface(quads(made))
	end)

	it("a series with `line` stands in no pile, and `area`, `band` and `fade` of the others are not heard", function()
		local made = chart({ stacked = true, series = { { id = "a", points = { 10, 20 }, area = "top", fade = true, band = "b" },
			{ id = "b", points = { 5, 5 } }, { id = "c", points = { 40, 50 }, line = true } } })
		eq(#quads(made), 2)
		eq(#shownOf(made.kit.drawer.fill.fading), 0)
		local lines = segments(made)
		near(lines[3][4], made.kit.geometry.y(50), 1e-6)
		for _, line in ipairs(shownOf(made.kit.lines)) do eq(Mock.Look(line).thickness, 2) end
	end)

	it("is taken away with the option, and one x alone is only dots", function()
		local made = stack({ { 10, 20 }, { 5, 10 } })
		made:Set("stacked", false)
		eq(#quads(made), 0)
		near(segments(made)[2][4], made.kit.geometry.y(10), 1e-6)
		made:Set({ stacked = true, series = { { points = { 4 } }, { points = { 3 } } } })
		eq(#quads(made), 0)
		eq(#shownOf(made.kit.dots), 2)
		deepEq(Mock.errors, {})
	end)
end)

-- --- the entry, the small line, the columns ---------------------------------------------------------------------------------

describe("areas and the rest of the charts", function()
	before_boot(function() TEXTS = {} load() end)

	it("at the entry the area is on the sheet with its line, takes new data there, and ends where it always is", function()
		local made = area({ 1, 5, 3 }, "zero", { entry = "even" })
		local entry = made.kit.entry
		truthy(entry.moving)
		eq(#quads(made), 0)
		eq(#quads(made, entry.ink), 2)
		eq(entry.ink.fill.plain[1]:GetParent(), entry.sheet)
		Mock.Advance(0.3, 0.1)
		made:Set("series", one({ 1, 5, 3, 6 }, { area = "zero" }))
		truthy(entry.moving)
		eq(#quads(made, entry.ink), 3)
		Kit.Settings.Set("theme", "aurora")
		truthy(is(quads(made, entry.ink)[1].of, "series-1"))
		Mock.Advance(1)
		falsy(entry.moving)
		eq(#quads(made, entry.ink), 0)
		eq(#quads(made), 3)
		Kit.Settings.Set("theme", "nebula")
	end)

	it("released in the middle of the entry it leaves nothing on the sheet", function()
		local made = area({ 1, 5, 3 }, "zero", { entry = "slowing" })
		local ink = made.kit.entry.ink
		Mock.Advance(0.2, 0.1)
		made:Release()
		eq(#shownOf(ink.fill.plain), 0)
	end)

	it("a small line takes an area, one that fades, and a pile", function()
		local made = put(W.LineChart(UIParent, { variant = "spark", width = 120, height = 24, series = one({ 4, 9, 2 }, { area = "zero" }) }))
		eq(#quads(made), 2)
		near(quads(made)[2].x2, made.kit.geometry.wide, 1e-9)
		made:Set("series", one({ 4, 9, 2 }, { fade = true }))
		eq(#shownOf(made.kit.drawer.fill.fading), 2)
		made:Set({ stacked = true, series = { { points = { 4, 9 } }, { points = { 2, 2 } } } })
		eq(#quads(made), 2)
		near(segments(made)[2][4], made.kit.geometry.tall, 1e-6)
	end)

	it("a line over the columns fills nothing", function()
		local made = put(W.BarChart(UIParent, { width = 400, height = 200, series = { { id = "a", points = { 10, 20 } },
			{ id = "b", points = { 5, 15 }, line = true, area = "zero", fade = true, band = "a" } } }))
		isNil(made.kit.drawer.fill)
		eq(Mock.Look(shownOf(made.kit.lines)[1]).thickness, 2)
	end)
end)
