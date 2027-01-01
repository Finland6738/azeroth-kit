-- A text at a size of its own, that the player chose (K3.33): Theme.Font with a number of points, and the option `fontSize` of the components
-- that hold what is read or written. What every component does with each of its options, this one too, is in test_components.lua.
local FONTS = "Interface\\AddOns\\ExampleAddon\\Libs\\AzerothKit\\Media\\Fonts\\"
local LONG = "The quick brown fox jumps over the lazy dog"

local Kit, W, Theme, choose, prefixes = nil, nil, nil, nil, 0

local function load(saved, style)
	saved = saved or {}
	prefixes = prefixes + 1
	local ns = { KitSettings = { name = "Example Addon", prefix = "ExampleSize" .. prefixes, style = style,
		path = "Interface\\AddOns\\ExampleAddon\\Libs\\AzerothKit\\", get = function(key) return saved[key] end,
		set = function(key, value) saved[key] = value end, watch = function() end, text = function() end } }
	Mock.LoadList("Kit.xml", "ExampleAddon", ns)
	for _, family in ipairs({ "Base", "Actions", "Inputs", "Choices/Range", "Feedback/Chip", "Choices" }) do
		local folder = family:match("^[^/]+")
		Mock.LoadFamily("UI/" .. folder .. "/" .. (family:match("/(.+)$") or folder) .. ".xml", "ExampleAddon", ns)
	end
	Kit = ns.Kit
	W, Theme, choose = Kit.Widgets, Kit.Theme, function(key, value) Kit.Settings.Set(key, value) end
end

local function fontString() return UIParent:CreateFontString() end
local function points(text) return (select(2, text:GetFont())) end
local function file(text) return (text:GetFont()) end

local function put(widget)
	widget:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 10, -10)
	return widget
end

-- The components that take `fontSize`: how each is made, the text that is read or written in it, and its height, with `md` and no size of
-- its own. A TextArea is three controls high.
local function choices() return { { id = "one", text = "Guild" }, { id = "two", text = "Party" } } end
local function label(widget) return widget.kit.label end
local function edit(widget) return widget.kit.edit end
local HOLDERS = {
	{ name = "Text", options = { text = "Ready" }, part = function(widget) return widget.kit.text end, kind = "body-medium" },
	{ name = "Button", options = { text = "Send" }, part = label, kind = "label-large", height = 32 },
	{ name = "Badge", options = { text = "NPC" }, part = label, kind = "label-small", height = 20 },
	{ name = "Select", options = { choices = choices(), value = "one" }, part = label, kind = "body-medium", height = 32 },
	{ name = "TextBox", options = { value = "Hello" }, part = edit, kind = "body-medium", height = 32 },
	{ name = "TextArea", options = { value = "Hello" }, part = edit, kind = "body-medium", height = 96, controls = 3 },
}

local function make(holder, more)
	local options = {}
	for name, value in pairs(holder.options) do options[name] = value end
	for name, value in pairs(more or {}) do options[name] = value end
	return put(W[holder.name](UIParent, options))
end

