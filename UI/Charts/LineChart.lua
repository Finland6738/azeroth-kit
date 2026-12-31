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
-- The axis goes from 0, or the least value when it is under, to the greatest, or 0, in round steps; `min` and `max` hold it where they
-- say, and what is out is drawn on the edge. `atLeast` and `atMost` are ends it has at the least: a value beyond them still widens it.
-- `step` is what lies between two lines behind the chart; `scale` is "log", "names" or "time"; `lines` are goals, { value, text }. What all of
-- these do, with the title and the names of the axes, is in ChartGround.lua and ChartScale.lua, which every chart with axes stands on.
--
-- With more points than the chart has room for, only the least and the greatest of each two points of the width are drawn. Over the chart, the
-- pointer shows the values of the nearest x.
--
-- It is as wide as `width` says or its anchors, else 360, and as high as `height` or its anchors, else 200.
local _, ns = ...
local Kit = ns.Kit
local D, Client, Registry, Theme, Tip = Kit.ThemeData, Kit.Client, Kit.Registry, Kit.Theme, Kit.Tip
local Data, Ground, Scale = Kit.ChartData, Kit.ChartGround, Kit.ChartScale
local shown = Data.Shown

local XS, SM = D.space.xs, D.space.sm
local KEY = D.space.lg                   -- the line in the legend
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
end

-- --- under the pointer ------------------------------------------------------------------------------------------------------

