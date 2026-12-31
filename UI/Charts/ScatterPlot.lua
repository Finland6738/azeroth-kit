-- Component: points or bubbles on two axes of numbers (family Charts). Lua 5.1. GPL-3.0. Written for the kit, with the cases and the look of the
-- drawing the owner approved; ideas of Chart.js, no line of its code.
--
--   Kit.Widgets.ScatterPlot(parent, { series = { { text = L["You"], points = { { x = 12, y = 300, text = L["Mines"] } } } } })
--
-- The variants are `points` and `bubbles`. A point is { x, y, size, text, id }: one without a value in x or in y, or with one the game hides, is
-- not drawn. `size` is only for bubbles: the area of a bubble follows it (the greatest size of all the series is the largest bubble, and no
-- bubble is smaller than a least one), and a size of zero, under zero, hidden or missing is no bubble. The larger bubbles lie under the smaller.
--
-- Each axis has a scale of its own. That at the left is told as in a LineChart: min, max, atLeast, atMost, step, scale, format, yText and the
-- goals of `lines`. That at the bottom has the same words with an x before them: xMin, xMax, xAtLeast, xAtMost, xStep, xScale, xFormat, xText.
-- `scale` and `xScale` are "log", "names" or "time" (a moment in x). sizeText and sizeFormat say the size in the tooltip.
--
-- Series are told apart by the shape of their points (`point`); without one, more series than one take circle, triangle, square, diamond and
-- star in turn. A bubble is always round, so it has the shape in its middle when there is more than one series, or the series says one.
-- `zones` = { x = value, y = value, topLeft =, topRight =, bottomLeft =, bottomRight = } parts the plot in four, each with a name; the two
-- values widen the scales unless their ends are held, and a parting out of a held end leaves only the side it is on.
-- `tokenOf(y, id, x, size, point)` gives the colour of a point by its value, `id` being that of the series and `point` that of the point.
--
-- The legend, the tooltip and the wait are those of every chart; `legendValues` is not: a set of points has no last value. Under the pointer,
-- the nearest point within 12, or the smallest bubble it is over; all those at the same place are said. No entry: the drawing has none.
local _, ns = ...
local Kit = ns.Kit
local D, Registry, Settings, Theme = Kit.ThemeData, Kit.Registry, Kit.Settings, Kit.Theme
local Data, Ground, Scale = Kit.ChartData, Kit.ChartGround, Kit.ChartScale
local Legend, ChartTip, Wait, Parts = Kit.ChartLegend, Kit.ChartTip, Kit.ChartWait, Kit.ChartParts
local Lines, Points, Scatter, Bubbles, Zones = Kit.ChartLines, Kit.ChartPoints, Kit.ChartScatter, Kit.ChartBubbles, Kit.ChartZones
local number, shown = Data.Number, Data.Shown

local SHAPES = { "circle", "triangle", "square", "diamond", "star" }   -- of the series that say none, in turn
local HALO = 6                           -- how much wider than a point the light under the one pointed at is
local ROOM = 10                          -- the largest bubble is at most this part of the chart
local MANY = 10                          -- the points at one place that the tooltip names

-- --- under the pointer ------------------------------------------------------------------------------------------------------

local function unpoint(self)
	local kit = self.kit
	if not kit.at then return end
	kit.at = nil
	Ground.Rest(kit.marks, 1)
	kit.bubbles:Lit(nil)
	kit.tip:Hush()
end

-- The pointer left: it is looked for again, wherever it comes back.
local function leave(self)
	self.kit.px, self.kit.py = nil, nil
	unpoint(self)
end

-- How a value of x is written: the moment on a scale of time.
local function alongWords(kit, x)
	local say = kit.ground.bottom.Say
	if say then return say(x) end
	return Scale.Words(kit.along, x)
end

-- What a point is called: by its own words, else by those of its series.
local function called(series, point)
	if shown(point.text) then return point.text end
	return series.text
end

