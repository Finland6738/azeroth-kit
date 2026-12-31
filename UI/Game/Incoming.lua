-- The heals that are on their way, on a health (docs/look.md, "The bars of who is on the screen"): a part that a bar holds, as Absorb.lua, not a
-- component. Lua 5.1. GPL-3.0. Written for the kit.
--
--   local incoming = Kit.Incoming.New(bar)     on `bar`, a StatusBar of the client that is filled with a health from 0
--   incoming:Draw(length, most, amount)        `bar` is `length` points long and `most` is its greatest health; `amount`: what is on its way
--   incoming:Dye(token)   incoming:Dye(r, g, b)   the colour of the health now, a token or numbers the game may hide: here at half its strength
--   incoming:Hide()
--
-- The game hides the three numbers, so nothing is read, added or compared. It is a StatusBar as long as `bar`, with the same limits, whose left end
-- hangs on the right end of the fill of `bar`: the client puts one after the other. A frame on `bar` cuts what would go past its end. The white
-- of a shield (Absorb.lua) hangs on that same end and goes the other way, over the health: the two never meet, and touch where the health ends.
local _, ns = ...
local Kit = ns.Kit
local D, Absorb, Class, Client, Theme = Kit.ThemeData, Kit.Absorb, Kit.Class, Kit.Client, Kit.Theme

local Incoming = Class.New("Incoming")
Kit.Incoming = Incoming

function Incoming.New(bar) return Class.Object(Incoming, { bar = bar }) end

local function build(self)
	self.frame = CreateFrame("Frame", nil, self.bar)
	self.frame:SetClipsChildren(true)
	self.frame:SetAllPoints()
	self.more = CreateFrame("StatusBar", nil, self.frame)
	self.more:SetStatusBarTexture(Client.WHITE)
	self.more:GetStatusBarTexture():SetDrawLayer("ARTWORK", Absorb.LAYER)
	local health = self.bar:GetStatusBarTexture()
	self.more:SetPoint("TOPLEFT", health, "TOPRIGHT")
	self.more:SetPoint("BOTTOMLEFT", health, "BOTTOMRIGHT")
end

local function paint(self)
	local colour = self.colour
	if not (self.more and colour) then return end
	local fill = self.more:GetStatusBarTexture()
	if colour[2] == nil then return Theme.Tint(fill, colour[1], D.veils.incoming) end
	Theme.Forget(fill)
	pcall(Client.Colour, fill, colour[1], colour[2], colour[3], D.veils.incoming)
end

function Incoming:Dye(...)
	self.colour = { ... }
	paint(self)
end

function Incoming:Hide()
	if self.frame then self.frame:Hide() end
end

function Incoming:Draw(length, most, amount)
	if not Absorb.Some(amount) then return self:Hide() end
	if not self.frame then
		build(self)
		paint(self)
	end
	local level = self.bar:GetFrameLevel()   -- the game changes that of a nameplate
	self.frame:SetFrameLevel(level)
	self.more:SetFrameLevel(level)
	self.more:SetWidth(length)
	self.more:SetMinMaxValues(0, most)
	self.more:SetValue(amount)
	self.frame:Show()
end