local function unpoint(self)
	local kit = self.kit
	if not kit.at then return end
	kit.at = nil
	kit.guide:Hide()
	Ground.Rest(kit.marks, 1)
	Tip.Attach(kit.point, nil)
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
	local along = kit.ground.bottom
	local title = column.text
	if along.Say and not shown(title) then title = along.Say(column.x) end   -- on the scale of time a point has its date
	local lines, n, top = { title = title }, 0, 0
	for i, one in ipairs(kit.series) do
		local value = column.values[i]
		if value then
			local y = g.y(value)
			n = n + 1
			mark(kit.marks, n, kit.plot, x, y, MARK, one.token)
			top = math.max(top, y)
			local said = Scale.Words(kit.options, value)
			lines[#lines + 1] = shown(one.text) and one.text .. ": " .. said or said
		end
	end
	Ground.Rest(kit.marks, n + 1)
	kit.point:ClearAllPoints()
	kit.point:SetPoint("CENTER", kit.plot, "BOTTOMLEFT", x, top)
	Tip.Attach(kit.point, lines, "right")
end

-- The column nearest to the pointer.
local function nearest(self)
	local kit = self.kit
	local g, columns = kit.geometry, kit.columns
	local left = Client.Plain(kit.plot:GetLeft())
	if not (g and left and columns[1]) then return end
	local at = Client.CursorX(kit.plot) - left
	local low, high = 1, #columns
	while low < high do
		local middle = math.floor((low + high) / 2)
		if (g.x(columns[middle].x) + g.x(columns[middle + 1].x)) / 2 < at then low = middle + 1 else high = middle end
	end
	return low
end

local function follow(hover)
	local self = hover.kitChart
	local index = nearest(self)
	if index and index ~= self.kit.at then point(self, index) end
end

local function entered(hover)
	hover:SetScript("OnUpdate", follow)
	follow(hover)
end

local function left(hover)
	hover:SetScript("OnUpdate", nil)
	unpoint(hover.kitChart)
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

-- Gives the ends of the lines, for their names.
local function drawLines(self, g)
	local kit = self.kit
	local lines, dots, ends = 0, 0, {}
	for _, one in ipairs(kit.series) do
		local runs = runsOf(one, g)
		for _, run in ipairs(runs) do
			if #run > g.wide then run = thinned(run) end
			if #run == 1 then
				dots = dots + 1
				mark(kit.dots, dots, kit.plot, run[1].x, run[1].y, DOT, one.token)
			end
			for i = 2, #run do
				lines = lines + 1
				segment(self, lines, run[i - 1].x, run[i - 1].y, run[i].x, run[i].y, one.token)
			end
		end
		local last = runs[#runs]
		if last and shown(one.text) then ends[#ends + 1] = { y = last[#last].y, text = one.text, token = one.token } end
	end
	Ground.Rest(kit.lines, lines + 1)
	Ground.Rest(kit.dots, dots + 1)
	return ends
end

-- The legend in `width`: a line of the colour and the name, on as many rows as it takes, then the goals with their numbers. Gives its height, and
-- lays it from `top` when there is one.
local function legend(self, width, goals, top)
	local kit = self.kit
	local ground = kit.ground
	local high = ground:High("body-small")
	local x, y, n = 0, 0, 0
	local function add(words, token)
		n = n + 1
		local label = ground:Text(kit.legend, n, "body-small", "text-2", words)
		local wide = math.max(math.min(Ground.Width(label, words, Ground.NAMES), width - KEY - XS), 1)
		label:SetWidth(wide)
		if x > 0 and x + KEY + XS + wide > width then x, y = 0, y + high + XS end
		local key = Ground.Take(kit.keys, n, function() return self:CreateTexture(nil, "ARTWORK") end)
		Theme.Fill(key, token)
		key:SetSize(KEY, D.line.chosen + 1)
		if top then
			key:ClearAllPoints()
			key:SetPoint("LEFT", self, "TOPLEFT", x, -top - y - high / 2)
			label:SetPoint("LEFT", key, "RIGHT", XS, 0)
		end
		x = x + KEY + XS + wide + SM
	end
	for _, one in ipairs(kit.series) do
		if shown(one.text) then add(one.text, one.token) end
	end
	for _, goal in ipairs(goals) do add(goal.said, "text-2") end
	Ground.Rest(kit.legend, n + 1)
	Ground.Rest(kit.keys, n + 1)
	return n > 0 and y + high or 0
end

local function nothing(self)
	local kit = self.kit
	for _, pool in ipairs({ kit.lines, kit.dots, kit.legend, kit.keys }) do Ground.Rest(pool, 1) end
	kit.geometry = nil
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

	local goals = Scale.Goals(options, "LineChart")
	local range = Data.Range(kit.series, goals)
	if not range then
		nothing(self)
		ground:Empty(options.empty, width)
		kit.busy = nil
		return
	end

	local timed, labelled = options.scale == "time", false
	for _, column in ipairs(kit.columns) do
		if shown(column.text) then labelled = true break end
	end
	local below = legend(self, width, goals)
	legend(self, width, goals, height - below)
	local g = ground:Lay({ width = width, height = height, names = kit.series, goals = goals, room = { bottom = below > 0 and below + SM or 0 },
		left = { name = options.yText, grid = true, goals = true, short = options.scale == "names",
			make = function(length, apart) return Scale.Values(options, range, length, apart) end },
		bottom = { name = options.xText, words = timed or labelled, apart = timed and ground:High("number-small") * DATE or nil,
			make = function(length, apart) return timed and Scale.Time(kit.columns, length, apart) or Scale.Along(kit.columns) end } })
	kit.geometry = g
	kit.hover:Show()
	ground:Names(drawLines(self, g))
	kit.busy = nil
	if shownAt and kit.columns[shownAt] and kit.hover:IsMouseOver() then point(self, shownAt) end
end

Registry.Add({
	name = "LineChart", family = "Charts",
	variants = { { id = "one-or-more-lines" } },
	sizes = { "md" },
	options = Ground.Options({ series = { kind = "list" } }),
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
		-- what the tooltip is beside, at the highest value of the column; the pointer over the chart is over it too
		kit.point = CreateFrame("Frame", nil, kit.plot)
		kit.point:SetSize(MARK, MARK)
		Tip.Part(kit.point, kit.hover)
		kit.lines, kit.dots, kit.marks, kit.legend, kit.keys = {}, {}, {}, {}, {}
		kit.series, kit.columns = {}, {}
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
		kit.ground:Clear()
		kit.series, kit.columns, kit.busy = {}, {}, nil
	end,
})
