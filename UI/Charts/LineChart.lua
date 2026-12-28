-- Component: a chart of one or more lines (family Charts). Lua 5.1. GPL-3.0. Written for the kit, from the line chart of Azeroth Accord
-- (UI/Widgets/LineChart.lua: a step of 1, 2 or 5 times a power of ten, the points placed by their x, a hole that breaks the line, the column
-- under the pointer and its tooltip, the lines used again); same owner, GPL-3.0. The look is that of the approved page of the looks.
--
-- Over 500 lines: the points, the axes, the legend and the point under the pointer are one drawing that is made again as a whole.
--
--   Kit.Widgets.LineChart(parent, { series = { { text = L["You"], token = "series-1", points = { 12, 30, false, 41 } } } })
--
-- A point is a number, at its place in the list, or { x = number, y = number, text = the words under the axis }; `false`, a hole in the
-- list or a point without `y` breaks the line. Without `x` it is at its place. A value the game hides, or that is not a number, is left out
-- as a hole. The series without a `token` of their own take series-1 to series-6 in turn. A line has its name at its end, and the legend
-- under the chart names them all. `format(value)` writes the values of the axis and of the tooltip.
--
-- The axis goes from 0, or the least value when it is under, to the greatest, or 0, in round steps; `min` and `max` hold it where they
-- say, and what is out is drawn on the edge. With more points than the chart has room for, only the least and the greatest of each two
-- points of the width are drawn. Over the chart, the pointer shows the values of the nearest x.
--
-- It is as wide as `width` says or its anchors, else DEFAULT, and as high as `height` or its anchors, else TALL.
local _, ns = ...
local Kit = ns.Kit
local D, Client, Options, Registry, Theme, Tip = Kit.ThemeData, Kit.Client, Kit.Options, Kit.Registry, Kit.Theme, Kit.Tip

local DEFAULT, TALL = 360, 200
local XS, SM = D.space.xs, D.space.sm
local KEY = D.space.lg                   -- the line in the legend
local NAMES = 80                         -- the widest name at the end of a line
local TICKS = 4
local LABELS = 64                        -- the least distance between two labels under the axis
local MARK, DOT = 8, 5                   -- the point under the pointer, a value alone
local SERIES = 6

local function isTable(value) return not Client.IsSecret(value) and type(value) == "table" end

local function number(value)
	if not Client.IsSecret(value) and type(value) == "number" and value == value and value > -math.huge and value < math.huge then
		return value
	end
end

local function shown(value) return Client.IsSecret(value) or value ~= nil end

-- --- the data ---------------------------------------------------------------------------------------------------------------

