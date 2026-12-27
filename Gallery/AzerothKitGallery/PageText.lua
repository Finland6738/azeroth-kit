-- Every style of text in the fonts of the kit, with the font of the game beside it, then a line for each other alphabet. A title whose
-- font lacks a sign is written in the strong text font, and the last title shows it.
local _, ns = ...
local Theme, Media, Kit = ns.Kit.Theme, ns.Kit.Media, ns.Kit
local Parts, Look, L = ns.Parts, ns.Look, ns.L

-- In the order of the table of docs/look.md.
ns.TextKinds = { "big-word", "display-large", "display", "display-medium", "display-small", "title-large", "title-medium",
	"title-small", "tab", "level-number", "body-large", "body-medium", "body-small", "label-large", "label-medium", "label-small",
	"number", "number-small", "worth-number", "bar-number" }
ns.Alphabets = { "latin", "greek", "cyrillic", "hangul", "hans", "hant", "japanese" }

local KIT_X, GAME_X = 150, 500

-- One line of a kind of text in one size: the name, the sample in the font of the kit, and in the font of the game.
local function line(content, kind, size)
	local spec = Kit.ThemeData.type[kind]
	local title = spec.capitals
	local name = Parts.label(content, "label-small", "text-3", 140)
	local said = kind
	if size == "sm" then said = kind .. " " .. size end
	name:SetText(said)
	local kit = content:CreateFontString(nil, "OVERLAY")
	Theme.Font(kit, kind, size)
	Theme.Text(kit, "text-1")
	Theme.SetText(kit, L[title and "SAMPLE_TITLE" or "SAMPLE_TEXT"])
	local game = content:CreateFontString(nil, "OVERLAY")
	Theme.Text(game, "text-2")
	return { kind = kind, size = size, font = spec.font, name = name, kit = kit, game = game, title = title }
end

local function lines(content)
	local out = {}
	for _, kind in ipairs(ns.TextKinds) do
		out[#out + 1] = line(content, kind, "md")
		if Kit.ThemeData.type[kind].sm then out[#out + 1] = line(content, kind, "sm") end
	end
	return out
end

Look.Add("texts", function(content)
	local heads = { Parts.label(content, "label-medium", "accent-text"), Parts.label(content, "label-medium", "accent-text") }
	heads[1]:SetPoint("TOPLEFT", KIT_X, -4)
	heads[1]:SetText(L["FONT_KIT"])
	heads[2]:SetPoint("TOPLEFT", GAME_X, -4)
	heads[2]:SetText(L["FONT_GAME"])
	local styles = lines(content)

	local dot = content:CreateFontString(nil, "OVERLAY")
	Theme.Font(dot, "display-medium")
	Theme.Text(dot, "text-1")
	Theme.SetText(dot, L["SAMPLE_DOT"])
	local dotSaid = Parts.label(content, "label-small", "text-3", 140)
	dotSaid:SetText(L["DOT"])

	local alphabets = {}
	for i, script in ipairs(ns.Alphabets) do
		local name = Parts.label(content, "label-small", "text-3", 140)
		name:SetText(script)
		local text = content:CreateFontString(nil, "OVERLAY")
		Theme.Text(text, "text-1")
		alphabets[i] = { script = script, name = name, text = text }
	end

	return function()
		local y = 24
		for _, one in ipairs(styles) do
			local points = Parts.points(one.kind, one.size)
			Media.SetFont(one.game, one.font, points, "", "game")
			one.game:SetText(L[one.title and "SAMPLE_TITLE_GAME" or "SAMPLE_TEXT"])
			one.name:ClearAllPoints()
			one.name:SetPoint("TOPLEFT", 0, -y - math.max(points / 2 - 6, 0))
			one.kit:ClearAllPoints()
			one.kit:SetPoint("TOPLEFT", KIT_X, -y)
			one.game:ClearAllPoints()
			one.game:SetPoint("TOPLEFT", GAME_X, -y)
			y = y + math.floor(points * 1.4) + 10
		end
		dotSaid:ClearAllPoints()
		dotSaid:SetPoint("TOPLEFT", 0, -y - 4)
		dot:ClearAllPoints()
		dot:SetPoint("TOPLEFT", KIT_X, -y)
		y = y + math.floor(Parts.points("display-medium") * 1.4) + 16
		local points = Parts.points("body-large")
		for _, one in ipairs(alphabets) do
			Media.SetAlphabetFont(one.text, one.script, points, "", Theme.Now("font"))
			one.text:SetText(L["SCRIPT_" .. one.script])
			one.name:ClearAllPoints()
			one.name:SetPoint("TOPLEFT", 0, -y - 2)
			one.text:ClearAllPoints()
			one.text:SetPoint("TOPLEFT", KIT_X, -y)
			y = y + math.floor(points * 1.4) + 10
		end
		return y + 8
	end
end)