describe("a text with a size of its own", function()
	before_boot(function() load() end)

	it("keeps the font, the weight and the flags of its kind", function()
		local text = Theme.Font(fontString(), "body-medium", 20)
		deepEq({ text:GetFont() }, { FONTS .. "Outfit-Regular.ttf", 20, "" })
		deepEq({ Theme.Font(fontString(), "title-large", 20):GetFont() }, { FONTS .. "Outfit-SemiBold.ttf", 20, "" })
		deepEq({ Theme.Font(fontString(), "number", 20):GetFont() }, { FONTS .. "JetBrainsMono-Medium.ttf", 20, "" })
		deepEq({ Theme.Font(fontString(), "unit-name", 20):GetFont() }, { FONTS .. "Outfit-Medium.ttf", 20, "OUTLINE" })
	end)

	it("is held between the least of a text and the most, in whole points", function()
		for asked, drawn in pairs({ [1] = 12, [11] = 12, [12] = 12, [17.4] = 17, [17.5] = 18, [34] = 34, [35] = 34, [200] = 34, [-3] = 12 }) do
			eq(points(Theme.Font(fontString(), "body-medium", asked)), drawn, "asked " .. asked)
		end
		eq(points(Theme.Font(fontString(), "body-medium", 0 / 0)), 12, "what is not a number")
		eq(points(Theme.Font(fontString(), "body-medium", "md")), 13, "the sizes of the kinds are as before")
		load(nil, "compact")
		eq(points(Theme.Font(fontString(), "body-medium")), 11)
		eq(points(Theme.Font(fontString(), "body-medium", 10)), 12, "a compact addon too")
	end)

	it("is changed with the same call, and keeps its words", function()
		local text = Theme.Font(fontString(), "display", 20)
		Theme.SetText(text, "Bank")
		Theme.Font(text, "display", 28)
		eq(points(text), 28)
		eq(text:GetText(), "BANK")
		Theme.Font(text, "display")
		eq(points(text), 22, "the size of its kind again")
		eq(text:GetText(), "BANK")
	end)

	it("follows the font, the theme, the size of the text and the scale while it is shown", function()
		local text, title = Theme.Font(fontString(), "body-medium", 20), Theme.Font(fontString(), "display", 24)
		Theme.SetText(title, "Bank")
		choose("font", "game")
		deepEq({ file(text), points(text) }, { "Fonts\\FRIZQT__.TTF", 20 })
		eq(points(title), 24)
		choose("font", "readable")
		deepEq({ file(text), points(text) }, { FONTS .. "AtkinsonHyperlegibleNext-Regular.ttf", 20 })
		choose("font", "kit")
		for _, theme in ipairs(Kit.ThemeData.themes) do
			choose("theme", theme.id)
			deepEq({ points(text), points(title), title:GetText() }, { 20, 24, "BANK" }, theme.id)
		end
		choose("textSize", 130)
		deepEq({ points(text), points(title) }, { 26, 31 }, "the size of the text counts, as for every text")
		choose("textSize", 100)
		deepEq({ points(text), points(title) }, { 20, 24 })
		local least = Theme.Font(fontString(), "body-medium", 12)
		choose("scale", 80)
		eq(points(least), 12.5, "drawn at 10")
		eq(points(text), 20)
	end)

	it("is in the usual font when the font of its kind lacks a letter", function()
		local title = Theme.Font(fontString(), "display", 24)
		Theme.SetText(title, "Bank")
		eq(file(title), FONTS .. "Orbitron-Bold.ttf")
		Theme.SetText(title, "Światło")
		deepEq({ file(title), points(title), title:GetText() }, { FONTS .. "Outfit-SemiBold.ttf", 24, "ŚWIATŁO" })
		Theme.Font(title, "display", 30)
		deepEq({ file(title), points(title), title:GetText() }, { FONTS .. "Outfit-SemiBold.ttf", 30, "ŚWIATŁO" })
		choose("font", "readable")
		deepEq({ file(title), points(title) }, { FONTS .. "AtkinsonHyperlegibleNext-SemiBold.ttf", 30 })
		choose("font", "kit")
		deepEq({ file(title), points(title) }, { FONTS .. "Outfit-SemiBold.ttf", 30 })
		Theme.SetText(title, "Bank")
		deepEq({ file(title), points(title) }, { FONTS .. "Orbitron-Bold.ttf", 30 })
	end)

	it("has one font object for each size of a kind", function()
		local a, b = Theme.Font(fontString(), "body-medium", 20), Theme.Font(fontString(), "body-medium", 20.2)
		eq(a:GetFontObject(), b:GetFontObject())
		truthy(Theme.Font(fontString(), "body-medium", 21):GetFontObject() ~= a:GetFontObject())
		truthy(Theme.Font(fontString(), "body-medium"):GetFontObject() ~= a:GetFontObject())
	end)
end)

