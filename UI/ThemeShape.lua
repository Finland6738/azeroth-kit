-- The theme engine, second part: corners, edges, icons, glow and lines of real pixels. After Theme.lua. Lua 5.1. GPL-3.0.
--
-- A theme may change the radius of any kind of thing (`shape`), so a shape is remembered like a colour and is drawn again at a change.
-- A line is so many real pixels of the screen at every scale: it is measured again when the scale of the interface, the screen or the
-- setting *scale* changes. A window that gives itself another scale for a reason of its own calls Theme.Measure.
--
-- The outline of four lines and its reason come from UI/Theme.lua of Azeroth Accord, the lines measured again from Azeroth Unspoken; same
-- owner, GPL-3.0.
local _, ns = ...
local Kit = ns.Kit
local D, Client, Media, Class, Painter, Theme = Kit.ThemeData, Kit.Client, Kit.Media, Kit.Class, Kit.Painter, Kit.Theme
local inside = Theme.inside
local now, may = inside.now, inside.may

-- --- corners ----------------------------------------------------------------------------------------------------------------

-- The radius of a kind of thing (ThemeData.radius) in points. One that is "full" is half of `height`.
function Theme.Radius(kind, height)
	if D.radius[kind] == nil then error("no shape for a kind of thing named " .. tostring(kind), 2) end
	local radius = may("shape", kind)
	if radius ~= "full" then return radius end
	if not height then error(tostring(kind) .. " is round: its height is needed", 2) end
	return height / 2
end

-- The same as Media.Shape wants it: what is round has files of its own.
local function radiusFor(kind, height)
	local radius = Theme.Radius(kind, height)
	return may("shape", kind) == "full" and "full" or radius
end

local shapes = Painter.New()

-- What Media.Shape draws: a fill, a ring of one or two points, a shadow, a glow, a circle.
local pieces = {}
local function pieceOf(drawing)
	local piece = pieces[drawing]
	if not piece then
		piece = {
			mix = function(style)
				local radius
				if style.what ~= "" then
					radius = radiusFor(style.what, style.how ~= 0 and style.how or nil)
				elseif Kit.MediaData.nine[drawing] then
					error("a " .. drawing .. " needs a kind of thing", 0)
				end
				local file, margin = Media.Shape(drawing, radius, style.how)
				style.file, style.margin = file or Client.WHITE, margin   -- a radius of 0 has no file: a plain square
			end,
			put = function(texture, style) Client.Slice(texture, style.file, style.margin) end,
			leave = Client.Whole,
		}
		pieces[drawing] = piece
	end
	return piece
end

-- Gives a texture the shape of a kind of thing: `drawing` is "fill", "ring" or "ring2", with its `kind` and, for a round one, its
-- `height`; or "circle", "shadow", "glow_s" or "glow_l", alone. The colour is a call apart: Theme.Tint. The first shape of a texture is
-- shown whole, whatever piece of a picture was there; who wants a piece of it says so after.
function Theme.Shape(texture, drawing, kind, height)
	local first = shapes.of[texture] == nil
	shapes:Set(texture, pieceOf(drawing), kind or "", height or 0)
	return first and Client.Uncropped(texture) or texture
end

-- A shape of the points of a line (D.marks) in the colour of `token`: a picture of the kit, or a plain square. Gives how wide it is.
function Theme.Mark(texture, shape, token, opacity)
	local mark = D.marks[shape] or error("no shape of a point named " .. tostring(shape), 2)
	if mark.file then
		Theme.Shape(texture, mark.file)
		Theme.Tint(texture, token, opacity)
	else
		Theme.Fill(texture, token, opacity)
	end
	return mark.side
end

-- --- icons ------------------------------------------------------------------------------------------------------------------

local icons = Painter.New()

-- The sheet an icon is taken from follows its size in pixels of the screen, so it is chosen again when a pixel changes (Theme.Measure).
local ICON = {
	mix = function() end,
	put = function(texture, style)
		local points, form = style.how.points, style.how.form
		local file, left, right, top, bottom = Media.Icon(style.what, form, points / Client.Pixel(texture:GetParent()))
		texture:SetTexture(file)
		texture:SetTexCoord(left, right, top, bottom)
		texture:SetSize(points, points)
	end,
	leave = function(texture) texture:SetTexCoord(0, 1, 0, 1) end,
}
local drawings = {}   -- "points form" -> { points, form }: the styles are found by it

