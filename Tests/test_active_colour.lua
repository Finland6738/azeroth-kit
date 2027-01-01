-- The colour of what is on, a choice of the player (K3.34): teal, as always, or the colour of the theme. Every component that shows that
-- something is on follows it at once, also on what is already open. The measures of the colours are in test_look.py.
local ns, Kit, W, saved, prefixes = nil, nil, nil, {}, 0

local function load(kept)
	prefixes = prefixes + 1
	saved = kept or {}
	ns = { KitSettings = { name = "Example Addon", prefix = "ExampleActive" .. prefixes, path = "Interface\\AddOns\\ExampleAddon\\",
		get = function(key) return saved[key] end, set = function(key, value) saved[key] = value end, watch = function() end,
		text = function(key) return key end } }
	Mock.LoadList("Kit.xml", "ExampleAddon", ns)
	for _, family in ipairs({ "Base/Base", "Actions/Actions", "Choices/Range", "Inputs/Inputs", "Feedback/Chip", "Feedback/Progress",
		"Choices/Choices", "Navigation/Navigation", "Windows/Windows", "Game/Game" }) do
		Mock.LoadFamily("UI/" .. family .. ".xml", "ExampleAddon", ns)
	end
	Kit = ns.Kit
	W = Kit.Widgets
end

local function choose(key, value) Kit.Settings.Set(key, value) end

-- The colour of a token of the theme of now, whatever the player chose for what is on.
local function colourOf(theme, token)
	for _, one in ipairs(Kit.ThemeData.themes) do
		if one.id == theme then
			local number = tonumber(one.colours[token]:sub(2), 16)
			return { math.floor(number / 65536) / 255, math.floor(number / 256) % 256 / 255, number % 256 / 255 }
		end
	end
end

local function same(r, g, b, colour)
	return math.abs(r - colour[1]) < 1e-6 and math.abs(g - colour[2]) < 1e-6 and math.abs(b - colour[3]) < 1e-6
end

-- Every texture and text on the screen, hidden ones too, in the colour `colour`.
local function painted(colour)
	local out = {}
	local function walk(frame)
		for _, region in ipairs({ frame:GetRegions() }) do
			local kind = region:GetObjectType()
			local r, g, b
			if kind == "Texture" then r, g, b = region:GetVertexColor() elseif kind == "FontString" then r, g, b = region:GetTextColor() end
			if r and same(r, g, b, colour) then out[region] = true end
		end
		for _, child in ipairs({ frame:GetChildren() }) do walk(child) end
	end
	walk(UIParent)
	return out
end

local function count(set)
	local n = 0
	for _ in pairs(set) do n = n + 1 end
	return n
end

local function choices(...)
	local out = {}
	for i, words in ipairs({ ... }) do out[i] = { id = "c" .. i, text = words } end
	return out
end

local function put(widget, y)
	widget:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 10, -(y or 10))
	return widget
end

-- One of every component that shows something as on, in that state. Gives those that are needed afterwards.
local function everything()
	local made = {}
	put(W.Spinner(UIParent, {}))
	put(W.Checkbox(UIParent, { text = "Checked", value = true }), 40)
	put(W.Checkbox(UIParent, { text = "Some", indeterminate = true }), 70)
	put(W.Switch(UIParent, { text = "Sound", value = true }), 100)
	put(W.RadioGroup(UIParent, { choices = choices("One", "Two"), value = "c2" }), 130)
	put(W.Range(UIParent, { min = 0, max = 10, value = 4 }), 180)
	put(W.ButtonGroup(UIParent, { choices = choices("Day", "Week"), value = "c1" }), 210)
	put(W.ChipGroup(UIParent, { choices = choices("Tank", "Healer"), value = "c1" }), 250)
	put(W.Chip(UIParent, { variant = "filter", text = "Mine", chosen = true }), 280)
	put(W.Tabs(UIParent, { choices = choices("First", "Second"), value = "c1" }), 310)
	put(W.StatusBar(UIParent, { variant = "plain", value = 40 }), 360)
	put(W.Progress(UIParent, { token = "control-active", value = 40 }), 390)
	made.box = put(W.TextBox(UIParent, { value = "Hello" }), 420)
	local window = W.Window(UIParent, { title = "A window", width = 300, height = 200 })
	made.form = window:Form()
	made.button = W.Button(window:Content(), { variant = "primary", text = "Send", form = made.form })
	made.select = W.Select(window:Content(), { choices = choices("Everybody", "Only me"), value = { "c1" }, multiple = true })
	window:Set("children", { made.button, made.select })
	Mock.Advance(1)
	return made
end

describe("the colour of what is on", function()
	before_boot(function() load() end)

	it("is teal until the player chooses the theme's, and a value that is neither is teal", function()
		deepEq(Kit.ThemeData.choices.activeColour, { default = "teal", values = { "teal", "theme" } })
		eq(Kit.Settings.Get("activeColour"), "teal")
		saved.activeColour = "pink"
		eq(Kit.Settings.Get("activeColour"), "teal")
		raises(function() choose("activeColour", "accent") end, "activeColour cannot be accent")
	end)

	it("changes what `control-active` is, in every theme, and only that", function()
		for _, theme in ipairs(Kit.ThemeData.themes) do
			choose("theme", theme.id)
			for _, value in ipairs({ "theme", "teal" }) do
				choose("activeColour", value)
				local want = colourOf(theme.id, value == "theme" and "accent" or "control-active")
				local r, g, b = Kit.Theme.Colour("control-active")
				truthy(same(r, g, b, want), theme.id .. " " .. value)
				r, g, b = Kit.Theme.Colour("success")
				truthy(same(r, g, b, colourOf(theme.id, "success")), theme.id .. " " .. value .. ": success")
			end
		end
	end)

	it("is followed at once by every piece that shows something as on, the veils too", function()
		load()
		local made = everything()
		truthy(made.form:Focus(made.button), "the ring of the keyboard")
		Mock.Click(made.select)
		Mock.Advance(1)
		for _, theme in ipairs(Kit.ThemeData.themes) do
			choose("theme", theme.id)
			choose("activeColour", "teal")
			local teal, accent = colourOf(theme.id, "control-active"), colourOf(theme.id, "accent")
			local before = painted(teal)
			truthy(count(before) >= 20, theme.id .. ": " .. count(before) .. " teal pieces")
			choose("activeColour", "theme")
			local after = painted(accent)
			for region in pairs(before) do truthy(after[region], theme.id .. ": a piece stayed as it was") end
			eq(count(painted(teal)), 0, theme.id .. ": no teal is left")
			local mark = Mock.Look(made.box.kit.edit).highlightColor
			truthy(same(mark[1], mark[2], mark[3], accent), theme.id .. ": what is selected in a field")
			choose("activeColour", "teal")
			local again = painted(teal)
			for region in pairs(before) do truthy(again[region], theme.id .. ": teal again") end
		end
		deepEq(Mock.errors, {})
	end)

	it("is the one of a component made after the choice", function()
		load({ activeColour = "theme" })
		everything()
		eq(count(painted(colourOf("nebula", "control-active"))), 0)
		truthy(count(painted(colourOf("nebula", "accent"))) >= 20)
	end)
end)
