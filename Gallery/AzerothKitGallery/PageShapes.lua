-- The shapes and the radii with the kinds of thing that have them, the edges and lines of real pixels, the shadow, the glows, the circle
-- and the gradients.
local _, ns = ...
local Theme, Kit = ns.Kit.Theme, ns.Kit
local Parts, Look, L = ns.Parts, ns.Look, ns.L

-- The kinds of thing with each radius, in the order of the radii.
local function byRadius()
	local out = {}
	for _, radius in ipairs(Kit.ThemeData.radii) do
		local kinds = {}
		for kind, one in pairs(Kit.ThemeData.radius) do
			if one == radius then kinds[#kinds + 1] = kind end
		end
		table.sort(kinds)
		out[#out + 1] = { radius = radius, kinds = kinds }
	end
	return out
end

local function box(content, x, y, width, height)
	local frame = CreateFrame("Frame", nil, content)
	frame:SetSize(width, height)
	frame:SetPoint("TOPLEFT", x, -y)
	return frame
end

local function said(content, x, y, key, width)
	local text = Parts.label(content, "label-small", "text-3", width)
	text:SetPoint("TOPLEFT", x, -y)
	text:SetText(key)
	return text
end

local function radii(content, y)
	for i, one in ipairs(byRadius()) do
		local x, top = (i - 1) % 4 * 192, y + math.floor((i - 1) / 4) * 120
		local frame = box(content, x, top, 100, 48)
		local kind = one.kinds[1]
		if kind then
			Parts.ground(frame, kind, "surface-3", "outline", one.radius == "full" and 48 or nil)
		end
		said(content, x, top + 54, L["RADIUS"]:format(tostring(one.radius)), 170)
		said(content, x, top + 68, table.concat(one.kinds, ", "), 170)
	end
	return y + 240
end

local function edges(content, y)
	said(content, 0, y, L["EDGES"], 700)
	local ways = { { "field", 1 }, { "field", 2 }, { "card", 1 }, { "card", 2 }, { "button", 1 }, { "button", 2 } }
	for i, way in ipairs(ways) do
		local x = (i - 1) * 128
		local frame = box(content, x, y + 20, 100, 40)
		Theme.Edge(frame, way[1], "outline", way[2], way[1] == "button" and 40 or nil)
		said(content, x, y + 66, way[1] .. " " .. way[2], 100)
	end
	local thin, thick = Parts.rect(content, "border-strong"), Parts.rect(content, "border-strong")
	thin:SetPoint("TOPLEFT", 0, -y - 92)
	thin:SetWidth(360)
	Theme.Line(thin, 1)
	thick:SetPoint("TOPLEFT", 0, -y - 102)
	thick:SetWidth(360)
	Theme.Line(thick, 2)
	for i = 0, 5 do
		local upright = Parts.rect(content, "border-strong")
		upright:SetPoint("TOPLEFT", 400 + i * 10, -y - 84)
		upright:SetHeight(32)
		Theme.Line(upright, 1, true)
	end
	return y + 140
end

local function effects(content, y)
	said(content, 0, y, L["SHADOW_GLOW"], 700)
	local under = box(content, 30, y + 40, 130, 60)
	local shadow = under:CreateTexture(nil, "BACKGROUND", nil, -8)
	shadow:SetPoint("TOPLEFT", -24, 16)
	shadow:SetPoint("BOTTOMRIGHT", 24, -32)
	Theme.Shape(shadow, "shadow")
	Theme.Tint(shadow, "scrim")
	local window = box(content, 30, y + 40, 130, 60)
	window:SetFrameLevel(under:GetFrameLevel() + 2)
	Parts.ground(window, "window", "surface-1", "border")
	for i, drawing in ipairs({ "glow_s", "glow_l" }) do
		local holder = box(content, 200 + (i - 1) * 190, y + 40, 130, 60)
		local glow = Theme.Glow(holder, drawing)
		glow:SetPoint("TOPLEFT", -28, 28)
		glow:SetPoint("BOTTOMRIGHT", 28, -28)
		local front = box(content, 200 + (i - 1) * 190 + 20, y + 52, 90, 36)
		front:SetFrameLevel(holder:GetFrameLevel() + 2)
		Parts.ground(front, "button", "accent", nil, 36)
		said(content, 200 + (i - 1) * 190, y + 112, drawing, 130)
	end
	local circle = box(content, 600, y + 40, 60, 60):CreateTexture(nil, "ARTWORK")
	circle:SetAllPoints()
	Theme.Shape(circle, "circle")
	Theme.Tint(circle, "accent")
	return y + 140
end

local function gradients(content, y)
	said(content, 0, y, L["GRADIENTS"], 700)
	for i, pair in ipairs({ { "grad-1", "grad-2" }, { "grad-3", "grad-4" } }) do
		local bar = content:CreateTexture(nil, "ARTWORK")
		bar:SetPoint("TOPLEFT", 0, -y - 20 - (i - 1) * 26)
		bar:SetSize(360, 20)
		Theme.Fill(bar, pair[1])
		Theme.Gradient(bar, pair[1], pair[2])
		said(content, 372, y + 24 + (i - 1) * 26, pair[1] .. " > " .. pair[2], 200)
	end
	local title = content:CreateFontString(nil, "OVERLAY")
	title:SetPoint("TOPLEFT", 0, -y - 82)
	Theme.Font(title, "display")
	Theme.Text(title, "text-1")
	Theme.SetText(title, L["SAMPLE_TITLE"])
	Theme.TextGlow(title)
	return y + 130
end

Look.Add("shapes", function(content)
	local y = gradients(content, effects(content, edges(content, radii(content, 8))))
	return function() return y end
end)
