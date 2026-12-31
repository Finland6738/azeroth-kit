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
-- `loading` and `progress` in ChartWait.lua.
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
local shown = Data.Shown

local SM = D.space.sm
local DATE = 4.6                         -- a date of seven signs and the air beside it, in heights of its letters
local MARK, DOT = 8, 5                   -- the point under the pointer, a value alone

-- --- the pieces -------------------------------------------------------------------------------------------------------------

local function segment(self, i, x1, y1, x2, y2, token)
	local kit = self.kit
	local line = Ground.Take(kit.lines, i, function() return kit.plot:CreateLine(nil, "ARTWORK") end)
	Theme.Fill(line, token)
	line:SetThickness(D.line.chosen)
	line:SetStartPoint("BOTTOMLEFT", kit.plot, x1, y1)
	line:SetEndPoint("BOTTOMLEFT", kit.plot, x2, y2)
end

local function mark(pool, i, plot, x, y, side, token)
	local one = Ground.Take(pool, i, function()
		local texture = plot:CreateTexture(nil, "OVERLAY")
		Theme.Shape(texture, "circle")
		return texture
	end)
	one:SetSize(side, side)
	Theme.Tint(one, token)
	one:ClearAllPoints()
	one:SetPoint("CENTER", plot, "BOTTOMLEFT", x, y)
	return one
end

-- --- under the pointer ------------------------------------------------------------------------------------------------------

local function unpoint(self)
	local kit = self.kit
	if not kit.at then return end
	kit.at = nil
	kit.guide:Hide()
	Ground.Rest(kit.marks, 1)
	kit.tip:Hush()
end

-- The words over the values at the x of `column`. On the scale of time a point has its date.
local function titleOf(self, column)
	local along = self.kit.ground.bottom
	if along.Say and not shown(column.text) then return along.Say(column.x) end
	return column.text
end

