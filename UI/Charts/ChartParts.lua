-- What the charts with series and axes do alike with their parts: the names of the legend and where it goes, what happens when the player
-- presses a name or points at it, the frame that takes the pointer, and which x is the nearest. Lua 5.1. GPL-3.0. From LineChart.lua, where it
-- was until a chart of columns needed it too. It is no component. After ChartLegend.lua.
--
-- A chart has in its private values: options, series and columns (ChartData.Series), gone (ChartData.Visible), ground, legendPart and plot.
--
--   local told = Kit.ChartParts.Told(fade)   what ChartLegend.New wants: a press hides or shows a series, the pointer on a name calls fade(chart)
--   local at, drawn = Kit.ChartParts.Faint(chart)          at(series): the opacity of each while a name is pointed at; drawn: one is
--   Kit.ChartParts.Marks(series, square)     when one of the series has a shape on its points, gives each `mark`, what tells it apart in
--                                             the tooltip: its shape, else "line", or "square" when square(series)
--   local side, wide, tall, room = Kit.ChartParts.Measure(chart, goals, width, height, square, last)
--                                                     measures the legend: the names of the series, then the goals. `room` is for ChartGround.Lay.
--                                                     square(series): its mark is a square; last(series): its last value (ChartData.Last)
--   Kit.ChartParts.Place(chart, side, wide, tall, width, height)   after ChartGround.Lay: puts it, and gives it the keyboard
--   local hover = Kit.ChartParts.Hover(chart, follow, unpoint)     the frame over the plot: follow(hover) while the pointer is there,
--                                                     unpoint(chart) when it goes. hover.kitChart is the chart
--   Kit.ChartParts.Pointer(chart)             where the pointer is on the plot, from its lower left corner: x, y. Nothing when not known, and
--                                             nothing with `tip = "none"`
--   Kit.ChartParts.Nearest(reach, at, place)  of the indexes `reach`, the one whose place(index) is nearest to `at`
--   Kit.ChartParts.Reach(chart)               the columns that have something to say
--   Kit.ChartParts.Title(scale, column)       the words over the values of that column: on a scale of time its date
--   Kit.ChartParts.Value(series, value, to)   what the tooltip is told of one series
local _, ns = ...
local Kit = ns.Kit
local D, Client, Theme = Kit.ThemeData, Kit.Client, Kit.Theme
local Data, Scale = Kit.ChartData, Kit.ChartScale
local shown = Data.Shown

local Parts = {}
Kit.ChartParts = Parts

local SM = D.space.sm

-- --- what a shape tells apart ----------------------------------------------------------------------------------------------

function Parts.Marks(series, square)
	local any = false
	for _, one in ipairs(series) do any = any or one.point ~= nil and not (square and square(one)) end
	for _, one in ipairs(series) do
		one.mark = nil
		if any then one.mark = square and square(one) and "square" or one.point or "line" end
	end
end

-- --- the names of the legend ------------------------------------------------------------------------------------------------

function Parts.Told(fade)
	return {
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
end

function Parts.Faint(self)
	local kit = self.kit
	local over, drawn = kit.over, false
	for i, one in ipairs(kit.series) do drawn = drawn or one.key == over and not kit.gone[i] end
	return function(one) return drawn and one.key ~= over and D.veils.faint or 1 end, drawn
end

-- The names of the series, each with its last value when `legendValues` says so, then the goals with their numbers: those are no series, and
-- cannot be hidden.
local function itemsOf(self, goals, square, last)
	local kit = self.kit
	local options, items = kit.options, {}
	for i, one in ipairs(kit.series) do
		if shown(one.text) then
			local column = square and square(one)
			local item = { key = one.key, text = one.text, token = one.token, off = kit.gone[i], mark = column and "square" or nil,
				shape = not column and one.point or nil }
			local value
			if options.legendValues then value = (last or Data.Last)(one) end
			if value then item.said = Scale.Words(options, value) end
			items[#items + 1] = item
		end
	end
	for _, goal in ipairs(goals) do items[#items + 1] = { text = goal.said, token = "text-2", fixed = true } end
	return items
end

function Parts.Measure(self, goals, width, height, square, last)
	local kit = self.kit
	local options = kit.options
	local side = options.legend
	local items = side ~= "none" and itemsOf(self, goals, square, last) or {}
	local wide, tall
	side, wide, tall = kit.legendPart:Measure(items, side, width, height - kit.ground:Titles(width), options.toggle)
	local room = {}
	if tall > 0 then room[side] = ((side == "left" or side == "right") and wide or tall) + SM end
	return side, wide, tall, room
end

-- Where the legend goes: under the chart, under its title, or beside the plot, in its middle.
function Parts.Place(self, side, wide, tall, width, height)
	local kit, ground = self.kit, self.kit.ground
	if tall > 0 then
		local x, y = 0, height - tall
		if side == "top" then
			y = ground:Titles(width)
		elseif side == "left" or side == "right" then
			x = side == "right" and width - wide or 0
			y = math.max(ground:Titles(width), math.min(ground.above + (ground.geometry.tall - tall) / 2, height - tall))
		end
		kit.legendPart:Place(x, math.max(y, 0))
	end
	kit.legendPart:Keys(kit.options.form, kit.options.toggle and tall > 0)
end

-- --- the pointer ------------------------------------------------------------------------------------------------------------

local function entered(hover)
	if hover.kitChart.kit.options.tip == "none" then return end
	hover:SetScript("OnUpdate", hover.kitFollow)
	hover.kitFollow(hover)
end

local function left(hover)
	hover:SetScript("OnUpdate", nil)
	hover.kitUnpoint(hover.kitChart)
end

function Parts.Hover(self, follow, unpoint)
	local hover = CreateFrame("Frame", nil, self)
	hover:SetAllPoints(self.kit.plot)
	hover:EnableMouse(true)
	hover.kitChart, hover.kitFollow, hover.kitUnpoint = self, follow, unpoint
	hover:SetScript("OnEnter", entered)
	hover:SetScript("OnLeave", left)
	hover:SetScript("OnHide", left)
	return hover
end

function Parts.Pointer(self)
	if self.kit.options.tip == "none" then return end
	local plot = self.kit.plot
	local x, y = Client.Plain(plot:GetLeft()), Client.Plain(plot:GetBottom())
	if not (x and y) then return end
	return Client.CursorX(plot) - x, Client.CursorY(plot) - y
end

function Parts.Nearest(reach, at, place)
	if not reach[1] then return end
	local low, high = 1, #reach
	while low < high do
		local middle = math.floor((low + high) / 2)
		if (place(reach[middle]) + place(reach[middle + 1])) / 2 < at then low = middle + 1 else high = middle end
	end
	return reach[low]
end

-- All of them, or with a series hidden those with a value in another.
function Parts.Reach(self)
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

function Parts.Title(scale, column)
	if scale.Say and not shown(column.text) then return scale.Say(column.x) end
	return column.text
end

function Parts.Value(one, value, to)
	return { id = one.key, text = one.text, value = value, to = to, mark = one.mark, token = one.mark and one.token or nil }
end
