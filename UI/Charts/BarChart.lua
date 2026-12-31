-- Component: a chart of columns, or of bars that lie (family Charts). Lua 5.1. GPL-3.0. Written for the kit, with the cases and the look of the
-- drawing the owner approved; ideas of Chart.js, no line of its code.
--
--   Kit.Widgets.BarChart(parent, { series = { { text = L["You"], points = { { y = 12, text = "Mon" }, 30 } } } })
--
-- The variants are `columns` and `bars`: bars that lie are the same drawing with the axes changed over, the first x at the top. The series and
-- their points are those of a LineChart, and so are the names of what they share: the scale, the goals, the title, the legend, the tooltip and
-- the wait. A series with `line = true` is drawn as a line over the columns, with `dash`, `gaps` and `point` as in a LineChart. The x are places,
-- each with as much room as the others, in their order; with `scale = "time"` each is where its moment is.
--
-- The series stand side by side, or with `stacked` one on the other: what is over zero goes up and what is under goes down, apart. `group`
-- of a series names its pile, so that there are more piles side by side. With `range` each point goes from a value to another, { from, to },
-- and the scale need not hold zero; else it always does. What the game hides, or is not a number, is a hole: what stands on it says no total.
--
-- A column is at most 24 wide. When an x has less room than its columns need, those of near x are drawn as one: of each series the value
-- furthest from zero on each side, of each pile the tallest one, of a range from the lowest to the highest. The tooltip still says the values
-- of one x. `tokenOf(value, id, x, to)` gives the colour of each column by its value; `values` writes the number at its end where it fits.
--
-- At its first drawing that is seen, the columns grow one after the other (Motion.Grow). Never again, and not with the animations off.
--
-- It is as wide as `width` says or its anchors, else 360, and as high as `height` or its anchors, else 200.
local _, ns = ...
local Kit = ns.Kit
local D, Registry, Settings, Theme = Kit.ThemeData, Kit.Registry, Kit.Settings, Kit.Theme
local Data, Ground, Scale = Kit.ChartData, Kit.ChartGround, Kit.ChartScale
local Legend, ChartTip, Wait = Kit.ChartLegend, Kit.ChartTip, Kit.ChartWait
local Lines, Points, Parts, Columns = Kit.ChartLines, Kit.ChartPoints, Kit.ChartParts, Kit.ChartColumns
local Piles, Places, Numbers = Kit.ChartPiles, Kit.ChartPlaces, Kit.ChartNumbers
local screen = Places.Screen
local number, shown = Data.Number, Data.Shown

local XS = D.space.xs
local GAP = Columns.GAP                  -- of ground between two fills that touch
local MOST = 24                          -- the widest column
local PART = 0.72                        -- of the room of an x, what its columns take
local DATE = 4.6                         -- a date of seven signs and the air beside it, in heights of its letters
local MARKED = 24                        -- a line has a mark on each point when they are this far apart
local HIT = 8                            -- the least a column is found by the pointer along its value: a zero too
local HEAD = 0.12                        -- of the values, the room for a number under the lowest

-- --- the columns ------------------------------------------------------------------------------------------------------------

-- The parts of one pile, from `a` across `wide` along the x.
local function drawPile(self, pile, group, lane, a, wide, stacked, range)
	local kit = self.kit
	local options, across = kit.options, kit.across
	local last, first
	for n, part in ipairs(pile) do
		if part.to > part.from then last = n elseif part.to < part.from then first = n end
	end
	for n, part in ipairs(pile) do
		if not (stacked and part.to == part.from) then
			local one = kit.series[part.i]
			local from, to = across(part.from), across(part.to)
			local low, high = math.min(from, to), math.max(from, to)
			local down = not range and part.value < 0
			if stacked and part.from > 0 then low = low + GAP end
			if stacked and down and (part.from < 0 or pile.up > 0) then high = high - GAP end
			local long = math.max(high - low, 1)
			if down then low = high - long else high = low + long end
			local x = kit.columns[group.columns[1]].x
			-- that of its series, or what `tokenOf` says of its value
			local token = Data.Token(options.tokenOf, one.token, part.value, one.key, x, range and part.to or nil)
			local roundHigh = range or not down and (not stacked or n == last)
			local roundLow = range or down and (not stacked or n == first)
			local bar
			if kit.lying then
				bar = kit.bars:Put(low, kit.geometry.tall - a - wide, long, wide, token, false, roundLow, roundHigh)
			else
				bar = kit.bars:Put(a, low, wide, long, token, true, roundLow, roundHigh)
			end
			bar.series, bar.group, bar.lane, bar.down = part.i, group, lane, down
			bar.along, bar.thick, bar.low, bar.high = a, wide, low, high
			bar.base = range and math.floor(low + .5) or math.floor(across(0) + .5)
		end
	end
