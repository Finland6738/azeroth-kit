-- The family Content: Card and Disclosure, what each does beside what every component does (test_components.lua).
local ns, Kit, W, choose, prefixes = nil, nil, nil, nil, 0

local function load(style)
	prefixes = prefixes + 1
	local saved = {}
	ns = { KitSettings = { name = "Example Addon", prefix = "ExampleContent" .. prefixes, style = style, path = "Interface\\AddOns\\ExampleAddon\\",
		get = function(key) return saved[key] end, set = function(key, value) saved[key] = value end, watch = function() end,
		text = function() end } }
	Mock.LoadList("Kit.xml", "ExampleAddon", ns)
	Mock.LoadList("UI/Content/Content.xml", "ExampleAddon", ns)
	Kit = ns.Kit
	W, choose = Kit.Widgets, function(key, value) Kit.Settings.Set(key, value) end
end

local LONG = "The quick brown fox jumps over the lazy dog and comes back"

local function put(widget)
	widget:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 10, -10)
	return widget
end

local function painted(have, token)
	local r, g, b = Kit.Theme.Colour(token)
	near(have[1], r, 1e-6, token)
	near(have[2], g, 1e-6, token)
	near(have[3], b, 1e-6, token)
end

local function words(text) return W.Text(UIParent, { text = text or "Words" }) end

-- From the top of the card down to the top of a thing in it.
local function below(card, part) return card:GetTop() - part:GetTop() end

