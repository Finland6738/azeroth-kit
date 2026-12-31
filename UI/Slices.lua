-- How a slice of a ring or of a pie is painted, for the round charts and the half ring of a goal: pieces whose four corners are moved
-- (SetVertexOffset, G15 of docs/client-facts.md) over the picture of a quarter of a ring. Lua 5.1. GPL-3.0. Written for the kit. It is a part a
-- component holds. This file alone knows how a slice is drawn: another way would take its place here, with the same calls. After Theme.lua.
--
--   local slices = Kit.Slices.New(sheet, layer, sublevel)   once: the pieces are made on `sheet`, a square frame whose middle is the centre of
--                                                    the ring (RoundSheet.lua)
--   slices:Begin(side)                               at each drawing, before the first Put; `side`: that of the sheet
--   slices:Put(one, token, opacity, radius, hole, from, to, whole)
--                                                    the slice of `one` between two angles, from the top and clockwise, in radians. `hole`: that
--                                                    of a picture there is, in hundredths of the radius (Slices.Hole). `whole`: all the way
--                                                    round, with no sides: the angles are not looked at
--   slices:Flat(one, token, opacity, x1, y1, x2, y2) a triangle from the centre to two points, clockwise, for what a radar fills
--   slices:End()                                     those of before that were not put again are taken away
--   slices:Fade(at)                                  the opacity of each: at(one), a part of its own
--   slices:Rest()                                    all of it away
--   Kit.Slices.Hole(part)                            of the pictures there are, the hole nearest to that part of the radius
--   Kit.Slices.GAP                                   the points of what is behind between two slices that touch
--
-- The round edges are those of the picture, smooth at every scale, and nothing is painted over what is behind: the hole and the gap are empty.
-- A slice is two halves, each the other in a mirror, that meet on its middle line. Each has the soft side of the picture on its edge, half a gap
-- inside it, and goes on in pieces of at most an eighth of a turn. Two pieces that touch share two corners, by the same numbers. The place in
-- the picture follows the place on the screen by the same rule in all four corners, so the picture is never bent, whichever way the client cuts
-- the piece in two triangles. Whether the game shows a line where two pieces meet is not measured (G16, G17).
local _, ns = ...
local Kit = ns.Kit
local Class, Client, Media, Theme = Kit.Class, Kit.Client, Kit.Media, Kit.Theme
local PICTURE = Kit.MediaData.slices

local Slices = Class.New("Slices")
Kit.Slices = Slices

local UPPER_LEFT, LOWER_LEFT, UPPER_RIGHT, LOWER_RIGHT = 1, 2, 3, 4   -- the corners, as Constants.lua of the client numbers them
local GAP = 2
local EIGHTH = math.pi / 4
-- the most a half is moved from its side, and how far past the round edges a piece goes, of the radius: the picture has room for no more
local MOST, PAST = .05, .0125
local sin, cos = math.sin, math.cos
Slices.GAP = GAP

function Slices.New(sheet, layer, sublevel)
	return Class.Object(Slices, { sheet = sheet, layer = layer or "ARTWORK", sublevel = sublevel or 0, pieces = {}, files = {}, used = 0,
		of = {}, half = 0 })
end

function Slices.Hole(part)
	local best, far
	for _, hole in ipairs(PICTURE.holes) do
		local away = math.abs(hole / 100 - part)
		if not best or away < far then best, far = hole, away end
	end
	return best
end

function Slices:Begin(side) self.used, self.half = 0, side / 2 end

local function take(self, file, one, token, opacity)
	self.used = self.used + 1
	local i = self.used
	local texture = self.pieces[i]
	if not texture then
		texture = self.sheet:CreateTexture(nil, self.layer, nil, self.sublevel)
		texture:SetAllPoints(self.sheet)
		self.pieces[i], self.of[i] = Client.Crisp(texture), {}
	end
	if self.files[i] ~= file then
		texture:SetTexture(file)
		self.files[i] = file
	end
	Theme.Tint(texture, token, opacity)
	texture:Show()
	local what = self.of[i]
	what.one, what.token, what.opacity = one, token, opacity
	return texture
