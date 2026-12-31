-- The base of the components: UI/Pool.lua, Options.lua, States.lua, Behaviours.lua and Registry.lua, with components made up here. What every
-- real component does is in test_components.lua.
local ns, Kit, prefixes = nil, nil, 0

local function load(style)
	prefixes = prefixes + 1
	local saved = {}
	ns = { KitSettings = { name = "Example Addon", prefix = "ExampleBase" .. prefixes, style = style, path = "Interface\\AddOns\\ExampleAddon\\",
		get = function(key) return saved[key] end, set = function(key, value) saved[key] = value end, watch = function() end,
		text = function() end } }
	Mock.LoadList("Kit.xml", "ExampleAddon", ns)
	Kit = ns.Kit
end

local HEIGHT = 32

-- A button as K3.2 may write it: the box, a text, every behaviour. `more` goes in the description.
local function add(more, how)
	local description = { name = "Lever", family = "Made", kind = "Button",
		variants = { { id = "full", fill = "accent", text = "on-accent", look = { hover = { fill = "accent-hover", layer = 0 } } },
			{ id = "line", line = "outline", text = "text-1", ink = "text-2" } },
		behaviours = { "pressable", "focusable", "selectable" }, states = { "loading", "error" },
		options = { text = { kind = "text" } } }
	for key, value in pairs(more or {}) do description[key] = value end
	local parts = { build = function(self)
		local kit = self.kit
		Kit.States.Box(self, "button", HEIGHT)
		kit.text, kit.icon = self:CreateFontString(nil, "ARTWORK"), self:CreateTexture(nil, "ARTWORK")
		Kit.Theme.Font(kit.text, "label-large")
		kit.parts.texts, kit.parts.icons = { kit.text }, { kit.icon }
		self:SetSize(100, HEIGHT)
	end, fill = function(self, options) Kit.Theme.SetText(self.kit.text, options.text) end }
	for key, value in pairs(how or {}) do parts[key] = value end
	Kit.Registry.Add(description, nil, parts)
end

local function lever(options, parent)
	local one = Kit.Widgets.Lever(parent, options)
	one:SetPoint("CENTER")
	return one
end

local function painted(object, token, opacity)
	local r, g, b, a = Kit.Theme.Colour(token)
	local look = Mock.Look(object)
	local have = look.textColor or look.vertexColor
	near(have[1], r, 1e-6, token)
	near(have[2], g, 1e-6, token)
	near(have[3], b, 1e-6, token)
	near(have[4], a * (opacity or 1), 1e-6, token .. ", its opacity")
end

