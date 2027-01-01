-- The font follows the letters of a text (K3.35): UI/Letters.lua, and the part of UI/ThemeText.lua that asks it, on the mock client. That the
-- table says what the fonts draw is in test_media.py, which reads the files. The names are invented.
local KIT = "Interface\\AddOns\\ExampleAddon\\Libs\\AzerothKit\\"
local OTHERS = "Interface\\AddOns\\ExampleAddon\\Libs\\AzerothKitAlphabets"
local GAME = "Fonts\\FRIZQT__.TTF"
local OUTFIT = KIT .. "Media\\Fonts\\Outfit-Regular.ttf"
local function noto(name) return OTHERS .. "\\NotoSans" .. name .. "-Regular.ttf" end

local Kit, W, Theme, Letters, choose, prefixes = nil, nil, nil, nil, nil, 0

-- The kit in an addon. `how`: saved, the choices of the player; without, the alphabets are left out of the addon; locale, of the client.
local function load(how)
	how = how or {}
	local saved = how.saved or {}
	prefixes = prefixes + 1
	if how.locale then
		Mock.Use("client")
		Mock.Client({ locale = how.locale })
	end
	local ns = { KitSettings = { name = "Example Addon", prefix = "ExampleLetters" .. prefixes, path = KIT, style = how.style,
		alphabets = not how.without and OTHERS or nil, get = function(key) return saved[key] end,
		set = function(key, value) saved[key] = value end, watch = function() end, text = function() end } }
	Mock.LoadList("Kit.xml", "ExampleAddon", ns)
	for _, family in ipairs({ "Base", "Actions", "Inputs", "Choices/Range", "Feedback/Chip", "Choices", "Navigation", "Feedback", "Content",
		"Data", "Game" }) do
		local folder = family:match("^[^/]+")
		Mock.LoadFamily("UI/" .. folder .. "/" .. (family:match("/(.+)$") or folder) .. ".xml", "ExampleAddon", ns)
	end
	Kit = ns.Kit
	W, Theme, Letters, choose = Kit.Widgets, Kit.Theme, Kit.Letters, function(key, value) Kit.Settings.Set(key, value) end
end

local function made(kind, size, inTable) return Theme.Font(UIParent:CreateFontString(), kind or "body-medium", size, inTable) end
local function file(text) return (text:GetFont()) end
local function points(text) return (select(2, text:GetFont())) end
local function put(widget)
	widget:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 10, -10)
	return widget
end