-- One point says its values, each with the name of its axis; more at one place say one line each.
local function told(kit, dot, all)
	local options, series, point = kit.options, dot.of, dot.point
	local at = { x = point.x, y = point.y, size = point.size, id = series.key, point = point.id, values = {} }
	if #all == 1 then
		at.text = called(series, point)
		local lines = { { options.xText, point.x, alongWords(kit, point.x) }, { options.yText, point.y, Scale.Words(options, point.y) } }
		if kit.bubbled then lines[3] = { options.sizeText, point.size, Scale.Words(kit.sized, point.size) } end
		for i, line in ipairs(lines) do
			at.values[i] = { id = series.key, point = point.id, text = line[1], value = line[2], said = line[3],
				mark = i == 1 and series.mark or nil, token = i == 1 and dot.token or nil }
		end
		return at
	end
	for i, one in ipairs(all) do
		if i > MANY then
			at.total = "+" .. (#all - MANY)
			break
		end
		local of, its = one.of, one.point
		local said = alongWords(kit, its.x) .. " \194\183 " .. Scale.Words(options, its.y)   -- a dot in the middle
		if kit.bubbled then said = said .. " \194\183 " .. Scale.Words(kit.sized, its.size) end
		at.values[i] = { id = of.key, point = its.id, text = called(of, its), value = its.y, said = said, mark = of.mark, token = one.token }
	end
	return at
end

local function point(self, dot, all)
	local kit = self.kit
	local name = {}
	for i, one in ipairs(all) do name[i] = one.series .. ":" .. one.n end
	name = table.concat(name, " ")
	if name == kit.at then return end
	unpoint(self)
	kit.at = name
	if kit.bubbled then
		kit.bubbles:Lit(dot)
	else
		local shape = dot.of.point
		Lines.Mark(kit.marks, 1, kit.plot, dot.x, dot.y, D.marks[shape].side + HALO, "text-1", -6, shape, D.veils.halo)
	end
	kit.tip:Say(kit.options, told(kit, dot, all), dot.x, dot.y)
end

local function follow(hover)
	local self = hover.kitChart
	local kit = self.kit
	local x, y = Parts.Pointer(self)
	if not (kit.geometry and x) then return end
	-- a pointer that did not move points at what it pointed at: the points are not gone through again
	if x == kit.px and y == kit.py then return end
	kit.px, kit.py = x, y
	local dot, all = Scatter.Find(kit.dots, x, y)
	if not dot then return unpoint(self) end
	point(self, dot, all)
end

-- --- the legend -------------------------------------------------------------------------------------------------------------

local function fade(self)
	local kit = self.kit
	local at, drawn = Parts.Faint(self)
	kit.faded = drawn
	kit.points:Fade(at)
	kit.bubbles:Fade(at)
end

local pressed = Parts.Told(fade)

-- --- the drawing ------------------------------------------------------------------------------------------------------------

-- The ranges of the two axes over the series that are drawn, the goals and the two values of the zones. Nothing when no point is drawn.
local function ranges(kit, gone, goals)
	local across, up = {}, {}
	for i, one in ipairs(kit.series) do
		if not gone[i] then
			for _, its in ipairs(one.points) do
				if not kit.bubbled or its.size and its.size > 0 then
					Data.Widen(across, its.x)
					Data.Widen(up, its.y)
				end
			end
		end
	end
	if not across.least then return end
	for _, goal in ipairs(goals) do Data.Widen(up, goal.value) end
	local zones = kit.options.zones
	local x, y = zones and number(zones.x), zones and number(zones.y)
	if x and y then
		Data.Widen(across, x)
		Data.Widen(up, y)
	end
	return across, up
end

-- The scale with its ends `inset` points in from those of the plot, so that a bubble at one is whole; what is beyond an end stays on it.
local function held(scale, inset)
	local over = scale.Over
	scale.Over = function(points)
		local long = math.max(points - 2 * inset, 0)
		local place = over(long)
		return function(value) return inset + math.min(math.max(place(value), 0), long) end
	end
	return scale
end

-- The scale at the bottom, by the options with an x before them.
local function along(kit, range, length, apart)
	if kit.along.scale ~= "time" then return Scale.Values(kit.along, range, length, apart) end
	local first, last = number(kit.along.min) or range.least, number(kit.along.max) or range.most
	return Scale.Time({ { x = first }, { x = math.max(last, first) } }, length, apart)
end

local function nothing(self)
	local kit = self.kit
	kit.points:Rest()
	kit.bubbles:Rest()
	kit.zones:Rest()
	kit.axis:Hide()
	kit.legendPart:Rest()
	kit.legendPart:Keys(nil, false)
	kit.geometry, kit.over, kit.faded, kit.dots = nil, nil, nil, {}
	kit.hover:Hide()
end

local function drawDots(self, g, most)
	local kit = self.kit
	local options, dots = kit.options, {}
	local top = kit.bubbled and Scatter.Top(kit.series)
	for i, one in ipairs(kit.series) do
		if not kit.gone[i] then
			for _, its in ipairs(one.points) do
				local r = 0
				if kit.bubbled then r = Scatter.Radius(its.size, top, D.bubbles.least, most) end
				if r then
					-- the colour of its series, or what `tokenOf` says of its value
					local token = Data.Token(options.tokenOf, one.token, its.y, one.key, its.x, its.size, its.id)
					dots[#dots + 1] = { x = g.x(its.x), y = g.y(its.y), r = r, series = i, n = its.n, of = one, point = its, token = token,
						mark = kit.bubbled and (kit.many or one.shaped) and one.point or nil }
				end
			end
		end
	end
	kit.dots = dots
	kit.points:Begin()
	if kit.bubbled then
		Scatter.Depths(dots, Bubbles.MOST)
		kit.bubbles:Draw(dots)
	else
		kit.bubbles:Rest()
		for _, dot in ipairs(dots) do kit.points:Put(dot.of, dot.x, dot.y, dot.token) end
	end
	kit.points:End()
end

local function draw(self)
	local kit = self.kit
	if kit.busy then return end
	kit.busy = true
	local options, ground = kit.options, kit.ground
	local width, height = ground:Room()
	local shownAt = kit.at
	unpoint(self)
	kit.px, kit.py = nil, nil

	if kit.flags.loading then
		nothing(self)
		ground:Empty(nil, width)
		kit.wait:Show(width, height, ground:Titles(width), options.progress)
		kit.busy = nil
		return
	end
	kit.wait:Hide()

	kit.bubbled = options.variant == "bubbles"
	kit.along = { min = options.xMin, max = options.xMax, atLeast = options.xAtLeast, atMost = options.xAtMost, step = options.xStep,
		scale = options.xScale, format = options.xFormat }
	kit.sized = { format = options.sizeFormat }
	local goals = Scale.Goals(options, "ScatterPlot")
	local wholeX, wholeY = ranges(kit, {}, goals)
	if not wholeX then
		nothing(self)
		ground:Empty(options.empty, width)
		kit.busy = nil
		return
	end
	local _, gone = Data.Visible(kit.series, options.off)
	kit.gone = gone
	-- the scales are those of what is drawn; with all of it hidden they stay those of the whole, and the chart says so
	local x, y = ranges(kit, gone, goals)
	local hidden = x == nil
	if hidden then x, y = wholeX, wholeY end

	local most = math.max(math.min(D.bubbles.most, math.floor(math.min(width, height) / ROOM)), D.bubbles.least)
	local inset = kit.bubbled and most + 1 or 0
	local side, wide, tall, room = Parts.Measure(self, goals, width, height)
	local g = ground:Lay({ width = width, height = height, names = {}, goals = goals, room = room,
		left = { name = options.yText, grid = true, goals = true, short = options.scale == "names",
			make = function(length, apart) return held(Scale.Values(options, y, length, apart), inset) end },
		bottom = { name = options.xText, words = true,
			make = function(length, apart) return held(along(kit, x, length, apart), inset) end } })
	kit.geometry = g

	local at = g.y(ground.left.low)
	kit.axis:ClearAllPoints()
	kit.axis:SetPoint("BOTTOMLEFT", kit.plot, "BOTTOMLEFT", 0, at)
	kit.axis:SetPoint("BOTTOMRIGHT", kit.plot, "BOTTOMLEFT", g.wide, at)
	kit.axis:Show()
	if options.zones then
		kit.zones:Draw(Scatter.Zones(options.zones, { x = ground.bottom, y = ground.left, atX = g.x, atY = g.y }, g.wide, g.tall),
			options.zones, options.size)
	else
		kit.zones:Rest()
	end

	drawDots(self, g, most)
	kit.hover:SetShown(options.tip ~= "none")
	Parts.Place(self, side, wide, tall, width, height)
	ground:Names({})
	-- the drawing has painted all of it whole: it is made faint only for a name that is pointed at
	if kit.over ~= nil or kit.faded then fade(self) end
	if hidden then ground:Say(Settings.Text("KIT_ALL_HIDDEN")) end
	kit.busy = nil
	if shownAt and kit.hover:IsMouseOver() then follow(kit.hover) end
end

-- The series, their points, and the shape each is told by.
local function read(self)
	local kit = self.kit
	kit.series = Data.Series(kit.options.series, "ScatterPlot", false, Scatter.Points)
	kit.many = #kit.series > 1
	for i, one in ipairs(kit.series) do
		one.shaped = one.point ~= nil
		one.point = one.point or kit.many and SHAPES[(i - 1) % #SHAPES + 1] or "circle"
		one.mark = one.point
	end
end

local options = Ground.Options(Legend.Options(ChartTip.Options(Wait.Options({
	series = { kind = "list" },
	xMin = { kind = "number" },
	xMax = { kind = "number" },
	xAtLeast = { kind = "number" },
	xAtMost = { kind = "number" },
	xStep = { kind = "number", least = 0 },
	xScale = { kind = "choice", values = { "log", "names", "time" } },
	xFormat = { kind = "call" },
	sizeText = { kind = "text" },
	sizeFormat = { kind = "call" },
	zones = { kind = "list" },
	tokenOf = { kind = "call" },
}))))
options.legendValues = nil

Registry.Add({
	name = "ScatterPlot", family = "Charts",
	variants = { { id = "points" }, { id = "bubbles" } },
	sizes = { "md" },
	states = { "loading" },
	options = options,
}, {}, {
	build = function(self)
		local kit = self.kit
		local ground = Ground.New(self)
		kit.ground = ground
		kit.plot, kit.empty, kit.grid, kit.names = ground.plot, ground.empty, ground.grid, ground.names
		kit.yLabels, kit.xLabels = ground.leftWords, ground.bottomWords
		kit.hover = Parts.Hover(self, follow, leave)
		kit.axis = kit.plot:CreateTexture(nil, "BORDER", nil, -8)
		Theme.Fill(kit.axis, "border-strong")
		Theme.Line(kit.axis, D.line.edge)
		kit.axis:Hide()
		kit.tip = ChartTip.New(kit.plot, kit.hover)
		kit.point = kit.tip.point
		kit.legendPart, kit.wait = Legend.New(self, pressed), Wait.New(self)
		kit.legend, kit.keys = kit.legendPart.words, kit.legendPart.keys
		kit.points = Points.New(kit.plot, kit.plot, -4)
		kit.bubbles, kit.zones = Bubbles.New(kit.plot), Zones.New(kit.plot)
		kit.marks, kit.series, kit.gone, kit.dots = {}, {}, {}, {}
	end,
	fill = function(self, _, changed)
		if changed.series then read(self) end
		draw(self)
	end,
	look = draw,
	scripts = {
		OnSizeChanged = function(self)
			if self.kit.ground:Resized() then draw(self) end
		end,
	},
	clear = function(self)
		local kit = self.kit
		kit.busy = true
		nothing(self)   -- hiding what takes the pointer takes its tooltip away too
		kit.wait:Hide()
		kit.ground:Clear()
		kit.series, kit.gone, kit.bubbled, kit.many, kit.px, kit.py, kit.busy = {}, {}, nil, nil, nil, nil, nil
	end,
})