-- Puts an icon of the kit on a texture, `points` wide and high; `form` true for the filled one, "under" for the larger shape beneath it
-- (Media.Icon). The colour is a call apart: Theme.Tint.
function Theme.Icon(texture, name, points, form)
	Theme.Now("scale")   -- the scale is followed from now on
	local key = points .. " " .. tostring(form or false)
	drawings[key] = drawings[key] or { points = points, form = form }
	return icons:Set(texture, ICON, name, drawings[key])
end

-- --- glow -------------------------------------------------------------------------------------------------------------------

local glows, letters = Painter.New(), Painter.New()

-- `how` is whether somebody wants it seen: with the effects off it is hidden all the same.
local GLOW = {
	mix = function(style)
		style.mode, style.shown = Theme.IsDark() and "ADD" or "BLEND", style.how and now.effects
	end,
	put = function(texture, style)
		texture:SetBlendMode(style.mode)
		texture:SetShown(style.shown)
	end,
}

-- A soft glow behind the things of `parent`, in the colour of a token ("accent" when it is not said): light added to a dark theme, a soft
-- shadow in a light one. `drawing` is "glow_s" or "glow_l". Who calls places it. At most one in a view, none in a compact window.
function Theme.Glow(parent, drawing, token)
	local texture = parent:CreateTexture(nil, "BACKGROUND")
	Theme.Shape(texture, drawing)
	Theme.Tint(texture, token or "accent", D.glow.behind)
	return glows:Set(texture, GLOW, "", true)
end

-- Shows or hides a glow. Its own Show would show it also with the effects off.
function Theme.ShowGlow(texture, shown) glows:Set(texture, GLOW, "", shown and true or false) end

local LETTERS = {
	mix = function(style)
		style.r, style.g, style.b = Theme.Colour(style.what)
		style.on = Theme.IsDark() and now.effects
	end,
	put = function(fontString, style)
		fontString:SetShadowColor(style.r, style.g, style.b, style.on and D.glow.letters or 0)
		fontString:SetShadowOffset(0, style.on and -1 or 0)
	end,
	leave = function(fontString)
		fontString:SetShadowColor(0, 0, 0, 0)
		fontString:SetShadowOffset(0, 0)
	end,
}
inside.letters = letters

-- A glow around the letters of the one title of a view; `token` false takes it away.
function Theme.TextGlow(fontString, token)
	if token == false then return letters:Forget(fontString) end
	return letters:Set(fontString, LETTERS, token or "accent", true)
end

-- The soft shadow under what is over the page: a window, a dialog, a tooltip, a toast, a side panel (docs/look.md, "Shapes"). A texture of
-- `parent`, under its ground; the picture is wider than the thing, and more below than above, as the approved page draws it.
function Theme.Shadow(parent)
	local texture = parent:CreateTexture(nil, "BACKGROUND", nil, -8)
	texture:SetPoint("TOPLEFT", parent, "TOPLEFT", -24, 16)
	texture:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", 24, -32)
	Theme.Shape(texture, "shadow")
	Theme.Tint(texture, "scrim")
	return texture
end

-- --- lines of real pixels ----------------------------------------------------------------------------------------------------

local flat, upright = setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" })   -- texture -> its real pixels

-- Makes a texture a line, `pixels` real pixels thick (1 when it is not said), lying or upright. Who calls anchors its two ends.
function Theme.Line(texture, pixels, isUpright)
	pixels = pixels or D.line.edge
	Theme.Now("scale")   -- a line asks nothing of the look, but the scale is followed from now on
	flat[texture], upright[texture] = not isUpright and pixels or nil, isUpright and pixels or nil
	Client.Crisp(texture)
	local thick = pixels * Client.Pixel(texture:GetParent())
	if isUpright then texture:SetWidth(thick) else texture:SetHeight(thick) end
	return texture
end

-- The edge of a thing: a frame over it that draws its border and nothing else. With square corners it is four lines of real pixels: a
-- drawn ring would fall between two pixels at some scales, one side sharp and another half gone. With round corners it is a drawn ring, of
-- 1 or 2 points. A theme that changes the shape changes one into the other.
local Edge = Class.New("Edge")
local edges = setmetatable({}, { __mode = "k" })

local function sides(edge)
	local kit = edge.kit
	if kit.sides then return kit.sides end
	kit.sides = {}
	for i = 1, 4 do
		local side = edge:CreateTexture(nil, "BORDER")
		Client.Slice(side, Client.WHITE, 0)
		if kit.r then Client.Colour(side, kit.r, kit.g, kit.b, kit.a) end
		kit.sides[i] = side
	end
	return kit.sides
end