describe("a component with a size of its words", function()
	before_boot(function() load() end)

	it("writes them at that size in every theme, and is as much higher", function()
		for _, holder in ipairs(HOLDERS) do
			local plain = make(holder)
			local usual = points(holder.part(plain))
			local one = make(holder, { fontSize = 24 })
			for _, theme in ipairs(Kit.ThemeData.themes) do
				choose("theme", theme.id)
				local note = holder.name .. " " .. theme.id
				eq(points(holder.part(one)), 24, note)
				eq(file(holder.part(one)), file(holder.part(plain)), note .. ": the font of its kind")
				if holder.height then
					eq(plain:GetHeight(), holder.height, note .. ": as before")
					eq(one:GetHeight(), holder.height + (holder.controls or 1) * (24 - usual), note)
				else
					truthy(one:GetHeight() > plain:GetHeight() and one:GetWidth() > plain:GetWidth(), note .. ": as large as its words")
				end
			end
			plain:Release()
			one:Release()
		end
		deepEq(Mock.errors, {})
	end)

	it("takes another size with one Set, and is as before without one", function()
		for _, holder in ipairs(HOLDERS) do
			local plain, one = make(holder), make(holder, { fontSize = 28 })
			local high = one:GetHeight()
			one:Set("fontSize", 18)
			eq(points(holder.part(one)), 18, holder.name)
			truthy(one:GetHeight() < high, holder.name .. ": lower")
			one:Set("fontSize", points(holder.part(plain)))
			eq(one:GetHeight(), plain:GetHeight(), holder.name .. ": the size of its kind is as high as without one")
			one:Set("fontSize", nil)
			deepEq({ points(holder.part(one)), one:GetHeight(), one:GetWidth() },
				{ points(holder.part(plain)), plain:GetHeight(), plain:GetWidth() }, holder.name)
			plain:Release()
			one:Release()
		end
	end)

	it("follows a change of font and of the size of the text while it is shown", function()
		for _, holder in ipairs(HOLDERS) do
			local one = make(holder, { fontSize = 24 })
			local part, high = holder.part(one), one:GetHeight()
			truthy(one:IsVisible(), holder.name)
			choose("font", "game")
			deepEq({ file(part), points(part) }, { "Fonts\\FRIZQT__.TTF", 24 }, holder.name)
			choose("font", "readable")
			deepEq({ file(part), points(part) }, { FONTS .. "AtkinsonHyperlegibleNext-" .. (holder.kind:find("^label") and "Medium" or "Regular") .. ".ttf", 24 },
				holder.name)
			choose("font", "kit")
			choose("textSize", 130)
			eq(points(part), 31, holder.name)
			truthy(one:GetHeight() > high, holder.name .. ": higher with larger texts")
			choose("textSize", 100)
			deepEq({ points(part), one:GetHeight() }, { 24, high }, holder.name)
			one:Release()
		end
		deepEq(Mock.errors, {})
	end)

	it("keeps it when it is used again for nothing else", function()
		for _, holder in ipairs(HOLDERS) do
			local one = make(holder, { fontSize = 30 })
			one:Release()
			local next = make(holder)
			eq(next, one, holder.name .. ": used again")
			truthy(points(holder.part(next)) < 14, holder.name)
			if holder.height then eq(next:GetHeight(), holder.height, holder.name) end
			next:Release()
		end
	end)

	it("is held as Theme.Font holds it", function()
		local one = make(HOLDERS[2], { fontSize = 60 })
		eq(points(label(one)), 34)
		one:Set("fontSize", 3)
		deepEq({ points(label(one)), one:GetHeight() }, { 12, 32 })
		raises(function() one:Set("fontSize", "large") end, "Button: fontSize cannot be large: it takes a number from 0")
	end)

	it("grows from the height of its size, in sm and lg too", function()
		local sm, lg = make(HOLDERS[2], { size = "sm", fontSize = 24 }), make(HOLDERS[2], { size = "lg", fontSize = 24 })
		deepEq({ sm:GetHeight(), lg:GetHeight() }, { 24 + 24 - 10, 40 + 24 - 14 })
		local badge = make(HOLDERS[3], { size = "sm", fontSize = 24 })
		eq(badge:GetHeight(), 16 + 24 - 10)
		local icon = put(W.Button(UIParent, { icon = "info", fontSize = 24 }))
		eq(icon:GetHeight(), 32, "no words, nothing to grow")
	end)
end)

describe("a box to write in with a size of its words", function()
	before_boot(function() load() end)

	it("has them in the box, in the words beside it and, one point under, below it", function()
		local one = put(W.TextBox(UIParent, { fontSize = 20, placeholder = "Name", prefix = "To", suffix = "now", maxLetters = 40,
			error = "Too long" }))
		local kit = one.kit
		for _, part in ipairs({ kit.edit, kit.hint, kit.before, kit.after }) do eq(points(part), 20) end
		eq(points(kit.counter), 19)
		eq(points(kit.parts.under.text), 19)
		eq(file(kit.counter), FONTS .. "JetBrainsMono-Regular.ttf")
		local plain = put(W.TextBox(UIParent, { maxLetters = 40, error = "Too long" }))
		deepEq({ points(plain.kit.counter), points(plain.kit.parts.under.text) }, { 12, 12 })
		truthy(one:GetHeight() > plain:GetHeight())
		one:Set("fontSize", 12)
		deepEq({ points(kit.counter), points(kit.parts.under.text) }, { 12, 12 }, "never under the least")
	end)

	it("keeps it while the player writes and the font changes", function()
		local told = {}
		local one = put(W.TextBox(UIParent, { fontSize = 22, onChange = function(_, value) told[#told + 1] = value end }))
		Mock.Click(edit(one))
		Mock.Type("ab")
		choose("font", "game")
		deepEq({ file(edit(one)), points(edit(one)), edit(one):GetText() }, { "Fonts\\FRIZQT__.TTF", 22, "ab" })
		truthy(edit(one):HasFocus(), "the player still writes in it")
		Mock.Type("c")
		deepEq({ edit(one):GetText(), told[#told] }, { "abc", "abc" })
		choose("font", "kit")
		deepEq({ file(edit(one)), points(edit(one)) }, { FONTS .. "Outfit-Regular.ttf", 22 })
	end)

	it("is as high as its lines, of many lines too", function()
		local plain, large = put(W.TextArea(UIParent, { value = LONG })), put(W.TextArea(UIParent, { value = LONG, fontSize = 28 }))
		truthy(large.kit.tall > plain.kit.tall, "what is written takes more room")
		eq(large:GetHeight(), 3 * (32 + 28 - 13))
		local tall = large.kit.tall
		large:Set("fontSize", 14)
		truthy(large.kit.tall < tall, "it is measured again")
		large:Set("height", 100)
		large:Set("fontSize", 34)
		eq(large:GetHeight(), 100, "a height that is said stays")
	end)
end)
