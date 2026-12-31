-- Component: a radar, some profiles over the same names, or a polar area (family Charts). Lua 5.1. GPL-3.0. Written for the kit, with the cases
-- and the look of the drawing the owner approved; ideas of Chart.js, no line of its code.
--
--   Kit.Widgets.RadarChart(parent, { max = 100, series = { { text = L["You"], points = { { y = 85, text = L["Damage"] }, { y = 40, text = L["Healing"] } } } } })
--
-- `radar`: each x is a corner, with its name outside, and each series a profile that goes round, at most three. A profile has its marks, the
-- shape of its `point` or a circle, and its `dash`, so that it is told without its colour. All are on one scale: from zero, or from under it when a
-- value is, to `max` or to a round number over the highest. The web has four rings, or with `step` one at each step. A value that is missing or
-- hidden opens the line of its profile there, and that profile is not filled: how large it is is not known.
--
-- `polar`: one series, whose points are the parts, each with `text`, `id` and `token` of its own as in a DonutChart, at most six. All are as wide,
-- and as long as their value, always from zero; the rings of the grid have their numbers. What is hidden, is no number or is under zero is a hole.
--
-- The names of a radar are cut so that the drawing keeps most of its size, never go out of the chart, and are left out where they would lie
-- on another: the tooltip says them. The title, the legend, the tooltip and the wait are those of every chart.
--
-- At its first drawing that is seen it grows from its centre (RoundSheet.lua). Never again, and not with the animations off.
local _, ns = ...
local Kit = ns.Kit
local D, Client, Registry, Settings, Theme = Kit.ThemeData, Kit.Client, Kit.Registry, Kit.Settings, Kit.Theme
local Data, Scale, Head, Round = Kit.ChartData, Kit.ChartScale, Kit.ChartHead, Kit.ChartRound
local Shares, Angles = Kit.ChartShares, Kit.ChartAngles
local Legend, ChartTip, Wait, Parts = Kit.ChartLegend, Kit.ChartTip, Kit.ChartWait, Kit.ChartParts
local Lines, Points, Slices = Kit.ChartLines, Kit.ChartPoints, Kit.Slices
local shown, number = Data.Shown, Data.Number

local PROFILES = 3
local WEBS = 4                           -- the rings of a radar when no step is asked
local OUT = 12                           -- from the corner to its name
local MIDDLE = 9                         -- nearer than this to the upright through the centre, a name is over its point and not beside it
local KEEP = .6                          -- of the radius there would be without names, what they leave
local LEAST = 12                         -- a name with less room than this is left out
local REACH = 12                         -- a point is pointed at from this far
local AIR = 2                            -- between two words
local WIDER = 4                          -- the mark under the pointer, beside the one that is there

-- --- under the pointer ------------------------------------------------------------------------------------------------------

local function unpoint(self)
	local kit = self.kit
	if not kit.at then return end
	kit.at = nil
	kit.guide:Hide()
	kit.lit:Rest()
	Head.Rest(kit.marks, 1)
	kit.tip:Hush()
end