-- Places the four lines, if the size of a pixel changed. The upright ones stop at the others: a colour that lets see through is not laid
-- twice at a corner.
function Edge:Measure()
	local kit = self.kit
	if kit.radius ~= 0 then return end
	local thick = kit.pixels * Client.Pixel(self)
	if thick == kit.thick then return end
	kit.thick = thick
	local top, bottom, left, right = unpack(sides(self))
	for _, side in ipairs(kit.sides) do side:ClearAllPoints() end
	top:SetPoint("TOPLEFT")
	top:SetPoint("TOPRIGHT")
	top:SetHeight(thick)
	bottom:SetPoint("BOTTOMLEFT")
	bottom:SetPoint("BOTTOMRIGHT")
	bottom:SetHeight(thick)
	left:SetPoint("TOPLEFT", 0, -thick)
	left:SetPoint("BOTTOMLEFT", 0, thick)
	left:SetWidth(thick)
	right:SetPoint("TOPRIGHT", 0, -thick)
	right:SetPoint("BOTTOMRIGHT", 0, thick)
	right:SetWidth(thick)
end

-- Chooses between the lines and the ring, for the radius of now.
function Edge:Reshape()
	local kit = self.kit
	kit.radius = radiusFor(kit.kind, kit.height)
	local round = kit.radius ~= 0
	if round then
		if not kit.ring then
			kit.ring = self:CreateTexture(nil, "BORDER")
			kit.ring:SetAllPoints()
			if kit.r then Client.Colour(kit.ring, kit.r, kit.g, kit.b, kit.a) end
		end
		Client.Slice(kit.ring, Media.Shape(kit.pixels > 1 and "ring2" or "ring", kit.radius, kit.height))
	else
		self:Measure()
	end
	if kit.ring then kit.ring:SetShown(round) end
	for _, side in ipairs(kit.sides or {}) do side:SetShown(not round) end
end

-- How many pixels wide: 2 for an error or a chosen thing.
function Edge:SetPixels(pixels)
	if self.kit.pixels == pixels then return end
	self.kit.pixels = pixels
	self:Reshape()
end

-- The kind of thing it is on, for one that changes shape with its variant.
function Edge:SetKind(kind)
	if self.kit.kind == kind then return end
	self.kit.kind = kind
	self:Reshape()
end

-- The height of a round thing that changed size.
function Edge:SetRound(height)
	if self.kit.height == height then return end
	self.kit.height = height
	self:Reshape()
end

-- What Theme.Tint calls: an edge is painted like a texture. The opacity is that of its lines, never of the frame.
function Edge:SetVertexColor(r, g, b, a)
	local kit = self.kit
	kit.r, kit.g, kit.b, kit.a = r, g, b, a
	if kit.ring then Client.Colour(kit.ring, r, g, b, a) end
	for _, side in ipairs(kit.sides or {}) do Client.Colour(side, r, g, b, a) end
end

-- An edge on `parent`, as large as it: who calls may place it elsewhere. `kind` is a kind of thing (ThemeData.radius), `token` its colour
-- ("border" when it is not said), `pixels` its width, `height` that of a round thing. Change its colour with Theme.Tint.
function Theme.Edge(parent, kind, token, pixels, height)
	local edge = Class.Put(CreateFrame("Frame", nil, parent), Edge)
	edge.kit.kind, edge.kit.pixels, edge.kit.height = kind, pixels or D.line.edge, height
	edge:SetAllPoints(parent)
	edge:Reshape()
	edge:SetScript("OnShow", Edge.Measure)   -- the scale may have changed while its window was away
	edges[edge] = true
	return Theme.Tint(edge, token or "border")
end

-- Measures every line again: the size of a pixel changed.
function Theme.Measure()
	for texture, pixels in pairs(flat) do texture:SetHeight(pixels * Client.Pixel(texture:GetParent())) end
	for texture, pixels in pairs(upright) do texture:SetWidth(pixels * Client.Pixel(texture:GetParent())) end
	for edge in pairs(edges) do edge:Measure() end
	icons:Again()
end

-- --- when something changes --------------------------------------------------------------------------------------------------

function inside.unshape(object)
	shapes:Forget(object)
	icons:Forget(object)
	glows:Forget(object)
end

function inside.reshape(object)
	if shapes.of[object] then Client.Uncropped(object) end
	shapes:Put(object)
	icons:Put(object)
	glows:Put(object)
end

inside.parts[#inside.parts + 1] = function(changed)
	if inside.differs("shape") then
		shapes:Again()
		for edge in pairs(edges) do Client.Call(edge.Reshape, edge) end
	end
	if changed.theme or changed.effects then glows:Again() end
end

function inside.follow()
	Client.Listen("UI_SCALE_CHANGED", Theme, Theme.Measure)
	Client.Listen("DISPLAY_SIZE_CHANGED", Theme, Theme.Measure)
end
