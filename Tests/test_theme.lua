-- The theme engine: UI/Painter.lua, Theme.lua, ThemeShape.lua, ThemeText.lua and ThemeCheck.lua, on the mock client. The colours themselves
-- are measured in test_look.py. The time and the memory: Tests/measure_theme.py.
local KIT = "Interface\\AddOns\\ExampleAddon\\Libs\\AzerothKit\\"
local WHITE = "Interface\\Buttons\\WHITE8X8"
-- The order of Kit.xml: test_ui_files.py compares the two.
local FILES = { "UI/Version.lua", "UI/ThemeData.lua", "UI/ThemeCheck.lua", "UI/IconData.lua", "UI/MediaData.lua", "UI/LetterData.lua", "UI/Class.lua", "UI/Signal.lua",
	"UI/Client.lua", "UI/ClientAuras.lua", "UI/ClientSecure.lua", "UI/Settings.lua", "UI/Media.lua", "UI/Letters.lua", "UI/Painter.lua", "UI/Theme.lua", "UI/ThemeShape.lua", "UI/ThemeText.lua",
	"UI/Keys.lua", "UI/Motion.lua", "UI/MotionWipe.lua", "UI/Pool.lua", "UI/Options.lua", "UI/States.lua", "UI/Drag.lua", "UI/Scroll.lua", "UI/Rows.lua",
	"UI/Behaviours.lua", "UI/Field.lua", "UI/Place.lua", "UI/Tip.lua", "UI/MenuPanel.lua", "UI/Popup.lua", "UI/Slices.lua",
	"UI/RoundSheet.lua", "UI/Registry.lua" }

-- The kit in an addon with these choices. `change(ThemeData, MediaData)` runs on the data before anything reads them. Gives ns.Kit and
-- `choose(key, value)`, which is the player.
local prefixes = 0
local function load(saved, change, style)
	saved = saved or {}
	prefixes = prefixes + 1
	local ns = { KitSettings = { name = "Example Addon", prefix = "ExampleAddon" .. prefixes, path = KIT, style = style,
		get = function(key) return saved[key] end, set = function(key, value) saved[key] = value end,
		watch = function() end, text = function() end } }
	for i = 1, 2 do Mock.Load(FILES[i], "ExampleAddon", ns) end   -- the number of the kit, and the data
	if change then change(ns.Kit.ThemeData) end
	for i = 3, #FILES do Mock.Load(FILES[i], "ExampleAddon", ns) end
	return ns.Kit, function(key, value) ns.Kit.Settings.Set(key, value) end
end

local function rgb(hex, opacity)
	local n = tonumber(hex:sub(2), 16)
	return { math.floor(n / 65536) / 255, math.floor(n / 256) % 256 / 255, n % 256 / 255, opacity or 1 }
end
local function vertex(texture) return Mock.Look(texture).vertexColor end
local function ink(fontString) return Mock.Look(fontString).textColor end