end

local function drawColumns(self, lanes, groups, slot, length, stacked, range)
	local kit = self.kit
	local k = #lanes
	local wide = math.max(math.min(math.floor(slot * PART / math.max(k, 1) - GAP), MOST), 1)
	local total = k * wide + math.max(k - 1, 0) * GAP
	kit.bars:Begin()
	kit.width = wide
	for _, group in ipairs(groups) do
		local start = group.centre - total / 2
		if total <= length then start = math.max(math.min(start, length - total), 0) end
		group.start, group.piles = start, {}
		for j, lane in ipairs(lanes) do
			local pile = Piles.Gathered(kit.columns, group, lane, stacked, range)
			group.piles[j] = pile
			drawPile(self, pile, group, j, start + (j - 1) * (wide + GAP), wide, stacked, range)
		end
	end
	kit.bars:End()
end

-- --- the lines over the columns ---------------------------------------------------------------------------------------------

local function drawLines(self, length)
	local kit, used = self.kit, 0
	local g = kit.geometry
	kit.drawer:Draw({ series = kit.series, skip = function(one, i) return not one.line or kit.gone[i] end, along = kit.along,
		across = kit.across, length = length, place = function(a, c) return screen(kit, a, c) end, tokenOf = kit.options.tokenOf })
	if #kit.columns > 0 and length / #kit.columns >= MARKED then
		for i, one in ipairs(kit.series) do
			-- a series with a shape has it from the drawer
			if one.line and not one.point and not kit.gone[i] then
				for _, point in ipairs(one.points) do
					if point.y then
						used = used + 1
						local x, y = screen(kit, kit.along(point.x), kit.across(point.y))
						Lines.Mark(kit.points, used, kit.plot, math.min(x, g.wide), y, Lines.MARK, one.token, 1)
						kit.pointOf[used] = one
					end
				end
			end
		end
	end
	Ground.Rest(kit.points, used + 1)
end

-- --- under the pointer ------------------------------------------------------------------------------------------------------

local function unpoint(self)
	local kit = self.kit
	if not kit.at then return end
	kit.at = nil
	kit.band:Hide()
	kit.lit:Hide()
	Ground.Rest(kit.marks, 1)
	kit.tip:Hush()
end

-- A layer from (a1, c1) to (a2, c2) of the drawing.
local function cover(kit, texture, a1, a2, c1, c2)
	local x1, y1 = screen(kit, a1, c1)
	local x2, y2 = screen(kit, a2, c2)
	texture:ClearAllPoints()
	texture:SetPoint("BOTTOMLEFT", kit.plot, "BOTTOMLEFT", math.min(x1, x2), math.min(y1, y2))
	texture:SetSize(math.max(math.abs(x2 - x1), 1), math.max(math.abs(y2 - y1), 1))
	texture:Show()
end

local function titleOf(self, column)
	local ground = self.kit.ground
	return Parts.Title(self.kit.lying and ground.left or ground.bottom, column)
end

