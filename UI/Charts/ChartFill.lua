-- How an area of a chart is painted: pieces side by side, each a picture whose four corners are moved (SetVertexOffset, G15 of
-- docs/client-facts.md). Lua 5.1. GPL-3.0. Written for the kit. It is a part a chart holds, not a component. This file alone knows how a piece
-- is drawn: another way would take its place here, with the same calls. After ChartGround.lua.
--
--   local fill = Kit.ChartFill.New(parent, plot)     once: the pieces are made on `parent` and placed on the plot, over its grid and under
--                                                    its lines
--   fill:Begin()                                     at each drawing, before the first Put
--   fill:Put(one, token, opacity, piece, top, bottom)
--                                                    a piece of the area of the series `one`: { x1, low1, high1, x2, low2, high2 } from the lower
--                                                    left corner of the plot. With `top` and `bottom` it fades: `opacity` is that at the height
--                                                    `top`, and D.veils.areaEnd that at `bottom`, the same at one height in every piece
--   fill:End()                                       those of before that were not put again are taken away
--   fill:Fade(at)                                    the opacity of each series: at(one)
--   fill:Rest()                                      all of it away
--
-- Two pieces that touch share an edge by construction: both hang on the same corner of the plot, so the edge is the same number for the two, and
-- so are the heights of its ends. Nothing is rounded and nothing lies on anything. Whether the game shows a line there is not measured (G16).
--
-- A picture is never cut in nine here, not even with a margin of zero as Theme.Fill and Theme.Shape do: what the client does with the corners of
-- one that is cut is written nowhere. What fades is a picture of the kit, white and weaker towards its lower edge, of which each corner
-- shows the row of its own height: a gradient of the client has one colour for the two upper corners, also when one is higher.
local _, ns = ...
local Kit = ns.Kit
local D, Class, Client, Media, Theme = Kit.ThemeData, Kit.Class, Kit.Client, Kit.Media, Kit.Theme
local Ground = Kit.ChartGround

local Fill = Class.New("ChartFill")
Kit.ChartFill = Fill

local UPPER_LEFT, LOWER_LEFT, UPPER_RIGHT, LOWER_RIGHT = 1, 2, 3, 4   -- the corners, as Constants.lua of the client numbers them

function Fill.New(parent, plot)
	return Class.Object(Fill, { parent = parent, plot = plot, plain = {}, fading = {}, usedPlain = 0, usedFading = 0, of = {} })
end

function Fill:Begin() self.usedPlain, self.usedFading, self.tall = 0, 0, self.plot:GetHeight() end

local function take(self, pool, i, file)
	local parent = self.parent
	return Ground.Take(pool, i, function()
		local made = parent:CreateTexture(nil, "BORDER", nil, -1)
		made:SetTexture(file)
		return Client.Crisp(made)
	end)
end

function Fill:Put(one, token, opacity, piece, top, bottom)
	local plot, texture = self.plot, nil
	local x1, low1, high1, x2, low2, high2 = unpack(piece)
	if top then
		self.usedFading = self.usedFading + 1
		texture = take(self, self.fading, self.usedFading, (Media.Shape("fade")))
		-- the picture is whole at its upper edge and nothing at its lower one: so far down as the opacity asks
		local part = (1 - D.veils.areaEnd / opacity) / math.max(top - bottom, 1)
		local function row(y) return (top - y) * part end
		texture:SetTexCoord(0, row(high1), 0, row(low1), 1, row(high2), 1, row(low2))
	else
		self.usedPlain = self.usedPlain + 1
		texture = take(self, self.plain, self.usedPlain, Client.WHITE)
	end
	local tall = self.tall
	texture:ClearAllPoints()
	texture:SetPoint("BOTTOMLEFT", plot, "BOTTOMLEFT", x1, 0)
	texture:SetPoint("TOPRIGHT", plot, "BOTTOMLEFT", x2, tall)
	texture:SetVertexOffset(UPPER_LEFT, 0, high1 - tall)
	texture:SetVertexOffset(LOWER_LEFT, 0, low1)
	texture:SetVertexOffset(UPPER_RIGHT, 0, high2 - tall)
	texture:SetVertexOffset(LOWER_RIGHT, 0, low2)
	Theme.Tint(texture, token, opacity)
	local what = self.of[texture] or {}
	self.of[texture] = what
	what.one, what.token, what.opacity = one, token, opacity
end

function Fill:End()
	Ground.Rest(self.plain, self.usedPlain + 1)
	Ground.Rest(self.fading, self.usedFading + 1)
end

local function fade(self, pool, used, at)
	for i = 1, used do
		local what = self.of[pool[i]]
		Theme.Tint(pool[i], what.token, at(what.one) * what.opacity)
	end
end

function Fill:Fade(at)
	fade(self, self.plain, self.usedPlain, at)
	fade(self, self.fading, self.usedFading, at)
end

function Fill:Rest()
	self.usedPlain, self.usedFading = 0, 0
	self:End()
end
