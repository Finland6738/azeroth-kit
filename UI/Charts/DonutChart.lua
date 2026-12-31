-- Component: a ring, a pie or some rings one in the other, for the parts of a whole (family Charts). Lua 5.1. GPL-3.0. Written for the kit, with
-- the cases and the look of the drawing the owner approved; ideas of Chart.js, no line of its code.
--
--   Kit.Widgets.DonutChart(parent, { series = { { text = L["Gold"], points = { { y = 520, text = L["Quests"] }, { y = 310, text = L["Kills"] } } } } })
--
-- The variants are `ring`, with a number in the middle, `pie`, and `rings`. A series is a ring and its points are the parts, each with `text`,
-- `id` and `token` of its own, else the colour of its place. With `rings` each series is a ring, the first outside, at most three; the parts are
-- the same in all, found by their x, and each ring has its own total. The other two draw one series. The title, the legend, the tooltip and the wait
-- are those of every chart.
--
-- At most six parts: with more the first five stay, and the others are one, called by the text KIT_OTHERS. A part of zero has no slice and stays in
-- the legend. What the game hides, what is no number and what is under zero is a hole: it has no slice either, and nothing says then the
-- total of its ring, or the share of a part. With nothing over zero the chart is an empty ring, with the words of `empty` in it.
--
-- In the middle of a `ring`: `middle`, a number the addon has written, else the total by `format`; and `middleText` under it, small. A number that
-- does not fit is written smaller, or left out, never cut.
--
-- At its first drawing that is seen it grows from its centre (RoundSheet.lua). Never again, and not with the animations off.
local _, ns = ...
local Kit = ns.Kit
local Client, Registry, Settings, Theme = Kit.Client, Kit.Registry, Kit.Settings, Kit.Theme
local Data, Scale, Round, Shares, Angles = Kit.ChartData, Kit.ChartScale, Kit.ChartRound, Kit.ChartShares, Kit.ChartAngles
local Legend, ChartTip, Wait, Parts = Kit.ChartLegend, Kit.ChartTip, Kit.ChartWait, Kit.ChartParts
local Slices, Percent = Kit.Slices, Kit.RoundSheet.Percent
local shown = Data.Shown

local MOST = 3                                       -- the rings there may be
local GAP = 3                                        -- of ground between two rings
-- how large the hole of each ring is, from the outside, in parts of its own radius (Slices.Hole has the pictures there are)
local HOLES = { ring = { { .65 } }, pie = { { 0 } }, rings = { { .65 }, { .65, .45 }, { .80, .72, .65 } } }
local EMPTY = .72                                    -- that of the ring of nothing
local SEEN = Slices.GAP + 2                          -- the least a slice takes of the outer edge, its gap too
local GROUND = {}                                    -- what the empty ring is a slice of: nobody

-- --- under the pointer ------------------------------------------------------------------------------------------------------

local function unpoint(self)
	local kit = self.kit
	if not kit.at then return end
	kit.at = nil
	kit.lit:Rest()
	kit.tip:Hush()
end