-- A theme nobody wrote a line of code for: a copy of Nebula with another name, one colour and what a theme may set.
local function plate(more)
	return function(D)
		local theme = CopyTable(D.themes[1])
		theme.id, theme.name, theme.extra = "plate", "Plate", true
		theme.colours["surface-1"] = "#102030"
		theme.shape = { card = 0, field = 8, button = 4 }
		theme.frame = { line = "accent", lineWidth = 2, inner = "border-subtle", corner = { file = "corner-a", size = 24, colour = "accent-2" } }
		theme.font = { title = { file = "Other-Bold", game = "GameFontNormalLarge" } }
		theme.ambient = { layers = { { file = "ribbon", size = 400, colour = "neon", opacity = .2, move = "drift", seconds = 40, count = 2 } } }
		if more then more(theme, D) end
		D.themes[#D.themes + 1] = theme
	end
end

describe("a colour", function()
	it("is that of the theme, of the palette and of high contrast", function()
		local Kit, choose = load()
		local Theme = Kit.Theme
		deepEq({ Theme.Colour("accent") }, rgb("#FC7E46"))
		deepEq({ Theme.Colour("scrim") }, rgb("#05020A", .72))
		deepEq({ Theme.Colour("success") }, rgb("#46C28F"))
		choose("palette", "red-green")
		deepEq({ Theme.Colour("success") }, rgb("#268AF5"))
		deepEq({ Theme.Colour("state-safe") }, rgb("#0D7FF2"))
		deepEq({ Theme.Colour("accent") }, rgb("#FC7E46"))
		choose("theme", "aurora")
		deepEq({ Theme.Colour("success") }, rgb("#065BB5"))
		deepEq({ Theme.Colour("state-safe") }, rgb("#0D7FF2"))
		choose("highContrast", true)
		deepEq({ Theme.Colour("text-3") }, rgb("#3C4E60"), "one step, not two")
		deepEq({ Theme.Colour("text-2") }, rgb("#0B1B2B"))
	end)

	it("that does not exist is refused with theme, palette and token", function()
		local Kit = load({ theme = "comet", palette = "blue-yellow" })
		local words = 'theme "comet", palette "blue%-yellow": there is no token "gold"'
		local texture, text = UIParent:CreateTexture(), UIParent:CreateFontString()
		for name, call in pairs({
			Colour = function() local _ = Kit.Theme.Colour("gold") end, OnChosen = function() local _ = Kit.Theme.OnChosen("gold") end,
			Tint = function() local _ = Kit.Theme.Tint(texture, "gold") end, Ink = function() local _ = Kit.Theme.Ink(texture, "gold") end,
			Fill = function() local _ = Kit.Theme.Fill(texture, "gold") end, Text = function() local _ = Kit.Theme.Text(text, "gold") end,
			Gradient = function() local _ = Kit.Theme.Gradient(texture, "accent", "gold") end,
			TextGlow = function() local _ = Kit.Theme.TextGlow(text, "gold") end,
			Edge = function() local _ = Kit.Theme.Edge(UIParent, "card", "gold") end,
		}) do
			raises(call, words, name)
		end
		matches(raises(function() local _ = Kit.Theme.Tint(texture, "gold") end), "^Tests/test_theme.lua:%d+: ", "the line of who asked")
		raises(function() Kit.Theme.Tint(texture, nil) end, 'no token "nil"')
	end)

	it("gives way on a chosen row when it cannot be read there", function()
		local Theme = load().Theme
		for _, token in ipairs({ "success", "warning", "danger", "text-3", "accent-text" }) do eq(Theme.OnChosen(token), "on-secondary-container") end
		for _, token in ipairs({ "text-1", "text-2", "level-3" }) do eq(Theme.OnChosen(token), token) end
	end)

	it("of the game is darkened in a light theme only", function()
		local Kit, choose = load()
		local text = UIParent:CreateFontString()
		Kit.Theme.GameText(text, 0.12, 1, 0)
		deepEq(ink(text), { 0.12, 1, 0, 1 })
		choose("theme", "aurora")
		truthy(ink(text)[2] < 0.6)
		near(ink(text)[1] / ink(text)[2], 0.12, 1e-6, "the same tone")
		Kit.Theme.GameText(text, 1, 1, 1)
		deepEq(ink(text), rgb("#0B1B2B"))
		choose("theme", "comet")
		deepEq(ink(text), { 1, 1, 1, 1 })
	end)
end)

-- Everything the engine paints, on new objects. Gives what the eye sees of each, by name.
local function scene(Kit)
	local Theme, frame = Kit.Theme, CreateFrame("Frame", nil, UIParent)
	frame:SetSize(200, 100)
	frame:SetPoint("CENTER")
	local of = {}
	local function texture(name)
		of[name] = frame:CreateTexture()
		return of[name]
	end
	local function text(name, kind, words)
		of[name] = frame:CreateFontString()
		Theme.Text(of[name], "text-1")
		Theme.Font(of[name], kind)
		Theme.SetText(of[name], words)
		return of[name]
	end
	for _, group in ipairs(Kit.ThemeData.groups) do
		for _, token in ipairs(group.tokens) do Theme.Tint(texture("tint " .. token), token, .5) end
	end
	Theme.Fill(texture("fill"), "surface-1")
	local layer = texture("ink")
	layer:SetAlpha(.3)
	Theme.Ink(layer, "text-1")
	Theme.Layer(texture("layer"), "hover")
	Theme.Tint(Theme.Shape(texture("card"), "fill", "card"), "surface-1")
	Theme.Tint(Theme.Shape(texture("button"), "fill", "button", 32), "accent")
	Theme.Tint(Theme.Shape(texture("shadow"), "shadow"), "scrim")
	Theme.Gradient(texture("gradient"), "grad-1", "grad-2")
	Theme.Fill(Theme.Line(texture("line")), "border-subtle")
	of.glow = Theme.Glow(frame, "glow_s")
	of.hiddenGlow = Theme.Glow(frame, "glow_l", "neon")
	Theme.ShowGlow(of.hiddenGlow, false)
	Theme.Text(text("text", "body-medium", "abc"), "text-2")
	Theme.Text(text("outcome", "label-small", "abc"), "success")
	Theme.GameText(text("quality", "body-medium", "abc"), 0, .44, .87)
	Theme.TextGlow(text("title", "display", "Accord"))
	text("polish", "display", "Światło")
	for _, kind in ipairs({ "field", "card", "button" }) do of["edge " .. kind] = Theme.Edge(frame, kind, "outline", 1, 32) end
	return of
end

local function seen(of)
	local out = {}
	local function look(widget)
		local found = Mock.Look(widget)
		found.shown, found.alpha = widget:IsShown(), widget:GetAlpha()
		found.width, found.height = widget:GetWidth(), widget:GetHeight()
		if widget.GetFont then found.font, found.text = { widget:GetFont() }, widget:GetText() end
		return found
	end
	for name, widget in pairs(of) do
		out[name] = look(widget)
		if widget.kit then   -- an edge: what it draws now
			for _, region in ipairs({ widget:GetRegions() }) do
				-- by its place: an edge that was a ring made its lines later
				if region:IsShown() then
					out[("%s %s %.1f %.1f"):format(name, region:GetTexture(), region:GetLeft(), region:GetBottom())] = look(region)
				end
			end
			out[name] = nil
		end
	end
	return out
end

-- What was seen in the game (G14): a ground at .12 made while its window entered had lost its opacity, and painting it again after the entry put
-- it right. Why is not known, so the mock client does not do it: the test takes the opacity away itself.
describe("a colour that lets see through", function()
	it("has its opacity from a call of its own, on a texture and on the lines of an edge, never on the frame of the edge", function()
		local Kit = load()
		local frame = CreateFrame("Frame", nil, UIParent)
		local texture = frame:CreateTexture()
		local wrote = {}
		for _, name in ipairs({ "SetVertexColor", "SetAlpha" }) do
			local real = texture[name]
			texture[name] = function(self, ...)
				wrote[#wrote + 1] = { name, select("#", ...), (select(select("#", ...), ...)) }
				return real(self, ...)
			end
		end
		Kit.Theme.Tint(texture, "text-1", .12)
		eq(#wrote, 2)
		eq(wrote[1][1], "SetVertexColor")
		eq(wrote[1][2], 3, "a colour and no opacity")
		deepEq(wrote[2], { "SetAlpha", 1, .12 })
		deepEq(vertex(texture), rgb("#F3EEF7", .12))
		for _, kind in ipairs({ "card", "field" }) do
			local edge = Kit.Theme.Edge(frame, kind, "border")
			eq(edge:GetAlpha(), 1)
			for _, region in ipairs({ edge:GetRegions() }) do near(region:GetAlpha(), .14) end
		end
	end)

	it("is put again when what holds it has come, whatever took its opacity on the way, and nothing outside it", function()
		local Kit = load()
		for _, way in ipairs({ "Rise", "FadeIn" }) do
			local window, other = CreateFrame("Frame", nil, UIParent), CreateFrame("Frame", nil, UIParent)
			Kit.Motion[way](window)
			local inner = CreateFrame("Frame", nil, window)
			local ground, away = inner:CreateTexture(), other:CreateTexture()
			local edge, text = Kit.Theme.Edge(inner, "card", "border"), inner:CreateFontString()
			Kit.Theme.Tint(ground, "text-1", .12)
			Kit.Theme.Tint(away, "text-1", .12)
			Kit.Theme.Font(text, "body-medium")
			Kit.Theme.Text(text, "text-1", .55)
			ground:SetAlpha(1)
			away:SetAlpha(1)
			edge:GetRegions():SetAlpha(1)
			text:SetTextColor(1, 1, 1, 1)
			Mock.Advance(1)
			near(ground:GetAlpha(), .12, 1e-6, way)
			near(edge:GetRegions():GetAlpha(), .14, 1e-6, way)
			near(ink(text)[4], .55, 1e-6, way)
			eq(away:GetAlpha(), 1, way)
		end
	end)

	it("waits on no timer and at no frame once it has come", function()
		local Kit = load()
		local window = CreateFrame("Frame", nil, UIParent)
		Kit.Theme.Tint(window:CreateTexture(), "text-1", .12)
		eq(Mock.PendingTimers(), 0)
		Kit.Motion.Rise(window)
		Mock.Advance(2)
		eq(Mock.PendingTimers(), 0)
	end)
end)

describe("after a change", function()
	it("no object keeps anything old: all is as if it had been painted in the new look", function()
		local steps = { { "theme", "aurora" }, { "palette", "red-green" }, { "highContrast", true }, { "theme", "plate" }, { "effects", false },
			{ "palette", "blue-yellow" }, { "textSize", 130 }, { "theme", "comet" }, { "font", "game" }, { "scale", 80 }, { "effects", true },
			{ "highContrast", false }, { "theme", "plate" }, { "font", "kit" }, { "palette", "standard" }, { "theme", "nebula" } }
		local saved = {}
		local Kit, choose = load(saved, plate())
		local old = scene(Kit)
		for _, step in ipairs(steps) do
			choose(step[1], step[2])
			local fresh = scene((load(CopyTable(saved), plate())))
			local before, now = seen(old), seen(fresh)
			for name, look in pairs(now) do deepEq(before[name], look, step[1] .. " " .. tostring(step[2]) .. ": " .. name) end
			for name in pairs(before) do notNil(now[name], step[1] .. ": more than the new one: " .. name) end
		end
	end)

	it("what is hidden is painted too", function()
		local Kit, choose = load()
		local frame = CreateFrame("Frame", nil, UIParent)
		local texture = frame:CreateTexture()
		Kit.Theme.Fill(texture, "surface-1")
		frame:Hide()
		choose("theme", "aurora")
		deepEq(vertex(texture), rgb("#FFFFFF"))
	end)

	it("an edge nobody holds is painted too", function()
		local Kit, choose = load()
		local frame = CreateFrame("Frame", nil, UIParent)
		Kit.Theme.Edge(frame, "field", "outline")
		collectgarbage()
		choose("theme", "aurora")
		for _, side in ipairs({ (frame:GetChildren()):GetRegions() }) do deepEq(vertex(side), rgb("#748493")) end
	end)

	it("who listens is told once, after everything was painted, with what changed", function()
		local Kit, choose = load()
		local texture, told = Kit.Theme.Fill(UIParent:CreateTexture(), "surface-1"), {}
		Kit.Theme.Changed:Listen(told, function(self, changed)
			self[#self + 1] = CopyTable(changed)
			self.colour = vertex(texture)
		end)
		choose("theme", "aurora")
		choose("theme", "aurora")
		choose("animations", false)
		choose("window.main", { x = 1 })
		eq(#told, 2)
		deepEq(told[1], { theme = true })
		deepEq(told[2], { animations = true })
		deepEq(told.colour, rgb("#FFFFFF"))
	end)

	it("the values the addon loads late are read when the player enters", function()
		local saved = {}
		local Kit = load(saved)
		local texture = Kit.Theme.Fill(UIParent:CreateTexture(), "surface-1")
		saved.theme = "comet"
		Mock.Fire("PLAYER_LOGIN")
		deepEq(vertex(texture), rgb("#0E1E1E"))
	end)

	it("an object that fails stops no other", function()
		local Kit, choose = load()
		local bad, good = { SetVertexColor = function() end, SetAlpha = function() end }, {}
		Kit.Theme.Tint(bad, "accent")
		for i = 1, 20 do good[i] = Kit.Theme.Tint(UIParent:CreateTexture(), "surface-1") end
		bad.SetVertexColor = function() error("wanted") end
		choose("theme", "aurora")
		for i = 1, 20 do deepEq(vertex(good[i]), rgb("#FFFFFF")) end
		eq(#Mock.errors, 1)
		contains(Mock.errors[1].message, "wanted")
		Mock.ClearErrors()
	end)
end)

describe("what is remembered", function()
	it("is the last way an object was painted", function()
		local Kit, choose = load()
		local Theme, texture, text = Kit.Theme, UIParent:CreateTexture(), UIParent:CreateFontString()
		Theme.Gradient(texture, "grad-1", "grad-2")
		Theme.Tint(texture, "accent")
		deepEq(Mock.Look(texture).gradient, { "HORIZONTAL", { 1, 1, 1, 1 }, { 1, 1, 1, 1 } }, "no gradient under the colour")
		Theme.Fill(texture, "success")
		Theme.GameText(text, 1, 0, 0)
		Theme.Text(text, "warning")
		choose("theme", "aurora")
		deepEq(vertex(texture), rgb("#156A44"))
		deepEq(ink(text), rgb("#835300"))
	end)

	it("does not keep an object alive", function()
		local Kit, choose = load()
		local painted, alive = 0, setmetatable({}, { __mode = "k" })
		local methods = { SetVertexColor = function() painted = painted + 1 end, SetTextColor = function() painted = painted + 1 end,
			SetAlpha = function() end }
		methods.__index = methods
		do   -- stand-ins: the mock client holds its own widgets, as the game does
			for i = 1, 50 do
				local object = setmetatable({}, methods)
				alive[object] = true
				Kit.Theme.Tint(object, "accent", i / 50)
				Kit.Theme.GameText(setmetatable({}, methods), i / 50, 0, 0)
			end
		end
		collectgarbage()
		collectgarbage()
		isNil(next(alive))
		painted = 0
		choose("theme", "aurora")
		eq(painted, 0)
		isNil(next(Kit.Theme.inside.colours.of))
	end)

	it("makes nothing new when an object takes a colour it had before", function()
		local Theme = load().Theme
		local objects = {}
		for i = 1, 10 do objects[i] = Theme.Tint(UIParent:CreateTexture(), "accent") end
		local of = Theme.inside.colours.of
		for i = 2, 10 do eq(of[objects[i]], of[objects[1]]) end
		local accent = of[objects[1]]
		Theme.Tint(objects[1], "success")
		Theme.Tint(objects[1], "accent")
		eq(of[objects[1]], accent)
	end)

	it("is forgotten for a picture of the game", function()
		local Kit, choose = load()
		local texture = Kit.Theme.Tint(Kit.Theme.Shape(UIParent:CreateTexture(), "fill", "card"), "accent")
		Kit.Theme.Forget(texture)
		texture:SetTexture("Interface\\Icons\\X")
		choose("theme", "aurora")
		deepEq(vertex(texture), { 1, 1, 1, 1 })
		eq(texture:GetTexture(), "Interface\\Icons\\X")
	end)

	it("is not cut any more when it is forgotten, nor when a shape gives way to a plain colour", function()
		local Theme = load().Theme
		local texture = Theme.Tint(Theme.Shape(UIParent:CreateTexture(), "fill", "card"), "accent")
		deepEq(Mock.Look(texture).sliceMargins, { 12, 12, 12, 12 })
		Theme.Forget(texture)
		isNil(Mock.Look(texture).sliceMargins)
		Theme.Fill(Theme.Shape(texture, "fill", "card"), "accent")
		deepEq(Mock.Look(texture).sliceMargins, { 0, 0, 0, 0 })
	end)

	it("comes back with its picture when the game painted over it, and an object that was given nothing is left alone", function()
		local Kit, choose = load()
		local Theme = Kit.Theme
		local fill, shape, icon, layer = Theme.Fill(UIParent:CreateTexture(), "accent"),
			Theme.Tint(Theme.Shape(UIParent:CreateTexture(), "fill", "card"), "surface-1"),
			Theme.Tint(Theme.Icon(UIParent:CreateTexture(), "star", 16), "text-1"), UIParent:CreateTexture()
		choose("theme", "aurora")
		local before = {}
		for i, one in ipairs({ fill, shape, icon }) do before[i] = Mock.Look(one) end
		for _, one in ipairs({ fill, shape, icon, layer }) do
			one:SetTexture("Interface\\Game\\Bar")
			one:SetTexCoord(0, .5, 0, .5)
			one:SetVertexColor(0, 1, 0, .4)
		end
		local plain = Mock.Look(layer)
		-- a plain colour alone does not give the white picture back: that is what Again is for
		Theme.Fill(fill, "accent")
		eq(fill:GetTexture(), "Interface\\Game\\Bar")
		for _, one in ipairs({ fill, shape, icon, layer }) do Theme.Again(one) end
		eq(fill:GetTexture(), WHITE)
		for i, one in ipairs({ fill, shape, icon }) do
			eq(one:GetTexture(), before[i].texture)
			deepEq(vertex(one), before[i].vertexColor)
			deepEq(Mock.Look(one).sliceMargins, before[i].sliceMargins)
			deepEq(Mock.Look(one).texCoord, before[i].texCoord)
		end
		deepEq(Mock.Look(fill).texCoord, { 0, 1, 0, 1 })
		deepEq(Mock.Look(shape).texCoord, { 0, 1, 0, 1 })
		ne(table.concat(Mock.Look(icon).texCoord, " "), "0 1 0 1")
		deepEq(Mock.Look(layer), plain)
	end)

	it("is whole at its first paint, whatever piece of a picture the game showed there, and later who cuts it keeps its cut", function()
		local Kit, choose = load(nil, plate())   -- a theme with other shapes: every shape is put again
		local Theme = Kit.Theme
		for _, game in ipairs({ function(one) one:SetAtlas("some-atlas") end, function(one)
			one:SetTexture("Interface\\Game\\Bar")
			one:SetTexCoord(0, .5, 0, .5)
		end, function(one)
			one:SetAtlas("some-atlas")
			one:SetTexCoord(.1, .1, .1, .4, .6, .1, .6, .4)
		end }) do
			for _, paint in ipairs({ function(one) Theme.Shape(one, "fill", "card") end, function(one) Theme.Fill(one, "accent") end }) do
				local texture = UIParent:CreateTexture()
				game(texture)
				paint(texture)
				isNil(Mock.Look(texture).atlas)
				deepEq(Mock.Look(texture).texCoord, { 0, 1, 0, 1 })
				texture:SetTexCoord(0, .5, 0, 1)
				paint(texture)
				choose("theme", "plate")
				choose("theme", "nebula")
				deepEq(Mock.Look(texture).texCoord, { 0, .5, 0, 1 })
			end
		end
	end)

	it("of a text comes back too, and a text given back to the game is written no more", function()
		local Kit, choose = load({ font = "readable" })
		local Theme = Kit.Theme
		local text = UIParent:CreateFontString()
		text:SetFontObject(GameFontHighlightSmall)
		Theme.TextGlow(Theme.Text(Theme.Font(text, "label-medium"), "text-1"))
		Theme.SetText(text, "Goldshire")
		text:SetTextColor(0, 1, 0)
		text:SetShadowColor(0, 0, 0, 1)
		Theme.Again(text)
		deepEq(ink(text), { Theme.Colour("text-1") })
		near(Mock.Look(text).shadowColor[1], (Theme.Colour("accent")), .001)

		Theme.Forget(text)
		text:SetFontObject(GameFontHighlightSmall)
		text:SetTextColor(0, 1, 0)
		text:SetText("Stormwind")
		for _, change in ipairs({ { "font", "kit" }, { "theme", "aurora" }, { "textSize", 130 }, { "font", "readable" } }) do
			choose(change[1], change[2])
			eq(text:GetText(), "Stormwind", change[1])
			eq(text:GetFontObject(), GameFontHighlightSmall, change[1])
			deepEq({ text:GetTextColor() }, { 0, 1, 0, 1 }, change[1])
		end
	end)

	it("lets somebody else move the opacity of an ink", function()
		local Kit, choose = load()
		local texture = UIParent:CreateTexture()
		texture:SetAlpha(0)
		Kit.Theme.Ink(texture, "text-1")
		eq(texture:GetAlpha(), 0)
		texture:SetAlpha(.08)
		choose("theme", "aurora")
		eq(texture:GetAlpha(), .08)
		deepEq(vertex(texture), rgb("#0B1B2B", .08))
	end)
end)

describe("a theme", function()
	it("is only a table: a new one also changes shapes, window, font and what moves", function()
		local Kit, choose = load({}, plate())
		local Theme = Kit.Theme
		eq(Theme.Radius("card"), 12)
		eq(Theme.Radius("button", 32), 16)
		eq(Theme.Frame("line"), "border")
		eq(Theme.Frame("corner"), false)
		deepEq(Theme.Ambient(), {})
		local of = scene(Kit)
		choose("theme", "plate")
		deepEq({ Theme.Colour("surface-1") }, rgb("#102030"))
		eq(Theme.Radius("card"), 0)
		eq(Theme.Radius("button", 32), 4)
		eq(Theme.Radius("dialog"), 28, "what it does not say stays")
		eq(Theme.Frame("line"), "accent")
		eq(Theme.Frame("highlight"), true)
		eq(Theme.Frame("corner").file, "corner-a")
		eq(Theme.Ambient()[1].move, "drift")
		eq(of.card:GetTexture(), WHITE)
		eq(of.button:GetTexture(), KIT .. "Media\\Shapes\\fill_4.tga")
		eq((of.title:GetFont()), KIT .. "Media\\Fonts\\Other-Bold.ttf")
		eq((of.polish:GetFont()), KIT .. "Media\\Fonts\\Other-Bold.ttf", "its letters have no list: it draws them")
		choose("theme", "nebula")
		eq(of.card:GetTexture(), KIT .. "Media\\Shapes\\fill_12.tga")
		eq((of.polish:GetFont()), KIT .. "Media\\Fonts\\Outfit-SemiBold.ttf")
	end)

	it("may bring a new group of colours, shared or not", function()
		local Kit = load({ palette = "red-green" }, function(D)
			D.groups[#D.groups + 1] = { id = "spark", shared = true, palette = true, tokens = { "spark-1" } }
			D.shared.colours["spark-1"] = "#2FB84D"
			D.shared.palettes["red-green"]["spark-1"], D.shared.palettes["blue-yellow"]["spark-1"] = "#4BC76E", "#4BC76E"
		end)
		deepEq({ Kit.Theme.Colour("spark-1") }, rgb("#4BC76E"))
	end)

	local function refused(more, words)
		return raises(function() load({}, plate(more)) end, words)
	end

	it("without a token, or with one too many, is refused by name", function()
		refused(function(theme) theme.colours.accent = nil end, 'theme "plate", palette "standard": the token "accent" is missing')
		refused(function(theme) theme.palettes["blue-yellow"].success = nil end, 'theme "plate", palette "blue%-yellow": the token "success" is missing')
		refused(function(theme) theme.palettes["red-green"] = nil end, 'theme "plate", palette "red%-green": the token "danger" is missing')
		refused(function(theme) theme.colours.gold = "#FFFFFF" end, 'theme "plate", palette "standard": the token "gold" does not exist')
		refused(function(theme) theme.colours["state-safe"] = "#FFFFFF" end, 'the token "state%-safe" is the same in every theme')
		refused(function(theme) theme.palettes["red-green"].accent = "#FFFFFF" end, 'the token "accent" has one value in every palette')
		refused(function(theme) theme.palettes.grey = {} end, 'theme "plate": the palette "grey" does not exist')
		refused(function(theme) theme.colours.accent = "orange" end, 'the token "accent" is not a colour')
		refused(function(theme) theme.colours.accent = { "#FFFFFF", 2 } end, 'the token "accent" is not a colour')
		refused(function(_, D) D.shared.colours["on-state"] = nil end, 'every theme, palette "standard": the token "on%-state" is missing')
	end)

	it("says everything that is wrong at once", function()
		local words = refused(function(theme) theme.colours.accent, theme.colours.neon, theme.shape.wheel = nil, nil, 4 end)
		contains(words, '"accent" is missing')
		contains(words, '"neon" is missing')
		contains(words, "shape has no wheel")
	end)

	it("sets nothing but what a theme may set", function()
		refused(function(theme) theme.sizes = {} end, 'theme "plate": a theme does not set sizes')
		refused(function(theme) theme.shape.card = 5 end, "shape: card has a value it cannot have")
		refused(function(theme) theme.frame.line = "gold" end, "frame: line has a value it cannot have")
		refused(function(theme) theme.frame.corner = { file = "x" } end, "frame: corner has a value it cannot have")
		refused(function(theme) theme.font.title = { file = "x" } end, "font: title has a value it cannot have")
		refused(function(theme) theme.ambient.layers[1].move = "jump" end, "ambient: layers has a value it cannot have")
		refused(function(theme) theme.ambient.layers[1].count = nil end, "ambient: layers has a value it cannot have")
		refused(function(theme) theme.id = "nebula" end, "there are two with this id")
		refused(function(_, D) D.themes[2].extra = true end, "a theme of the family comes before the extra ones")
	end)
end)

describe("glow", function()
	it("is light on a dark theme, a shadow on a light one, and off with the effects", function()
		local Kit, choose = load()
		local glow = Kit.Theme.Glow(UIParent, "glow_s")
		eq(Mock.Look(glow).blendMode, "ADD")
		deepEq(vertex(glow), rgb("#FC7E46", .45))
		choose("theme", "aurora")
		eq(Mock.Look(glow).blendMode, "BLEND")
		choose("effects", false)
		falsy(glow:IsShown())
		Kit.Theme.ShowGlow(glow, true)
		falsy(glow:IsShown(), "wanted, but the effects are off")
		choose("effects", true)
		truthy(glow:IsShown())
		Kit.Theme.ShowGlow(glow, false)
		choose("theme", "nebula")
		falsy(glow:IsShown())
	end)

	it("of the letters is in dark themes only, and can be taken away", function()
		local Kit, choose = load()
		local title = Kit.Theme.TextGlow(UIParent:CreateFontString())
		deepEq(Mock.Look(title).shadowColor, rgb("#FC7E46", .55))
		choose("theme", "aurora")
		eq(Mock.Look(title).shadowColor[4], 0)
		choose("theme", "comet")
		eq(Mock.Look(title).shadowColor[4], .55)
		Kit.Theme.TextGlow(title, false)
		choose("theme", "nebula")
		eq(Mock.Look(title).shadowColor[4], 0)
	end)

	it("off leaves one colour of a gradient", function()
		local Kit = load({ effects = false })
		local texture = Kit.Theme.Gradient(UIParent:CreateTexture(), "grad-1", "grad-2", "VERTICAL")
		deepEq(Mock.Look(texture).gradient, { "VERTICAL", rgb("#FC8C46"), rgb("#FC8C46") })
	end)
end)

describe("a line", function()
	local function pixels(region, size) return size / (768 / select(2, GetPhysicalScreenSize()) / region:GetEffectiveScale()) end

	it("is whole real pixels at every scale and on every screen", function()
		local Kit = load()
		local frame = CreateFrame("Frame", nil, UIParent)
		local lying, upright = Kit.Theme.Line(frame:CreateTexture()), Kit.Theme.Line(frame:CreateTexture(), 2, true)
		local edge = Kit.Theme.Edge(frame, "field", "outline")
		for _, screen in ipairs({ { 1920, 1080, 1 }, { 2560, 1440, .64 }, { 3840, 2160, .9 }, { 1366, 768, .7 } }) do
			Mock.SetScreen(unpack(screen))
			near(pixels(frame, lying:GetHeight()), 1)
			near(pixels(frame, upright:GetWidth()), 2)
			near(pixels(frame, (edge:GetRegions()):GetHeight()), 1)
		end
	end)

	it("is measured after who listens gave its window the new scale", function()
		local Kit, choose = load()
		local frame = CreateFrame("Frame", nil, UIParent)
		local line = Kit.Theme.Line(frame:CreateTexture())
		Kit.Theme.Changed:Listen(frame, function(self, changed)
			if changed.scale then self:SetScale(Kit.Theme.Now("scale") / 100) end
		end)
		choose("scale", 130)
		eq(frame:GetScale(), 1.3)
		near(pixels(frame, line:GetHeight()), 1)
	end)

	it("of an edge is measured again when it is shown", function()
		local Kit = load()
		local frame = CreateFrame("Frame", nil, UIParent)
		local edge = Kit.Theme.Edge(frame, "field")
		frame:Hide()
		frame:SetScale(.5)
		frame:Show()
		near(pixels(frame, (edge:GetRegions()):GetHeight()), 1)
	end)
end)

describe("an edge", function()
	it("is four lines around a square thing, that do not lie on each other", function()
		local Kit = load()
		local frame = CreateFrame("Frame", nil, UIParent)
		frame:SetSize(100, 40)
		frame:SetPoint("CENTER")
		local edge = Kit.Theme.Edge(frame, "field", "outline")
		local top, bottom, left, right = edge:GetRegions()
		near(top:GetWidth(), 100)
		near(left:GetHeight(), 40 - top:GetHeight() - bottom:GetHeight())
		near(right:GetRight(), frame:GetRight())
		near(bottom:GetBottom(), frame:GetBottom())
		deepEq(vertex(right), rgb("#6D637D"))
		Kit.Theme.Tint(edge, "danger")
		edge:SetPixels(2)
		deepEq(vertex(right), rgb("#FF6369"))
		near(right:GetWidth(), 2 * Kit.Client.Pixel(edge))
	end)

	it("is a ring around a round thing, and changes when the theme changes the shape", function()
		local Kit, choose = load({}, plate())
		local frame = CreateFrame("Frame", nil, UIParent)
		local function drawn(edge)
			local out = {}
			for _, region in ipairs({ edge:GetRegions() }) do
				if region:IsShown() then out[#out + 1] = region:GetTexture() end
			end
			return out
		end
		local button, card = Kit.Theme.Edge(frame, "button", "outline", 1, 32), Kit.Theme.Edge(frame, "card")
		deepEq(drawn(button), { KIT .. "Media\\Shapes\\round_32.tga" })
		button:SetPixels(2)
		button:SetRound(40)
		deepEq(drawn(button), { KIT .. "Media\\Shapes\\round2_40.tga" })
		deepEq(drawn(card), { KIT .. "Media\\Shapes\\ring_12.tga" })
		choose("theme", "plate")
		deepEq(drawn(card), { WHITE, WHITE, WHITE, WHITE })
		choose("theme", "comet")
		deepEq(drawn(card), { KIT .. "Media\\Shapes\\ring_12.tga" })
	end)
end)

describe("a shape", function()
	it("needs a kind of thing that exists, and its height when it is round", function()
		local Theme = load().Theme
		local texture = UIParent:CreateTexture()
		raises(function() Theme.Radius("wheel") end, "no shape for a kind of thing named wheel")
		raises(function() Theme.Radius("button") end, "button is round: its height is needed")
		raises(function() Theme.Shape(texture, "fill") end, "a fill needs a kind of thing")
		raises(function() Theme.Shape(texture, "fill", "button") end, "button is round: its height is needed")
		Theme.Shape(texture, "fill", "card")
		deepEq(Mock.Look(texture).sliceMargins, { 12, 12, 12, 12 })
		Theme.Fill(texture, "accent")
		deepEq(Mock.Look(texture).sliceMargins, { 0, 0, 0, 0 })
		eq(texture:GetTexture(), WHITE)
	end)

	-- G13: what the client makes of a file on a thing smaller than it. The ground and the line of a thing have to be the same shape.
	it("has the corners of the look at every size, and its edge the same corners and a line of 1 or 2 points", function()
		local Kit = load()
		local Theme, D = Kit.Theme, Kit.ThemeData
		for _, file in ipairs(Mock.List("Media/Shapes")) do
			if file:find("%.tga$") then
				local head = Mock.Read(file)
				Mock.FileSize(KIT .. file:gsub("/", "\\"), head:byte(13) + 256 * head:byte(14), head:byte(15) + 256 * head:byte(16))
			end
		end
		local seen = 0
		for kind, radius in pairs(D.radius) do
			for _, height in ipairs(radius == "full" and Kit.MediaData.heights or { 16, 20, 24, 32, 64, 200 }) do
				local want = radius == "full" and height / 2 or radius
				-- nothing of the kit with corners of 12 or more is lower than 32: test_components.lua looks at each
				if want > 0 and (radius == "full" or height >= (want <= 8 and 16 or want <= 16 and 32 or 64)) then
					local what = kind .. " " .. height
					local frame = CreateFrame("Frame", nil, UIParent)
					frame:SetSize(200, height)
					frame:SetPoint("CENTER")
					local ground = frame:CreateTexture()
					ground:SetAllPoints()
					Theme.Shape(ground, "fill", kind, height)
					local wide, high = Mock.Slice(ground)
					near(wide, want, radius == 28 and .01 or 1.01, what)   -- a pixel of the file is left for the middle
					eq(wide, high, what)
					for points = 1, 2 do
						local ring = Theme.Edge(frame, kind, "outline", points, height).kit.ring
						local w, h, scale = Mock.Slice(ring)
						near(w, wide, 1e-6, what .. ": the edge has other corners than the ground")
						eq(w, h, what)
						if radius ~= "full" then eq(scale, 1, what .. ": the line would be thinner") end
					end
					seen = seen + 1
				end
			end
		end
		truthy(seen > 80)
	end)
end)

describe("a text", function()
	local FONTS = KIT .. "Media\\Fonts\\"

	it("has the font and the size of its kind", function()
		local Kit = load()
		local text = Kit.Theme.Font(UIParent:CreateFontString(), "body-medium")
		deepEq({ text:GetFont() }, { FONTS .. "Outfit-Regular.ttf", 13, "" })
		Kit.Theme.Font(text, "number", "sm")
		deepEq({ text:GetFont() }, { FONTS .. "JetBrainsMono-Medium.ttf", 11, "" })
		Kit.Theme.Font(text, "title-medium", "sm")
		eq(select(2, text:GetFont()), 16, "a kind without a small size")
		raises(function() Kit.Theme.Font(text, "huge") end, "no kind of text of this name: huge")
		local small = load({}, nil, "compact")
		eq(select(2, small.Theme.Font(UIParent:CreateFontString(), "body-medium"):GetFont()), 11)
	end)

	it("follows the size of the text, the font and the scale, without being touched", function()
		local Kit, choose = load()
		local text = Kit.Theme.Font(UIParent:CreateFontString(), "body-medium")
		local small = Kit.Theme.Font(UIParent:CreateFontString(), "body-small", "sm")
		choose("textSize", 115)
		eq(select(2, text:GetFont()), 15)
		choose("textSize", 130)
		eq(select(2, text:GetFont()), 17)
		choose("font", "game")
		eq((text:GetFont()), "Fonts\\FRIZQT__.TTF")
		choose("textSize", 100)
		eq(select(2, small:GetFont()), 10)
		choose("scale", 80)
		eq(select(2, small:GetFont()), 12.5, "drawn at 10")
		choose("scale", 150)
		eq(select(2, small:GetFont()), 10)
	end)

	it("is in the game's font when the file does not load, with a line in the report", function()
		Mock.MissingFile(FONTS .. "Outfit-Regular.ttf")
		local Kit = load()
		eq((Kit.Theme.Font(UIParent:CreateFontString(), "body-medium"):GetFont()), "Fonts\\FRIZQT__.TTF")
		eq(#Kit.Report, 1)
	end)

	it("keeps its colour when it takes another font", function()
		local Kit = load()
		local text = Kit.Theme.Text(UIParent:CreateFontString(), "warning")
		Kit.Theme.Font(text, "body-medium")
		deepEq(ink(text), rgb("#F2B33D"))
	end)

	it("makes one font object for all the texts of a kind", function()
		local Kit = load()
		local a, b = UIParent:CreateFontString(), UIParent:CreateFontString()
		eq(Kit.Theme.Font(a, "body-small"):GetFontObject(), Kit.Theme.Font(b, "body-small"):GetFontObject())
		truthy(a:GetFontObject():GetName():find("^ExampleAddon"), "its name begins with the prefix")
	end)
end)

describe("a title", function()
	local ORBITRON, OUTFIT = KIT .. "Media\\Fonts\\Orbitron-Bold.ttf", KIT .. "Media\\Fonts\\Outfit-SemiBold.ttf"
	local function title(Kit) return Kit.Theme.Text(Kit.Theme.Font(UIParent:CreateFontString(), "display"), "accent-text") end

	it("is in capitals, with every letter of its language", function()
		local Kit = load()
		local text = title(Kit)
		for small, large in pairs({ ["Qualità, élite: ÷ 10"] = "QUALITÀ, ÉLITE: ÷ 10", ["Größe"] = "GRÖSSE", ["Œuvre ÿ ž š"] = "ŒUVRE Ÿ Ž Š",
			["łódź čřňťů ąęś țș ğı"] = "ŁÓDŹ ČŘŇŤŮ ĄĘŚ ȚȘ ĞI", ["Настройки ёжик"] = "НАСТРОЙКИ ЁЖИК", ["설정"] = "설정" }) do
			Kit.Theme.SetText(text, small)
			eq(text:GetText(), large)
		end
	end)

	it("with a letter its font lacks is written whole in text-strong", function()
		local Kit = load()
		local text = title(Kit)
		for words, file in pairs({ Accord = ORBITRON, ["Qualità"] = ORBITRON, ["Žena"] = ORBITRON, ["Światło"] = OUTFIT, ["Ærø"] = OUTFIT,
			["A · B"] = OUTFIT, ["2^3"] = OUTFIT, ["Ayarlar ğ"] = OUTFIT, ["Привет"] = "Fonts\\FRIZQT__.TTF", ["A → B"] = OUTFIT }) do
			Kit.Theme.SetText(text, words)
			eq((text:GetFont()), file, words)
			eq(select(2, text:GetFont()), 22)
			deepEq(ink(text), rgb("#FC8C46"), "the colour stays")
		end
	end)

	it("with a code of the game is left as it is written", function()
		local Kit = load()
		local text = title(Kit)
		Kit.Theme.SetText(text, "|cffff0000Accord|r")
		eq(text:GetText(), "|cffff0000Accord|r")
	end)

	it("may be a secret, a number or nothing", function()
		local Kit = load()
		local text = title(Kit)
		Kit.Theme.SetText(text, Mock.Secret("Name"))
		eq((text:GetFont()), OUTFIT)
		eq(Mock.Reveal(text:GetText()), "Name")
		Kit.Theme.SetText(text, 12)
		eq(text:GetText(), "12")
		eq((text:GetFont()), ORBITRON)
		Kit.Theme.SetText(text, nil)
		isNil(text:GetText())
	end)

	it("that becomes another kind of text is written as it was given", function()
		local Kit = load()
		local text = title(Kit)
		Kit.Theme.SetText(text, "Światło")
		Kit.Theme.Font(text, "display-small")
		eq((text:GetFont()), OUTFIT)
		eq(select(2, text:GetFont()), 15)
		Kit.Theme.Font(text, "body-medium")
		eq(text:GetText(), "Światło")
		Kit.Theme.SetText(text, "abc")
		eq(text:GetText(), "abc")
	end)
end)

describe("a font that is easier to read, and a narrow one", function()
	local FONTS = KIT .. "Media\\Fonts\\"
	local GAME = "Fonts\\FRIZQT__.TTF"
	local function ttf(name) return FONTS .. name .. ".ttf" end
	-- a text of this kind, and the file it is written in
	local function text(Kit, kind, size, inTable) return Kit.Theme.Font(UIParent:CreateFontString(), kind, size, inTable) end
	local function file(one) return (one:GetFont()) end

	it("reaches every kind of text that is not a number, also in a window that is seen, and goes back", function()
		local Kit, choose = load()
		local all, before = {}, {}
		for kind in pairs(Kit.ThemeData.type) do
			all[kind] = text(Kit, kind)
			Kit.Theme.SetText(all[kind], "abc")
			before[kind] = file(all[kind])
		end
		choose("font", "readable")
		local readable, numbers = 0, 0
		for kind, one in pairs(all) do
			if Kit.ThemeData.type[kind].font:find("^number") then
				eq(file(one), before[kind], kind .. ": the digits of a column keep one width")
				matches(file(one), "JetBrainsMono%-", kind)
				numbers = numbers + 1
			else
				matches(file(one), "AtkinsonHyperlegibleNext%-", kind)
				readable = readable + 1
			end
			eq(one:GetText(), Kit.ThemeData.type[kind].capitals and "ABC" or "abc", kind)
		end
		truthy(readable > 5 and numbers > 1, "both sorts were seen")
		-- a text made after the choice too
		eq(file(text(Kit, "body-medium")), ttf("AtkinsonHyperlegibleNext-Regular"))
		eq(file(text(Kit, "display")), ttf("AtkinsonHyperlegibleNext-SemiBold"))
		choose("font", "kit")
		for kind, one in pairs(all) do eq(file(one), before[kind], kind) end
		deepEq(Mock.errors, {})
	end)

	it("takes the place of a theme's own font too, and the game's font wins over it", function()
		local Kit, choose = load({ theme = "plate" }, plate())
		local title = text(Kit, "display")
		choose("font", "readable")
		eq(file(title), ttf("AtkinsonHyperlegibleNext-SemiBold"))
		choose("font", "game")
		eq(file(title), GAME)
		eq(file(text(Kit, "body-medium")), GAME)
		eq(file(text(Kit, "body-medium", "sm", true)), GAME, "over the narrow one too")
	end)

	it("that was kept as something else is the kit's", function()
		local Kit = load({ font = "comic" })
		eq(Kit.Settings.Get("font"), "kit")
		eq(file(text(Kit, "body-medium")), ttf("Outfit-Regular"))
	end)

	it("is narrow only for a text of a table, in the size sm, with the kit's own fonts", function()
		local Kit, choose = load()
		local cell, number = text(Kit, "body-medium", "sm", true), text(Kit, "number", "sm", true)
		local wide, elsewhere = text(Kit, "body-medium", "md", true), text(Kit, "body-medium", "sm")
		eq(file(cell), ttf("RobotoCondensed-Regular"))
		eq(file(number), ttf("RobotoCondensed-Medium"))
		eq(file(text(Kit, "number-small", "sm", true)), ttf("RobotoCondensed-Regular"))
		eq(file(wide), ttf("Outfit-Regular"))
		eq(file(elsewhere), ttf("Outfit-Regular"))
		eq(select(2, cell:GetFont()), select(2, elsewhere:GetFont()), "the same size")
		choose("font", "readable")
		eq(file(cell), ttf("AtkinsonHyperlegibleNext-Regular"))
		matches(file(number), "JetBrainsMono%-")
		choose("font", "kit")
		eq(file(cell), ttf("RobotoCondensed-Regular"))
		-- an addon with small windows: its tables are narrow without saying their size
		local small = load({}, nil, "compact")
		eq(file(text(small, "body-medium", nil, true)), ttf("RobotoCondensed-Regular"))
	end)

	it("writes a text with a letter it lacks whole in the usual font, and the next one in itself", function()
		local Kit, choose = load({ font = "readable" })
		local body, title = text(Kit, "body-medium"), text(Kit, "display")
		for _, words in ipairs({ "A → B", "Ōsaka" }) do
			Kit.Theme.SetText(body, words)
			eq(file(body), ttf("Outfit-Regular"), words)
			eq(body:GetText(), words)
			Kit.Theme.SetText(body, "abc")
			eq(file(body), ttf("AtkinsonHyperlegibleNext-Regular"), words .. ", then a plain one")
		end
		Kit.Theme.SetText(title, "A → B")
		eq(file(title), ttf("Outfit-SemiBold"), "a title in text-strong")
		choose("font", "kit")
		eq(file(title), ttf("Outfit-SemiBold"))
		Kit.Theme.SetText(title, "abc")
		eq(file(title), ttf("Orbitron-Bold"))
	end)

	it("looks again at the letters of a text when the player changes the font", function()
		local Kit, choose = load()
		local body, plain = text(Kit, "body-medium"), text(Kit, "body-medium")
		Kit.Theme.SetText(body, "← back")
		Kit.Theme.SetText(plain, "back")
		choose("font", "readable")
		eq(file(body), ttf("Outfit-Regular"), "the readable font has no arrow")
		eq(file(plain), ttf("AtkinsonHyperlegibleNext-Regular"))
		eq(body:GetText(), "← back")
		choose("font", "kit")
		eq(file(plain), ttf("Outfit-Regular"))
		deepEq(Mock.errors, {})
	end)

	it("looks at the letters of a text of a narrow table too, also of a number", function()
		local Kit = load()
		local cell, number = text(Kit, "body-medium", "sm", true), text(Kit, "number", "sm", true)
		Kit.Theme.SetText(cell, "▲ 3")
		Kit.Theme.SetText(number, "▲ 3")
		eq(file(cell), GAME, "no text font of the kit has it, and this addon has no other alphabet")
		eq(file(number), ttf("JetBrainsMono-Medium"))
		Kit.Theme.SetText(cell, "→ 3")
		eq(file(cell), ttf("Outfit-Regular"))
		Kit.Theme.SetText(cell, "3")
		Kit.Theme.SetText(number, "3")
		eq(file(cell), ttf("RobotoCondensed-Regular"))
		eq(file(number), ttf("RobotoCondensed-Medium"))
	end)

	it("shows a secret, whose letters nobody can read", function()
		local Kit = load({ font = "readable" })
		local body = text(Kit, "body-medium")
		Kit.Theme.SetText(body, Mock.Secret("Name"))
		eq(file(body), ttf("AtkinsonHyperlegibleNext-Regular"), "as a name in the kit's font: what it lacks is rare")
		eq(Mock.Reveal(body:GetText()), "Name")
		deepEq(Mock.errors, {})
	end)
end)

describe("what the data say", function()
	it("of a size, a state and a bar", function()
		local Kit, choose = load()
		local Theme = Kit.Theme
		eq(Theme.Size("control").height, 32)
		eq(Theme.Size("control", "lg").height, 40)
		eq(load({}, nil, "compact").Theme.Size("control").height, 24)
		raises(function() Theme.Size("badge", "lg") end, 'no size "lg" of "badge"')
		raises(function() Theme.Size("wheel") end, 'of "wheel"')
		eq(Theme.State("pressed").shrink, .97)
		raises(function() Theme.State("sleepy") end, "no state of this name: sleepy")
		eq(Theme.ThickerBar(), 0)
		choose("highContrast", true)
		eq(Theme.ThickerBar(), 2)
		raises(function() Theme.Now("colour") end, "no setting of this name")
		raises(function() Theme.Frame("door") end, "a window has no door")
	end)

	it("of the layer of a state", function()
		local Theme = load().Theme
		local texture = Theme.Shape(UIParent:CreateTexture(), "fill", "button", 32)
		for state, opacity in pairs({ hover = .08, pressed = .10, dragged = .16, normal = 0 }) do
			Theme.Layer(texture, state)
			deepEq(vertex(texture), rgb("#F3EEF7", opacity))
		end
		eq(texture:GetTexture(), KIT .. "Media\\Shapes\\circle.tga")
	end)
end)

describe("an icon", function()
	it("is taken from the sheet for its size in pixels, again when a pixel changes, and is let go whole", function()
		local Theme = load().Theme
		local texture = CreateFrame("Frame", nil, UIParent):CreateTexture()
		Theme.Icon(texture, "info", 16)
		eq(texture:GetWidth(), 16)
		local before = Mock.Look(texture).texture
		local cell = CopyTable(Mock.Look(texture).texCoord)
		Mock.SetScreen(3840, 2160, 1)
		ne(Mock.Look(texture).texture, before)
		Theme.Icon(texture, "info", 16, true)
		ne(table.concat(Mock.Look(texture).texCoord, " "), table.concat(cell, " "))
		Theme.Forget(texture)
		deepEq(Mock.Look(texture).texCoord, { 0, 1, 0, 1 })
		Theme.Measure()
		deepEq(Mock.Look(texture).texCoord, { 0, 1, 0, 1 })
	end)
end)

describe("the badge of a state", function()
	-- The five fills, as docs/look.md says them; `ward` is the fifth, of a tank that holds the enemy (K3.32).
	local FILLS = {
		standard = { safe = "#299159", warning = "#B07309", danger = "#E5473C", unknown = "#6F819A", ward = "#9474A3" },
		["red-green"] = { safe = "#0D7FF2", warning = "#A67B00", danger = "#D35B4E", unknown = "#828282", ward = "#DB4B78" },
		["blue-yellow"] = { safe = "#00908B", warning = "#D24DA6", danger = "#F43427", unknown = "#828282", ward = "#9474A3" },
	}

	it("is a fill, an ink and a sign of its own, the same in every theme", function()
		local Kit, choose = load()
		local Theme, Media, D = Kit.Theme, Kit.Media, Kit.ThemeData
		local back, sign = UIParent:CreateTexture(), UIParent:CreateTexture()
		for _, theme in ipairs(D.themes) do
			choose("theme", theme.id)
			for palette, fills in pairs(FILLS) do
				choose("palette", palette)
				local drawn = {}
				for state, hex in pairs(fills) do
					local at = theme.id .. " " .. palette .. " " .. state
					Theme.Fill(back, "state-" .. state)
					Theme.Tint(sign, "on-state")
					deepEq(vertex(back), rgb(hex), at)
					deepEq(vertex(sign), rgb("#0A0F14"), at)
					eq(D.signs["state-" .. state], "state_" .. state, at)
					local icon = { Media.Icon(D.signs["state-" .. state]) }
					local there = table.concat(icon, " ")
					eq(drawn[there], nil, at .. " has the drawing of another state")
					drawn[there] = state
				end
			end
		end
		eq(#Kit.Report, 0)
	end)
end)
