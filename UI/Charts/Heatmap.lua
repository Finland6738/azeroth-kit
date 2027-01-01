-- Component: a heatmap, a grid of rows and columns whose colour says how much (family Charts). Lua 5.1. GPL-3.0. Written for the kit, with the
-- cases and the look of the drawing the owner approved.
--
--   Kit.Widgets.Heatmap(parent, { series = { { text = L["Mon"], points = { { x = 1, y = 12, text = "00" }, { x = 2, y = 30 } } } } })
--
-- A series is a row, the first at the top; its points are the cells, at their `x`, which without it is their place. The words under a column are
-- the `text` of its points. Every cell is a square, as large as the room takes, and the grid is in the middle of it. A cell with no value, or with one the game hides, is not coloured: it has a short line in its middle, so that it is
-- not the colour alone that tells it from zero. One colour goes from faint to full, between `min` and `max`: without them from zero, or from the
-- least value when it is under zero, to the greatest; a value out of them has the colour of the end. `token` says the colour.
-- The legend is the scale of the colour, with its least and greatest written by `format`. There are no numbers in the cells. When there is less
-- room than cells, those next to each other are drawn as one, with the value furthest from zero of them.
-- Under the pointer the cell is lit, and the tooltip says its column, its row and its value.
local _, ns = ...
local Kit = ns.Kit
local D, Registry, Theme = Kit.ThemeData, Kit.Registry, Kit.Theme
local Data, Ground, Head, Scale = Kit.ChartData, Kit.ChartGround, Kit.ChartHead, Kit.ChartScale
local ChartTip, Wait, Parts, Places = Kit.ChartTip, Kit.ChartWait, Kit.ChartParts, Kit.ChartPlaces
local Cells, Ramp = Kit.ChartCells, Kit.ChartRamp
local number, shown = Data.Number, Data.Shown

local SM = D.space.sm
local DASH = 8                           -- the longest line of a cell with no value
local NONE = "\226\128\147"              -- an en dash: what the tooltip says of it

-- --- under the pointer ------------------------------------------------------------------------------------------------------

local function unpoint(self)
	local kit = self.kit
	if not kit.at then return end
	kit.at = nil
	kit.lit:Hide()
	kit.tip:Hush()
end

local function leave(self)
	self.kit.px, self.kit.py = nil, nil
	unpoint(self)
end

-- Where a cell is drawn, from the lower left corner of the plot: its left, its bottom, how wide and how high, the room around it left out.
local function place(kit, cell)
	local g, grid = kit.geometry, kit.cells
	local side = g.wide / grid.line
	local gap = side >= 6 and 2 or side >= 3 and 1 or 0
	local size = math.max(side - gap, 1)
	return (cell.c - 1) / grid.across * side + gap / 2, g.tall - ((cell.r - 1) / grid.down + 1) * side + gap / 2, size, size
end

local function point(self, cell, i)
	local kit = self.kit
	if i == kit.at then return end
	unpoint(self)
	kit.at = i
	local x, y, wide, tall = place(kit, cell)
	Ramp.Paint(kit.lit, "text-1", Theme.State("hover").layer, wide, tall)
	kit.lit:ClearAllPoints()
	kit.lit:SetPoint("BOTTOMLEFT", kit.plot, "BOTTOMLEFT", x, y)
	kit.lit:Show()
	-- what is said is what is drawn: of the cells drawn as one, that whose value gives the colour
	local column, row = kit.columns[cell.column], kit.series[cell.row]
	local at = { x = column.x, text = column.text, values = { { id = row.key, text = row.text, value = cell.value,
		said = not cell.value and NONE or nil } } }
	kit.tip:Say(kit.options, at, x + wide / 2, y + tall / 2)
end

local function follow(hover)
	local self = hover.kitChart
	local kit = self.kit
	local x, y = Parts.Pointer(self)
	if not (kit.geometry and x) then return end
	if x == kit.px and y == kit.py then return end
	kit.px, kit.py = x, y
	local cell, i = Cells.At(kit.cells, x, y, kit.geometry.wide, kit.geometry.tall)
	if not cell then return unpoint(self) end
	point(self, cell, i)
end

-- --- the drawing ------------------------------------------------------------------------------------------------------------

-- The places of the words of one side, under the squares: `length` is that of all the rows or columns at the side they have. A grid with a last
-- cell that holds fewer is longer than that, and for the rows, which begin at the top, the difference is under them.
local function under(axis, list, lying, length, apart)
	local scale = Places.Even(axis, list, lying, length, apart)
	local over = scale.Over
	scale.Over = function(points)
		local at = over(length)
		if not lying then return at end
		return function(x) return at(x) + points - length end
	end
	return scale
end

local function nothing(self)
	local kit = self.kit
	Head.Rest(kit.backs, 1)
	Head.Rest(kit.fronts, 1)
	Head.Rest(kit.dashes, 1)
	kit.ramp:Rest()
	kit.geometry, kit.cells = nil, nil
	kit.hover:Hide()
end

