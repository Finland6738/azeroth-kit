-- Two things the game drew otherwise than the mock client, each made in more than one way, side by side with a letter (the step "shapes" of the
-- walk, Stops.lua): one picture of the window and the lines of the report say which way is right in the game.
--
--   A, B, C   a ground and a line with round ends, at the heights of the kit. A: as until 2026-12-29, a square of 64 cut in nine at 16 points.
--             B: the kit of now, a disc cut in nine. C: two halves of a disc and a middle, which nothing cuts (docs/client-facts.md, G13).
--   D to H    the ground of something disabled, made while the window enters. D: its opacity with its colour, written once, as it was. E: the
--             same, written again when the entry has ended. F: the opacity with a call of its own. G: as D, a plain square that is not cut.
--             H: a disabled button of the kit (G14).
--
--   Tries.Open(stage)   the window of the step
--   Tries.Lines()       what the client said of D to H, at four moments: for who develops, in English, and never on the screen
--
-- They stay out of the theme engine where the way is what is tried: the step is dark, and its look does not change while it is there.
local _, ns = ...
local Kit = ns.Kit
local Client, D, Media, Theme, Widgets = Kit.Client, Kit.ThemeData, Kit.Media, Kit.Theme, Kit.Widgets
local Parts, L = ns.Parts, ns.L

local Tries = {}
ns.Tries = Tries

local HEIGHTS = { 16, 20, 24, 32, 40 }
local WIDE, GAP, WAY = 72, 8, 176          -- a sample, between a ground and its line, from a way to the next
local BOX, BETWEEN = 88, 100               -- a disabled ground, and from one to the next
local PLACE = { x = -140, y = 20, width = 580, height = 440 }
local BEFORE = "Interface\\AddOns\\AzerothKitGallery\\before_"

-- --- the round ends ----------------------------------------------------------------------------------------------------------------------

local function sample(parent, x, y, height)
	local frame = CreateFrame("Frame", nil, parent)
	frame:SetSize(WIDE, height)
	frame:SetPoint("TOPLEFT", x, -y)
	return frame
end

local function whole(frame, file, margin, token)
	local texture = frame:CreateTexture(nil, "ARTWORK")
	texture:SetAllPoints()
	Client.Slice(texture, file, margin)
	Theme.Tint(texture, token)
end

-- One half of `file`, at the left or at the right of the frame.
local function half(frame, file, height, right, token)
	local texture = frame:CreateTexture(nil, "ARTWORK")
	Client.Slice(texture, file, 0)
	texture:SetTexCoord(right and .5 or 0, right and 1 or .5, 0, 1)
	texture:SetSize(height / 2, height)
	texture:SetPoint(right and "TOPRIGHT" or "TOPLEFT")
	Theme.Tint(texture, token)
end

-- A plain middle between two halves, `thick` points from the side `from`.
local function middle(frame, height, thick, from, token)
	local texture = Parts.rect(frame, token)
	texture:SetPoint(from .. "LEFT", height / 2, 0)
	texture:SetPoint(from .. "RIGHT", -height / 2, 0)
	texture:SetHeight(thick)
end

local WAYS = {
	{ "A", function(ground, line)
		whole(ground, BEFORE .. "fill.tga", 16, "control-active")
		whole(line, BEFORE .. "ring.tga", 16, "text-2")
	end },
	{ "B", function(ground, line, height)
		Parts.ground(ground, "button", "control-active", nil, height)
		Theme.Edge(line, "button", "text-2", 1, height)
	end },
	{ "C", function(ground, line, height)
		local ring = Media.Shape("ring", "full", height)
		for _, right in ipairs({ false, true }) do
			half(ground, Media.Path("shapes", "circle.tga"), height, right, "control-active")
			half(line, ring, height, right, "text-2")
		end
		middle(ground, height, height, "TOP", "control-active")
		middle(line, height, 1, "TOP", "text-2")
		middle(line, height, 1, "BOTTOM", "text-2")
	end },
}

local function letter(parent, x, y, text)
	local one = Parts.label(parent, "label-large", "text-1")
	one:SetPoint("TOPLEFT", x, -y)
	one:SetText(text)
end

local function ends(parent)
	local y
	for i, way in ipairs(WAYS) do
		local x = (i - 1) * WAY
		letter(parent, x, 0, way[1])
		y = 20
		for _, height in ipairs(HEIGHTS) do
			way[2](sample(parent, x, y, height), sample(parent, x + WIDE + GAP, y, height), height)
			y = y + height + GAP
		end
	end
	return y