end

-- Moves the corners to four points { x, y } from the centre: the two outer ones and the two inner ones, clockwise.
local function place(self, texture, x1, y1, x2, y2, x3, y3, x4, y4)
	local half = self.half
	texture:SetVertexOffset(UPPER_LEFT, x1 + half, y1 - half)
	texture:SetVertexOffset(UPPER_RIGHT, x2 - half, y2 - half)
	texture:SetVertexOffset(LOWER_RIGHT, x3 - half, y3 + half)
	texture:SetVertexOffset(LOWER_LEFT, x4 + half, y4 + half)
end

-- Where in the picture a point is. `at` is its angle from the side of the half and `far` its distance from the centre, `inset` how far the
-- picture is moved from the side, `turn` by how much it is turned: all of a piece have the same.
local function inPicture(at, far, radius, inset, turn)
	local x, y = far * cos(at), far * sin(at) - inset
	local c, s = cos(turn), sin(turn)
	local scale = PICTURE.radius / radius
	return (PICTURE.centre + (x * c + y * s) * scale) / PICTURE.side, 1 - (PICTURE.centre + (y * c - x * s) * scale) / PICTURE.side
end

-- One piece between two angles of a half, `a` before `b`, from the side at `edge`; `way` is 1 for the half that goes clockwise from its side.
local function piece(self, file, one, token, opacity, radius, hole, edge, way, a, b, inset, turn)
	local past = math.min(radius * PAST, 1)
	local outer = (radius + inset + past) / cos((b - a) / 2)
	local inner = hole > 0 and radius * hole / 100 - inset - past or 0
	if way < 0 then a, b = b, a end   -- the corners go clockwise on the screen in both halves
	local texture = take(self, file, one, token, opacity)
	local first, second = edge + way * a, edge + way * b
	place(self, texture, outer * sin(first), outer * cos(first), outer * sin(second), outer * cos(second),
		inner * sin(second), inner * cos(second), inner * sin(first), inner * cos(first))
	local u1, v1 = inPicture(a, outer, radius, inset, turn)
	local u2, v2 = inPicture(b, outer, radius, inset, turn)
	local u3, v3 = inPicture(b, inner, radius, inset, turn)
	local u4, v4 = inPicture(a, inner, radius, inset, turn)
	texture:SetTexCoord(u1, v1, u4, v4, u2, v2, u3, v3)   -- upper left, lower left, upper right, lower right
end

function Slices:Put(one, token, opacity, radius, hole, from, to, whole)
	local file = (Media.Shape("slice_" .. hole))
	if whole then
		for i = 0, 7 do piece(self, file, one, token, opacity, radius, hole, 0, 1, i * EIGHTH, (i + 1) * EIGHTH, 0, (i - 1) * EIGHTH) end
		return
	end
	local half, inset = (to - from) / 2, math.min(GAP / 2, radius * MOST)
	local n = math.max(math.ceil(half / EIGHTH - 1e-9), 1)
	local step = half / n
	for side = 1, 2 do
		for i = 0, n - 1 do
			-- the first has the side of the picture; the others the part that is far from it, turned under them
			local turn = i == 0 and 0 or (i + .5) * step - 1.5 * EIGHTH
			piece(self, file, one, token, opacity, radius, hole, side == 1 and from or to, side == 1 and 1 or -1, i * step, (i + 1) * step, inset, turn)
		end
	end
end

function Slices:Flat(one, token, opacity, x1, y1, x2, y2)
	local texture = take(self, Client.WHITE, one, token, opacity)
	texture:SetTexCoord(0, 1, 0, 1)
	place(self, texture, x1, y1, x2, y2, 0, 0, 0, 0)
end

function Slices:End()
	for i = self.used + 1, #self.pieces do self.pieces[i]:Hide() end
end

function Slices:Fade(at)
	for i = 1, self.used do
		local what = self.of[i]
		Theme.Tint(self.pieces[i], what.token, at(what.one) * what.opacity)
	end
end

function Slices:Rest()
	self.used = 0
	self:End()
end
