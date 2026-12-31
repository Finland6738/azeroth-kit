-- The variant `spark` of the LineChart: a small line with no axes, no legend, no ground and no title, that fits a row of a Table or a List.
-- Lua 5.1. GPL-3.0. Written for the kit, with the case of the drawing the owner approved. It is no component. After ChartParts.lua.
--
--   Kit.ChartSpark.Draw(chart, lines)     draws it in place of the chart with axes. lines(chart, along, across, length, last) draws the
--                                         series: where an x and a value are, from the lower left of chart.kit.plot
--   Kit.ChartSpark.Resized(chart)         whether its anchors give it another size since it was drawn
--
-- It is as wide as `width` says or its anchors, else 120, and as high as `height` or its anchors, else 24. The line goes from 0, or the
-- least value when it is under, to the greatest, or 0; `min`, `max`, `atLeast` and `atMost` hold or widen it, so that the lines of many
-- rows can have one measure. What its series fill, and `stacked`, are as in a chart with axes. The last value of each series has a mark, its shape or a circle. All its series are on one scale.
--
-- Under the pointer it says what a chart says of the nearest x, and marks its points; a click goes on to what is under it, so that a row
-- is still chosen. With `tip = "none"` it takes no pointer at all.
local _, ns = ...
local Kit = ns.Kit
local Registry, Theme = Kit.Registry, Kit.Theme
local Data, Ground, Scale, Parts, Stack = Kit.ChartData, Kit.ChartGround, Kit.ChartScale, Kit.ChartParts, Kit.ChartStack
local number, shown = Data.Number, Data.Shown

local Spark = {}
Kit.ChartSpark = Spark

local WIDE, HIGH = 120, 24
local SIDE, UP = 6, 4    -- the room of the mark at the ends, at the sides and over and under
local FAR = 1e300        -- beyond it a difference is not a number any more

local function words(self, said, width)
	local kit = self.kit
	local none = kit.none
	if not none then
		if not shown(said) then return end
		none = self:CreateFontString(nil, "ARTWORK")
		none:SetWordWrap(false)
		none:SetMaxLines(1)
		none:SetJustifyH("CENTER")
		kit.none = none
	end
	Theme.Font(none, "body-small", kit.options.size)
	Theme.Text(none, "text-3")
	none:SetWidth(math.max(width or 1, 1))
	Theme.SetText(none, said)
	none:ClearAllPoints()
	none:SetPoint("CENTER", self, "CENTER")
	none:SetShown(shown(said))
end
Spark.Words = words

-- From where to where the line goes.
local function ends(options, range)
	local low = number(options.min) or math.min(number(options.atLeast) or 0, range.least)
	local high = number(options.max) or math.max(number(options.atMost) or 0, range.most)
	low, high = math.min(math.max(low, -FAR), FAR), math.max(math.min(high, FAR), -FAR)
	if high <= low then
		if options.max == nil then high = low + 1 else low = high - 1 end
	end
	return low, high
end

function Spark.Resized(self)
	local width, height = Registry.Room(self)
	return width ~= self.kit.roomWidth or height ~= self.kit.roomHeight
end

function Spark.Draw(self, lines)
	local kit, options = self.kit, self.kit.options
	local wide, tall = Registry.Room(self)
	kit.roomWidth, kit.roomHeight = wide, tall
	local width, height = options.width or wide or WIDE, options.height or tall or HIGH
	Registry.Resize(self, width, height)
	kit.ground:Clear()
	kit.legendPart:Rest()
	kit.legendPart:Keys(nil, false)
	kit.wait:Hide()
	words(self, nil)
	Ground.Rest(kit.marks, 1)
	kit.guide:Hide()

	local range, visible, gone
	if not kit.flags.loading then
		visible, gone = Data.Visible(kit.series, options.off)
		range = Stack.Range(kit, visible, gone, {})
	end
	if not range then
		kit.geometry = nil
		kit.entry:Drop()
		kit.drawer:Rest()
		kit.hover:Hide()
		if kit.flags.loading then
			kit.wait:Show(width, height, 0, options.progress, true)
		else
			words(self, options.empty, width)
		end
		return
	end
	kit.gone = gone

	local side, up = SIDE, math.min(UP, math.floor(height / 4))
	local long, high = math.max(width - 2 * side, 1), math.max(height - 2 * up, 1)
	local plot = kit.plot
	plot:ClearAllPoints()
	plot:SetPoint("TOPLEFT", self, "TOPLEFT", side, -up)
	plot:SetSize(long, high)
	plot:Show()
	local bottom, top = ends(Stack.Options(options), range)
	local along = Scale.Along(kit.columns).Over(long)
	local function across(value) return math.min(math.max((value - bottom) / (top - bottom), 0), 1) * high end
	kit.geometry = { wide = long, tall = high, x = along, y = across }
	kit.reach = Parts.Reach(self)
	kit.hover:SetShown(options.tip ~= "none")
	lines(self, along, across, long, true)
end
