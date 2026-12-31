-- The legend of a chart: the names with their colours, at one side of it or under it; and, when the player may hide a series, a button over
-- each name, with the keyboard. Lua 5.1. GPL-3.0. From LineChart.lua, where it was until the other charts needed it. It is a part a chart holds,
-- not a component: a chart with axes gives it room in ChartGround, a round one puts it where it likes. After ChartGround.lua.
--
--   local legend = Kit.ChartLegend.New(owner, told)   once, in `build`. told.pick(owner, key): the player pressed a name. told.over(owner, key):
--                                                     the pointer or the keyboard is on the name of a series that is drawn, or on none (nil)
--   Kit.ChartLegend.Options(more)                     adds to `more` the options of a chart with a legend, and gives it
--   local side, wide, tall = legend:Measure(items, side, width, height, toggle)
--                             items: { key, text, token, said, mark, shape, off, fixed } for each; `side`: "bottom", "top", "left", "right" or "none".
--                             Gives the side it takes: one at a side that is taller than `height` goes under the chart instead. wide and tall
--                             are what it takes: 0 and 0 with nothing to write
--   legend:Place(x, y)        after Measure: from the upper left corner of the owner
--   legend:Keys(form, on)     the names are one stop of Tab of `form`: the arrows move along them and Space presses one. Not when `on` is false
--   legend:Rest()             all of it away
--
-- In an item `said` is the words of its number, which is never cut: where it has no room it is left out. `mark` is "square" for a part or a
-- column, else a line. `shape`: of D.marks, that of the points of a line, drawn in place of the line. `off`: hidden by the player, struck
-- through and weaker. `fixed`: it cannot be hidden, as a goal.
--
-- Under and over the chart the names go on as many rows as they take; at a side they are in one column, at most a third of the chart wide. A
-- name that does not fit is cut. `legend.words` and `legend.keys` are the names and the marks of the colours, by the place of the item.
local _, ns = ...
local Kit = ns.Kit
local D, Behaviours, Class, Scroll, States, Theme = Kit.ThemeData, Kit.Behaviours, Kit.Class, Kit.Scroll, Kit.States, Kit.Theme
local Ground = Kit.ChartGround
local shown = Kit.ChartData.Shown

local Legend = Class.New("ChartLegend")
Kit.ChartLegend = Legend

local XS, SM = D.space.xs, D.space.sm
local KEY = D.space.lg           -- the line of a series
local SQUARE = D.space.sm        -- the square of a part or of a column
local PAD = D.space.xs / 2       -- around a name that can be pressed, where its layer and its ring are
local SIDE = 3                   -- at a side it takes at most this part of the chart
local LOOK = {}                  -- a name has no ground of its own: only the layer of the pointer and the ring

function Legend.Options(more)
	more.legend = { kind = "choice", values = { "bottom", "top", "left", "right", "none" }, usual = "bottom" }
	more.legendValues = { kind = "flag", usual = false }
	more.toggle = { kind = "flag", usual = false }
	more.off = { kind = "ids" }
	more.onChange = { kind = "call" }
	more.form = { kind = "form" }
	return more
end

function Legend.New(owner, told)
	local self = Class.Object(Legend, { owner = owner, told = told, parts = {}, words = {}, keys = {}, items = {}, count = 0, wide = 0, tall = 0 })
	self.probe = owner:CreateFontString(nil, "ARTWORK")
	self.probe:Hide()
	return self
end

-- --- the pointer and the keyboard -------------------------------------------------------------------------------------------

local function pressable(self, i)
	local item = self.items[i]
	return self.toggle and i <= self.count and item ~= nil and not item.fixed
end

-- The name the keyboard is on: where it moved to, else the first that can be pressed.
local function current(self)
	if self.at and pressable(self, self.at) then return self.at end
	for i = 1, self.count do
		if pressable(self, i) then return i end
	end
end

-- Says to the chart which series is pointed at. A hidden one shows nothing, and so makes nothing weaker.
local function tell(self)
	local i = self.hovered or self.keyed and current(self) or nil
	local item = i and pressable(self, i) and self.items[i]
	local key
	if item and not item.off then key = item.key end
	self.told.over(self.owner, key)
end

