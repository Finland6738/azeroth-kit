-- Component: a chart of one or more lines (family Charts). Lua 5.1. GPL-3.0. Written for the kit, from the line chart of Azeroth Accord
-- (UI/Widgets/LineChart.lua: a step of 1, 2 or 5 times a power of ten, the points placed by their x, a hole that breaks the line, the column
-- under the pointer and its tooltip, the lines used again); same owner, GPL-3.0. The look is that of the approved page of the looks.
--
--   Kit.Widgets.LineChart(parent, { series = { { text = L["You"], token = "series-1", points = { 12, 30, false, 41 } } } })
--
-- A point is a number, at its place in the list, or { x = number, y = number, text = the words under the axis }; `false`, a hole in the
-- list or a point without `y` breaks the line. Without `x` it is at its place. A value the game hides, or that is not a number, is left out
-- as a hole. The series without a `token` of their own take series-1 to series-6 in turn. A line has its name at its end, and the legend
-- under the chart names them all. `format(value)` writes the values of the axis and of the tooltip.
--
-- The legend goes where `legend` says, and with `legendValues` writes beside each name its last value. With `toggle` the player presses a name to
-- hide its series, and again to see it: the scale is that of what is drawn, a series keeps its colour, and the pointer on a name makes the
-- other lines faint. `off` says which are hidden, by their `id`, else their name, else their place; the player's choice goes to onChange, never
-- a Set. A goal of `lines` is not a series: it is always drawn. What these do is in ChartLegend.lua; `tip` and `tipText` in ChartTip.lua;
-- `loading` and `progress` in ChartWait.lua. The lines are drawn by ChartLines.lua, and what this chart and the others with series do alike is
-- in ChartParts.lua.
--
-- The axis goes from 0, or the least value when it is under, to the greatest, or 0, in round steps; `min` and `max` hold it where they
-- say, and what is out is drawn on the edge. `atLeast` and `atMost` are ends it has at the least: a value beyond them still widens it.
-- `step` is what lies between two lines behind the chart; `scale` is "log", "names" or "time"; `lines` are goals, { value, text }. What all of
-- these do, with the title and the names of the axes, is in ChartGround.lua and ChartScale.lua, which every chart with axes stands on.
--
-- With more points than the chart has room for, only the least and the greatest of each two points of the width are drawn. Over the chart, the
-- pointer shows the values of the nearest x; with `tip = "point"` only the nearest point, when one is near.
--
-- It is as wide as `width` says or its anchors, else 360, and as high as `height` or its anchors, else 200.
local _, ns = ...
local Kit = ns.Kit
local D, Client, Registry, Settings, Theme = Kit.ThemeData, Kit.Client, Kit.Registry, Kit.Settings, Kit.Theme
local Data, Ground, Scale = Kit.ChartData, Kit.ChartGround, Kit.ChartScale
local Legend, ChartTip, Wait = Kit.ChartLegend, Kit.ChartTip, Kit.ChartWait
local Lines, Parts = Kit.ChartLines, Kit.ChartParts
local mark = Lines.Mark
local shown = Data.Shown

local DATE = 4.6                         -- a date of seven signs and the air beside it, in heights of its letters
local MARK = Lines.MARK

-- --- under the pointer ------------------------------------------------------------------------------------------------------

local function unpoint(self)
	local kit = self.kit
	if not kit.at then return end
	kit.at = nil
	kit.guide:Hide()
	Ground.Rest(kit.marks, 1)
	kit.tip:Hush()
end

