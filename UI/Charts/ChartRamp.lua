-- The colour of a heatmap: how a cell is painted, and the scale of the colour that stands where another chart has its legend, five steps from the
-- faintest to the fullest with the least value and the greatest written at its ends. Lua 5.1. GPL-3.0. Written for the kit, with the look of the
-- drawing the owner approved. It is a part a chart holds, not a component. After ChartHead.lua and ChartCells.lua.
--
--   Kit.ChartRamp.Paint(texture, token, opacity, wide, tall)   a piece of that size in that colour, its corners round when it is large enough
--   Kit.ChartRamp.Value(back, front, token, strength, wide, tall)   a cell of that strength, from 0 to 1: `front` over the ground of `back`
--   local ramp = Kit.ChartRamp.New(ground)                     once, in `build`
--   local side, wide, tall = ramp:Measure(least, most, side, width, height)   `least` and `most` already written. `height` is what is under
--                                                              the title; a side with no room for it becomes "bottom". Nothing of it with "none"
--   ramp:Place(x, y, token)                                    after Measure
--   ramp:Rest()
local _, ns = ...
local Kit = ns.Kit
local D, Class, Theme, Head = Kit.ThemeData, Kit.Class, Kit.Theme, Kit.ChartHead

local Ramp = Class.New("ChartRamp")
Kit.ChartRamp = Ramp

local XS = D.space.xs
local STEPS = 5
local LONG, HIGH, GAP = 16, 10, 2        -- a step of the scale, and between two
local ROUND = 16                         -- the least side of a piece with round corners: under it their picture is drawn smaller (G13)

function Ramp.Paint(texture, token, opacity, wide, tall)
	texture:SetSize(wide, tall)
	if math.min(wide, tall) >= ROUND then
		Theme.Shape(texture, "fill", "column")
		Theme.Tint(texture, token, opacity)
	else
		Theme.Fill(texture, token, opacity)
	end
end

function Ramp.Value(back, front, token, strength, wide, tall)
	local least, most = D.veils.heatLeast, D.veils.heatMost
	Ramp.Paint(back, "surface-2", 1, wide, tall)
	Ramp.Paint(front, token, least + (most - least) * strength, wide, tall)
end

function Ramp.New(ground)
	return Class.Object(Ramp, { ground = ground, backs = {}, fronts = {}, words = {} })
end

function Ramp:Rest()
	Head.Rest(self.backs, 1)
	Head.Rest(self.fronts, 1)
	Head.Rest(self.words, 1)
	self.side = nil
end

local function word(self, i, words)
	local one = self.ground:Text(self.words, i, "number-small", "text-3", words, "CENTER")
	local wide = Head.Width(one, words, LONG)
	one:SetWidth(math.max(wide, 1))
	return wide
end

function Ramp:Measure(least, most, side, width, height)
	if side == "none" then
		self:Rest()
		return side, 0, 0
	end
	local low, high = word(self, 1, least), word(self, 2, most)
	local letters = self.ground:High("number-small")
	self.low, self.high, self.letters = low, high, letters
	if side == "left" or side == "right" then
		local tall = 2 * (letters + XS) + STEPS * HIGH + (STEPS - 1) * GAP
		if tall <= height then
			self.side, self.long = side, LONG
			self.wide, self.tall = math.max(LONG, low, high), tall
			return side, self.wide, tall
		end
		side = "bottom"
	end
	-- the steps are shorter where the chart is narrow
	local room = width - low - high - 2 * XS - (STEPS - 1) * GAP
	self.side, self.long = side, math.max(math.min(LONG, math.floor(room / STEPS)), GAP)
	self.wide = low + high + 2 * XS + STEPS * self.long + (STEPS - 1) * GAP
	self.tall = math.max(letters, HIGH)
	return side, self.wide, self.tall
end

local function step(self, i, token, x, y, long)
	local owner = self.ground.owner
	local back = Head.Take(self.backs, i, function() return owner:CreateTexture(nil, "ARTWORK", nil, 0) end)
	local front = Head.Take(self.fronts, i, function() return owner:CreateTexture(nil, "ARTWORK", nil, 1) end)
	Ramp.Value(back, front, token, (i - 1) / (STEPS - 1), long, HIGH)
	for _, one in ipairs({ back, front }) do
		one:ClearAllPoints()
		one:SetPoint("TOPLEFT", owner, "TOPLEFT", x, -y)
	end
end

function Ramp:Place(x, y, token)
	local owner = self.ground.owner
	local low, high = self.words[1], self.words[2]
	if self.side == "left" or self.side == "right" then
		-- the greatest is on top
		local middle = x + self.wide / 2
		high:SetPoint("TOP", owner, "TOPLEFT", middle, -y)
		local top = y + self.letters + XS
		for i = STEPS, 1, -1 do
			step(self, i, token, middle - LONG / 2, top + (STEPS - i) * (HIGH + GAP), LONG)
		end
		low:SetPoint("TOP", owner, "TOPLEFT", middle, -(top + STEPS * HIGH + (STEPS - 1) * GAP + XS))
		return
	end
	local middle = -(y + self.tall / 2)
	low:SetPoint("LEFT", owner, "TOPLEFT", x, middle)
	local from = x + self.low + XS
	for i = 1, STEPS do
		step(self, i, token, from + (i - 1) * (self.long + GAP), y + (self.tall - HIGH) / 2, self.long)
	end
	high:SetPoint("LEFT", owner, "TOPLEFT", from + STEPS * self.long + (STEPS - 1) * GAP + XS, middle)
end