local function follow(hover)
	local self = hover.kitChart
	local kit = self.kit
	local x, y = Parts.Pointer(self)
	local g = kit.geometry
	if not (g and x) then return end
	local angle, far = Angles.Of(x - g.x, y - g.y)
	local ring, slice
	for _, one in ipairs(kit.rings) do
		if far <= one.radius and far >= one.radius * one.hole / 100 then ring, slice = one, Angles.Find(one.slices, angle, one.radius) end
	end
	if not slice then return unpoint(self) end
	local name = ring.series .. ":" .. slice.part
	if name == kit.at then return end
	kit.at = name
	local part, series = kit.series[slice.part], kit.asked[ring.series]
	kit.lit:Begin(2 * g.radius)
	kit.lit:Put(part, "text-1", Theme.State("hover").layer, ring.radius, ring.hole, slice.from, slice.to, #ring.slices == 1)
	kit.lit:End()
	local value = Parts.Value(part, slice.value)
	value.share = ring.known and Percent(slice.share) or nil
	local px, py = Angles.Point((slice.from + slice.to) / 2, ring.radius * (1 + ring.hole / 100) / 2)
	kit.tip:Say(kit.options, { x = part.x, text = series.text, values = { value } }, g.x + px, g.y + py)
end

-- --- the legend -------------------------------------------------------------------------------------------------------------

local function fade(self)
	local kit = self.kit
	local at, drawn = Parts.Faint(self)
	kit.faded = drawn
	kit.slices:Fade(function(one) return one == GROUND and 1 or at(one) end)
end

local told = Parts.Told(fade)

local function square() return true end
local function outer(part) return part.values[1] end

-- --- the drawing ------------------------------------------------------------------------------------------------------------

local function nothing(self)
	local kit = self.kit
	kit.slices:Rest()
	kit.legendPart:Rest()
	kit.legendPart:Keys(nil, false)
	kit.geometry, kit.over, kit.faded, kit.rings = nil, nil, nil, {}
	kit.hover:Hide()
end

-- Whether the ring r has a part over zero, drawn or hidden by the player.
local function any(parts, r) return Shares.Ring(parts, r, {}).slices[1] ~= nil end

local function drawRings(self, radius)
	local kit = self.kit
	kit.rings = {}
	kit.slices:Begin(2 * radius)
	for r, part in ipairs(HOLES[kit.variant.id][#kit.asked]) do
		local ring, hole = Shares.Ring(kit.series, r, kit.gone), Slices.Hole(part)
		ring.series, ring.radius, ring.hole = r, radius, hole
		Shares.Spread(ring.slices, Angles.TURN, 0, SEEN / radius)
		for _, slice in ipairs(ring.slices) do
			local one = kit.series[slice.part]
			kit.slices:Put(one, one.token, 1, radius, hole, slice.from, slice.to, #ring.slices == 1)
		end
		if not ring.slices[1] then kit.slices:Put(GROUND, "surface-3", 1, radius, hole, 0, 0, true) end
		kit.rings[r] = ring
		radius = math.max(radius * hole / 100 - GAP, 1)
	end
	kit.slices:End()
end

-- The ring of nothing, with the words in it.
local function drawEmpty(self, radius, words)
	local kit, hole = self.kit, Slices.Hole(EMPTY)
	kit.rings = {}
	kit.slices:Begin(2 * radius)
	kit.slices:Put(GROUND, "surface-3", 1, radius, hole, 0, 0, true)
	kit.slices:End()
	kit.ground:Say(words, radius * hole / 100)
end

local function middle(self, radius)
	local kit = self.kit
	local options, ring = kit.options, kit.rings[1]
	local words = options.middle
	if not shown(words) and ring.total then words = Scale.Words(options, ring.total) end
	kit.ground:Middle(words, options.middleText, radius * ring.hole / 100)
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

	local some = false
	for r = 1, #kit.asked do some = some or any(kit.series, r) end
	if not some then
		nothing(self)
		kit.geometry = ground:Lay({ width = width, height = height, room = {} })
		ground:Centre(kit.geometry.radius)
		drawEmpty(self, kit.geometry.radius, options.empty)
		kit.busy = nil
		return
	end

	local _, gone = Data.Visible(kit.series, options.off)
	kit.gone = gone
	local side, wide, tall, room = Parts.Measure(self, {}, width, height, square, outer)
	local g = ground:Lay({ width = width, height = height, room = room })
	kit.geometry = g
	ground:Centre(g.radius)
	local left = false
	for i in ipairs(kit.series) do left = left or not gone[i] end
	if left then
		drawRings(self, g.radius)
		if kit.variant.id == "ring" then middle(self, g.radius) else ground:Middle(nil) end
	else
		drawEmpty(self, g.radius, Settings.Text("KIT_ALL_HIDDEN"))
	end
	kit.hover:Show()
	Parts.Place(self, side, wide, tall, width, height)
	-- the drawing has painted all of it whole: it is made faint only for a name that is pointed at
	if kit.over ~= nil or kit.faded then fade(self) end
	ground.sheet:Enter()
	kit.busy = nil
	if shownAt and kit.hover:IsMouseOver() then follow(kit.hover) end
end

-- The series that are rings here, and their parts.
local function read(self)
	local kit = self.kit
	local most = kit.variant.series
	local list = {}
	for i, one in ipairs(kit.options.series or {}) do
		if i > most then
			Client.Wrong(("DonutChart: %s has at most %d series, the others are not drawn"):format(kit.variant.id, most), 3)
			break
		end
		list[i] = one
	end
	local columns
	kit.asked, columns = Data.Series(list, "DonutChart")
	kit.series = Shares.Parts(kit.asked, columns, Settings.Text("KIT_OTHERS"))
end

Registry.Add({
	name = "DonutChart", family = "Charts",
	-- `series`: how many it draws
	variants = { { id = "ring", series = 1 }, { id = "pie", series = 1 }, { id = "rings", series = MOST } },
	sizes = { "md" },
	states = { "loading" },
	options = Kit.ChartHead.Options(Legend.Options(ChartTip.Options(Wait.Options({
		series = { kind = "list" },
		middle = { kind = "text" },
		middleText = { kind = "text" },
	})))),
}, {}, {
	build = function(self)
		local kit = self.kit
		local ground = Round.New(self)
		kit.ground, kit.plot, kit.empty = ground, ground.plot, ground.empty
		kit.hover = Parts.Hover(self, follow, unpoint)
		kit.slices = Slices.New(ground.sheet.frame, "ARTWORK")
		kit.lit = Slices.New(ground.sheet.frame, "OVERLAY")
		kit.tip = ChartTip.New(kit.plot, kit.hover)
		kit.point = kit.tip.point
		kit.legendPart, kit.wait = Legend.New(self, told), Wait.New(self)
		kit.legend, kit.keys = kit.legendPart.words, kit.legendPart.keys
		kit.asked, kit.series, kit.gone, kit.rings = {}, {}, {}, {}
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
			if self.kit.rings[1] then self.kit.ground.sheet:Enter() end
		end,
		OnHide = function(self) self.kit.ground.sheet:Finish() end,
	},
	clear = function(self)
		local kit = self.kit
		kit.busy = true
		nothing(self)   -- hiding what takes the pointer takes its tooltip away too
		kit.wait:Hide()
		kit.ground:Clear()
		kit.asked, kit.series, kit.gone, kit.busy = {}, {}, {}, nil
	end,
})