-- Every text under `frame`, hidden ones too, that says `words`.
local function saying(frame, words, out)
	out = out or {}
	for _, region in ipairs({ frame:GetRegions() }) do
		if region:GetObjectType() == "FontString" then
			local said = region:GetText()
			if not issecretvalue(said) and said == words then out[#out + 1] = region end
		end
	end
	for _, child in ipairs({ frame:GetChildren() }) do saying(child, words, out) end
	return out
end

local NAMES = {
	{ "Brunaldo", OUTFIT, "plain" }, { "Zoë Müller", OUTFIT, "Latin-1" }, { "Łucjożółw", OUTFIT, "Polish" }, { "Őrszűz", OUTFIT, "Hungarian" },
	{ "Ștefuță", OUTFIT, "Romanian" }, { "Ğüneşık", OUTFIT, "Turkish" }, { "Ĝojĉuo", noto(""), "Esperanto" }, { "Ngọcbảo", noto(""), "Vietnamese" },
	{ "Ελπινίκος", noto(""), "Greek" }, { "Мирослад", noto(""), "Russian" }, { "Ґалїєна", noto(""), "Ukrainian" },
	{ "가온누리", noto("KR"), "Hangul" }, { "さくらんぼ", noto("JP"), "hiragana" }, { "カーミラ", noto("JP"), "katakana, with the long sound" },
	{ "桜ノ宮の騎士", noto("JP"), "kana and kanji" }, { "龙骑风", noto("SC"), "simplified Chinese" }, { "龍騎風", noto("TC"), "traditional Chinese" },
	{ "山水", noto("SC"), "Han of them all" },
}

describe("a name", function()
	before_boot(function() load() end)

	it("is written in a font that has its letters, and the next usual one in its own again", function()
		local text = made()
		for _, one in ipairs(NAMES) do
			Theme.SetText(text, one[1])
			eq(file(text), one[2], one[3])
			eq(points(text), 13, one[3])
			eq(text:GetText(), one[1])
			Theme.SetText(text, "Brunaldo")
			eq(file(text), OUTFIT, "after " .. one[3])
		end
		Theme.SetText(text, "가온누리")
		Theme.SetText(text, nil)
		eq(file(text), OUTFIT, "a row put away keeps nothing")
		eq(#Kit.Report, 0)
	end)

	it("keeps the size, the outline and the colour of its kind", function()
		local text = Theme.Text(made("unit-name", "sm"), "accent-text")
		local colour = Mock.Look(text).textColor
		Theme.SetText(text, "가온누리")
		deepEq({ text:GetFont() }, { noto("KR"), 10, "OUTLINE" })
		deepEq(Mock.Look(text).textColor, colour)
	end)

	it("may be in every kind of text, in a title and in a column of numbers too", function()
		for kind in pairs(Kit.ThemeData.type) do
			local text = made(kind)
			Theme.SetText(text, "가온누리")
			eq(file(text), noto("KR"), kind)
			eq(points(text), points(made(kind)), kind)
		end
		local cell = made("number", "sm", true)
		Theme.SetText(cell, "Мирослад")
		eq(file(cell), noto(""))
		Theme.SetText(cell, "12")
		matches(file(cell), "RobotoCondensed")
		local title = made("display")
		Theme.SetText(title, "Мирослад")
		deepEq({ file(title), title:GetText() }, { noto(""), "МИРОСЛАД" })
	end)

	it("with other words gives its font to the whole text", function()
		local text = made()
		for words, font in pairs({ ["Tank: 가온누리 (60)"] = noto("KR"), ["Lv 60 Мирослад"] = noto(""), ["60 - 龙骑风"] = noto("SC"),
			["Brunaldo + 가온누리 + Мирослад"] = noto("KR"), ["|cff00ff00さくら|r: 12%"] = noto("JP") }) do
			Theme.SetText(text, words)
			eq(file(text), font, words)
			eq(text:GetText(), words)
		end
	end)

	it("that no font draws whole takes the font of the alphabet that wins", function()
		local text = made()
		for words, font in pairs({ ["Łucja 가온"] = noto("KR"), ["Ґ 가온"] = noto("KR"), ["Ngọc 龙"] = noto("SC"), ["龙龍"] = noto("SC"),
			["カー Ґ"] = noto("JP"), ["山가"] = noto("KR") }) do
			Theme.SetText(text, words)
			eq(file(text), font, words)
		end
	end)

	it("with a letter no font has, or broken, stays in its own font and raises nothing", function()
		local text = made()
		for _, words in ipairs({ "سلمى", "Bruno \240\159\144\137", "\128", "\195", "a\237\149", "\255\254", "\192\175", "\240\159", "Zo\235",
			"\226\130", "\245\128\128\128", "\194\173soft" }) do
			Theme.SetText(text, words)
			eq(file(text), OUTFIT, ("%q"):format(words))
			eq(text:GetText(), words)
		end
		Theme.SetText(text, "\195가")
		eq(file(text), noto("KR"), "the broken byte does not hide the letter after it")
		deepEq(Mock.errors, {})
	end)

	it("written again as another kind of text takes its font there", function()
		local text = made()
		Theme.SetText(text, "가온누리")
		Theme.Font(text, "body-large")
		deepEq({ text:GetFont() }, { noto("KR"), 14, "" })
		Theme.Font(text, "body-medium", 20)
		deepEq({ text:GetFont() }, { noto("KR"), 20, "" })
		Theme.SetText(text, "Brunaldo")
		deepEq({ text:GetFont() }, { OUTFIT, 20, "" })
	end)
end)

describe("a name that is shown", function()
	before_boot(function() load() end)

	it("follows the font, the theme, the size and the scale", function()
		local name, plain = made(), made()
		Theme.SetText(name, "가온누리")
		Theme.SetText(plain, "Brunaldo")
		choose("textSize", 130)
		eq(points(name), points(plain))
		eq(points(name), 17)
		choose("textSize", 100)
		choose("scale", 80)
		eq(points(name), points(plain))
		choose("scale", 100)
		for _, theme in ipairs({ "aurora", "comet", "nebula" }) do
			choose("theme", theme)
			eq(file(name), noto("KR"), theme)
			eq(file(plain), OUTFIT, theme)
		end
		choose("font", "readable")
		eq(file(name), noto("KR"))
		matches(file(plain), "AtkinsonHyperlegibleNext")
		Theme.SetText(plain, "Мирослад")
		eq(file(plain), noto(""))
		choose("font", "kit")
		Theme.SetText(name, "Brunaldo")
		deepEq({ name:GetFont() }, { OUTFIT, 13, "" })
		deepEq(Mock.errors, {})
	end)

	it("in the readable font goes to the usual one first, for a letter that has it", function()
		choose("font", "readable")
		local text = made()
		Theme.SetText(text, "Ōsakamaru")
		eq(file(text), OUTFIT)
		Theme.SetText(text, "Ĝojĉuo")
		eq(file(text), noto(""))
	end)
end)

describe("the font of the game", function()
	it("draws Latin letters, and the kit draws the alphabets it is not made for", function()
		load({ saved = { font = "game" } })
		local text = made()
		for words, font in pairs({ Brunaldo = GAME, ["Łucja"] = GAME, ["Мирослад"] = noto(""), ["가온누리"] = noto("KR"), ["龙骑风"] = noto("SC") }) do
			Theme.SetText(text, words)
			eq(file(text), font, words)
		end
	end)

	it("draws the alphabet of a client in that language", function()
		for locale, own in pairs({ ruRU = "Мирослад", koKR = "가온누리", zhCN = "龙骑风", zhTW = "龍騎風" }) do
			load({ saved = { font = "game" }, locale = locale })
			local text = made()
			Theme.SetText(text, own)
			eq(file(text), GAME, locale)
			Theme.SetText(text, "さくら")
			eq(file(text), noto("JP"), locale)
			choose("font", "kit")
			Theme.SetText(text, own)
			matches(file(text), "NotoSans", locale .. ": the player asks the kit's")
		end
	end)

	it("draws every other alphabet when the addon left them out, and nothing is said of it", function()
		load({ without = true })
		local text = made()
		for _, words in ipairs({ "Мирослад", "가온누리", "龙骑风", "Ελπινίκος" }) do
			Theme.SetText(text, words)
			eq(file(text), GAME, words)
			Theme.SetText(text, "Łucja")
			eq(file(text), OUTFIT)
		end
		eq(#Kit.Report, 0)
		deepEq(Mock.errors, {})
	end)

	it("takes the place of a file that is not there, with one line", function()
		Mock.MissingFile(noto("KR"))
		load()
		local one, two = made(), made("body-large")
		Theme.SetText(one, "가온누리")
		Theme.SetText(two, "가온누리")
		eq(file(one), GAME)
		eq(#Kit.Report, 1)
		contains(Kit.Report[1], "NotoSansKR")
	end)
end)

describe("Han characters", function()
	it("that both Chinese fonts have are in the font of the client's players", function()
		load({ locale = "zhTW" })
		local text = made()
		for words, font in pairs({ ["山水"] = noto("TC"), ["龙骑"] = noto("SC"), ["桜の"] = noto("JP") }) do
			Theme.SetText(text, words)
			eq(file(text), font, words)
		end
	end)
end)

describe("a secret name", function()
	before_boot(function() load() end)

	it("is never read, and has the font of its kind whatever was there before", function()
		local text, title = made(), made("display")
		for _, before in ipairs({ "Brunaldo", "가온누리" }) do
			Theme.SetText(text, before)
			Theme.SetText(title, before)
			for _, hidden in ipairs({ "Brunaldo", "가온누리" }) do
				Theme.SetText(text, Mock.Secret(hidden))
				Theme.SetText(title, Mock.Secret(hidden))
				eq(file(text), OUTFIT)
				matches(file(title), "Outfit%-SemiBold")
				eq(Mock.Reveal(text:GetText()), hidden)
			end
		end
		choose("theme", "aurora")
		choose("font", "readable")
		matches(file(text), "Atkinson")
		deepEq(Mock.errors, {})
	end)
end)

describe("what Letters says", function()
	before_boot(function() load() end)

	it("is nothing for a plain text, and the same small table for the same letters", function()
		isNil(Letters.Of(""))
		isNil(Letters.Of("Brunaldo (60) - 12%"))
		isNil(Letters.Of("سلمى"))
		eq(Letters.Of("Мир"), Letters.Of("слад, 12"))
		eq(Letters.Alphabet(Letters.Of("Мир")), "cyrillic")
	end)

	it("makes nothing once the letters were seen", function()
		local names = { "Мирослад", "龙骑风", "カーミラ", "Łucja", "가온" }
		for _, name in ipairs(names) do Letters.Of(name) end
		collectgarbage()
		collectgarbage("stop")
		local before = collectgarbage("count")
		for _ = 1, 200 do
			for i = 1, #names do Letters.Of(names[i]) end
		end
		local after = collectgarbage("count")
		collectgarbage("restart")
		truthy(after - before < 1, ("%.1f KB for 1,000 names"):format(after - before))
	end)
end)

-- --- the components ----------------------------------------------------------------------------------------------------------------

describe("a component", function()
	before_boot(function() load() end)

	-- Whether `frame` shows `name` in the font `font`.
	local function shows(frame, name, font, note)
		local all = saying(frame, name)
		truthy(#all > 0, (note or "") .. " does not show " .. name)
		for _, text in ipairs(all) do eq(file(text), font, note) end
	end

	it("that can hold a name writes it in a font that draws it, and goes back", function()
		local function choices(name) return { { id = "one", text = name, note = name .. " 2" }, { id = "two", text = "Party" } } end
		local makers = {
			Text = function(name) return { text = name } end,
			Button = function(name) return { text = name } end,
			Badge = function(name) return { text = name } end,
			Chip = function(name) return { text = name } end,
			Checkbox = function(name) return { text = name } end,
			Select = function(name) return { choices = choices(name), value = "one" } end,
			List = function(name) return { rows = { { text = name, note = name .. " 2" } }, width = 240, visibleRows = 4 } end,
			Table = function(name)
				return { columns = { { id = "name", title = "Name" }, { id = "worth", title = "Worth", align = "end" } },
					rows = { { name = name, worth = 12 } }, width = 300, height = 120 }
			end,
			UnitFrame = function(name) return { variant = "member", text = name, value = 50, max = 100 } end,
			CastBar = function(name) return { text = name, casting = "cast", value = 1, max = 3, width = 200 } end,
		}
		local seen = 0
		for widget, options in pairs(makers) do
			local one = put(W[widget](UIParent, options("Brunaldo")))
			shows(one, "Brunaldo", file(saying(one, "Brunaldo")[1]), widget)
			local own = file(saying(one, "Brunaldo")[1])
			one:Set(options("가온누리"))
			shows(one, "가온누리", noto("KR"), widget)
			one:Set(options("Мирослад"))
			shows(one, "Мирослад", noto(""), widget)
			one:Set(options("Brunaldo"))
			shows(one, "Brunaldo", own, widget)
			seen = seen + 1
		end
		eq(seen, 10)
		deepEq(Mock.errors, {})
	end)

	it("drawn in a pool gives the row of a Korean name to a usual one", function()
		local rows = {}
		for i = 1, 60 do rows[i] = { text = i % 2 == 0 and "가온" .. i or "Bruno" .. i } end
		local list = put(W.List(UIParent, { rows = rows, width = 240, visibleRows = 4 }))
		for _, first in ipairs({ 1, 20, 41, 2 }) do
			list.kit.rows:Show(first)
			local all = 0
			list.kit.rows:Each(function(part, index)
				eq(file(part.kit.label), index % 2 == 0 and noto("KR") or file(made(Theme.Size("row").font)), index)
				all = all + 1
			end)
			truthy(all > 2)
		end
	end)

	it("is as wide as the name is in its font, and cuts it at its width", function()
		local one = put(W.Text(UIParent, { text = "abcd" }))
		local usual = one:GetWidth()
		one:Set("text", "가온누리")
		eq(one:GetWidth(), 2 * usual, "measured after the font: here a letter of Korean is twice as wide")
		falsy(one:IsCut())
		one:Set({ width = usual, wrap = false })
		truthy(one:IsCut())
		eq(one:GetWidth(), usual)
		one:Set({ text = "abcd" })
		falsy(one:IsCut())
		for _, widget in ipairs({ "Button", "Badge", "Chip" }) do
			local control = put(W[widget](UIParent, { text = "가온누리 Мирослад" }))
			local label = saying(control, "가온누리 Мирослад")[1]
			truthy(label:GetLeft() >= control:GetLeft() and label:GetRight() <= control:GetRight(), widget)
			truthy(label:GetTop() <= control:GetTop() and label:GetBottom() >= control:GetBottom(), widget)
		end
	end)

	it("is measured again when the font changes under a name", function()
		local one = put(W.Text(UIParent, { text = "가온누리" }))
		local before = one:GetWidth()
		choose("textSize", 130)
		truthy(one:GetWidth() > before)
		choose("textSize", 100)
		eq(one:GetWidth(), before)
	end)

	it("keeps a secret name in the font of its kind after a Korean one", function()
		local one = put(W.UnitFrame(UIParent, { variant = "member", text = "가온누리", value = 50, max = 100 }))
		local name = one.kit.name
		eq(file(name), noto("KR"))
		one:Set("text", Mock.Secret("가온누리"))
		matches(file(name), "Outfit%-Medium")
		deepEq(Mock.errors, {})
	end)

	it("shows a name in a tooltip, in the title and in its lines", function()
		local box = CreateFrame("Frame", nil, UIParent)
		Kit.Tip.Box(box)
		Kit.Tip.Lay(box, { title = "가온누리", { text = "Мирослад" }, { text = "Brunaldo" } })
		shows(box, "가온누리", noto("KR"))
		shows(box, "Мирослад", noto(""))
		shows(box, "Brunaldo", OUTFIT)
		Kit.Tip.Lay(box, { title = "Brunaldo", { text = "Brunaldo" } })
		matches(file(saying(box, "Brunaldo")[1]), "Outfit")
	end)
end)