-- Says these points of the drawing, { series, value, x, y } from the centre, and draws a larger mark on each. `title`: their column.
local function say(self, column, found, farX, farY)
	local kit, g = self.kit, self.kit.geometry
	local at = { x = column.x, text = column.text, values = {} }
	for i, one in ipairs(found) do
		local series = kit.series[one.series]
		local side = D.marks[series.point or "circle"].side + WIDER
		Lines.Mark(kit.marks, i, kit.ground.over, g.x + one.x, g.y + one.y, side, series.token, 1, series.point)
		at.values[i] = Parts.Value(series, one.value)
	end
	Head.Rest(kit.marks, #found + 1)
	kit.tip:Say(kit.options, at, g.x + farX, g.y + farY)
end

-- All the profiles at a name.
local function pointName(self, index)
	local kit, g = self.kit, self.kit.geometry
	if index == kit.at then return end
	local found, top = {}, nil
	for _, one in ipairs(kit.places) do
		if one.index == index then
			found[#found + 1] = one
			if not top or one.far > top.far then top = one end
		end
	end
	if not top then return unpoint(self) end
	kit.at = index
	local x, y = Angles.Point(Angles.Corner(index, #kit.columns), g.radius)
	kit.guide:SetStartPoint("BOTTOMLEFT", kit.plot, g.x, g.y)
	kit.guide:SetEndPoint("BOTTOMLEFT", kit.plot, g.x + x, g.y + y)
	kit.guide:Show()
	say(self, kit.columns[index], found, top.x, top.y)
end

-- The nearest point, and those at the same place.
local function pointNear(self, x, y)
	local kit = self.kit
	local best, near
	for _, one in ipairs(kit.places) do
		local far = (one.x - x) ^ 2 + (one.y - y) ^ 2
		if far <= REACH ^ 2 and (not near or far < near) then best, near = one, far end
	end
	if not best then return unpoint(self) end
	local found, name = {}, {}
	for _, one in ipairs(kit.places) do
		if one.index == best.index and math.abs(one.far - best.far) <= .5 then found[#found + 1], name[#name + 1] = one, one.series end
	end
	name = best.index .. ":" .. table.concat(name, " ")
	if name == kit.at then return end
	kit.at = name
	kit.guide:Hide()
	say(self, kit.columns[best.index], found, best.x, best.y)
end

-- The whole room of a part answers, not only what is painted of it: a value of zero says itself too.
local function pointPart(self, angle, far)
	local kit, g = self.kit, self.kit.geometry
	local i = far <= g.radius and Angles.Sector(angle, #kit.series)
	local part = i and not kit.gone[i] and kit.series[i]
	if not part or part.unknown[1] or not part.values[1] then return unpoint(self) end
	if i == kit.at then return end
	kit.at = i
	local slice = kit.drawn[i]
	kit.lit:Begin(2 * g.radius)
	if slice then kit.lit:Put(part, "text-1", Theme.State("hover").layer, slice.radius, 0, slice.from, slice.to, #kit.series == 1) end
	kit.lit:End()
	local value = Parts.Value(part, part.values[1])
	value.text = kit.asked[1].text
	local x, y = Angles.Point((i - .5) * Angles.TURN / #kit.series, slice and slice.radius / 2 or 0)
	kit.tip:Say(kit.options, { x = part.x, text = part.text, values = { value } }, g.x + x, g.y + y)
end

local function follow(hover)
	local self = hover.kitChart
	local kit = self.kit
	local x, y = Parts.Pointer(self)
	local g = kit.geometry
	if not (g and x) then return end
	x, y = x - g.x, y - g.y
	local angle, far = Angles.Of(x, y)
	if kit.polar then return pointPart(self, angle, far) end
	if kit.options.tip == "point" then return pointNear(self, x, y) end
	if far > g.radius + 2 * OUT then return unpoint(self) end
	pointName(self, Angles.Nearest(angle, #kit.columns))
end

-- --- the legend -------------------------------------------------------------------------------------------------------------

local function fade(self)
	local kit = self.kit
	local at, drawn = Parts.Faint(self)
	kit.faded = drawn
	kit.slices:Fade(at)
	kit.drawer:Fade(at)
	kit.points:Fade(at)
end

local told = Parts.Told(fade)

local function square(one) return one.mark == "square" end
local function worth(one) return one.values and one.values[1] end   -- a profile has no one value to write in the legend

-- --- the names around -------------------------------------------------------------------------------------------------------

-- The radius that leaves room for the names, and the names in their places.
local function writeNames(self, g)
	local kit, ground = self.kit, self.kit.ground
	local n, wide, tall = #kit.columns, g.wide / 2, g.tall / 2
	local high = ground:High("body-small")
	local all, whole = {}, math.min(wide, tall)
	for i, column in ipairs(kit.columns) do
		if shown(column.text) then
			local across, up = Angles.Point(Angles.Corner(i, n), 1)
			local label = ground:Text(kit.names, #all + 1, "body-small", "text-2", column.text)
			all[#all + 1] = { label = label, across = across, up = up, width = Head.Width(label, column.text, Head.NAMES) }
			if math.abs(up) > 1e-6 then whole = math.min(whole, (tall - high / 2) / math.abs(up) - OUT) end
			if math.abs(across) > 1e-6 then whole = math.min(whole, wide / math.abs(across) - OUT) end
		end
	end
	Head.Rest(kit.names, #all + 1)
	local radius = whole
	for _, one in ipairs(all) do
		if math.abs(one.across) * whole >= MIDDLE then radius = math.min(radius, (wide - one.width) / math.abs(one.across) - OUT) end
	end
	radius = math.max(math.floor(math.max(radius, KEEP * whole)), 1)

	local placed = {}
	for _, one in ipairs(all) do
		local x, y = one.across * (radius + OUT), one.up * (radius + OUT)
		local over = math.abs(x) < MIDDLE
		local free = (wide - math.abs(x)) * (over and 2 or 1)
		local width = math.min(one.width, math.floor(free))
		local left = over and x - width / 2 or x > 0 and x or x - width
		local fits = width >= math.min(one.width, LEAST) and math.abs(y) + high / 2 <= tall + .5
		for _, other in ipairs(placed) do
			if left < other.right + AIR and other.left < left + width + AIR and math.abs(y - other.y) < high then fits = false end
		end
		one.label:SetShown(fits)
		if fits then
			placed[#placed + 1] = { left = left, right = left + width, y = y }
			one.label:SetWidth(math.max(width, 1))
			one.label:SetPoint("LEFT", kit.plot, "BOTTOMLEFT", g.x + left, g.y + y)
		end
	end
	return radius
end

-- --- the drawing of a radar -------------------------------------------------------------------------------------------------

local function drawWeb(self, scale, radius)
	local kit, ground = self.kit, self.kit.ground
	local n, used, over = #kit.columns, 0, scale.Over(radius)
	local corners = n >= 3 and n or nil
	local rings = {}
	if number(kit.options.step) then
		for _, tick in ipairs(scale.ticks) do rings[#rings + 1] = over(tick.x) end
	else
		for i = 1, WEBS do rings[i] = radius * i / WEBS end
	end
	for _, far in ipairs(rings) do
		if far > 1 then used = ground:Circle(kit.grid, used, far, corners) end
	end
	for i = 1, n do
		local x, y = Angles.Point(Angles.Corner(i, n), radius)
		used = used + 1
		ground:Line(kit.grid, used, 0, 0, x, y)
	end
	Head.Rest(kit.grid, used + 1)
end

local function drawProfiles(self, scale, radius)
	local kit = self.kit
	local n, over = #kit.columns, scale.Over(radius)
	local ways = {}
	kit.places = {}
	kit.slices:Begin(2 * radius)
	kit.points:Begin()
	for s, one in ipairs(kit.series) do
		local way = { key = one.key, token = one.token, dash = one.dash, points = {} }
		ways[s] = way
		if not kit.gone[s] then
			local whole, corners = n >= 3, {}
			for i, column in ipairs(kit.columns) do
				local value = column.values[s]
				way.points[i] = { x = i, y = value, n = i }
				if value then
					local far = over(value)
					local x, y = Angles.Point(Angles.Corner(i, n), far)
					local place = { series = s, index = i, value = value, x = x, y = y, far = far }
					corners[i], kit.places[#kit.places + 1] = place, place
					kit.points:Put(one, radius + x, radius + y, one.token)
				else
					whole = false
				end
			end
			-- round to the first again: with two names the line would lie on itself
			if n >= 3 then way.points[n + 1] = { x = n + 1, y = way.points[1].y, n = n + 1 } end
			for i = 1, whole and n or 0 do
				local from, to = corners[i], corners[i % n + 1]
				kit.slices:Flat(one, one.token, D.veils.area, from.x, from.y, to.x, to.y)
			end
		end
	end
	kit.slices:End()
	kit.points:End()
	-- a line goes along the edge of the circle: the place of a corner on it, and how far from the centre its value is
	kit.drawer:Draw({ series = ways, skip = function(_, i) return kit.gone[i] end, length = math.huge, across = over,
		along = function(i) return (i - 1) * Angles.TURN * radius / n end,
		place = function(a, c)
			local x, y = Angles.Point(a / radius, c)
			return radius + x, radius + y
		end })
end

-- --- the drawing of a polar area --------------------------------------------------------------------------------------------

local function drawRings(self, scale, radius)
	local kit, ground = self.kit, self.kit.ground
	local g, high, over = kit.geometry, ground:High("number-small"), scale.Over(radius)
	local used, written, last = 0, 0, nil
	for i = #scale.ticks, 1, -1 do
		local tick = scale.ticks[i]
		local far = over(tick.x)
		if far > 1 then
			used = ground:Circle(kit.grid, used, far)
			if shown(tick.text) and (not last or last - far >= high + AIR) then
				written, last = written + 1, far
				ground:Label(kit.ticks, written, "number-small", "text-1", tick.text, "CENTER"):SetPoint("CENTER", kit.plot, "BOTTOMLEFT", g.x, g.y + far)
			end
		end
	end
	Head.Rest(kit.grid, used + 1)
	Head.Rest(kit.ticks, written + 1)
end

local function drawParts(self, scale, radius)
	local kit = self.kit
	local n, over = #kit.series, scale.Over(radius)
	kit.drawn = {}
	kit.slices:Begin(2 * radius)
	for i, part in ipairs(kit.series) do
		local value = part.values[1]
		if value and value > 0 and not kit.gone[i] then
			local slice = { radius = math.max(over(value), 2), from = (i - 1) * Angles.TURN / n, to = i * Angles.TURN / n }
			kit.drawn[i] = slice
			kit.slices:Put(part, part.token, D.veils.polar, slice.radius, 0, slice.from, slice.to, n == 1)
		end
	end
	kit.slices:End()
end

-- --- all of it --------------------------------------------------------------------------------------------------------------

-- Every pool of the drawing, away.
local function bare(kit)
	kit.slices:Rest()
	kit.drawer:Rest()
	kit.points:Rest()
	for _, pool in ipairs({ kit.grid, kit.names, kit.ticks }) do Head.Rest(pool, 1) end
	kit.places, kit.drawn = {}, {}
end

local function nothing(self)
	local kit = self.kit
	bare(kit)
	kit.legendPart:Rest()
	kit.legendPart:Keys(nil, false)
	kit.geometry, kit.over, kit.faded = nil, nil, nil
	kit.hover:Hide()
end

-- The range of what is drawn, without those the player hid.
local function rangeOf(kit, gone)
	if not kit.polar then
		local seen = {}
		for i, one in ipairs(kit.series) do if not gone[i] then seen[#seen + 1] = one end end
		return Data.Range(seen)
	end
	local range
	for i, part in ipairs(kit.series) do
		local value = part.values[1]
		if value and not gone[i] and not part.unknown[1] then range = Data.Widen(range or {}, value) end
	end
	return range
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

	local whole = rangeOf(kit, {})
	if not whole then
		nothing(self)
		ground:Empty(options.empty, width)
		kit.busy = nil
		return
	end
	local _, gone = Data.Visible(kit.series, options.off)
	kit.gone = gone
	-- the scale is that of what is drawn; with all of it hidden it stays that of the whole, and the chart says so
	local range = rangeOf(kit, gone)
	local hidden = range == nil
	range = range or whole

	local side, wide, tall, room = Parts.Measure(self, {}, width, height, square, worth)
	local g = ground:Lay({ width = width, height = height, room = room })
	kit.geometry = g
	bare(kit)
	local asked = { format = options.format, max = options.max, atMost = options.atMost, step = options.step, min = kit.polar and 0 or nil }
	local high = ground:High("number-small")
	local radius
	if kit.polar then radius = math.floor(math.min(g.wide / 2, g.tall / 2 - high / 2)) else radius = writeNames(self, g) end
	ground:Centre(radius)
	radius = g.radius
	local scale = Scale.Values(asked, range, radius, high + AIR)
	if kit.polar then
		drawRings(self, scale, radius)
		drawParts(self, scale, radius)
	else
		drawWeb(self, scale, radius)
		drawProfiles(self, scale, radius)
	end
	kit.guide:SetThickness(D.line.edge * Client.Pixel(kit.plot))
	kit.hover:SetShown(options.tip ~= "none")
	Parts.Place(self, side, wide, tall, width, height)
	-- the drawing has painted all of it whole: it is made faint only for a name that is pointed at
	if kit.over ~= nil or kit.faded then fade(self) end
	if hidden then ground:Say(Settings.Text("KIT_ALL_HIDDEN"), radius) end
	ground.sheet:Enter()
	kit.busy = nil
	if shownAt and kit.hover:IsMouseOver() then follow(kit.hover) end
end

-- The series that are drawn here, and the parts of a polar area.
local function read(self)
	local kit = self.kit
	kit.polar = kit.variant.id == "polar"
	local most, list = kit.variant.series, {}
	for i, one in ipairs(kit.options.series or {}) do
		if i > most then
			Client.Wrong(("RadarChart: %s has at most %d series, the others are not drawn"):format(kit.variant.id, most), 3)
			break
		end
		list[i] = one
	end
	kit.asked, kit.columns = Data.Series(list, "RadarChart")
	kit.series = kit.asked
	if not kit.polar then return Parts.Marks(kit.series) end
	if #kit.columns > Shares.MOST then
		Client.Wrong(("RadarChart: polar has at most %d parts, the others are not drawn"):format(Shares.MOST), 3)
		for i = #kit.columns, Shares.MOST + 1, -1 do kit.columns[i] = nil end
	end
	kit.series = Shares.Parts(kit.asked, kit.columns)
end

Registry.Add({
	name = "RadarChart", family = "Charts",
	-- `series`: how many it draws
	variants = { { id = "radar", series = PROFILES }, { id = "polar", series = 1 } },
	sizes = { "md" },
	states = { "loading" },
	options = Head.Options(Legend.Options(ChartTip.Options(Wait.Options({
		series = { kind = "list" },
		max = { kind = "number" },
		atMost = { kind = "number" },
		step = { kind = "number", least = 0 },
	})))),
}, {}, {
	build = function(self)
		local kit = self.kit
		local ground = Round.New(self)
		local sheet = ground.sheet.frame
		kit.ground, kit.plot, kit.empty = ground, ground.plot, ground.empty
		kit.hover = Parts.Hover(self, follow, unpoint)
		-- from under: what is filled, the lines, the shapes on their points
		kit.slices = Slices.New(sheet, "BORDER")
		kit.drawer = Lines.New(sheet, "ARTWORK")
		kit.points = Points.New(sheet, sheet, 1)
		kit.lit = Slices.New(sheet, "OVERLAY")
		kit.guide = kit.plot:CreateLine(nil, "BACKGROUND", nil, 1)
		Theme.Fill(kit.guide, "border-strong")
		kit.guide:Hide()
		kit.tip = ChartTip.New(kit.plot, kit.hover)
		kit.point = kit.tip.point
		kit.legendPart, kit.wait = Legend.New(self, told), Wait.New(self)
		kit.legend, kit.keys, kit.lines = kit.legendPart.words, kit.legendPart.keys, kit.drawer.lines
		kit.grid, kit.names, kit.ticks, kit.marks = {}, {}, {}, {}
		kit.asked, kit.series, kit.columns, kit.gone, kit.places, kit.drawn = {}, {}, {}, {}, {}, {}
	end,
	fill = function(self, _, changed)
		if changed.series or changed.variant then read(self) end
		draw(self)
	end,
	look = draw,
	scripts = {
		OnSizeChanged = function(self)
			if self.kit.ground:Resized() then draw(self) end
		end,
		OnShow = function(self)
			if self.kit.geometry then self.kit.ground.sheet:Enter() end
		end,
		OnHide = function(self) self.kit.ground.sheet:Finish() end,
	},
	clear = function(self)
		local kit = self.kit
		kit.busy = true
		nothing(self)   -- hiding what takes the pointer takes its tooltip away too
		kit.wait:Hide()
		kit.ground:Clear()
		kit.asked, kit.series, kit.columns, kit.gone, kit.busy = {}, {}, {}, {}, nil
	end,
})