local function point(self, index)
	local kit = self.kit
	local column, g = kit.columns[index], kit.geometry
	if not (column and g) then return unpoint(self) end
	kit.at = index
	local x = g.x(column.x)
	kit.guide:ClearAllPoints()
	kit.guide:SetPoint("BOTTOMLEFT", kit.plot, "BOTTOMLEFT", x, 0)
	kit.guide:SetPoint("TOPLEFT", kit.plot, "TOPLEFT", x, 0)
	kit.guide:Show()
	local at = { x = column.x, text = Parts.Title(kit.ground.bottom, column), values = {} }
	local n, top = 0, 0
	for i, one in ipairs(kit.series) do
		local value = not kit.gone[i] and column.values[i]
		if value then
			local y = g.y(value)
			n = n + 1
			mark(kit.marks, n, kit.plot, x, y, MARK, one.token)
			top = math.max(top, y)
			at.values[#at.values + 1] = Parts.Value(one, value)
		end
	end
	Ground.Rest(kit.marks, n + 1)
	kit.tip:Say(kit.options, at, x, top)
end

-- The column of that x.
local function columnOf(columns, x)
	for _, column in ipairs(columns) do
		if column.x == x then return column end
	end
end

-- Only the nearest point, and those at the same place; nothing when none is near.
local function pointAt(self, x, y)
	local kit = self.kit
	local found = ChartTip.Near(kit.series, kit.gone, kit.geometry, x, y)
	local first = found[1]
	if not first then return unpoint(self) end
	local name = {}
	for i, one in ipairs(found) do name[i] = one.series .. ":" .. one.point.n end
	name = table.concat(name, " ")
	if name == kit.at then return end
	kit.at = name
	kit.guide:Hide()
	local column = columnOf(kit.columns, first.point.x)
	local at = { x = first.point.x, text = Parts.Title(kit.ground.bottom, column), values = {} }
	for i, one in ipairs(found) do
		local series = kit.series[one.series]
		mark(kit.marks, i, kit.plot, one.x, one.y, MARK, series.token)
		at.values[i] = Parts.Value(series, one.point.y)
	end
	Ground.Rest(kit.marks, #found + 1)
	kit.tip:Say(kit.options, at, first.x, first.y)
end

local function follow(hover)
	local self = hover.kitChart
	local kit = self.kit
	local x, y = Parts.Pointer(self)
	if not (kit.geometry and x) then return end
	if kit.options.tip == "point" then return pointAt(self, x, y) end
	local index = Parts.Nearest(kit.reach, x, function(i) return kit.geometry.x(kit.columns[i].x) end)
	if index and index ~= kit.at then point(self, index) end
end

-- --- the legend -------------------------------------------------------------------------------------------------------------

-- With the pointer on a name, the lines of the others are faint.
local function fade(self)
	local kit = self.kit
	local at, drawn = Parts.Faint(self)
	kit.faded = drawn
	kit.drawer:Fade(at)
	for i, label in ipairs(kit.ground.ends) do
		local one = kit.endOf[i]
		if one then Theme.Text(label, one.token, at(one)) end
	end
end

local told = Parts.Told(fade)

-- --- the drawing ------------------------------------------------------------------------------------------------------------

local function nothing(self)
	local kit = self.kit
	kit.drawer:Rest()
	kit.legendPart:Rest()
	kit.legendPart:Keys(nil, false)
	kit.geometry, kit.over, kit.faded, kit.endOf = nil, nil, nil, {}
	kit.hover:Hide()
end

local function draw(self)
	local kit = self.kit
	if kit.busy then return end
	kit.busy = true
	local options, ground = kit.options, kit.ground
	local width, height = ground:Room()
	local shownAt = kit.at
	unpoint(self)

	if kit.flags.loading then
		nothing(self)
		ground:Empty(nil, width)
		kit.wait:Show(width, height, ground:Titles(width), options.progress)
		kit.busy = nil
		return
	end
	kit.wait:Hide()

	local goals = Scale.Goals(options, "LineChart")
	local whole = Data.Range(kit.series, goals)
	if not whole then
		nothing(self)
		ground:Empty(options.empty, width)
		kit.busy = nil
		return
	end
	local visible, gone = Data.Visible(kit.series, options.off)
	kit.gone = gone
	-- the scale is that of what is drawn; with all of it hidden it stays that of the whole, and the chart says so
	local range = Data.Range(visible, goals)
	local hidden = range == nil
	range = range or whole

	local timed, labelled = options.scale == "time", false
	for _, column in ipairs(kit.columns) do
		if shown(column.text) then labelled = true break end
	end
	local side, wide, tall, room = Parts.Measure(self, goals, width, height)
	local g = ground:Lay({ width = width, height = height, names = kit.series, goals = goals, room = room,
		left = { name = options.yText, grid = true, goals = true, short = options.scale == "names",
			make = function(length, apart) return Scale.Values(options, range, length, apart) end },
		bottom = { name = options.xText, words = timed or labelled, apart = timed and ground:High("number-small") * DATE or nil,
			make = function(length, apart) return timed and Scale.Time(kit.columns, length, apart) or Scale.Along(kit.columns) end } })
	kit.geometry = g
	kit.reach = Parts.Reach(self)
	kit.hover:Show()
	Parts.Place(self, side, wide, tall, width, height)
	local ends, endOf = kit.drawer:Draw({ series = kit.series, skip = function(_, i) return kit.gone[i] end, along = g.x, across = g.y,
		length = g.wide })
	kit.endOf = endOf
	ground:Names(ends)
	-- the drawing has painted all of it whole: it is made faint only for a name that is pointed at
	if kit.over ~= nil or kit.faded then fade(self) end
	if hidden then ground:Say(Settings.Text("KIT_ALL_HIDDEN")) end
	kit.busy = nil
	if shownAt and kit.hover:IsMouseOver() then follow(kit.hover) end
end

Registry.Add({
	name = "LineChart", family = "Charts",
	variants = { { id = "one-or-more-lines" } },
	sizes = { "md" },
	states = { "loading" },
	options = Ground.Options(Legend.Options(ChartTip.Options(Wait.Options({ series = { kind = "list" } })))),
}, {}, {
	build = function(self)
		local kit = self.kit
		local ground = Ground.New(self)
		kit.ground = ground
		-- what of the ground this file, and its tests, speak of
		kit.plot, kit.empty, kit.grid, kit.names = ground.plot, ground.empty, ground.grid, ground.names
		kit.yLabels, kit.xLabels = ground.leftWords, ground.bottomWords
		kit.hover = Parts.Hover(self, follow, unpoint)
		kit.guide = kit.plot:CreateTexture(nil, "BORDER")
		Theme.Fill(kit.guide, "border-strong")
		Theme.Line(kit.guide, 1, true)
		kit.guide:Hide()
		-- what the tooltip is beside: at the highest value of the column, or at the point
		kit.tip = ChartTip.New(kit.plot, kit.hover)
		kit.point = kit.tip.point
		kit.legendPart, kit.wait = Legend.New(self, told), Wait.New(self)
		kit.legend, kit.keys = kit.legendPart.words, kit.legendPart.keys
		kit.drawer = Lines.New(kit.plot)
		kit.lines, kit.dots, kit.marks = kit.drawer.lines, kit.drawer.dots, {}
		kit.series, kit.columns, kit.gone, kit.reach, kit.endOf = {}, {}, {}, {}, {}
	end,
	fill = function(self, options, changed)
		local kit = self.kit
		if changed.series then kit.series, kit.columns = Data.Series(options.series, "LineChart") end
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
		kit.series, kit.columns, kit.gone, kit.reach, kit.busy = {}, {}, {}, {}, nil
	end,
})