-- The points of a series in the order of x: { x, y (nil for a hole), text }.
local function pointsOf(list)
	local out, last = {}, 0
	if not isTable(list) then return out end
	for key in pairs(list) do
		if type(key) == "number" and key >= 1 and key == math.floor(key) then last = math.max(last, key) end
	end
	local placed = false
	for i = 1, last do
		local one, x, y, text = list[i], i, nil, nil
		if isTable(one) then
			if one.x ~= nil then x, placed = number(one.x), true end
			y, text = number(one.y), one.text
		else
			y = number(one)
		end
		if x then out[#out + 1] = { x = x, y = y, text = text, n = i } end
	end
	if placed then table.sort(out, function(a, b) if a.x == b.x then return a.n < b.n end return a.x < b.x end) end
	return out
end

-- The series, and the x there are, each with its words and the value of each series there.
local function read(options)
	local series, columns, byX = {}, {}, {}
	for i, one in ipairs(options.series or {}) do
		if isTable(one) then
			local token = one.token
			if token == nil or Options.Wrong({ kind = "token" }, token) then token = "series-" .. (#series % SERIES + 1) end
			local points = pointsOf(one.points)
			local index = #series + 1
			series[index] = { text = one.text, token = token, points = points }
			for _, point in ipairs(points) do
				local column = byX[point.x]
				if not column then
					column = { x = point.x, values = {} }
					byX[point.x] = column
					columns[#columns + 1] = column
				end
				if column.text == nil and shown(point.text) then column.text = point.text end
				column.values[index] = point.y
			end
		else
			Client.Wrong(("LineChart: the series %d is not a table"):format(i), 3)
		end
	end
	table.sort(columns, function(a, b) return a.x < b.x end)
	return series, columns
end

local function extremes(series)
	local least, most
	for _, one in ipairs(series) do
		for _, point in ipairs(one.points) do
			if point.y then
				least, most = math.min(least or point.y, point.y), math.max(most or point.y, point.y)
			end
		end
	end
	return least, most
end

-- --- the axis ---------------------------------------------------------------------------------------------------------------

-- A step of 1, 2 or 5 times a power of ten, at least `raw`.
local function round(raw)
	local power = 10 ^ math.floor(math.log(raw) / math.log(10))
	for _, times in ipairs({ 1, 2, 5 }) do
		if power * times >= raw * (1 - 1e-9) then return power * times end
	end
	return power * 10
end

-- From where to where, and the values written on it.
local function scale(options, least, most)
	local low, high = number(options.min), number(options.max)
	local bottom, top = low or math.min(0, least or 0), high or math.max(0, most or 0)
	if top <= bottom then
		if high == nil then
			top = bottom + 1
		elseif low == nil then
			bottom = top - 1
		else
			top = bottom + 1
		end
	end
	local step = round((top - bottom) / TICKS)
	if low == nil then bottom = math.floor(bottom / step + 1e-9) * step end
	if high == nil then top = math.ceil(top / step - 1e-9) * step end
	local ticks = {}
	local first = math.ceil(bottom / step - 1e-9)
	for i = first, first + 2 * TICKS + 2 do
		if i * step > top + step * 1e-6 then break end
		ticks[#ticks + 1] = i * step
	end
	return bottom, top, ticks
end

local function written(options, value)
	if value == 0 then value = 0 end   -- never "-0"
	if options.format then
		local said = options.format(value)
		if shown(said) then return said end
	end
	return ("%.10g"):format(value)
end

-- --- the pieces, used again -------------------------------------------------------------------------------------------------

local function take(pool, i, make)
	local one = pool[i]
	if not one then
		one = make()
		pool[i] = one
	end
	one:Show()
	return one
end

local function rest(pool, from)
	for i = from, #pool do
		pool[i]:Hide()
		if pool[i].SetText then Theme.SetText(pool[i], nil) end
	end
end

local function text(self, pool, i, font, token, words, justify)
	local one = take(pool, i, function() return self:CreateFontString(nil, "ARTWORK") end)
	Theme.Font(one, font, self.kit.options.size)
	Theme.Text(one, token)
	one:SetWordWrap(false)
	one:SetMaxLines(1)
	one:SetJustifyH(justify or "LEFT")
	one:SetWidth(0)
	Theme.SetText(one, words)
	one:ClearAllPoints()
	return one
end

local function widthOf(fontString, words, other)
	if Client.IsSecret(words) then return other end
	return math.ceil(Client.Plain(fontString:GetStringWidth(), other))
end

local function heightOf(self, font)
	local probe = self.kit.probe
	Theme.Font(probe, font, self.kit.options.size)
	local _, size = probe:GetFont()
	return size
end

local function segment(self, i, x1, y1, x2, y2, token)
	local kit = self.kit
	local line = take(kit.lines, i, function() return kit.plot:CreateLine(nil, "ARTWORK") end)
	Theme.Fill(line, token)
	line:SetThickness(D.line.chosen)
	line:SetStartPoint("BOTTOMLEFT", kit.plot, x1, y1)
	line:SetEndPoint("BOTTOMLEFT", kit.plot, x2, y2)
end

local function mark(pool, i, plot, x, y, side, token)
	local one = take(pool, i, function()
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
	rest(kit.marks, 1)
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
	local lines, n, top = { title = column.text }, 0, 0
	for i, one in ipairs(kit.series) do
		local value = column.values[i]
		if value then
			local y = g.y(value)
			n = n + 1
			mark(kit.marks, n, kit.plot, x, y, MARK, one.token)
			top = math.max(top, y)
			local said = written(kit.options, value)
			lines[#lines + 1] = shown(one.text) and one.text .. ": " .. said or said
		end
	end
	rest(kit.marks, n + 1)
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
		if last and shown(one.text) then ends[#ends + 1] = { y = last[#last].y, series = one, n = #ends } end
	end
	rest(kit.lines, lines + 1)
	rest(kit.dots, dots + 1)
	return ends
end

-- The names at the ends of the lines, apart from each other.
local function drawNames(self, ends, g, high)
	local kit = self.kit
	table.sort(ends, function(a, b) if a.y == b.y then return a.n < b.n end return a.y > b.y end)
	local under = g.tall + high / 2
	for i, one in ipairs(ends) do
		one.y = math.min(one.y, under - (i == 1 and 0 or high))
		under = one.y
	end
	local lift = 0
	for i = #ends, 1, -1 do
		local least = lift
		if ends[i].y < least then ends[i].y = least end
		lift = ends[i].y + high
	end
	for i, one in ipairs(ends) do
		local label = text(self, kit.names, i, "label-small", one.series.token, one.series.text)
		label:SetWidth(math.max(math.min(widthOf(label, one.series.text, NAMES), NAMES), 1))
		label:SetPoint("LEFT", kit.plot, "BOTTOMLEFT", g.wide + XS, one.y)
	end
	rest(kit.names, #ends + 1)
end

-- The legend in `width`: a line of the colour and the name, on as many rows as it takes. Gives its height, and lays it from `top` when
-- there is one.
local function legend(self, width, top)
	local kit = self.kit
	local high = heightOf(self, "body-small")
	local x, y, n = 0, 0, 0
	for _, one in ipairs(kit.series) do
		if shown(one.text) then
			n = n + 1
			local label = text(self, kit.legend, n, "body-small", "text-2", one.text)
			local wide = math.max(math.min(widthOf(label, one.text, NAMES), width - KEY - XS), 1)
			label:SetWidth(wide)
			if x > 0 and x + KEY + XS + wide > width then x, y = 0, y + high + XS end
			local key = take(kit.keys, n, function() return self:CreateTexture(nil, "ARTWORK") end)
			Theme.Fill(key, one.token)
			key:SetSize(KEY, D.line.chosen + 1)
			if top then
				key:ClearAllPoints()
				key:SetPoint("LEFT", self, "TOPLEFT", x, -top - y - high / 2)
				label:SetPoint("LEFT", key, "RIGHT", XS, 0)
			end
			x = x + KEY + XS + wide + SM
		end
	end
	rest(kit.legend, n + 1)
	rest(kit.keys, n + 1)
	return n > 0 and y + high or 0
end

local function nothing(self)
	local kit = self.kit
	for _, pool in ipairs({ kit.lines, kit.dots, kit.grid, kit.yLabels, kit.xLabels, kit.names, kit.legend, kit.keys }) do rest(pool, 1) end
	kit.geometry = nil
	kit.plot:Hide()
	kit.hover:Hide()
end

local function draw(self)
	local kit = self.kit
	if kit.busy then return end
	kit.busy = true
	local options = kit.options
	local wide, tall = Registry.Room(self)
	kit.roomWidth, kit.roomHeight = wide, tall
	local width = options.width or wide or DEFAULT
	local height = options.height or tall or TALL
	Registry.Resize(self, width, height)
	local shownAt = kit.at
	unpoint(self)

	local least, most = extremes(kit.series)
	local empty = kit.empty
	empty:SetShown(not least and options.empty ~= nil)
	Theme.Font(empty, "body-small", options.size)
	Theme.Text(empty, "text-3")
	empty:SetWidth(width)
	Theme.SetText(empty, options.empty)
	if not least then
		nothing(self)
		kit.busy = nil
		return
	end

	local bottom, top, ticks = scale(options, least, most)
	local axis, small = heightOf(self, "number-small"), heightOf(self, "label-small")
	-- the values of the axis, and the room at its left
	local left = 0
	local values = {}
	for i, value in ipairs(ticks) do
		local said = written(options, value)
		local label = text(self, kit.yLabels, i, "number-small", "text-3", said, "RIGHT")
		values[i] = label
		left = math.max(left, widthOf(label, said, 40))
	end
	rest(kit.yLabels, #ticks + 1)
	left = left + SM

	local right, labelled = XS, false
	for _, one in ipairs(kit.series) do
		if shown(one.text) then
			local label = text(self, kit.names, 1, "label-small", one.token, one.text)
			right = math.max(right, math.min(widthOf(label, one.text, NAMES), NAMES) + XS)
		end
	end
	for _, column in ipairs(kit.columns) do
		if shown(column.text) then labelled = true break end
	end

	local below = legend(self, width)
	local under = (labelled and axis + XS or 0) + (below > 0 and below + SM or 0)
	local above = math.ceil(axis / 2)
	local plotWide = math.max(width - left - right, 1)
	local plotTall = math.max(height - above - under, 1)
	legend(self, width, height - below)

	local first, last = kit.columns[1].x, kit.columns[#kit.columns].x
	local g = { wide = plotWide, tall = plotTall }
	function g.x(x)
		if last <= first then return plotWide / 2 end
		return (x - first) / (last - first) * plotWide
	end
	function g.y(value) return math.min(math.max((value - bottom) / (top - bottom), 0), 1) * plotTall end
	kit.geometry = g

	local plot = kit.plot
	plot:ClearAllPoints()
	plot:SetPoint("TOPLEFT", self, "TOPLEFT", left, -above)
	plot:SetSize(plotWide, plotTall)
	plot:Show()
	kit.hover:Show()

	for i, value in ipairs(ticks) do
		local line = take(kit.grid, i, function() return plot:CreateTexture(nil, "BACKGROUND") end)
		Theme.Fill(line, "border")
		Theme.Line(line)
		local y = g.y(value)
		line:ClearAllPoints()
		line:SetPoint("BOTTOMLEFT", plot, "BOTTOMLEFT", 0, y)
		line:SetPoint("BOTTOMRIGHT", plot, "BOTTOMRIGHT", 0, y)
		values[i]:SetPoint("RIGHT", plot, "BOTTOMLEFT", -XS, y)
	end
	rest(kit.grid, #ticks + 1)

	-- the words under the axis, from the last x back, so that the last one is always there
	local used, lastAt = 0, nil
	if labelled then
		for i = #kit.columns, 1, -1 do
			local column = kit.columns[i]
			local at = g.x(column.x)
			if shown(column.text) and (not lastAt or lastAt - at >= LABELS) then
				used, lastAt = used + 1, at
				local label = text(self, kit.xLabels, used, "number-small", "text-3", column.text, "CENTER")
				local half = math.min(widthOf(label, column.text, LABELS), LABELS - XS) / 2
				label:SetWidth(math.max(2 * half, 1))
				label:SetPoint("TOP", plot, "BOTTOMLEFT", math.max(math.min(at, plotWide - half), half), -XS)
			end
		end
	end
	rest(kit.xLabels, used + 1)

	drawNames(self, drawLines(self, g), g, small)
	kit.busy = nil
	if shownAt and kit.columns[shownAt] and kit.hover:IsMouseOver() then point(self, shownAt) end
end

Registry.Add({
	name = "LineChart", family = "Charts",
	variants = { { id = "one-or-more-lines" } },
	sizes = { "md" },
	options = {
		width = { kind = "number", least = 0 },
		height = { kind = "number", least = 0 },
		format = { kind = "call" },
		min = { kind = "number" },
		max = { kind = "number" },
		empty = { kind = "text" },
		series = { kind = "list" },
	},
}, {}, {
	build = function(self)
		local kit = self.kit
		kit.plot = CreateFrame("Frame", nil, self)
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
		kit.probe = self:CreateFontString(nil, "ARTWORK")
		kit.probe:Hide()
		kit.empty = self:CreateFontString(nil, "ARTWORK")
		kit.empty:SetPoint("CENTER")
		kit.empty:SetWordWrap(true)
		kit.empty:SetJustifyH("CENTER")
		kit.lines, kit.dots, kit.marks, kit.grid = {}, {}, {}, {}
		kit.yLabels, kit.xLabels, kit.names, kit.legend, kit.keys = {}, {}, {}, {}, {}
		kit.series, kit.columns = {}, {}
	end,
	fill = function(self, options, changed)
		local kit = self.kit
		if changed.series then kit.series, kit.columns = read(options) end
		draw(self)
	end,
	look = draw,
	scripts = {
		OnSizeChanged = function(self)
			local width, height = Registry.Room(self)
			if width ~= self.kit.roomWidth or height ~= self.kit.roomHeight then draw(self) end
		end,
	},
	clear = function(self)
		local kit = self.kit
		kit.busy = true
		nothing(self)   -- hiding what takes the pointer takes its tooltip away too
		Theme.SetText(kit.empty, nil)
		kit.series, kit.columns, kit.busy = {}, {}, nil
	end,
})