local function paint(self)
	local at = self.keyed and current(self)
	for i = 1, self.count do States.Put(self.parts[i], "focus", i == at) end
	tell(self)
end

local function entered(part)
	local self = part.kit.legend
	self.hovered = part.kit.index
	tell(self)
end

local function left(part)
	local self = part.kit.legend
	if self.hovered ~= part.kit.index then return end
	self.hovered = nil
	tell(self)
end

local function pick(self, i)
	if not pressable(self, i) then return end
	self.at = i
	self.told.pick(self.owner, self.items[i].key)
end

local function pressed(part) pick(part.kit.legend, part.kit.index) end

local function move(stop, step)
	local self = stop.kitLegend
	local at = current(self)
	if not at then return end
	for k = 1, self.count - 1 do
		local i = (at - 1 + step * k) % self.count + 1
		if pressable(self, i) then
			self.at = i
			return paint(self)
		end
	end
end

local IN_FORM = {
	focus = function(stop, on)
		local self = stop.kitLegend
		self.keyed = on or nil
		paint(self)
		if on then Scroll.Reveal(stop) end
	end,
	keys = {
		LEFT = function(stop) move(stop, -1) end,
		UP = function(stop) move(stop, -1) end,
		RIGHT = function(stop) move(stop, 1) end,
		DOWN = function(stop) move(stop, 1) end,
		SPACE = function(stop)
			local self = stop.kitLegend
			local at = current(self)
			if at then pick(self, at) end
		end,
	},
}

function Legend:Keys(form, on)
	local want = on and form or nil
	if self.form == want then return end
	if self.form then
		self.form:Remove(self.stop)
		self.keyed = nil
	end
	self.form = want
	if want then want:Add(self.stop, IN_FORM) end
end

-- --- the names --------------------------------------------------------------------------------------------------------------

-- A text of one line, with no place and no width yet.
local function write(one, words, size, font, token, opacity)
	Theme.Font(one, font, size)
	Theme.Text(one, token, opacity)
	one:SetWordWrap(false)
	one:SetMaxLines(1)
	one:SetJustifyH("LEFT")
	one:SetWidth(0)
	Theme.SetText(one, words)
	one:ClearAllPoints()
	one:Show()
end

local function partOf(self, i)
	local part = self.parts[i]
	if part then return part end
	part = Behaviours.Part(self.owner, LOOK, nil, pressed)
	local kit = part.kit
	kit.legend, kit.index = self, i
	States.Box(part, "row")
	part:HookScript("OnEnter", entered)
	part:HookScript("OnLeave", left)
	part:HookScript("OnHide", left)
	kit.mark = part:CreateTexture(nil, "ARTWORK")
	kit.label = part:CreateFontString(nil, "ARTWORK")
	self.parts[i], self.words[i], self.keys[i] = part, kit.label, kit.mark
	return part
end

-- Dresses the part of one item in at most `room` across, and gives how wide it is.
local function dress(self, i, item, room)
	local part, size = partOf(self, i), self.owner.kit.options.size
	local kit = part.kit
	local pad = self.toggle and not item.fixed and PAD or 0
	local faint = item.off and D.veils.off or 1
	local square, shape = item.mark == "square", item.shape
	local mark = square and SQUARE or KEY
	local wide, high, at = mark, square and SQUARE or D.line.chosen + 1, 0
	if shape then
		-- a shape is in the middle of the room of a line, so that the names of a column begin at the same place
		wide = Theme.Mark(kit.mark, shape, item.token, faint)
		high, at = wide, (KEY - wide) / 2
	else
		Theme.Fill(kit.mark, item.token, faint)
	end
	kit.mark:SetSize(wide, high)
	kit.mark:ClearAllPoints()
	kit.mark:SetPoint("LEFT", part, "LEFT", pad + at, 0)
	kit.mark:Show()

	local label = kit.label
	write(label, item.text, size, "body-small", "text-2", faint)
	label:SetPoint("LEFT", kit.mark, "RIGHT", XS + at, 0)
	local free = room - mark - XS - 2 * pad

	local number, said = 0, item.said
	if shown(said) then
		kit.value = kit.value or part:CreateFontString(nil, "ARTWORK")
		write(kit.value, said, size, "number-small", "text-1", faint)
		number = Ground.Width(kit.value, said, Ground.NAMES)
		if number + XS + 1 > free then number = 0 end   -- a number is never cut
	end
	local wide = math.max(math.min(Ground.Width(label, item.text, Ground.NAMES), free - (number > 0 and number + XS or 0)), 1)
	label:SetWidth(wide)
	local last = label
	if number > 0 then
		kit.value:SetPoint("LEFT", label, "RIGHT", XS, 0)
		last = kit.value
	elseif kit.value then
		kit.value:Hide()
		Theme.SetText(kit.value, nil)
	end

	if item.off then
		kit.strike = kit.strike or part:CreateTexture(nil, "OVERLAY")
		Theme.Fill(kit.strike, "text-2")
		Theme.Line(kit.strike, D.line.edge)
		kit.strike:ClearAllPoints()
		kit.strike:SetPoint("LEFT", label, "LEFT")
		kit.strike:SetPoint("RIGHT", last, "RIGHT")
		kit.strike:Show()
	elseif kit.strike then
		kit.strike:Hide()
	end

	part:EnableMouse(self.toggle and not item.fixed or false)
	part:Show()
	States.Draw(part)
	return pad + mark + XS + wide + (number > 0 and XS + number or 0) + pad