local function drawCells(self)
	local kit = self.kit
	local plot, token = kit.plot, kit.options.token
	local function piece(pool, i, sublevel)
		return Head.Take(pool, i, function() return plot:CreateTexture(nil, "ARTWORK", nil, sublevel) end)
	end
	local function put(texture, x, y)
		texture:ClearAllPoints()
		texture:SetPoint("BOTTOMLEFT", plot, "BOTTOMLEFT", x, y)
	end
	for i, cell in ipairs(kit.cells) do
		local x, y, wide, tall = place(kit, cell)
		local back, front, dash = piece(kit.backs, i, -2), piece(kit.fronts, i, -1), piece(kit.dashes, i, 0)
		back:SetShown(cell.value ~= nil)
		front:SetShown(cell.value ~= nil)
		dash:SetShown(cell.value == nil)
		if cell.value then
			Ramp.Value(back, front, token, Cells.Strength(cell.value, kit.low, kit.high), wide, tall)
			put(back, x, y)
			put(front, x, y)
		else
			Theme.Fill(dash, "text-3")
			Theme.Line(dash, 2)
			dash:SetWidth(math.max(math.min(wide / 2, DASH), 1))
			dash:ClearAllPoints()
			dash:SetPoint("CENTER", plot, "BOTTOMLEFT", x + wide / 2, y + tall / 2)
		end
	end
	Head.Rest(kit.backs, #kit.cells + 1)
	Head.Rest(kit.fronts, #kit.cells + 1)
	Head.Rest(kit.dashes, #kit.cells + 1)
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

	local columns, series = kit.columns, kit.series
	local least, most = Cells.Range(columns, #series)
	if not least then
		nothing(self)
		ground:Empty(options.empty, width)
		kit.busy = nil
		return
	end
	kit.low, kit.high = Cells.Ends(least, most, number(options.min), number(options.max))

	local titles = ground:Titles(width)
	local legend, rampWide, rampTall = kit.ramp:Measure(Scale.Words(options, kit.low), Scale.Words(options, kit.high), options.legend,
		width, height - titles)
	local room = {}
	if rampTall > 0 then room[legend] = ((legend == "left" or legend == "right") and rampWide or rampTall) + SM end

	local rows, named, worded = {}, false, false
	for i, one in ipairs(series) do
		rows[i] = { x = i, text = one.text }
		named = named or shown(one.text)
	end
	for _, column in ipairs(columns) do worded = worded or shown(column.text) end
	local side, across, down
	local function fit(wide, tall)
		local w, t
		w, t, side, across, down = Cells.Fit(#columns, #series, wide, tall)
		return w, t
	end
	local left = { name = options.yText, short = true, words = named }
	left.make = function(length, apart)
		if not side then return Places.Even(left, rows, true, length, apart) end
		return under(left, rows, true, #rows * side / down, apart)
	end
	local bottom = { name = options.xText, words = worded }
	bottom.make = function(_, apart) return under(bottom, columns, false, #columns * side / across, apart) end
	local g = ground:Lay({ width = width, height = height, names = {}, room = room, left = left, bottom = bottom, fit = fit })
	kit.geometry = g

	kit.cells = Cells.Grid(columns, #series, across, down)
	drawCells(self)
	kit.hover:SetShown(options.tip ~= "none")
	if rampTall > 0 then
		local x, y = width - rampWide, height - rampTall
		if legend == "top" then
			y = titles
		elseif legend == "left" or legend == "right" then
			x = legend == "right" and x or 0
			y = math.max(titles, math.min(ground.above + (g.tall - rampTall) / 2, height - rampTall))
		end
		kit.ramp:Place(math.max(x, 0), math.max(y, 0), options.token)
	end
	ground:Names({})
	kit.busy = nil
	if shownAt and kit.hover:IsMouseOver() then follow(kit.hover) end
end

local options = Head.Options(ChartTip.Options(Wait.Options({
	series = { kind = "list" },
	xText = { kind = "text" },
	yText = { kind = "text" },
	min = { kind = "number" },
	max = { kind = "number" },
	token = { kind = "token", usual = "series-1" },
	legend = { kind = "choice", values = { "bottom", "top", "left", "right", "none" }, usual = "bottom" },
})))

Registry.Add({
	name = "Heatmap", family = "Charts",
	variants = { { id = "grid" } },
	sizes = { "md" },
	states = { "loading" },
	options = options,
}, {}, {
	build = function(self)
		local kit = self.kit
		local ground = Ground.New(self)
		kit.ground = ground
		kit.plot, kit.empty, kit.yLabels, kit.xLabels = ground.plot, ground.empty, ground.leftWords, ground.bottomWords
		kit.hover = Parts.Hover(self, follow, leave)
		kit.lit = kit.plot:CreateTexture(nil, "ARTWORK", nil, 1)
		kit.lit:Hide()
		kit.tip = ChartTip.New(kit.plot, kit.hover)
		kit.point = kit.tip.point
		kit.ramp, kit.wait = Ramp.New(ground), Wait.New(self)
		kit.backs, kit.fronts, kit.dashes, kit.series, kit.columns = {}, {}, {}, {}, {}
	end,
	fill = function(self, _, changed)
		if changed.series then self.kit.series, self.kit.columns = Data.Series(self.kit.options.series, "Heatmap") end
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
		nothing(self)
		unpoint(self)
		kit.wait:Hide()
		kit.ground:Clear()
		kit.series, kit.columns, kit.px, kit.py, kit.busy = {}, {}, nil, nil, nil
	end,
})