describe("a pool", function()
	before_boot(function() load() end)

	it("makes one only when none waits, and cleans what comes back", function()
		local made, cleaned = 0, {}
		local pool = Kit.Pool.New(function(name)
			made = made + 1
			return { name = name }
		end, function(object) cleaned[#cleaned + 1] = object end)
		local a, new = pool:Take("a")
		eq(a.name, "a")
		truthy(new)
		local b = pool:Take("b")
		pool:Give(a)
		deepEq(cleaned, { a })
		raises(function() pool:Give(a) end, "twice")
		local again, isNew = pool:Take()
		eq(again, a)
		falsy(isNew)
		ne(pool:Take("c"), b)
		eq(made, 3)
	end)
end)

describe("an option", function()
	before_boot(function() load() end)

	it("takes what its kind says, and says what it wants", function()
		Mock.Use("spells")
		local function takes(spec, good, bad, words)
			for _, value in ipairs(good) do isNil(Kit.Options.Wrong(spec, value), tostring(value)) end
			for _, value in ipairs(bad) do contains(Kit.Options.Wrong(spec, value), words) end
		end
		takes({ kind = "text" }, { "a", 1, Mock.Secret("a") }, { true, {} }, "a text")
		takes({ kind = "number", least = 0, most = 5 }, { 0, 5 }, { -1, 6, "3", 0 / 0 }, "from 0 to 5")
		takes({ kind = "flag" }, { true, false }, { 1, "true", Mock.Secret(true) }, "")
		takes({ kind = "error" }, { true, false, "words" }, { 1 }, "true, false or a text")
		takes({ kind = "choice", values = { "a", "b" } }, { "a" }, { "c" }, "one of a, b")
		takes({ kind = "call" }, { print }, { "print" }, "a function")
		takes({ kind = "token" }, { "text-1", "state-safe" }, { "purple", 3 }, "a token")
		takes({ kind = "font" }, { "display" }, { "arial" }, "a kind of text")
		takes({ kind = "icon" }, { "info" }, { "no-icon" }, "an icon")
		takes({ kind = "space" }, { "sm", 0, 7 }, { "huge", -1 }, "a space")
		takes({ kind = "list" }, { {}, { 1 } }, { 1, UIParent }, "a list")
		takes({ kind = "duration" }, { {}, C_DurationUtil.CreateDuration() }, { 1, "x", UIParent }, "a duration object of the client")
		takes({ kind = "children" }, { {}, { UIParent, { UIParent, grow = true } } }, { UIParent, { 1 }, { {} } }, "a list of frames")
		takes({ kind = "form" }, { Kit.Keys.Form(UIParent) }, { {}, UIParent }, "a form")
	end)
end)

describe("the registry", function()
	before_boot(function() load() end)

	it("says which component is not there, in the game too", function()
		raises(function() return Kit.Widgets.Lever end, "no component Lever")
		_G.KIT_TESTS = nil
		raises(function() return Kit.Widgets.Lever(UIParent) end, "no component Lever")
		isNil(Kit.Registry.Get("Lever"))
		deepEq(Kit.Registry.Names(), {})
	end)

	it("takes a component once, also when its file runs twice, and refuses the same name in another family", function()
		add()
		local first = Kit.Registry.Get("Lever")
		add()
		eq(Kit.Registry.Get("Lever"), first)
		deepEq(Kit.Registry.Names(), { "Lever" })
		raises(function() add({ family = "Other" }) end, "Made has a component Lever already")
	end)

	it("gives the options of the behaviours and of the states, and the states in the order of the look", function()
		add()
		local one = Kit.Registry.Get("Lever")
		for _, name in ipairs({ "variant", "onClick", "form", "chosen", "disabled", "loading", "error", "text" }) do notNil(one.options[name], name) end
		isNil(one.options.size)
		deepEq(one.states, { "disabled", "loading", "error", "focus", "pressed", "hover", "selected" })
	end)

	it("refuses a method that the client has", function()
		Kit.Registry.Add({ name = "Bad", family = "Made", variants = { { id = "one" } } }, { SetPoint = function() end })
		raises(function() Kit.Widgets.Bad(UIParent) end, "has already SetPoint")
	end)

	it("has the size of the windows of the addon when nobody says one", function()
		for style, size in pairs({ full = "md", compact = "sm" }) do
			load(style)
			add({ sizes = { "sm", "md" } })
			eq(lever():Get("size"), size)
			load(style)
			add({ sizes = { "lg" } })
			eq(lever():Get("size"), "lg")
		end
	end)

	it("says only what changed, and nothing when nothing did", function()
		local said = {}
		add(nil, { fill = function(_, _, changed)
			said = {}
			for name in pairs(changed) do said[#said + 1] = name end
			table.sort(said)
			said.all = changed.anything
		end })
		local one = lever({ text = "a" })
		eq(said.all, true)
		one:Set({ text = "b", chosen = true })
		deepEq(said, { "chosen", "text" })
		said = "nothing"
		one:Set("text", "b")
		one:Set("text", "b")
		eq(said, "nothing")
		one:Set("text", nil)
		deepEq(said, { "text" })
	end)

	it("keeps what is released from hearing the look, and lets a new one hear it", function()
		local heard = 0
		add(nil, { look = function() heard = heard + 1 end })
		local one = lever()
		Kit.Settings.Set("theme", "aurora")
		eq(heard, 1)
		one:Release()
		Kit.Settings.Set("theme", "comet")
		eq(heard, 1)
		lever()
		Kit.Settings.Set("theme", "nebula")
		eq(heard, 2)
	end)
end)

describe("the states", function()
	before_boot(function() load() end)

	it("are drawn in the order of the look, and a variant and a component may say their own", function()
		add()
		local one = lever({ text = "Go" })
		local parts = one.kit.parts
		painted(parts.ground, "accent")
		painted(one.kit.text, "on-accent")
		Mock.Hover(one)
		painted(parts.ground, "accent-hover")
		eq(parts.layer:GetAlpha(), 0)
		one:Set("chosen", true)
		painted(parts.ground, "accent-hover")
		Mock.Unhover(one)
		painted(parts.ground, "secondary-container")
		painted(one.kit.text, "on-secondary-container")
		one:Set("disabled", true)
		painted(parts.ground, "text-1", .12)
		painted(one.kit.text, "text-1", .55)
		one:Set({ disabled = false, chosen = false })
		painted(parts.ground, "accent")
	end)

	it("have a ground only where the component has one", function()
		add({ look = { disabled = { fill = false } } })
		local one = lever({ variant = "line", text = "Go" })
		local parts = one.kit.parts
		falsy(parts.ground:IsShown())
		painted(one.kit.icon, "text-2")
		truthy(parts.edge:IsShown())
		painted(one.kit.text, "text-1")
		Mock.Hover(one)
		eq(parts.layer:GetAlpha(), .08)
		one:Set("disabled", true)
		falsy(parts.ground:IsShown())
		eq(parts.layer:GetAlpha(), 0)
		painted(one.kit.icon, "text-1", .55)
	end)

	it("show the line of an error over any other, and a disabled box has none", function()
		add()
		local one = lever({ variant = "line" })
		local edge = one.kit.parts.edge
		one:Set("disabled", true)
		falsy(edge:IsShown())
		one:Set("error", "the words of it")
		truthy(edge:IsShown())
		eq(edge.kit.pixels, 2)
		near(edge.kit.r, (Kit.Theme.Colour("danger")), 1e-6)
		one:Set({ disabled = false, error = false })
		eq(edge.kit.pixels, 1)
		near(edge.kit.r, (Kit.Theme.Colour("outline")), 1e-6)
	end)

	it("are chosen as `on` when the description says so", function()
		add({ chosenAs = "on" })
		local one = lever({ chosen = true })
		painted(one.kit.parts.ground, "control-active")
		painted(one.kit.text, "surface-1")
	end)

	it("follow the height of what is round, the ring too", function()
		add()
		local one = lever({ variant = "line" })
		Kit.States.Put(one, "focus", true)
		Kit.States.Height(one, 24)
		local parts = one.kit.parts
		contains(Mock.Look(parts.edge.kit.ring).texture, "\\round_24.")
		contains(Mock.Look(parts.ring.kit.ring).texture, "\\round2_32.")
		contains(Mock.Look(parts.ground).texture, "\\disc_32.")
	end)
end)

describe("a thing that is pressed", function()
	before_boot(function() load() end)

	it("shrinks under the button, and is let go when it is hidden, disabled or released", function()
		add()
		local one = lever()
		local pressed, released = 0, 0
		local press, release = Kit.Motion.Press, Kit.Motion.Release
		Kit.Motion.Press = function(...) pressed = pressed + 1 return press(...) end
		Kit.Motion.Release = function(...)
			local moved = release(...)
			if moved ~= nil then released = released + 1 end
			return moved
		end
		Mock.MouseDown(one)
		truthy(one.kit.flags.pressed)
		eq(pressed, 1)
		one:Set("disabled", true)
		falsy(one.kit.flags.pressed)
		one:Set("disabled", false)
		truthy(released >= 1)
		falsy(one.kit.flags.pressed)
		Mock.MouseUp(one)
		Mock.Hover(one)
		Mock.MouseDown(one)
		one:Hide()
		deepEq(one.kit.flags, {})
	end)

	it("does what the component says, or tells the addon", function()
		local clicks, own = 0, 0
		add(nil, { click = function() own = own + 1 end })
		local one = lever({ onClick = function() clicks = clicks + 1 end })
		Mock.Click(one)
		deepEq({ clicks, own }, { 0, 1 })
	end)

	it("answers when it is loading to nothing, and keeps its option when the client is asked to enable it", function()
		add()
		local clicks = 0
		local one = lever({ loading = true, onClick = function() clicks = clicks + 1 end })
		one:Enable()
		one:Click()
		eq(clicks, 0)
		one:Set("loading", false)
		one:Click()
		eq(clicks, 1)
	end)
end)

describe("a thing that takes the keyboard", function()
	before_boot(function() load() end)

	it("has a ring outside it while it has the focus, and leaves the form when it is released", function()
		add()
		local window = CreateFrame("Frame", nil, UIParent)
		window:SetSize(300, 200)
		window:SetPoint("CENTER")
		local form = Kit.Keys.Form(window)
		local a, b = lever({ form = form }, window), lever({ form = form }, window)
		form:Focus()
		local ring = a.kit.parts.ring
		truthy(ring:IsShown())
		eq(ring:GetWidth(), 108)
		eq(ring:GetHeight(), 40)
		Mock.Key("TAB")
		Mock.NextFrame()
		falsy(ring:IsShown())
		truthy(b.kit.parts.ring:IsShown())
		b:Release()
		local other = lever(nil, window)   -- the same object, in no form
		eq(other, b)
		truthy(form:Focus())
		Mock.Key("TAB")
		Mock.NextFrame()
		falsy(other.kit.flags.focus)
		a:Set("form", nil)
		falsy(form:Focus())
	end)

	it("has keys of its own when the component says them", function()
		local moved = 0
		add(nil, { keys = { RIGHT = function() moved = moved + 1 end } })
		local form = Kit.Keys.Form(UIParent)
		lever({ form = form })
		form:Focus()
		Mock.Key("RIGHT")
		eq(moved, 1)
	end)
end)

describe("the families", function()
	it("are loaded one by one, and a component of one that is not loaded says so", function()
		load()
		deepEq(Kit.Registry.Names(), {})
		raises(function() return Kit.Widgets.Text end, "is its family loaded")
		Mock.LoadFamily("UI/Base/Base.xml", "ExampleAddon", ns)
		local names = Kit.Registry.Names()
		for _, name in ipairs(names) do eq(Kit.Registry.Get(name).family, "Base") end
		-- the client refuses a list a second time, and so do the tests; a component that comes again all the same is nothing new
		raises(function() Mock.LoadList("UI/Base/Base.xml", "ExampleAddon", ns) end, "Duplicate File Load Detected")
		local text = Kit.Widgets.Text
		loadstring(Mock.Read("UI/Base/Text.lua"))("ExampleAddon", ns)
		deepEq(Kit.Registry.Names(), names)
		eq(Kit.Widgets.Text, text)
	end)
end)