-- The line under the values of one pile: only when all of it is known, there is more than one part, and the addon has the word.
local function totalOf(kit, column)
	if not (kit.stacked and #kit.lanes == 1) then return end
	local pile, word = Piles.Pile(column, kit.lanes[1], true), Settings.Text("KIT_TOTAL")
	if pile.whole and #pile > 1 and shown(word) then return word .. ": " .. Scale.Words(kit.options, pile.up + pile.down) end
end

local function point(self, index)
	local kit = self.kit
	local column, g = kit.columns[index], kit.geometry
	if not (column and g) then return unpoint(self) end
	kit.at = index
	local a, group = kit.along(column.x), kit.groupOf[index]
	local length = kit.lying and g.tall or g.wide
	kit.lit:Hide()
	cover(kit, kit.band, math.max(group.centre - kit.slot / 2, 0), math.min(group.centre + kit.slot / 2, length), 0,
		kit.lying and g.wide or g.tall)
	local at = { x = column.x, text = titleOf(self, column), values = {}, total = totalOf(kit, column) }
	local n, top = 0, 0
	for i, one in ipairs(kit.series) do
		local value = not kit.gone[i] and column.values[i]
		if value then
			if one.line then
				n = n + 1
				local x, y = screen(kit, a, kit.across(value))
				local token = one.point and Data.Token(kit.options.tokenOf, one.token, value, one.key, column.x) or one.token
				Points.Pointed(kit.marks, n, kit.plot, x, y, one, token, 2)
				top = math.max(top, kit.across(value))
			end
			at.values[#at.values + 1] = Parts.Value(one, value, kit.range and not one.line and column.ends[i] or nil)
		end
	end
	Ground.Rest(kit.marks, n + 1)
	for i = 1, kit.bars.count do
		local bar = kit.bars.bars[i]
		if bar.group == group then top = math.max(top, bar.high) end
	end
	kit.tip:Say(kit.options, at, screen(kit, a, top))
end

-- The column of that x.
local function columnOf(columns, x)
	for _, column in ipairs(columns) do
		if column.x == x then return column end
	end
end

-- The points of the lines near the pointer.
local function pointOnLine(self, found)
	local kit = self.kit
	local name = {}
	for i, one in ipairs(found) do name[i] = one.series .. ":" .. one.point.n end
	name = table.concat(name, " ")
	if name == kit.at then return end
	kit.at = name
	kit.band:Hide()
	kit.lit:Hide()
	local column = columnOf(kit.columns, found[1].point.x)
	local at = { x = column.x, text = titleOf(self, column), values = {} }
	for i, one in ipairs(found) do
		local series = kit.series[one.series]
		local x, y = screen(kit, one.x, one.y)
		local token = series.point and Data.Token(kit.options.tokenOf, series.token, one.point.y, series.key, column.x) or series.token
		Points.Pointed(kit.marks, i, kit.plot, x, y, series, token, 2)
		at.values[i] = Parts.Value(series, one.point.y)
	end
	Ground.Rest(kit.marks, #found + 1)
	kit.tip:Say(kit.options, at, screen(kit, found[1].x, found[1].y))
end

-- The column of the drawing at (a, c): first as large as it is drawn, then as large as it is found.
local function barAt(kit, a, c)
	for pass = 1, 2 do
		for i = kit.bars.count, 1, -1 do
			local bar = kit.bars.bars[i]
			local low, high = bar.low, bar.high
			if pass == 2 and high - low < HIT then
				if bar.down then low = high - HIT else high = low + HIT end
			end
			if a >= bar.along - 1 and a <= bar.along + bar.thick + 1 and c >= low and c <= high then return bar, i end
		end
	end
end

-- Only the column or the point under the pointer; nothing when there is none.
local function pointAt(self, a, c)
	local kit = self.kit
	local found = ChartTip.Near(kit.series, kit.notLines, { x = kit.along, y = kit.across }, a, c)
	if found[1] then return pointOnLine(self, found) end
	local bar, which = barAt(kit, a, c)
	if not bar then return unpoint(self) end
	-- of the x drawn in it, the nearest one that has a value
	local column, best
	for _, index in ipairs(bar.group.columns) do
		local one = kit.columns[index]
		local far = math.abs(kit.along(one.x) - a)
		if one.values[bar.series] and (not best or far < best) then column, best = one, far end
	end
	local name = "bar " .. which .. " " .. column.x
	if name == kit.at then return end
	kit.at = name
	kit.band:Hide()
	Ground.Rest(kit.marks, 1)
	cover(kit, kit.lit, bar.along, bar.along + bar.thick, bar.low, bar.high)
	local one = kit.series[bar.series]
	local at = { x = column.x, text = titleOf(self, column),
		values = { Parts.Value(one, column.values[bar.series], kit.range and column.ends[bar.series] or nil) } }
	kit.tip:Say(kit.options, at, screen(kit, bar.along + bar.thick / 2, bar.high))
end

local function follow(hover)
	local self = hover.kitChart
	local kit = self.kit
	local x, y = Parts.Pointer(self)
	if not (kit.geometry and x) then return end
	local a, c = x, y
	if kit.lying then a, c = kit.geometry.tall - y, x end
	if kit.options.tip == "point" then return pointAt(self, a, c) end
	local index = Parts.Nearest(kit.reach, a, function(i) return kit.along(kit.columns[i].x) end)
	if index and index ~= kit.at then point(self, index) end
end

-- --- the legend -------------------------------------------------------------------------------------------------------------

local function fade(self)
	local kit = self.kit
	local at, drawn = Parts.Faint(self)
	kit.faded = drawn
	kit.bars:Fade(function(bar) return at(kit.series[bar.series]) end)
	kit.drawer:Fade(at)
	for i, mark in ipairs(kit.points) do
		local one = mark:IsShown() and kit.pointOf[i]
		if one then Theme.Tint(mark, one.token, at(one)) end
	end
	for i, label in ipairs(kit.said) do
		local one = label:IsShown() and kit.saidOf[i]
		if one then Theme.Text(label, "text-2", at(one)) end
	end
end

local told = Parts.Told(fade)

-- --- the entry --------------------------------------------------------------------------------------------------------------

-- Once: at the first drawing with columns that is seen.
local function enter(self)
	local kit = self.kit
	if kit.entered or kit.bars.count == 0 or not self:IsVisible() then return end
	kit.entered = true
	local data = D.motion.grow
	local apart = math.min(data.apart, data.most / math.max(kit.groups - 1, 1))
	kit.bars:Enter(function(bar) return (bar.group.n - 1) * apart + (bar.lane - 1) * apart / 2 end)
end

-- --- the drawing ------------------------------------------------------------------------------------------------------------

local function nothing(self)
	local kit = self.kit
	kit.bars:Clear()
	kit.drawer:Rest()
	Ground.Rest(kit.points, 1)
	Ground.Rest(kit.said, 1)
	kit.zero:Hide()
	kit.legendPart:Rest()
	kit.legendPart:Keys(nil, false)
	kit.geometry, kit.over, kit.faded = nil, nil, nil
	kit.hover:Hide()
end

local function square(one) return not one.line end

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

	local range = options.range == true
	local stacked = options.stacked == true and not range
	local lying = options.variant == "bars"
	kit.range, kit.stacked, kit.lying = range, stacked, lying
	local asked = Piles.Held(options, range)
	local goals = Scale.Goals(asked, "BarChart")
	local whole = Piles.Values(kit, {}, stacked, range, goals)
	if not whole then
		nothing(self)
		ground:Empty(options.empty, width)
		kit.busy = nil
		return
	end
	local _, gone = Data.Visible(kit.series, options.off)
	kit.gone, kit.notLines = gone, {}
	for i, one in ipairs(kit.series) do kit.notLines[i] = gone[i] or not one.line end
	-- the scale is that of what is drawn; with all of it hidden it stays that of the whole, and the chart says so
	local values = Piles.Values(kit, gone, stacked, range, goals)
	local hidden = values == nil
	values = values or whole
	if range then
		asked.atLeast, asked.atMost = number(options.atLeast) or values.least, number(options.atMost) or values.most
	end
	local lanes = Piles.Lanes(kit.series, gone, stacked)
	kit.lanes = lanes

	local timed, labelled = options.scale == "time", false
	for _, column in ipairs(kit.columns) do
		if shown(column.text) then labelled = true break end
	end
	local side, wide, tall, room = Parts.Measure(self, goals, width, height, square,
		function(one) if one.line or not range then return Data.Last(one) end end)
	-- the room for the numbers at the ends: beside the highest, and among the values under the lowest
	local written = options.values and not range
	kit.over_top, kit.over_right = 0, 0
	if written then
		if lying then
			kit.over_right = Numbers.Widest(self, lanes, stacked) + XS
			room.right = (room.right or 0) + kit.over_right
		else
			kit.over_top = ground:High("number-small") + 2
			room.top = (room.top or 0) + kit.over_top
		end
		if values.least < 0 then Data.Widen(values, values.least - HEAD * (values.most - values.least)) end
	end

	local scale = { name = options.yText, words = true, grid = true, goals = true, short = options.scale == "names",
		make = function(length, apart) return Scale.Values(asked, values, length, apart) end }
	local along = { name = options.xText, words = timed or labelled, short = true, apart = timed and ground:High("number-small") * DATE or nil }
	along.make = function(length, apart)
		if timed then return Places.Moments(kit.columns, lying, length, apart) end
		return Places.Even(along, kit.columns, lying, length, apart)
	end
	local g = ground:Lay({ width = width, height = height, names = {}, goals = goals, room = room,
		left = lying and along or scale, bottom = lying and scale or along })
	kit.geometry = g
	local length = lying and g.tall or g.wide
	if lying then
		kit.along, kit.across = function(x) return g.tall - g.y(x) end, g.x
	else
		kit.along, kit.across = g.x, g.y
	end

	local zero = kit.zero
	local at = math.floor(kit.across(0) + .5)
	Theme.Line(zero, 1, lying)
	zero:ClearAllPoints()
	zero:SetPoint("BOTTOMLEFT", kit.plot, "BOTTOMLEFT", lying and at or 0, lying and 0 or at)
	zero:SetPoint(lying and "TOPLEFT" or "BOTTOMRIGHT", kit.plot, lying and "TOPLEFT" or "BOTTOMRIGHT", lying and at or 0, lying and 0 or at)
	zero:Show()

	local groups, groupOf, slot = Places.Groups(kit, #lanes, length, GAP)
	kit.groups, kit.groupOf, kit.slot = #groups, groupOf, slot
	drawColumns(self, lanes, groups, slot, length, stacked, range)
	drawLines(self, length)
	if written then Numbers.Write(self, lanes, groups, slot, stacked) else Ground.Rest(kit.said, 1) end
	kit.reach = Parts.Reach(self)
	kit.hover:Show()
	Parts.Place(self, side, wide, tall, width, height)
	ground:Names({})
	-- the drawing has painted all of it whole: it is made faint only for a name that is pointed at
	if kit.over ~= nil or kit.faded then fade(self) end
	if hidden then ground:Say(Settings.Text("KIT_ALL_HIDDEN")) end
	enter(self)
	kit.busy = nil
	if shownAt and kit.hover:IsMouseOver() then follow(kit.hover) end
end

Registry.Add({
	name = "BarChart", family = "Charts",
	variants = { { id = "columns" }, { id = "bars" } },
	sizes = { "md" },
	states = { "loading" },
	options = Ground.Options(Legend.Options(ChartTip.Options(Wait.Options({
		series = { kind = "list" },
		stacked = { kind = "flag", usual = false },
		range = { kind = "flag", usual = false },
		values = { kind = "flag", usual = false },
		tokenOf = { kind = "call" },
	})))),
}, {}, {
	build = function(self)
		local kit = self.kit
		local ground = Ground.New(self)
		kit.ground = ground
		kit.plot, kit.empty, kit.grid, kit.names = ground.plot, ground.empty, ground.grid, ground.names
		kit.yLabels, kit.xLabels = ground.leftWords, ground.bottomWords
		kit.hover = Parts.Hover(self, follow, unpoint)
		kit.band = kit.plot:CreateTexture(nil, "BORDER")
		Theme.Fill(kit.band, "text-1", Theme.State("hover").layer)
		kit.band:Hide()
		kit.lit = kit.plot:CreateTexture(nil, "ARTWORK", nil, 1)
		Theme.Fill(kit.lit, "text-1", Theme.State("hover").layer)
		kit.lit:Hide()
		kit.zero = kit.plot:CreateTexture(nil, "BORDER", nil, 1)
		Theme.Fill(kit.zero, "border-strong")
		kit.zero:Hide()
		kit.probe = self:CreateFontString(nil, "ARTWORK")
		kit.probe:Hide()
		kit.tip = ChartTip.New(kit.plot, kit.hover)
		kit.point = kit.tip.point
		kit.legendPart, kit.wait = Legend.New(self, told), Wait.New(self)
		kit.legend, kit.keys = kit.legendPart.words, kit.legendPart.keys
		kit.bars = Columns.New(kit.plot)
		kit.drawer = Lines.New(kit.plot, "OVERLAY", -2, true, nil, 1)
		kit.lines, kit.dots = kit.drawer.lines, kit.drawer.dots
		kit.points, kit.pointOf, kit.marks, kit.said, kit.saidOf = {}, {}, {}, {}, {}
		kit.series, kit.columns, kit.gone, kit.reach = {}, {}, {}, {}
	end,
	fill = function(self, options, changed)
		local kit = self.kit
		if changed.series or changed.range then
			kit.series, kit.columns = Data.Series(options.series, "BarChart", options.range == true)
			Parts.Marks(kit.series, square)
		end
		draw(self)
	end,
	look = draw,
	scripts = {
		OnSizeChanged = function(self)
			if self.kit.ground:Resized() then draw(self) end
		end,
		OnShow = function(self)
			if self.kit.geometry then enter(self) end
		end,
	},
	clear = function(self)
		local kit = self.kit
		kit.busy = true
		nothing(self)   -- hiding what takes the pointer takes its tooltip away too
		kit.wait:Hide()
		kit.ground:Clear()
		kit.series, kit.columns, kit.gone, kit.reach, kit.entered, kit.busy = {}, {}, {}, {}, nil, nil
	end,
})