local function said(one, value) return { id = one.key, text = one.text, value = value } end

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
	local at = { x = column.x, text = titleOf(self, column), values = {} }
	local n, top = 0, 0
	for i, one in ipairs(kit.series) do
		local value = not kit.gone[i] and column.values[i]
		if value then
			local y = g.y(value)
			n = n + 1
			mark(kit.marks, n, kit.plot, x, y, MARK, one.token)
			top = math.max(top, y)
			at.values[#at.values + 1] = said(one, value)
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
	local at = { x = first.point.x, text = titleOf(self, column), values = {} }
	for i, one in ipairs(found) do
		local series = kit.series[one.series]
		mark(kit.marks, i, kit.plot, one.x, one.y, MARK, series.token)
		at.values[i] = said(series, one.point.y)
	end
	Ground.Rest(kit.marks, #found + 1)
	kit.tip:Say(kit.options, at, first.x, first.y)
end

-- The column nearest to `at`, of those that have something to say.
local function nearest(self, at)
	local kit = self.kit
	local g, columns, reach = kit.geometry, kit.columns, kit.reach
	if not reach[1] then return end
	local low, high = 1, #reach
	while low < high do
		local middle = math.floor((low + high) / 2)
		if (g.x(columns[reach[middle]].x) + g.x(columns[reach[middle + 1]].x)) / 2 < at then low = middle + 1 else high = middle end
	end
	return reach[low]
end

local function follow(hover)
	local self = hover.kitChart
	local kit = self.kit
	local left = Client.Plain(kit.plot:GetLeft())
	if not (kit.geometry and left) then return end
	local x = Client.CursorX(kit.plot) - left
	if kit.options.tip == "point" then
		local bottom = Client.Plain(kit.plot:GetBottom())
		if bottom then pointAt(self, x, Client.CursorY(kit.plot) - bottom) end
		return
	end
	local index = nearest(self, x)
	if index and index ~= kit.at then point(self, index) end
end

local function entered(hover)
	hover:SetScript("OnUpdate", follow)
	follow(hover)
end

local function left(hover)
	hover:SetScript("OnUpdate", nil)
	unpoint(hover.kitChart)
end

-- --- the legend -------------------------------------------------------------------------------------------------------------

-- With the pointer on a name, the lines of the others are faint.
local function fade(self)
	local kit = self.kit
	local over = kit.over
	local drawn = false
	for i, one in ipairs(kit.series) do drawn = drawn or one.key == over and not kit.gone[i] end
	local function at(one) return drawn and one.key ~= over and D.veils.faint or 1 end
	for i, line in ipairs(kit.lines) do
		local one = line:IsShown() and kit.lineOf[i]
		if one then Theme.Fill(line, one.token, at(one)) end
	end
	for i, dot in ipairs(kit.dots) do
		local one = dot:IsShown() and kit.dotOf[i]
		if one then Theme.Tint(dot, one.token, at(one)) end
	end
	for i, label in ipairs(kit.ground.ends) do
		local one = kit.endOf[i]
		if one then Theme.Text(label, one.token, at(one)) end
	end
end

local told = {
	over = function(self, key)
		if self.kit.over == key then return end
		self.kit.over = key
		fade(self)
	end,
	pick = function(self, key)
		local options = self.kit.options
		local off, list, found = options.off, {}, false
		if off ~= nil and type(off) ~= "table" then off = { off } end
		for _, one in ipairs(off or {}) do
			if one == key then found = true else list[#list + 1] = one end
		end
		if not found then list[#list + 1] = key end
		self:Set("off", list)
		if options.onChange then options.onChange(self, list) end
	end,
}

-- The names of the series, each with its last value when `legendValues` says so, then the goals with their numbers: those are no series, and
-- cannot be hidden.
local function itemsOf(self, goals)
	local kit = self.kit
	local options, items = kit.options, {}
	for i, one in ipairs(kit.series) do
		if shown(one.text) then
			local item = { key = one.key, text = one.text, token = one.token, off = kit.gone[i] }
			local last = options.legendValues and Data.Last(one)
			if last then item.said = Scale.Words(options, last) end
			items[#items + 1] = item
		end
	end
	for _, goal in ipairs(goals) do items[#items + 1] = { text = goal.said, token = "text-2", fixed = true } end
	return items
end

-- --- the drawing ------------------------------------------------------------------------------------------------------------

-- Of the points of one run, when there are more than room: the least and the greatest of each two points of the width.
local function thinned(run)
	local out, bucket, low, high = {}, nil, nil, nil
	local function flush()
		if not bucket then return end
		if low == high then
			out[#out + 1] = low
		elseif low.n < high.n then
			out[#out + 1], out[#out + 2] = low, high
		else
			out[#out + 1], out[#out + 2] = high, low
		end
	end
	for i, one in ipairs(run) do
		one.n = i
		local at = math.floor(one.x / 2)
		if at ~= bucket then
			flush()
			bucket, low, high = at, one, one
		else
			if one.y < low.y then low = one end
			if one.y > high.y then high = one end
		end
	end
	flush()
	if out[1] ~= run[1] then table.insert(out, 1, run[1]) end
	if out[#out] ~= run[#run] then out[#out + 1] = run[#run] end
	return out
end

-- The runs of a series in the plot: lists of { x, y } without a hole.
local function runsOf(one, g)
	local runs, run = {}, nil
	for _, p in ipairs(one.points) do
		if p.y then
			if not run then
				run = {}
				runs[#runs + 1] = run
			end
			run[#run + 1] = { x = g.x(p.x), y = g.y(p.y) }
		else
			run = nil
		end
	end
	return runs
end

-- Draws the series that are not hidden, and gives the ends of the lines, for their names.
local function drawLines(self, g)
	local kit = self.kit
	local lines, dots, ends, endOf = 0, 0, {}, {}
	for index, one in ipairs(kit.series) do
		local runs = kit.gone[index] and {} or runsOf(one, g)
		for _, run in ipairs(runs) do
			if #run > g.wide then run = thinned(run) end
			if #run == 1 then
				dots = dots + 1
				mark(kit.dots, dots, kit.plot, run[1].x, run[1].y, DOT, one.token)
				kit.dotOf[dots] = one
			end
			for i = 2, #run do
				lines = lines + 1
				segment(self, lines, run[i - 1].x, run[i - 1].y, run[i].x, run[i].y, one.token)
				kit.lineOf[lines] = one
			end
		end
		local last = runs[#runs]
		if last and shown(one.text) then
			ends[#ends + 1] = { y = last[#last].y, text = one.text, token = one.token }
			endOf[#ends] = one
		end
	end
	Ground.Rest(kit.lines, lines + 1)
	Ground.Rest(kit.dots, dots + 1)
	kit.endOf = endOf
	return ends
end

local function nothing(self)
	local kit = self.kit
	Ground.Rest(kit.lines, 1)
	Ground.Rest(kit.dots, 1)
	kit.legendPart:Rest()
	kit.legendPart:Keys(nil, false)
	kit.geometry, kit.over, kit.endOf = nil, nil, {}
	kit.hover:Hide()
end

-- The x that have something to say: all of them, or with a series hidden those with a value in another.
local function reachOf(self)
	local kit = self.kit
	local reach, all = {}, next(kit.gone) == nil
	for index, column in ipairs(kit.columns) do
		local any = all
		for i = 1, #kit.series do
			if any then break end
			any = not kit.gone[i] and column.values[i] ~= nil
		end
		if any then reach[#reach + 1] = index end
	end
	return reach
end

-- Where the legend goes: under the chart, under its title, or beside the plot, in its middle.
local function place(self, side, wide, tall, width, height)
	local kit, ground = self.kit, self.kit.ground
	if tall == 0 then return end
	local x, y = 0, height - tall
	if side == "top" then
		y = ground:Titles(width)
	elseif side == "left" or side == "right" then
		x = side == "right" and width - wide or 0
		y = math.max(ground:Titles(width), math.min(ground.above + (ground.geometry.tall - tall) / 2, height - tall))
	end
	kit.legendPart:Place(x, math.max(y, 0))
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
	local side = options.legend
	local items = side ~= "none" and itemsOf(self, goals) or {}
	local wide, tall
	side, wide, tall = kit.legendPart:Measure(items, side, width, height - ground:Titles(width), options.toggle)
	local room = {}
	if tall > 0 then room[side] = ((side == "left" or side == "right") and wide or tall) + SM end
	local g = ground:Lay({ width = width, height = height, names = kit.series, goals = goals, room = room,
		left = { name = options.yText, grid = true, goals = true, short = options.scale == "names",
			make = function(length, apart) return Scale.Values(options, range, length, apart) end },
		bottom = { name = options.xText, words = timed or labelled, apart = timed and ground:High("number-small") * DATE or nil,
			make = function(length, apart) return timed and Scale.Time(kit.columns, length, apart) or Scale.Along(kit.columns) end } })
	kit.geometry = g
	kit.reach = reachOf(self)
	kit.hover:Show()
	place(self, side, wide, tall, width, height)
	kit.legendPart:Keys(options.form, options.toggle and tall > 0)
	ground:Names(drawLines(self, g))
	fade(self)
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
		kit.hover = CreateFrame("Frame", nil, self)
		kit.hover:SetAllPoints(kit.plot)
		kit.hover:EnableMouse(true)
		kit.hover.kitChart = self
		kit.hover:SetScript("OnEnter", entered)
		kit.hover:SetScript("OnLeave", left)
		kit.hover:SetScript("OnHide", left)
		kit.guide = kit.plot:CreateTexture(nil, "BORDER")
		Theme.Fill(kit.guide, "border-strong")
		Theme.Line(kit.guide, 1, true)
		kit.guide:Hide()
		-- what the tooltip is beside: at the highest value of the column, or at the point
		kit.tip = ChartTip.New(kit.plot, kit.hover)
		kit.point = kit.tip.point
		kit.legendPart, kit.wait = Legend.New(self, told), Wait.New(self)
		kit.legend, kit.keys = kit.legendPart.words, kit.legendPart.keys
		kit.lines, kit.dots, kit.marks, kit.lineOf, kit.dotOf = {}, {}, {}, {}, {}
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