describe("a card", function()
	before_boot(function() load() end)

	it("is 220 wide when nobody says it, and as high as its content", function()
		local one = put(W.Card(UIParent, { title = "Loot" }))
		eq(one:GetWidth(), 220)
		local height = one:GetHeight()
		one:Set("note", LONG)
		truthy(one:GetHeight() > height + 20, "the note wraps")
		one:Set({ width = 400, height = 90 })
		eq(one:GetWidth(), 400)
		eq(one:GetHeight(), 90)
	end)

	it("has its title with an icon or a picture of the game, then the note, the things and the buttons", function()
		local thing = words("In it")
		local acted = 0
		local one = put(W.Card(UIParent, { title = "Loot", icon = "check", note = "Two items", children = { thing },
			actions = { { text = "Take", variant = "primary", onClick = function() acted = acted + 1 end }, { text = "Leave" } } }))
		eq(below(one, one.kit.icon), 16)
		truthy(below(one, one.kit.note) > below(one, one.kit.title))
		truthy(below(one, thing) > below(one, one.kit.note))
		truthy(below(one, one.kit.row) > below(one, thing))
		eq(thing:GetWidth(), 220 - 32, "a text fills the line")
		eq(one.kit.buttons[1]:Get("variant"), "primary")
		Mock.Click(one.kit.buttons[1])
		eq(acted, 1)
		near(one.kit.buttons[2]:GetRight(), one:GetRight() - 16, 0.01, "at the end")
		one:Set("texture", "Interface\\Icons\\INV_Misc_QuestionMark")
		falsy(one.kit.icon:IsShown())
		truthy(one.kit.picture:IsShown())
		eq(one.kit.picture:GetTexture(), "Interface\\Icons\\INV_Misc_QuestionMark")
	end)

	it("leaves a button of the addon its own size", function()
		local own = W.Button(UIParent, { text = "Mine" })
		local width = own:GetWidth()
		put(W.Card(UIParent, { children = { own } }))
		eq(own:GetWidth(), width)
	end)

	it("puts the number between its title and its note", function()
		local thing = words("42")
		local one = put(W.Card(UIParent, { variant = "with-number", title = "Deaths", note = "tonight", children = { thing } }))
		truthy(below(one, thing) > below(one, one.kit.title))
		truthy(below(one, one.kit.note) > below(one, thing))
		painted(Mock.Look(one.kit.title).textColor, "text-3")
	end)

	it("is pressed only when it has onClick", function()
		local one = put(W.Card(UIParent, { title = "Loot" }))
		raises(function() Mock.Click(one) end, "not enabled")
		Mock.Hover(one)
		falsy(one.kit.flags.hover)
		eq(one.kit.parts.layer:GetAlpha(), 0)
		local clicks = 0
		one:Set("onClick", function() clicks = clicks + 1 end)
		Mock.Click(one)
		eq(clicks, 1)
		one:Set("onClick", nil)
		falsy(one.kit.flags.hover)
		raises(function() Mock.Click(one) end, "not enabled")
		eq(clicks, 1)
	end)

	it("is in the order of Tab only while it is pressed", function()
		local parent = CreateFrame("Frame", nil, UIParent)
		local form = Kit.Keys.Form(parent)
		local one = put(W.Card(UIParent, { title = "Loot", form = form }))
		falsy(form:Focus(one), "the keyboard stops on a card that does nothing")
		local clicks = 0
		one:Set("onClick", function() clicks = clicks + 1 end)
		truthy(form:Focus(one))
		truthy(one.kit.flags.focus)
		Mock.Key("ENTER")
		eq(clicks, 1)
		one:Set("onClick", function() end)
		truthy(one.kit.flags.focus, "another function is no news")
		one:Set("onClick", nil)
		falsy(one.kit.flags.focus, "the ring stays")
		falsy(one.kit.parts.ring:IsShown())
		falsy(form:Focus(one))
		deepEq(Mock.errors, {})
	end)

	it("puts its buttons in its form, after itself", function()
		local parent = CreateFrame("Frame", nil, UIParent)
		local form, other = Kit.Keys.Form(parent), Kit.Keys.Form(parent)
		local actions = { { text = "Take" }, { text = "Leave" } }
		local one = put(W.Card(UIParent, { title = "Loot", actions = actions, form = form, onClick = function() end }))
		-- where Tab goes, from the first of the form and round to it again
		local function order(of)
			local stops = { [one] = "card" }
			for i, button in ipairs(one.kit.row and one.kit.buttons or {}) do stops[button] = i end
			local function focused()
				for widget, name in pairs(stops) do
					if widget.kit.flags.focus then return widget, name end
				end
			end
			local out = {}
			if not of:Focus() then return out end
			local widget, name = focused()
			while name and name ~= out[1] do
				out[#out + 1] = name
				of:Move(widget)
				widget, name = focused()
			end
			return out
		end
		deepEq(order(form), { "card", 1, 2 })
		one:Set("form", other)
		deepEq(order(other), { "card", 1, 2 }, "another form")
		deepEq(order(form), {}, "the first form")
		one:Set("form", form)
		one:Set("actions", { { text = "Close" } })
		deepEq(order(form), { "card", 1 }, "other buttons")
		one:Set("onClick", nil)
		deepEq(order(form), { 1 }, "not pressed")
		one:Set("actions", actions)
		deepEq(order(form), { 1, 2 }, "other buttons, not pressed")
		truthy(form:Focus(one.kit.buttons[2]))
		one:Set("onClick", function() end)
		truthy(one.kit.buttons[2].kit.flags.focus, "the ring stays where it was")
		deepEq(order(form), { "card", 1, 2 }, "pressed later: the card first")
		local button = one.kit.buttons[1]
		one:Set("actions", nil)
		isNil(form.items[button], "a released button is out")
		one:Set("actions", actions)
		button = one.kit.buttons[1]
		one:Release()
		isNil(form.items[button], "out with its card")
		isNil(form.items[one], "the card too")
		deepEq(Mock.errors, {})
	end)

	it("has its words in the colour of what is selected when chosen", function()
		local one = put(W.Card(UIParent, { title = "Loot", note = "Two", chosen = true }))
		painted(Mock.Look(one.kit.title).textColor, "on-secondary-container")
		painted(Mock.Look(one.kit.note).textColor, "on-secondary-container")
		painted(Mock.Look(one.kit.parts.ground).vertexColor, "secondary-container")
	end)

	it("disables its buttons with itself", function()
		local acted = 0
		local one = put(W.Card(UIParent, { actions = { { text = "Take", onClick = function() acted = acted + 1 end } } }))
		one:Set("disabled", true)
		Mock.Click(one.kit.buttons[1])
		eq(acted, 0)
		one:Set("disabled", false)
		Mock.Click(one.kit.buttons[1])
		eq(acted, 1)
	end)

	it("gives back the things of the addon when they are taken out, and releases them with itself", function()
		local kept, gone = words(), words()
		local one = put(W.Card(UIParent, { children = { kept } }))
		local height = one:GetHeight()
		one:Set("children", nil)
		truthy(one:GetHeight() < height)
		eq(kept:Get("text"), "Words", "it was not released")
		one:Set("children", { gone })
		one:Release()
		raises(function() gone:Set("text", "x") end, "released")
		deepEq(Mock.errors, {})
	end)
end)

describe("a disclosure", function()
	before_boot(function() load() end)

	local function closed(options, parent)
		local thing = words("Under it")
		local all = { title = "More", children = { thing } }
		for key, value in pairs(options or {}) do all[key] = value end
		return put(W.Disclosure(parent or UIParent, all)), thing
	end

	local function arrow(one) return Mock.Look(one.kit.arrow).rotation or 0 end

	it("is its title until it is opened, then the things under it", function()
		local one, thing = closed()
		eq(one:GetHeight(), 32)
		falsy(thing:IsVisible())
		eq(arrow(one), 0)
		one:Set("open", true)
		truthy(thing:IsVisible())
		truthy(one:GetHeight() > 32)
		near(arrow(one), -math.pi / 2, 1e-6)
		eq(below(one, thing), 32 + 4)
		one:Set("open", false)
		Mock.Advance(1)
		falsy(thing:IsVisible())
		eq(one:GetHeight(), 32)
		eq(arrow(one), 0)
	end)

	it("is opened and closed by a click and a key, which it tells; a Set tells nothing", function()
		local told = {}
		local parent = CreateFrame("Frame", nil, UIParent)
		local form = Kit.Keys.Form(parent)
		local one = closed({ form = form, onOpen = function() told[#told + 1] = "open" end,
			onClose = function() told[#told + 1] = "close" end })
		Mock.Click(one)
		eq(one:Get("open"), true)
		Mock.Advance(1)
		Mock.Click(one)
		eq(one:Get("open"), false)
		Mock.Advance(1)
		truthy(form:Focus(one))
		Mock.Key("ENTER")
		eq(one:Get("open"), true)
		Mock.NextFrame()
		Mock.Key("SPACE")
		eq(one:Get("open"), false)
		deepEq(told, { "open", "close", "open", "close" })
		one:Set("open", true)
		one:Set("open", false)
		eq(#told, 4)
	end)

	it("fades what is under it in and out, and shrinks only when it has gone", function()
		local one, thing = closed()
		Mock.NextFrame()
		one:Set("open", true)
		local high = one:GetHeight()
		truthy(one.kit.body:IsShown())
		Mock.Advance(1)
		one:Set("open", false)
		Mock.Advance(0.02)
		truthy(thing:IsVisible(), "it is still going")
		eq(one:GetHeight(), high)
		Mock.Advance(1)
		falsy(thing:IsVisible())
		eq(one:GetHeight(), 32)
		-- opened again before it has gone
		one:Set("open", true)
		one:Set("open", false)
		one:Set("open", true)
		Mock.Advance(1)
		truthy(thing:IsVisible())
		eq(one:GetHeight(), high)
		deepEq(Mock.errors, {})
	end)

	it("does it at once with the animations off", function()
		choose("animations", false)
		local one, thing = closed()
		one:Set("open", true)
		truthy(thing:IsVisible())
		one:Set("open", false)
		falsy(thing:IsVisible())
		eq(one:GetHeight(), 32)
	end)

	it("does not shrink under the button, as what only is pressed does, and has no onClick", function()
		local one = closed({ open = true })
		local pressed, press = 0, Kit.Motion.Press
		Kit.Motion.Press = function(...) pressed = pressed + 1 return press(...) end
		Mock.Hover(one)
		Mock.MouseDown(one)
		Mock.MouseUp(one)
		Kit.Motion.Press = press
		eq(pressed, 0)
		raises(function() one:Set("onClick", function() end) end, "no option onClick")
	end)

	it("answers only on the line of its title", function()
		local one = closed({ open = true })
		local function bottom() return Mock.Look(one).hitInsets[4] end
		eq(bottom(), one:GetHeight() - 32)
		eq(one.kit.parts.ground:GetHeight(), 32)
		one:Set("open", false)
		Mock.Advance(1)
		eq(bottom(), 0)
	end)

	it("closes the others of an accordion, and a player hears it", function()
		local box = CreateFrame("Frame", nil, UIParent)
		box:SetSize(300, 400)
		box:SetPoint("CENTER")
		local told = 0
		local function onClose() told = told + 1 end
		local a = closed({ variant = "accordion", open = true, onClose = onClose }, box)
		local b = closed({ variant = "accordion", onClose = onClose }, box)
		local alone = closed({ open = true }, box)
		local elsewhere = closed({ variant = "accordion", open = true })
		Mock.Click(b)
		eq(a:Get("open"), false)
		eq(b:Get("open"), true)
		eq(alone:Get("open"), true, "only of an accordion")
		eq(elsewhere:Get("open"), true, "only under the same parent")
		eq(told, 1)
		a:Set("open", true)
		eq(b:Get("open"), false)
		eq(told, 1, "a Set tells nothing")
	end)

	it("is as wide as its anchors say, with what is under it inside", function()
		local box = CreateFrame("Frame", nil, UIParent)
		box:SetSize(300, 400)
		box:SetPoint("CENTER")
		local thing = words(LONG .. " " .. LONG)
		local one = W.Disclosure(box, { title = LONG, children = { thing }, open = true })
		one:SetPoint("TOPLEFT")
		one:SetPoint("TOPRIGHT")
		Mock.NextFrame()
		eq(one:GetWidth(), 300)
		eq(thing:GetWidth(), 300 - 32 - 8)
		truthy(thing:GetHeight() > 20, "the text wraps")
		eq(one:GetHeight(), 32 + 4 + thing:GetHeight() + 12)
	end)

	it("releases what is under it with itself, and is closed when used again", function()
		local one, thing = closed({ open = true })
		one:Release()
		raises(function() thing:Set("text", "x") end, "released")
		local again = W.Disclosure(UIParent, { title = "Other" })
		eq(again, one)
		eq(again:Get("open"), false)
		eq(again:GetHeight(), 32)
		deepEq(Mock.errors, {})
	end)
end)

describe("the lines of an accordion", function()
	before_boot(function() load() end)

	local function item(parent, title, variant)
		return W.Disclosure(parent, { variant = variant or "accordion", title = title })
	end

	-- Which of them have a line under them.
	local function lines(...)
		local out = {}
		for i, one in ipairs({ ... }) do out[i] = one.kit.line:IsShown() and 1 or 0 end
		return out
	end

	local function column()
		local frame = CreateFrame("Frame", nil, UIParent)
		frame:SetSize(300, 400)
		frame:SetPoint("CENTER")
		local a, b, c = item(frame, "A"), item(frame, "B"), item(frame, "C")
		local all = W.Layout(frame, { variant = "column", children = { a, b, c } })
		all:SetPoint("TOPLEFT")
		return all, a, b, c, frame
	end

	it("are between the items, never under the last one", function()
		local all, a, b, c = column()
		deepEq(lines(a, b, c), { 1, 1, 0 })
		c:Hide()
		deepEq(lines(a, b), { 1, 0 }, "the last one hidden")
		c:Show()
		deepEq(lines(a, b, c), { 1, 1, 0 })
		local d = item(all, "D")
		all:Add(d)
		deepEq(lines(a, b, c, d), { 1, 1, 1, 0 }, "one added")
		d:Release()
		deepEq(lines(a, b, c), { 1, 1, 0 }, "the last one released")
		b:Set("variant", "one")
		deepEq(lines(a, b, c), { 1, 0, 0 }, "another variant has none")
		c:Set("variant", "one")
		deepEq(lines(a, b, c), { 0, 0, 0 })
		b:Set("variant", "accordion")
		c:Set("variant", "accordion")
		deepEq(lines(a, b, c), { 1, 1, 0 })
		all:Set("children", { c, a, b })
		deepEq(lines(c, a, b), { 1, 1, 0 }, "in the order of the column")
	end)

	it("follow also the items of a window that no layout holds", function()
		local frame = CreateFrame("Frame", nil, UIParent)
		frame:SetSize(300, 400)
		frame:SetPoint("CENTER")
		local a = item(frame, "A")
		a:SetPoint("TOPLEFT")
		deepEq(lines(a), { 0 })
		local b = item(frame, "B")
		b:SetPoint("TOPLEFT", a, "BOTTOMLEFT")
		deepEq(lines(a, b), { 1, 0 })
		b:Hide()
		deepEq(lines(a), { 0 })
		b:Show()
		deepEq(lines(a, b), { 1, 0 })
		b:Release()
		deepEq(lines(a), { 0 })
		deepEq(Mock.errors, {})
	end)
end)
