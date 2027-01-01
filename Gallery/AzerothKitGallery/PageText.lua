-- Every style of text in the fonts of the kit, with the font of the game beside it, then a line for each other alphabet. A title whose
-- font lacks a sign is written in the strong text font, and the last title shows it. At the end, the fonts that take the place of the
-- kit's (the readable one, the one of narrow tables), each beside the usual one. Between them, names of players in each alphabet, which
-- take their font by themselves, and a list of them: its rows are used again for other names while it is scrolled.
local _, ns = ...
local Theme, Media, Kit = ns.Kit.Theme, ns.Kit.Media, ns.Kit
local Parts, Look, L = ns.Parts, ns.Look, ns.L

-- In the order of the table of docs/look.md.
ns.TextKinds = { "big-word", "display-large", "display", "display-medium", "display-small", "title-large", "title-medium",
	"title-small", "tab", "level-number", "body-large", "body-medium", "body-small", "label-large", "label-medium", "label-small",
	"number", "number-small", "worth-number", "bar-number", "unit-name", "unit-level" }
-- Of the players of the sample, invented: a name for each, L["NAME_<alphabet>"].
ns.Named = { "plain", "latin", "vietnamese", "greek", "cyrillic", "hangul", "hans", "hant", "japanese", "kanji" }
ns.Alphabets = { "latin", "greek", "cyrillic", "hangul", "hans", "hant", "japanese" }

local KIT_X, GAME_X = 150, 500

-- The fonts that take another's place: the table of ThemeData, the words over its lines, and { font, kind of text for its size }.
local OTHERS = {
	{ field = "readableFonts", words = "FONT_READABLE", lines = { { "text", "body-medium" }, { "text-medium", "label-large" },
		{ "text-strong", "title-small" }, { "title", "display-medium" } } },
	{ field = "narrowFonts", words = "FONT_NARROW", lines = { { "text", "body-medium" }, { "text-medium", "label-large" },
		{ "number", "number-small" }, { "number-medium", "number" } } },
}

local function sample(font)
	if font == "title" then return L["SAMPLE_TITLE_GAME"] end
	return L[font:find("number", 1, true) and "SAMPLE_NUMBERS" or "SAMPLE_TEXT"]
end

-- The lines of one of OTHERS; what it gives places them from `y` down and says where they end.
local function others(content, group)
	local heads = { Parts.label(content, "label-medium", "accent-text"), Parts.label(content, "label-medium", "accent-text") }
	heads[1]:SetText(L[group.words])
	heads[2]:SetText(L["FONT_KIT"])
	local out = {}
	for i, one in ipairs(group.lines) do
		local font, kind = one[1], one[2]
		local name = Parts.label(content, "label-small", "text-3", 140)
		name:SetText(font)
		local other, usual = content:CreateFontString(nil, "OVERLAY"), content:CreateFontString(nil, "OVERLAY")
		Theme.Text(other, "text-1")
		Theme.Text(usual, "text-2")
		out[i] = { kind = kind, name = name, other = other, usual = usual, font = font }
	end
	return function(y)
		for i, head in ipairs(heads) do
			head:ClearAllPoints()
			head:SetPoint("TOPLEFT", i == 1 and KIT_X or GAME_X, -y)
		end
		y = y + 20
		for _, one in ipairs(out) do
			local points = Parts.points(one.kind)
			Media.SetFont(one.other, Kit.ThemeData[group.field][one.font], points, "", "kit")
			Media.SetFont(one.usual, one.font, points, "", "kit")
			one.other:SetText(sample(one.font))
			one.usual:SetText(sample(one.font))
			one.name:ClearAllPoints()
			one.name:SetPoint("TOPLEFT", 0, -y - 2)
			one.other:ClearAllPoints()
			one.other:SetPoint("TOPLEFT", KIT_X, -y)
			one.usual:ClearAllPoints()
			one.usual:SetPoint("TOPLEFT", GAME_X, -y)
			y = y + math.floor(points * 1.4) + 10
		end
		return y + 8
	end
end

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

-- The names, each as a text, as a title, as on the bar of a unit and in the middle of other words; then the list. What it gives places them
-- from `y` down and says where they end.
local function names(content)
	local head = Parts.label(content, "label-medium", "accent-text")
	head:SetText(L["NAMES"])
	local out, rows = {}, {}
	for i, who in ipairs(ns.Named) do
		local said = L["NAME_" .. who]
		local one = { Parts.label(content, "label-small", "text-3", 140) }
		one[1]:SetText(who)
		for k, kind in ipairs({ "body-medium", "display-small", "unit-name" }) do
			one[k + 1] = Parts.label(content, kind, "text-1")
			Theme.SetText(one[k + 1], k == 3 and L["NAME_IN_WORDS"]:format(said) or said)
		end
		out[i] = one
	end
	for i = 1, 40 do
		local said = L["NAME_" .. ns.Named[(i * 3) % #ns.Named + 1]]
		rows[i] = { text = said, note = L["NAME_IN_WORDS"]:format(said), badge = i }
	end
	local list = Kit.Widgets.List(content, { rows = rows, width = 320, visibleRows = 4 })
	return function(y)
		head:ClearAllPoints()
		head:SetPoint("TOPLEFT", KIT_X, -y)
		y = y + 20
		local high = math.floor(Parts.points("display-small") * 1.45) + 8
		for _, one in ipairs(out) do
			for k, text in ipairs(one) do
				text:ClearAllPoints()
				text:SetPoint("TOPLEFT", ({ 0, KIT_X, 300, GAME_X })[k], -y)
			end
			y = y + high
		end
		list:ClearAllPoints()
		list:SetPoint("TOPLEFT", KIT_X, -y - 4)
		return y + list:GetHeight() + 20
	end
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
	local players = names(content)
	local swapped = {}
	for i, group in ipairs(OTHERS) do swapped[i] = others(content, group) end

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
		y = players(y + 8)
		for _, place in ipairs(swapped) do y = place(y) end
		return y
	end
end)