end

-- --- the see-through grounds ---------------------------------------------------------------------------------------------------------------

local seen = {}       -- what is tried now: { name, what, frame, texture, said = the moments, over = whether the pointer came }

local function number(value) return Client.IsSecret(value) and "secret" or ("%.3f"):format(value) end

-- What the client says at this moment: the colour with its opacity, the opacity alone, and that of all that is around it.
local function note(one, moment)
	local r, g, b, a = one.texture:GetVertexColor()
	one.said[#one.said + 1] = ("%s: colour %s %s %s %s, alpha %s, around %s"):format(moment, number(r), number(g), number(b), number(a),
		number(one.texture:GetAlpha()), number(one.frame:GetEffectiveAlpha()))
end

local function withColour(texture)
	local r, g, b = Theme.Colour("text-1")
	texture:SetVertexColor(r, g, b, D.states.disabled.fillOpacity)
end

local function withCall(texture)
	local r, g, b = Theme.Colour("text-1")
	Client.Colour(texture, r, g, b, D.states.disabled.fillOpacity)
end

local GROUNDS = {
	{ "D", "with its colour, once", paint = withColour },
	{ "E", "with its colour, again after the entry", paint = withColour, again = true },
	{ "F", "with a call of its own, once", paint = withCall },
	{ "G", "with its colour, once, not cut in nine", paint = withColour, plain = true },
}

local function add(name, what, frame, texture)
	local one = { name = name, what = what, frame = frame, texture = texture, said = {} }
	seen[#seen + 1] = one
	note(one, "made")
	return one
end

local function came(one)
	if one.over then return end
	one.over = true
	note(one, "pointer")
end

local function grounds(parent, y)
	local height = Theme.Size("control", "md").height
	for i, way in ipairs(GROUNDS) do
		local x = (i - 1) * BETWEEN
		letter(parent, x, y, way[1])
		local frame = CreateFrame("Frame", nil, parent)
		frame:SetSize(BOX, height)
		frame:SetPoint("TOPLEFT", x, -y - 20)
		frame:EnableMouse(true)
		local texture = frame:CreateTexture(nil, "BACKGROUND")
		texture:SetAllPoints()
		if way.plain then Client.Slice(texture, Client.WHITE, 0) else Client.Slice(texture, Media.Shape("fill", "full", height)) end
		way.paint(texture)
		local one = add(way[1], way[2], frame, texture)
		one.again = way.again and way.paint
		frame:SetScript("OnEnter", function()
			came(one)
			way.paint(texture)   -- what put the button right
		end)
	end
end

function Tries.Open(stage)
	seen = {}
	local window = stage.Window({ title = L["TOUR_WINDOW"], minWidth = 420, minHeight = 300 }, PLACE)
	local content = window:Content()
	-- new things each time: how they are made while the window enters is what is tried
	local all = CreateFrame("Frame", nil, content)
	all:SetAllPoints()
	stage.Later(function()
		all:Hide()
		all:ClearAllPoints()
		all:SetParent(UIParent)
	end)
	local y = ends(all) + GAP
	grounds(all, y)
	local x = #GROUNDS * BETWEEN
	letter(all, x, y, "H")
	local button = stage.Make("Button", all, { text = L["DATA_SEND"], disabled = true })
	button:SetPoint("TOPLEFT", x, -y - 20)
	local ours = add("H", "a disabled button of the kit", button, button.kit.parts.ground)
	button:HookScript("OnEnter", function()
		if ours == seen[#seen] then came(ours) end   -- the kit uses its button again, and the hook stays
	end)

	local now, entry = seen, D.motion.seconds.slow
	local function tell(moment)
		if seen ~= now then return end
		for _, one in ipairs(now) do note(one, moment) end
	end
	Client.NextFrame(function() tell("a frame later") end)
	Client.After(entry + .1, function()
		for _, one in ipairs(now) do
			if one.again then one.again(one.texture) end
		end
	end)
	Client.After(entry + .3, function() tell("entry ended") end)
end

function Tries.Lines()
	local out = { ("a point is %.4f pixels, scale %.4f"):format(1 / Client.Pixel(), UIParent:GetEffectiveScale()) }
	for _, one in ipairs(seen) do
		out[#out + 1] = ("ground %s, %s: %s%s"):format(one.name, one.what, table.concat(one.said, "; "), one.over and "" or "; the pointer never came")
	end
	return out
end