end

-- The parts from `from` on are not needed now.
local function restFrom(self, from)
	Ground.Rest(self.words, from)
	Ground.Rest(self.keys, from)
	for i = from, #self.parts do
		local kit = self.parts[i].kit
		Behaviours.Rest(self.parts[i])
		if kit.value then
			kit.value:Hide()
			Theme.SetText(kit.value, nil)
		end
		if kit.strike then kit.strike:Hide() end
	end
end

local function atSide(side) return side == "left" or side == "right" end

-- --- all of it --------------------------------------------------------------------------------------------------------------

function Legend:Measure(items, side, width, height, toggle)
	self.items, self.toggle, self.count = items, toggle and true or false, side == "none" and 0 or #items
	restFrom(self, self.count + 1)
	if self.count == 0 then
		self.wide, self.tall = 0, 0
		return side, 0, 0
	end
	Theme.Font(self.probe, "body-small", self.owner.kit.options.size)
	local high = select(2, self.probe:GetFont()) + (self.toggle and 2 * PAD or 0)
	local column = atSide(side)
	local room = column and math.max(math.floor(width / SIDE), 1) or width
	local x, y, widest = 0, 0, 0
	for i = 1, self.count do
		local item = items[i]
		local wide = dress(self, i, item, room)
		if column then
			y = i > 1 and y + high + XS or 0
		elseif x > 0 and x + wide > width then
			x, y = 0, y + high + XS
		end
		item.x, item.y, item.wide, item.high = x, y, wide, high
		widest = math.max(widest, column and wide or x + wide)
		if not column then x = x + wide + SM end
	end
	if column and y + high > height then return self:Measure(items, "bottom", width, height, toggle) end
	self.wide, self.tall = column and widest or width, y + high
	return side, self.wide, self.tall
end

function Legend:Place(x, y)
	local owner, any = self.owner, false
	for i = 1, self.count do
		local part, item = self.parts[i], self.items[i]
		part:SetSize(item.wide, item.high)
		part:ClearAllPoints()
		part:SetPoint("TOPLEFT", owner, "TOPLEFT", x + item.x, -y - item.y)
		any = any or pressable(self, i)
	end
	if any then
		if not self.stop then
			self.stop = CreateFrame("Button", nil, owner)
			self.stop:EnableMouse(false)   -- only for the keyboard: the names are pressed by themselves
			self.stop.kitLegend = self
		end
		self.stop:SetSize(math.max(self.wide, 1), math.max(self.tall, 1))
		self.stop:ClearAllPoints()
		self.stop:SetPoint("TOPLEFT", owner, "TOPLEFT", x, -y)
		self.stop:Show()
	elseif self.stop then
		self.stop:Hide()
	end
	paint(self)
end

function Legend:Rest()
	self.items, self.count, self.wide, self.tall = {}, 0, 0, 0
	self.hovered, self.keyed, self.at = nil, nil, nil
	restFrom(self, 1)
	if self.stop then self.stop:Hide() end
end
