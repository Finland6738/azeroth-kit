-- More lines (UI/Charts/ChartPaths, ChartPoints, ChartEntry, ChartSpark and MotionWipe, through LineChart and BarChart): curves and steps,
-- dashes, holes, shapes, colours by value, the small line of a row and the entry. What every component does is in test_components.lua.
local ns, Kit, W, TEXTS, prefixes = nil, nil, nil, {}, 0

local SHAPES = { "circle", "square", "diamond", "triangle", "star" }

local function load()
	prefixes = prefixes + 1
	local saved = {}
	ns = { KitSettings = { name = "Example Addon", prefix = "ExampleMore" .. prefixes, path = "Interface\\AddOns\\ExampleAddon\\",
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

local function spark(options)
	options.width = options.width or 120
	options.height = options.height or 24
	options.variant = "spark"
	return put(W.LineChart(UIParent, options))
end

local function shownOf(pool)
	local out = {}
	for _, one in ipairs(pool) do
		if one:IsShown() then out[#out + 1] = one end
	end
	return out
end

local function from(line) local p = Mock.Look(line).startPoint return p[3], p[4] end
local function to(line) local p = Mock.Look(line).endPoint return p[3], p[4] end

local function long(line)
	local x1, y1 = from(line)
	local x2, y2 = to(line)
	return math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
end

local function is(region, token)
	local r, g, b = Kit.Theme.Colour(token)
	local have = Mock.Look(region).vertexColor
	return math.abs(have[1] - r) < 1e-6 and math.abs(have[2] - g) < 1e-6 and math.abs(have[3] - b) < 1e-6
end

local function alpha(region) return Mock.Look(region).vertexColor[4] end

-- The shape a mark is: its file of the kit, or "square" for a plain one.
local function shapeOf(texture)
	local look = Mock.Look(texture)
	local file = look.texture
	if not file or file:find("WHITE8X8", 1, true) then return "square" end
	for _, shape in ipairs({ "diamond", "triangle", "star" }) do
		if file:find("mark_" .. shape, 1, true) then return shape end
	end
	if file:find("circle", 1, true) then return "circle" end
	return file
end

local function centre(mark)
	local _, _, _, x, y = mark:GetPoint(1)
	return x, y
end

local function points(one) return shownOf(one.kit.drawer.points.marks) end

local function hover(one, x)
	if not one.kit.hover:IsMouseOver() then Mock.Hover(one.kit.hover) end
	local plot = one.kit.plot
	local scale = plot:GetEffectiveScale()
	Mock.MoveMouse((plot:GetLeft() + x) * scale, (plot:GetBottom() + 5) * scale)
	Mock.NextFrame()
end

-- The frame of the tooltip that is shown.
local function tipFrame()
	for _, frame in ipairs({ UIParent:GetChildren() }) do
		if frame.kitTip and frame:IsShown() then return frame end
	end
end

local function tip()
	local out, frame = {}, tipFrame()
	if not frame then return out end
	for _, fs in ipairs(frame.kitTip.texts) do
		if fs:IsShown() then out[#out + 1] = fs:GetText() end
	end
	return out
end

local function one(points, extra)
	local series = { text = "You", points = points }
	for key, value in pairs(extra or {}) do series[key] = value end
	return { series }
end

-- --- the way between the points ---------------------------------------------------------------------------------------------

local function run(ys, xs)
	local out = {}
	for i, y in ipairs(ys) do out[i] = { x = xs and xs[i] or (i - 1) * 40, y = y } end
	return out
end

-- Every vertex lies between the two values of its piece, and every point of the run is a vertex.
local function never(path, points, note)
	local seen = {}
	for j, v in ipairs(path) do
		truthy(v.x == v.x and v.y == v.y, note .. ": a number")
		if v.k then
			local a, b = points[v.k], points[v.k + 1]
			truthy(v.y >= math.min(a.y, b.y) - 1e-9 and v.y <= math.max(a.y, b.y) + 1e-9, note .. ": beyond at " .. j)
			truthy(v.x >= a.x - 1e-9 and v.x <= b.x + 1e-9, note .. ": out of its piece at " .. j)
		end
		seen[v.x .. " " .. v.y] = true
	end
	for i, p in ipairs(points) do truthy(seen[p.x .. " " .. p.y], note .. ": passes by the point " .. i) end
end

describe("the way of a line", function()
	before_boot(function() TEXTS = {} load() end)

	it("curves without going beyond the two values it joins: flat, rising, falling, spiky and uneven", function()
		local Paths = Kit.ChartPaths
		local cases = { flat = run({ 5, 5, 5, 5 }), rising = run({ 0, 10, 12, 60, 200 }), falling = run({ 200, 60, 12, 10, 0 }),
			spiky = run({ 0, 100, 0, 100, 0, 100 }), step = run({ 0, 0, 100, 100, 0, 0 }), turn = run({ 10, 90, 91, 20 }),
			uneven = run({ 0, 50, 51, 180 }, { 0, 1, 100, 103 }), negative = run({ -40, 30, -30, -31, 80 }) }
		for name, points in pairs(cases) do
			local path = Paths.Way(points, "smooth")
			never(path, points, name)
			truthy(#path >= #points, name)
		end
		truthy(#Paths.Way(cases.spiky, "smooth") > #cases.spiky, "a curve is many pieces")
		eq(#Paths.Way(cases.flat, "smooth"), 4, "as few as the eye needs")
		eq(#Paths.Way(run({ 0, 10, 20, 30 }), "smooth"), 4, "and a slope that is straight is straight")
	end)

	it("takes two points, one point and equal x", function()
		local Paths = Kit.ChartPaths
		eq(#Paths.Way(run({ 1, 50 }), "smooth"), 2)
		eq(#Paths.Way(run({ 7 }), "smooth"), 1)
		local points = run({ 0, 10, 80, 0 }, { 0, 40, 40, 90 })
		never(Paths.Way(points, "smooth"), points, "equal x")
		local all = run({ 1, 2, 3 }, { 4, 4, 4 })
		never(Paths.Way(all, "smooth"), all, "all at one x")
	end)

	it("steps: a value holds until the next x, then the line goes up or down", function()
		local path = Kit.ChartPaths.Way(run({ 10, 30, 30, 5 }), "step")
		local out = {}
		for i, v in ipairs(path) do out[i] = v.x .. "," .. v.y end
		deepEq(out, { "0,10", "40,10", "40,30", "80,30", "120,30", "120,5" })
		never(path, run({ 10, 30, 30, 5 }), "step")
	end)

	it("cuts a line into dashes, short or long, and grows the pattern of a very long one", function()
		local Paths = Kit.ChartPaths
		local cut = {}
		local function emit(x1, _, x2) cut[#cut + 1] = { x1, x2 } end
		Paths.Dash(0, 0, 3, 0, 6, 4, 0, emit)
		deepEq(cut, { { 0, 3 } }, "a line shorter than a dash is one dash")
		cut = {}
		local at = Paths.Dash(0, 0, 25, 0, 6, 4, 0, emit)
		deepEq(cut, { { 0, 6 }, { 10, 16 }, { 20, 25 } })
		near(at, 5, 1e-9)
		cut = {}
		Paths.Dash(25, 0, 40, 0, 6, 4, at, emit)
		deepEq(cut, { { 25, 26 }, { 30, 36 } }, "the next piece goes on with the pattern")
		cut = {}
		Paths.Dash(0, 0, 0, 0, 6, 4, 0, emit)
		eq(#cut, 0)
		eq(Paths.Fit(100, 10), 1)
		local factor = Paths.Fit(100000, 10)
		cut = {}
		Paths.Dash(0, 0, 100000, 0, 6 * factor, 4 * factor, 0, emit)
		truthy(#cut <= 401, #cut)
		-- numbers that do not add up exactly: the walk still ends
		cut = {}
		local where = 0
		for i = 0, 300 do where = Paths.Dash(i / 3, 0, (i + 1) / 3, 0, 0.7, 0.3, where, emit) end
		truthy(#cut > 50)
	end)

	it("is drawn by the chart: `curve` makes more pieces and never leaves the axis; step is level and upright", function()
		local series = one({ 0, 100, 0, 100, 0 })
		local straight = chart({ series = series })
		eq(#shownOf(straight.kit.lines), 4)
		local smooth = chart({ series = series, curve = "smooth" })
		local lines = shownOf(smooth.kit.lines)
		truthy(#lines > 12, #lines)
		local g = smooth.kit.geometry
		for _, line in ipairs(lines) do
			local x, y = to(line)
			truthy(y >= -0.001 and y <= g.tall + 0.001, y)
			truthy(x >= -0.001 and x <= g.wide + 0.001, x)
		end
		local step = chart({ series = series, curve = "step" })
		eq(#shownOf(step.kit.lines), 8)
		for _, line in ipairs(shownOf(step.kit.lines)) do
			local x1, y1 = from(line)
			local x2, y2 = to(line)
			truthy(math.abs(x1 - x2) < 0.001 or math.abs(y1 - y2) < 0.001)
		end
		smooth:Set("curve", nil)
		eq(#shownOf(smooth.kit.lines), 4, "and straight again")
	end)

	it("with more points than the width has, a curve has no more than one piece for each point of the width", function()
		local many = {}
		for i = 1, 2000 do many[i] = (i * 37) % 101 end
		local made = chart({ series = one(many), curve = "smooth" })
		truthy(#shownOf(made.kit.lines) <= made.kit.geometry.wide + 3, #shownOf(made.kit.lines))
		made:Set("curve", "step")
		truthy(#shownOf(made.kit.lines) <= 2 * made.kit.geometry.wide + 4)
		made:Set({ curve = "straight", series = one(many, { dash = "dots" }) })
		truthy(#shownOf(made.kit.lines) <= 2 * 400 + 10, "a pattern grows rather than make thousands of pieces")
	end)
end)

-- --- dashes and holes -------------------------------------------------------------------------------------------------------

describe("a dashed line, and a hole", function()
	before_boot(function() TEXTS = {} load() end)

	it("`dash` is of a series: dashes of 6 and dots of 2", function()
		local made = chart({ series = { { points = { 10, 10 }, dash = true }, { points = { 20, 20 }, dash = "dots" }, { points = { 30, 30 } } } })
		local by = { {}, {}, {} }
		for _, line in ipairs(shownOf(made.kit.lines)) do
			for i = 1, 3 do
				if is(line, "series-" .. i) then table.insert(by[i], long(line)) end
			end
		end
		truthy(#by[1] > 20 and #by[2] > 40)
		eq(#by[3], 1)
		for i = 1, #by[1] - 1 do near(by[1][i], 6, 0.001) end
		for i = 1, #by[2] - 1 do near(by[2][i], 2, 0.001) end
		made:Set("series", { { points = { 10, 10 }, dash = "waves" }, { points = { 20, 20 }, dash = 3 }, { points = { 1, 1 }, dash = Mock.Secret(true) } })
		eq(#shownOf(made.kit.lines), 3, "what is no dash is a plain line")
		deepEq(Mock.errors, {})
	end)

	local function joins(made)
		local out = {}
		for _, line in ipairs(shownOf(made.kit.lines)) do
			if math.abs(alpha(line) - Kit.ThemeData.veils.join) < 1e-6 then out[#out + 1] = line end
		end
		return out
	end

	it("without `gaps` a hole is never joined", function()
		local made = chart({ series = one({ 1, 2, false, 4, 5 }) })
		eq(#joins(made), 0)
		eq(#shownOf(made.kit.lines), 2)
	end)

	it("with `gaps` a hole that is short enough is joined with weak dots, and a longer one stays empty", function()
		local made = chart({ series = one({ 1, 2, false, 4, 5 }, { gaps = 2 }) })
		local dots = joins(made)
		truthy(#dots > 3, #dots)
		local g = made.kit.geometry
		near(from(dots[1]), g.x(2), 0.001)
		truthy(to(dots[#dots]) <= g.x(4) + 0.001)
		for i = 1, #dots - 1 do near(long(dots[i]), 3, 0.001) end
		made:Set("series", one({ 1, 2, false, 4, 5 }, { gaps = 1.5 }))
		eq(#joins(made), 0)
		made:Set("series", one({ 1, 2, false, false, 5 }, { gaps = 2 }))
		eq(#joins(made), 0, "two in a row are longer")
		made:Set("series", one({ 1, 2, false, false, 5 }, { gaps = 3 }))
		truthy(#joins(made) > 3)
		for _, wrong in ipairs({ 0, -1, "9", Mock.Secret(9) }) do
			made:Set("series", one({ 1, 2, false, 4 }, { gaps = wrong }))
			eq(#joins(made), 0)
		end
		deepEq(Mock.errors, {})
	end)

	it("joins nothing before the first value or after the last, and joins two values that are alone", function()
		local made = chart({ series = one({ false, 2, 3 }, { gaps = 100 }) })
		eq(#joins(made), 0, "a hole at the start")
		made:Set("series", one({ 1, 2, false }, { gaps = 100 }))
		eq(#joins(made), 0, "a hole at the end")
		made:Set("series", one({ 10, false, 30 }, { gaps = 2 }))
		truthy(#joins(made) > 3)
		eq(#shownOf(made.kit.lines), #joins(made))
		eq(#shownOf(made.kit.dots), 2)
		made:Set("series", one({ false, false }, { gaps = 2 }))
		eq(#shownOf(made.kit.lines), 0)
	end)

	it("a value the game hides is a hole like the others: joined when it is short, never read", function()
		local made = chart({ series = one({ 10, Mock.Secret(5000), 30 }, { gaps = 2, point = "diamond" }) })
		truthy(#joins(made) > 3)
		eq(#points(made), 2)
		near(made.kit.geometry.y(30), made.kit.geometry.tall, 0.001, "the hidden value is not in the scale")
		hover(made, made.kit.geometry.x(2))
		deepEq(Mock.errors, {})
		made:Set("curve", "smooth")
		deepEq(Mock.errors, {})
	end)
end)

-- --- the shapes -------------------------------------------------------------------------------------------------------------

describe("the shapes of the points", function()
	before_boot(function() TEXTS = {} load() end)

	it("each shape is on the points, in the legend and in the tooltip, in the colour of its series", function()
		local series = {}
		for i, shape in ipairs(SHAPES) do series[i] = { text = shape, points = { i * 10, i * 10 + 5 }, point = shape } end
		local made = chart({ series = series })
		local marks = points(made)
		eq(#marks, 10)
		for i, shape in ipairs(SHAPES) do
			for j = 0, 1 do
				local mark = marks[2 * i - j]
				eq(shapeOf(mark), shape)
				truthy(is(mark, "series-" .. i), shape)
				eq(mark:GetWidth(), Kit.ThemeData.marks[shape].side)
			end
			local key = made.kit.keys[i]
			eq(shapeOf(key), shape, "the legend")
			eq(key:GetWidth(), Kit.ThemeData.marks[shape].side)
		end
		eq(#shownOf(made.kit.drawer.points.rings), 10, "each with the ground around it")
		eq(#shownOf(made.kit.dots), 0)
		hover(made, 0)
		eq(#tip() > 0, true)
		local frame, drawn = tipFrame(), {}
		for _, texture in pairs(frame.kitTip.shapes) do
			if texture:IsShown() then drawn[#drawn + 1] = shapeOf(texture) end
		end
		table.sort(drawn)
		deepEq(drawn, { "circle", "diamond", "square", "star", "triangle" })
		local under = {}
		for i, mark in ipairs(shownOf(made.kit.marks)) do under[i] = shapeOf(mark) end
		deepEq(under, SHAPES, "the marks under the pointer have the shapes too")
	end)

	it("with one series shaped, the others have a line in the legend and in the tooltip; with none, all is as before", function()
		local made = chart({ series = { { text = "A", points = { 1, 2 }, point = "star" }, { text = "B", points = { 3, 4 } } } })
		eq(made.kit.keys[2]:GetHeight(), Kit.ThemeData.line.chosen + 1)
		hover(made, 0)
		local heights = {}
		for _, texture in pairs(tipFrame().kitTip.shapes) do
			if texture:IsShown() then heights[#heights + 1] = texture:GetHeight() end
		end
		table.sort(heights)
		deepEq(heights, { Kit.ThemeData.line.chosen + 1, Kit.ThemeData.marks.star.side })
		made:Set("series", { { text = "A", points = { 1, 2 } }, { text = "B", points = { 3, 4 } } })
		eq(made.kit.keys[1]:GetHeight(), Kit.ThemeData.line.chosen + 1)
		eq(#points(made), 0)
		Mock.MoveMouse(0, 0)
		hover(made, 0)
		for _, texture in pairs(tipFrame().kitTip.shapes) do falsy(texture:IsShown()) end
	end)

	it("are not on every point where the points are close, the last one always; a value alone keeps its shape", function()
		local many = {}
		for i = 1, 100 do many[i] = i end
		local made = chart({ series = one(many, { point = "square" }) })
		local marks = points(made)
		truthy(#marks > 10 and #marks < 30, #marks)
		for i = 2, #marks - 1 do
			truthy((centre(marks[i])) - (centre(marks[i - 1])) >= Kit.ChartPoints.APART - 0.001)
		end
		near((centre(marks[#marks])), made.kit.geometry.wide, 0.001)
		near((centre(marks[1])), 0, 0.001)
		made:Set("series", one({ 1, false, 3, false, 5 }, { point = "triangle" }))
		eq(#points(made), 3)
		eq(#shownOf(made.kit.dots), 0)
		made:Set("series", one({ 1 }, { point = "hexagon" }))
		eq(#points(made), 0)
		eq(#shownOf(made.kit.dots), 1)
		eq(#Kit.ChartPoints.Spaced({ { x = 0 } }), 1)
		eq(#Kit.ChartPoints.Spaced({ { x = 0 }, { x = 1 } }), 2, "the first and the last, however near")
	end)

	it("hidden series take their shapes away, and a name pointed at makes the other shapes faint", function()
		local series = { { id = "a", text = "A", points = { 1, 2 }, point = "star" }, { id = "b", text = "B", points = { 3, 4 }, point = "square" } }
		local made = chart({ series = series, toggle = true })
		eq(#points(made), 4)
		Mock.Hover(made.kit.legendPart.parts[1])
		local faint = Kit.ThemeData.veils.faint
		for _, mark in ipairs(points(made)) do near(alpha(mark), is(mark, "series-1") and 1 or faint, 1e-6) end
		Mock.Unhover(made.kit.legendPart.parts[1])
		for _, mark in ipairs(points(made)) do near(alpha(mark), 1, 1e-6) end
		Mock.Click(made.kit.legendPart.parts[1])
		eq(#points(made), 2)
		eq(shapeOf(points(made)[1]), "square")
		eq(shapeOf(made.kit.keys[1]), "star", "the legend still says what it is")
	end)
end)

-- --- colours by the value ---------------------------------------------------------------------------------------------------

describe("colours by the value", function()
	before_boot(function() TEXTS = {} load() end)

	it("`tokenOf` colours the points, with circles for a series that has no shape, and it is told value, series and x", function()
		local asked = {}
		local made = chart({ series = { { id = "gold", points = { 5, 50 } } }, tokenOf = function(value, id, x)
			asked[#asked + 1] = value .. " " .. id .. " " .. x
			if value > 10 then return "success" end
		end })
		local marks = points(made)
		eq(#marks, 2)
		eq(shapeOf(marks[1]), "circle")
		truthy(is(marks[1], "series-1"), "nothing said: the colour of the series")
		truthy(is(marks[2], "success"))
		truthy(is(shownOf(made.kit.lines)[1], "series-1"), "the line keeps its own")
		eq(asked[1], "5 gold 1")
		hover(made, made.kit.geometry.x(2))
		truthy(is(shownOf(made.kit.marks)[1], "success"))
		made:Set("series", { { points = { 50, false, 3 } } })
		eq(#shownOf(made.kit.dots), 0)
		eq(#points(made), 2)
	end)

	it("a wrong token, or an error, is the colour of the series; the error goes to the game", function()
		local made = chart({ series = one({ 1, 2 }) })
		for _, answer in ipairs({ "no-such-token", 7, false, Mock.Secret("success") }) do
			made:Set("tokenOf", function() return answer end)
			truthy(is(points(made)[1], "series-1"))
		end
		made:Set("tokenOf", function() end)
		truthy(is(points(made)[1], "series-1"))
		deepEq(Mock.errors, {})
		made:Set("tokenOf", function() error("boom") end)
		truthy(is(points(made)[1], "series-1"))
		truthy(#Mock.errors > 0)
		for i = #Mock.errors, 1, -1 do Mock.errors[i] = nil end
	end)

	it("`tokenBetween` colours a part of a line, in short dashes, and is never asked of a hidden value", function()
		local asked = {}
		local made = chart({ series = { { points = { 10, 20, 5, Mock.Secret(3), 8 } } }, tokenBetween = function(value, _, x, after)
			asked[#asked + 1] = value .. ">" .. after .. "@" .. x
			if after < value then return "danger" end
		end })
		deepEq(asked, { "10>20@1", "20>5@2" })
		local plain, other = {}, {}
		for _, line in ipairs(shownOf(made.kit.lines)) do
			if is(line, "danger") then other[#other + 1] = line else plain[#plain + 1] = line end
		end
		eq(#plain, 1)
		truthy(#other > 3, "dashes")
		for i = 1, #other - 1 do near(long(other[i]), 5, 0.001) end
		made:Set({ series = one({ 9, 1 }), tokenBetween = function() return "series-1" end })
		eq(#shownOf(made.kit.lines), 1, "the colour of the series: a plain part")
		deepEq(Mock.errors, {})
	end)
end)

-- --- the small line of a row ------------------------------------------------------------------------------------------------

describe("a small line", function()
	before_boot(function() TEXTS = {} load() end)

	it("has no axes, no legend, no ground, no title, and fits its size", function()
		local made = spark({ series = one({ 3, 9, 4 }), text = "Title", note = "Note", yText = "Gold", lines = { { value = 50, text = "Goal" } } })
		eq(made:GetWidth(), 120)
		eq(made:GetHeight(), 24)
		eq(#shownOf(made.kit.lines), 2)
		for _, pool in ipairs({ made.kit.grid, made.kit.yLabels, made.kit.xLabels, made.kit.names, made.kit.legend }) do eq(#shownOf(pool), 0) end
		falsy(made.kit.guide:IsShown())
		eq(#points(made), 1, "the last value has a mark")
		local x = centre(points(made)[1])
		near(x, made.kit.geometry.wide, 0.001)
		for _, line in ipairs(shownOf(made.kit.lines)) do
			local _, y = to(line)
			truthy(y >= 0 and y <= made.kit.geometry.tall)
		end
		for _, region in ipairs({ made:GetRegions() }) do
			if region:GetObjectType() == "FontString" and region:IsShown() then
				truthy(region:GetText() ~= "Title" and region:GetText() ~= "Note" and region:GetText() ~= "Gold")
			end
		end
		local plain = put(W.LineChart(UIParent, { variant = "spark", series = one({ 1, 2 }) }))
		eq(plain:GetWidth(), 120)
		eq(plain:GetHeight(), 24)
	end)

	it("very small, with one value, with equal values and with none", function()
		local made = spark({ series = one({ 7 }), width = 8, height = 4, empty = "-" })
		eq(#points(made), 1)
		eq(#shownOf(made.kit.lines), 0)
		made:Set("series", one({ 0, 0, 0 }))
		eq(#shownOf(made.kit.lines), 1, "one point of width: the ends are enough")
		made:Set("series", one({ -5, -5 }))
		eq(#shownOf(made.kit.lines), 1)
		made:Set("series", {})
		eq(#shownOf(made.kit.lines), 0)
		eq(#points(made), 0)
		eq(made.kit.none:GetText(), "-")
		truthy(made.kit.none:IsShown())
		made:Set("series", one({ Mock.Secret(4), false }))
		truthy(made.kit.none:IsShown())
		made:Set("series", one({ 1, 2 }))
		falsy(made.kit.none:IsShown())
		deepEq(Mock.errors, {})
	end)

	it("holds `min` and `max`, so that the lines of many rows have one measure", function()
		local made = spark({ series = one({ 40, 60 }), min = 0, max = 100 })
		local _, y = from(shownOf(made.kit.lines)[1])
		near(y, made.kit.geometry.tall * 0.4, 0.001)
		made:Set({ min = 50, max = 55 })
		local _, low = from(shownOf(made.kit.lines)[1])
		local _, high = to(shownOf(made.kit.lines)[1])
		eq(low, 0)
		near(high, made.kit.geometry.tall, 0.001)
		made:Set({ min = -1e308, max = 1e308 })
		deepEq(Mock.errors, {})
	end)

	it("says the values under the pointer, lets a click go through, and takes no pointer with tip none", function()
		local made = spark({ series = one({ 3, 9, 4 }) })
		hover(made, made.kit.geometry.x(2))
		local said = table.concat(tip(), "|")
		truthy(said:find("9", 1, true), said)
		eq(#shownOf(made.kit.marks), 1)
		local x, y = made.kit.hover:GetCenter()
		local scale = made.kit.hover:GetEffectiveScale()
		truthy(Mock.Under(x * scale, y * scale, "mouse") ~= made.kit.hover)
		raises(function() Mock.Click(made.kit.hover) end, "the mouse is not enabled")
		Mock.Unhover(made.kit.hover)
		eq(#shownOf(made.kit.marks), 0)
		made:Set("tip", "none")
		falsy(made.kit.hover:IsShown())
		made:Set("tip", "all")
		truthy(made.kit.hover:IsShown())
	end)

	it("waits without words, and is a small line again after a chart with axes was released into it", function()
		local made = spark({ series = one({ 3, 9 }), loading = true })
		eq(#shownOf(made.kit.lines), 0)
		made:Set("loading", false)
		eq(#shownOf(made.kit.lines), 1)
		made:Set("loading", true)
		eq(#shownOf(made.kit.lines), 0)
		made:Release()
		local full = chart({ series = one({ 1, 2 }) })
		truthy(#shownOf(full.kit.grid) > 0)
		full:Release()
		local again = spark({ series = one({ 1, 2 }) })
		eq(#shownOf(again.kit.grid), 0)
		eq(#shownOf(again.kit.lines), 1)
		deepEq(Mock.errors, {})
	end)

	it("follows a change of theme and of size, and hides a series the player hid", function()
		local made = put(W.LineChart(UIParent, { variant = "spark", series = { { id = "a", points = { 1, 2 } }, { id = "b", points = { 3, 4 } } } }))
		eq(#shownOf(made.kit.lines), 2)
		made:Set("off", { "a" })
		eq(#shownOf(made.kit.lines), 1)
		Kit.Settings.Set("theme", "aurora")
		truthy(is(shownOf(made.kit.lines)[1], "series-2"))
		made:ClearAllPoints()
		made:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 10, -10)
		made:SetPoint("BOTTOMRIGHT", UIParent, "TOPLEFT", 210, -50)
		Mock.NextFrame()
		near(made.kit.geometry.wide, 188, 0.001)
		Kit.Settings.Set("theme", "nebula")
	end)
end)

-- --- the entry --------------------------------------------------------------------------------------------------------------

describe("the entry from the left", function()
	before_boot(function() TEXTS = {} load() end)

	local function entering(how, extra)
		local options = { series = one({ 1, 5, 3 }, { point = "star" }), entry = how }
		for key, value in pairs(extra or {}) do options[key] = value end
		return chart(options)
	end

	it("draws the lines on a sheet that grows from the left, once, then where they always are", function()
		local made = entering("even")
		local entry = made.kit.entry
		truthy(entry.moving)
		truthy(entry.sheet:IsShown())
		eq(#shownOf(made.kit.lines), 0)
		eq(#shownOf(entry.ink.lines), 2)
		local whole = made.kit.geometry.wide + 16
		truthy(entry.sheet:GetWidth() < 1)
		Mock.Advance(0.35, 0.05)
		near(entry.sheet:GetWidth() / whole, 0.5, 0.01)
		Mock.Advance(0.5, 0.05)
		falsy(entry.moving)
		falsy(entry.sheet:IsShown())
		eq(#shownOf(entry.ink.lines), 0)
		eq(#shownOf(entry.ink.points.marks), 0)
		eq(#shownOf(made.kit.lines), 2)
		eq(#points(made), 3)
		made:Set("series", one({ 9, 2, 8 }))
		falsy(entry.moving, "new data has no entry")
		eq(#shownOf(made.kit.lines), 2)
	end)

	it("slows down with `slowing`: further than at even speed at half time", function()
		local made = entering("slowing")
		Mock.Advance(0.35, 0.05)
		near(made.kit.entry.sheet:GetWidth() / (made.kit.geometry.wide + 16), 0.875, 0.01)
	end)

	it("is none without `entry`, with the animations off, and does not come later", function()
		local made = chart({ series = one({ 1, 2 }) })
		falsy(made.kit.entry.moving)
		made:Set("entry", "even")
		falsy(made.kit.entry.moving, "it was seen already")
		Kit.Settings.Set("animations", false)
		local still = entering("even")
		falsy(still.kit.entry.moving)
		eq(#shownOf(still.kit.lines), 2)
		Kit.Settings.Set("animations", true)
		still:Set("series", one({ 2, 1 }))
		falsy(still.kit.entry.moving)
	end)

	it("new data in the middle of it goes on the sheet, and it ends once", function()
		local made = entering("even")
		Mock.Advance(0.3, 0.1)
		local wide = made.kit.entry.sheet:GetWidth()
		made:Set("series", one({ 4, 4, 4, 4 }))
		truthy(made.kit.entry.moving)
		eq(#shownOf(made.kit.entry.ink.lines), 3)
		eq(#shownOf(made.kit.lines), 0)
		near(made.kit.entry.sheet:GetWidth(), wide, 1)
		Mock.Advance(1)
		falsy(made.kit.entry.moving)
		eq(#shownOf(made.kit.lines), 3)
	end)

	it("ends at once when the animations go off, or when the chart is hidden; and waits for a chart not yet seen", function()
		local made = entering("even")
		Kit.Settings.Set("animations", false)
		falsy(made.kit.entry.moving)
		eq(#shownOf(made.kit.lines), 2)
		Kit.Settings.Set("animations", true)
		local hidden = entering("even")
		hidden:Hide()
		falsy(hidden.kit.entry.moving)
		hidden:Show()
		falsy(hidden.kit.entry.moving, "once")
		eq(#shownOf(hidden.kit.lines), 2)
		local holder = CreateFrame("Frame", nil, UIParent)
		holder:SetSize(400, 200)
		holder:SetPoint("CENTER")
		holder:Hide()
		local later = W.LineChart(holder, { series = one({ 1, 2 }), entry = "even", width = 400, height = 200 })
		later:SetPoint("TOPLEFT")
		falsy(later.kit.entry.moving)
		falsy(later.kit.entry.done)
		holder:Show()
		truthy(later.kit.entry.moving)
		Mock.Advance(1)
		eq(#shownOf(later.kit.lines), 1)
	end)

	it("released in the middle leaves nothing behind, and a chart used again has its entry again", function()
		local made = entering("even")
		Mock.Advance(0.2, 0.1)
		local entry = made.kit.entry
		made:Release()
		falsy(entry.moving)
		falsy(entry.sheet:IsShown())
		eq(#shownOf(entry.ink.lines), 0)
		eq(#shownOf(entry.ink.points.marks), 0)
		Mock.Advance(1)
		local again = entering("even")
		eq(again, made)
		truthy(again.kit.entry.moving)
		again:Set("series", {})
		falsy(again.kit.entry.moving, "nothing to show ends it")
		falsy(entry.sheet:IsShown())
		deepEq(Mock.errors, {})
	end)

	it("a change of theme and of size in the middle draws on the sheet", function()
		local made = entering("even")
		Kit.Settings.Set("theme", "aurora")
		truthy(made.kit.entry.moving)
		truthy(is(shownOf(made.kit.entry.ink.lines)[1], "series-1"))
		made:Set("width", 300)
		truthy(made.kit.entry.moving)
		Mock.Advance(1)
		eq(#shownOf(made.kit.lines), 2)
		Kit.Settings.Set("theme", "nebula")
	end)
end)

-- --- the line over columns --------------------------------------------------------------------------------------------------

describe("a line over the columns", function()
	before_boot(function() TEXTS = {} load() end)

	local function bars(options)
		options.width, options.height = 400, 200
		return put(W.BarChart(UIParent, options))
	end

	local function series(extra)
		local line = { text = "Goal", line = true, points = { 20, 30, false, 50 } }
		for key, value in pairs(extra or {}) do line[key] = value end
		return { { text = "Gold", points = { 10, 40, 20, 60 } }, line }
	end

	it("has dashes, a joined hole and shapes, with them in the legend and in the tooltip", function()
		local made = bars({ series = series({ dash = true, gaps = 2, point = "diamond" }),
			tokenOf = function(value) if value > 45 then return "success" end end })
		local lines = shownOf(made.kit.drawer.lines)
		truthy(#lines > 6, #lines)
		local marks = shownOf(made.kit.drawer.points.marks)
		eq(#marks, 3)
		eq(shapeOf(marks[1]), "diamond")
		truthy(is(marks[3], "success"))
		eq(shapeOf(made.kit.keys[2]), "diamond")
		eq(made.kit.keys[1]:GetWidth(), made.kit.keys[1]:GetHeight(), "a column keeps its square")
		local g = made.kit.plot
		Mock.Hover(made.kit.hover)
		Mock.MoveMouse((g:GetLeft() + 5) * g:GetEffectiveScale(), (g:GetBottom() + 5) * g:GetEffectiveScale())
		Mock.NextFrame()
		local shapes = {}
		for _, texture in pairs(tipFrame().kitTip.shapes) do
			if texture:IsShown() then shapes[#shapes + 1] = shapeOf(texture) end
		end
		table.sort(shapes)
		deepEq(shapes, { "diamond", "square" })
		deepEq(Mock.errors, {})
	end)

	it("without them looks as before: circles, a plain line, no shape in the tooltip", function()
		local made = bars({ series = series() })
		eq(#shownOf(made.kit.drawer.lines), 1)
		eq(#shownOf(made.kit.drawer.points.marks), 0)
		eq(made.kit.series[2].mark, nil)
	end)
end)
