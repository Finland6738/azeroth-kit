-- The part of a health a shield that absorbs damage covers (docs/look.md, "The bars of who is on the screen"): a part that a bar holds, not a
-- component. Lua 5.1. GPL-3.0. Written for the kit.
--
--   local absorb = Kit.Absorb.New(bar)      on `bar`, a StatusBar of the client that is filled with a health from 0
--   absorb:Draw(length, most, amount)       `bar` is `length` points long and `most` is its greatest health; `amount`: what the shield takes yet
--   absorb:Hide()
--
-- The end of the health becomes white, as long as `amount`. A shield larger than the health covers all of it and no more, and nothing is
-- drawn on what is missing. A dark line of 1 point parts the white from the rest.
--
-- The game hides the three numbers for other units, so nothing is read, compared or computed: the client does it all. The white is a StatusBar
-- as long as `bar`, with the same limits, filled from its right end, and that end hangs on the end of the fill of `bar` (V2 of
-- docs/client-facts.md): so it also follows a health that moves. A frame on `bar` cuts what goes out at the left. The line is the end of a
-- dark StatusBar like it, 1 point more to the left and under it: with a shield of 0 both are empty, and there is no line either.
--
-- All of it is at the level of `bar`, over its fill by the draw layer: `bar` keeps its fill at the bottom of ARTWORK (Absorb.LAYER), and the
-- marks are over both.
local _, ns = ...
local Kit = ns.Kit
local Class, Client, Theme = Kit.Class, Kit.Client, Kit.Theme

local Absorb = Class.New("Absorb")
Kit.Absorb = Absorb
Absorb.LAYER = -8   -- the sublevel of the fill of `bar`; the line and the white take the next two

local LINE = 1

function Absorb.New(bar) return Class.Object(Absorb, { bar = bar }) end

local function covering(self, sublevel, token, left)
	local one = CreateFrame("StatusBar", nil, self.frame)
	one:SetStatusBarTexture(Client.WHITE)
	one:SetReverseFill(true)
	local fill, health = one:GetStatusBarTexture(), self.bar:GetStatusBarTexture()
	fill:SetDrawLayer("ARTWORK", sublevel)
	Theme.Tint(fill, token)
	one:SetPoint("TOPRIGHT", health, "TOPRIGHT", -left, 0)
	one:SetPoint("BOTTOMRIGHT", health, "BOTTOMRIGHT", -left, 0)
	return one
end

local function build(self)
	self.frame = CreateFrame("Frame", nil, self.bar)
	self.frame:SetClipsChildren(true)
	self.frame:SetAllPoints()
	self.line = covering(self, Absorb.LAYER + 1, "vital-back", LINE)
	self.white = covering(self, Absorb.LAYER + 2, "health-absorb", 0)
end

-- Whether there may be something to draw: a hidden amount can be 0, and then the client draws nothing. For Incoming.lua too.
function Absorb.Some(amount)
	if amount == nil then return false end
	return Client.IsSecret(amount) or type(amount) == "number" and amount > 0 and amount < math.huge
end

function Absorb:Hide()
	if self.frame then self.frame:Hide() end
end

function Absorb:Draw(length, most, amount)
	if not Absorb.Some(amount) then return self:Hide() end
	if not self.frame then build(self) end
	local level = self.bar:GetFrameLevel()   -- the game changes that of a nameplate
	self.frame:SetFrameLevel(level)
	for _, one in ipairs({ self.line, self.white }) do
		one:SetFrameLevel(level)
		one:SetWidth(length)
		one:SetMinMaxValues(0, most)
		one:SetValue(amount)
	end
	self.frame:Show()
end
