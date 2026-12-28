-- The family Content: Card and Accordion, what each does beside what every component does (test_components.lua).
local ns, Kit, W, choose, prefixes = nil, nil, nil, nil, 0

local function load(style)
	prefixes = prefixes + 1
	local saved = {}
	ns = { KitSettings = { name = "Example Addon", prefix = "ExampleContent" .. prefixes, style = style, path = "Interface\\AddOns\\ExampleAddon\\",
		get = function(key) return saved[key] end, set = function(key, value) saved[key] = value end, watch = function() end,
		text = function() end } }
	Mock.LoadList("Kit.xml", "ExampleAddon", ns)
	Mock.LoadFamily("UI/Content/Content.xml", "ExampleAddon", ns)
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
		return put(W.Accordion(parent or UIParent, all)), thing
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
		local one = W.Accordion(box, { title = LONG, children = { thing }, open = true })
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
		local again = W.Accordion(UIParent, { title = "Other" })
		eq(again, one)
		eq(again:Get("open"), false)
		eq(again:GetHeight(), 32)
		deepEq(Mock.errors, {})
	end)
end)

describe("the lines of an accordion", function()
	before_boot(function() load() end)

	local function item(parent, title, variant)
		return W.Accordion(parent, { variant = variant or "accordion", title = title })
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

describe("a list", function()
	before_boot(function() load() end)

	local function many(n, extra)
		local list = {}
		for i = 1, n do
			list[i] = { id = "id" .. i, text = "Row " .. i }
			if extra then extra(list[i], i) end
		end
		return list
	end

	local function list(options)
		options.width = options.width or 200
		local one = put(W.List(UIParent, options))
		return one, one.kit.pane
	end

	local function row(one, index) return one.kit.rows:Of(index) end

	local function shownRows(one)
		local count = 0
		one.kit.rows:Each(function() count = count + 1 end)
		return count
	end

	local function made(one) return #one.kit.rows.frames end

	local function press(key)
		Mock.Key(key)
		Mock.NextFrame()
	end

	-- The list in a form of an open window, with the keyboard.
	local function keyboard(options)
		local window = CreateFrame("Frame", nil, UIParent)
		window:SetSize(400, 400)
		window:SetPoint("CENTER")
		Kit.Keys.Opened(window, function(frame) frame:Hide() end)
		local form = Kit.Keys.Form(window)
		options.width, options.form = 200, form
		local one = W.List(window, options)
		one:SetPoint("TOPLEFT")
		form:Focus(one)
		return one, one.kit.pane, window
	end

	it("makes only the rows in sight, and uses them again while it scrolls", function()
		local one, pane = list({ choices = many(10000), visibleRows = 6 })
		eq(one:GetHeight(), 6 * 32)
		eq(shownRows(one), 6)
		truthy(made(one) <= 7)
		truthy(pane.bar:IsShown())
		for _ = 1, 40 do Mock.Wheel(row(one, math.floor(pane:Offset() / 32) + 2), -1) end
		truthy(made(one) <= 7, "no more are made")
		eq(pane:Offset(), 40 * 48)
		truthy(row(one, 61), "the rows are those of the place")
		eq(row(one, 61).kit.label:GetText(), "Row 61")
		isNil(row(one, 1))
		pane:To(1000000)
		eq(row(one, 10000).kit.label:GetText(), "Row 10000")
		near(row(one, 10000):GetBottom(), one:GetBottom(), 1e-6, "the last one ends at the bottom")
	end)

	it("has no bar and takes no wheel when all is seen", function()
		local one, pane = list({ choices = many(3) })
		falsy(pane.bar:IsShown())
		raises(function() Mock.Wheel(row(one, 1), -1) end, "takes the wheel")
		near(row(one, 1):GetWidth(), 200, 1e-6)
		one:Set("choices", many(30))
		near(row(one, 1):GetWidth(), 200 - Kit.Scroll.LANE, 1e-6, "room for the bar")
	end)

	it("takes a row at a click and tells it once, never at a Set", function()
		local heard, onChange = {}, nil
		onChange = function(_, value) heard[#heard + 1] = value end
		local one = list({ choices = many(4), onChange = onChange })
		Mock.Click(row(one, 2))
		Mock.Click(row(one, 2))
		deepEq(heard, { "id2" })
		eq(one:Get("value"), "id2")
		painted(Mock.Look(row(one, 2).kit.parts.ground).vertexColor, "secondary-container")
		painted(Mock.Look(row(one, 2).kit.label).textColor, "on-secondary-container")
		one:Set("value", "id3")
		deepEq(heard, { "id2" })
		truthy(row(one, 3).kit.flags.selected)
		falsy(row(one, 2).kit.flags.selected)
	end)

	it("takes and leaves many with multiple, and gives a copy", function()
		local heard = {}
		local one = list({ choices = many(4), multiple = true, onChange = function(_, value) heard[#heard + 1] = value end })
		Mock.Click(row(one, 1))
		Mock.Click(row(one, 3))
		Mock.Click(row(one, 1))
		deepEq(heard, { { "id1" }, { "id1", "id3" }, { "id3" } })
		heard[3][1] = "changed by the addon"
		deepEq(one:Get("value"), { "id3" })
		truthy(row(one, 3).kit.flags.selected)
	end)

	it("passes over a disabled row, with the pointer and with the keyboard", function()
		local data = many(5, function(item, i) item.disabled = i == 1 or i == 3 or nil end)
		local one = keyboard({ choices = data, onChange = function() end })
		Mock.Click(row(one, 3))
		isNil(one:Get("value"))
		one:Get("form"):Focus(one)   -- a click takes the keyboard away, as for every control
		press("DOWN")
		press("SPACE")
		eq(one:Get("value"), "id4", "from the second, down passes the third")
		press("UP")
		press("ENTER")
		eq(one:Get("value"), "id2")
		press("HOME")
		press("SPACE")
		eq(one:Get("value"), "id2", "the first that can be taken")
		press("END")
		press("SPACE")
		eq(one:Get("value"), "id5")
		painted(Mock.Look(row(one, 1).kit.label).textColor, "text-1")
		near(Mock.Look(row(one, 1).kit.label).textColor[4], 0.55, 1e-6)
	end)

	it("is one stop of Tab, and moves with the arrows, the pages, Home and End", function()
		local one, pane = keyboard({ choices = many(100), visibleRows = 5 })
		truthy(row(one, 1).kit.flags.focus, "the ring is on the first row")
		truthy(row(one, 1).kit.parts.ring:IsShown())
		press("DOWN")
		eq(one.kit.cursor, 2)
		isNil(one:Get("value"), "moving takes nothing")
		press("PAGEDOWN")
		eq(one.kit.cursor, 6)
		truthy(pane:Offset() > 0)
		press("PAGEUP")
		eq(one.kit.cursor, 2)
		press("END")
		eq(one.kit.cursor, 100)
		truthy(row(one, 100).kit.flags.focus)
		eq(pane:Offset(), 100 * 32 - pane.high)
		press("HOME")
		eq(one.kit.cursor, 1)
		eq(pane:Offset(), 0)
		press("UP")
		eq(one.kit.cursor, 1)
		pane:To(1000)
		press("DOWN")
		truthy(row(one, 2), "the cursor comes back into sight")
		Mock.Key("TAB")
		Mock.NextFrame()
		eq(one.kit.cursor, 2)
	end)

	it("starts the keyboard on what is chosen", function()
		local one, pane = keyboard({ choices = many(100), value = "id50", visibleRows = 5 })
		eq(one.kit.cursor, 50)
		truthy(row(one, 50), "in sight")
		truthy(pane:Offset() > 0)
	end)

	it("keeps the place and the choice when the data are given again", function()
		local data = many(100)
		local one, pane = list({ choices = data, value = "id40", visibleRows = 5 })
		pane:To(1200)
		one:Set("choices", many(100))
		eq(pane:Offset(), 1200)
		eq(one:Get("value"), "id40")
		truthy(row(one, 40).kit.flags.selected)
		-- a row more at the top: the choice goes with its row
		table.insert(data, 1, { id = "new", text = "New" })
		one:Set("choices", data)
		truthy(row(one, 41).kit.flags.selected)
		one:Set("choices", many(10))
		eq(pane:Offset(), 10 * 32 - pane.high, "not past the end")
		eq(one:Get("value"), "id40", "the addon's value stays")
		one:Set("choices", {})
		eq(pane:Offset(), 0)
		eq(shownRows(one), 0)
		deepEq(Mock.errors, {})
	end)

	it("keeps the keyboard on its row when the data change under it", function()
		local one = keyboard({ choices = many(10) })
		press("DOWN")
		press("DOWN")
		local data = many(10)
		table.insert(data, 1, { id = "new", text = "New" })
		one:Set("choices", data)
		eq(one.kit.cursor, 4)
		one:Set("choices", many(2))
		eq(one.kit.cursor, 2)
		press("DOWN")
		eq(one.kit.cursor, 2)
		one:Set("choices", {})
		press("DOWN")
		press("SPACE")
		deepEq(Mock.errors, {})
	end)

	it("stays at a right place when the data change while the thumb is held", function()
		local one, pane = list({ choices = many(100), visibleRows = 5 })
		local scale = pane.bar:GetEffectiveScale()
		local function point(y) Mock.MoveMouse((pane.bar:GetLeft() + 1) * scale, (pane.bar:GetTop() - y) * scale) end
		point(2)
		Mock.MouseDown(pane.bar)
		point(150)
		Mock.NextFrame()
		one:Set("choices", many(8))
		Mock.NextFrame()
		truthy(pane:Offset() <= 8 * 32 - pane.high)
		truthy(row(one, 8))
		one:Set("choices", many(2))
		point(100)
		Mock.NextFrame()
		eq(pane:Offset(), 0)
		Mock.MouseUp(pane.bar)
		deepEq(Mock.errors, {})
	end)

	it("says when it is empty", function()
		local one = list({ choices = {}, empty = "Nobody yet" })
		truthy(one.kit.empty:IsShown())
		eq(one.kit.empty:GetText(), "Nobody yet")
		falsy(one:IsEnabled(), "nothing for the keyboard")
		one:Set("choices", many(1))
		falsy(one.kit.empty:IsShown())
		truthy(one:IsEnabled())
	end)

	it("waits with a spinner, and comes back where it was", function()
		local one, pane = list({ choices = many(50), visibleRows = 5 })
		pane:To(320)
		one:Set("loading", true)
		falsy(pane.frame:IsShown())
		truthy(one.kit.spinner)
		falsy(one:IsEnabled())
		one:Set("loading", false)
		isNil(one.kit.spinner)
		eq(pane:Offset(), 320)
		truthy(pane.frame:IsShown())
	end)

	it("answers to nothing when it is disabled", function()
		local told = 0
		local one, pane = list({ choices = many(50), disabled = true, onChange = function() told = told + 1 end })
		Mock.Click(row(one, 1))
		eq(told, 0)
		raises(function() Mock.Wheel(row(one, 1), -1) end, "takes the wheel")
		one:Set("disabled", false)
		Mock.Click(row(one, 1))
		eq(told, 1)
	end)

	it("cuts a long row to one line, inside its width", function()
		local one = list({ choices = { { id = 1, text = LONG, badge = "12", note = LONG } }, width = 120 })
		local part = row(one, 1)
		eq(part:GetHeight(), 44, "two lines")
		for _, words in ipairs({ part.kit.label, part.kit.note, part.kit.ending }) do
			truthy(words:GetWidth() <= part:GetWidth())
			truthy(words:GetRight() <= part:GetRight() + 1e-6)
		end
	end)

	it("has the icons only in its variant", function()
		local data = { { id = 1, text = "One", icon = "check" } }
		local one = list({ choices = data })
		falsy(row(one, 1).kit.icon:IsShown())
		local two = list({ choices = data, variant = "with-icons" })
		truthy(row(two, 1).kit.icon:IsShown())
	end)

	it("lets the addon draw its rows, made once and filled for each datum", function()
		local frames, filled, pressed = 0, {}, {}
		local data = many(50)
		local one = list({ rows = data, rowHeight = 20, visibleRows = 4,
			makeRow = function(_, frame)
				frames = frames + 1
				frame.words = frame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
				frame.words:SetPoint("LEFT")
			end,
			fillRow = function(_, frame, datum, index)
				frame.words:SetText(datum.text)
				filled[#filled + 1] = index
			end,
			onRowClick = function(_, datum, button) pressed[#pressed + 1] = datum.id .. " " .. button end })
		eq(one:GetHeight(), 80)
		eq(frames, 4)
		deepEq(filled, { 1, 2, 3, 4 })
		filled = {}
		one.kit.pane:To(20)
		deepEq(filled, { 5 }, "one row more is filled")
		truthy(frames <= 5)
		Mock.Click(row(one, 2))
		Mock.Click(row(one, 3), "RightButton")
		deepEq(pressed, { "id2 LeftButton", "id3 RightButton" })
		isNil(one:Get("value"), "rows that only are pressed are not chosen")
		eq(one:Get("rows"), data)
		eq(row(one, 2).kit.content.words:GetText(), "Row 2")
	end)

	it("chooses rows of the addon when it hears the change", function()
		local heard = {}
		local one = list({ rows = many(5), onChange = function(_, value) heard[#heard + 1] = value end,
			onRowClick = function(self) heard[#heard + 1] = "row " .. self:Get("value") end })
		Mock.Click(row(one, 2))
		Mock.Click(row(one, 3), "RightButton")
		deepEq(heard, { "id2", "row id2", "row id2" })
	end)

	it("takes data that are texts, and hidden ones", function()
		local one = list({ rows = { "one", Mock.Secret("two"), { id = 3, text = Mock.Secret("three"), badge = Mock.Secret(9),
			note = Mock.Secret("note"), icon = "check" } }, variant = "with-icons", empty = Mock.Secret("none") })
		eq(row(one, 1).kit.label:GetText(), "one")
		truthy(issecretvalue(row(one, 2).kit.label:GetText()))
		truthy(issecretvalue(row(one, 3).kit.ending:GetText()))
		one:Set("rows", {})
		one:Set("rows", { "again" })
		deepEq(Mock.errors, {})
	end)

	it("stays still under what is opened over it: neither the wheel nor the keys move it", function()
		local one, pane, window = keyboard({ choices = many(100), visibleRows = 5 })
		press("DOWN")
		local scale = one:GetEffectiveScale()
		local x, y = (one:GetLeft() + 20) * scale, (one:GetBottom() + 20) * scale
		local over = Mock.Under(x, y, "wheel")
		eq(over, pane.frame, "the list takes the wheel")

		-- what a dialog is: a frame over the window that takes the mouse, the wheel and the keys
		local veil = CreateFrame("Frame", nil, UIParent)
		veil:SetAllPoints(UIParent)
		veil:SetFrameStrata("DIALOG")
		veil:EnableMouse(true)
		veil:EnableMouseWheel(true)
		veil:SetScript("OnMouseWheel", function() end)
		Kit.Keys.Opened(veil, function(frame) frame:Hide() end)

		eq(Mock.Under(x, y, "wheel"), veil)
		eq(Mock.Under(x, y, "mouse"), veil)
		local offset, cursor = pane:Offset(), one.kit.cursor
		Mock.Wheel(Mock.Under(x, y, "wheel"), -1)
		for _, key in ipairs({ "DOWN", "PAGEDOWN", "END", "SPACE" }) do press(key) end
		eq(pane:Offset(), offset)
		eq(one.kit.cursor, cursor)
		isNil(one:Get("value"))
		falsy(row(one, cursor).kit.flags.focus, "no ring under a dialog")

		press("ESCAPE")
		falsy(veil:IsShown())
		truthy(window:IsShown())
		press("DOWN")
		eq(one.kit.cursor, cursor + 1, "the keyboard is back")
	end)

	it("is there when a fight starts while it has the keyboard", function()
		local one, pane = keyboard({ choices = many(50) })
		Mock.EnterCombat()
		Mock.Wheel(row(one, 2), -1)
		Mock.Click(row(one, 3))
		one:Set("choices", many(60))
		press("DOWN")
		Mock.LeaveCombat()
		truthy(pane:Offset() > 0)
		deepEq(Mock.errors, {})
		deepEq(Mock.blocked, {})
	end)

	it("is used again as a new one", function()
		local one, pane = list({ choices = many(100), value = "id3", multiple = true, visibleRows = 4 })
		pane:To(500)
		Mock.Hover(row(one, 17))
		one:Release()
		local again = list({ choices = many(100) })
		eq(again, one)
		eq(again.kit.pane:Offset(), 0)
		isNil(again:Get("value"))
		again.kit.rows:Each(function(part)
			falsy(part.kit.flags.selected)
			falsy(part.kit.flags.hover)
		end)
		deepEq(Mock.errors, {})
	end)
end)

describe("a sheet", function()
	before_boot(function() load() end)

	local ROWS = { { title = "How to ask" }, { text = "Level", value = "70" }, { text = "A much longer name of a thing", value = LONG },
		"Bring potions.", { text = LONG, token = "warning" } }

	local function blocks(one)
		local out = {}
		for i = 1, one.kit.used do out[i] = one.kit.words[i] end
		return out
	end

	local function gap(upper, lower) return upper:GetBottom() - lower:GetTop() end

	it("is its text, then a block for each row: headings, paragraphs and, in the list, lines with a dot", function()
		local one = put(W.Sheet(UIParent, { text = "Read this.\nAll of it.", rows = { { title = "Loot" }, "First", { text = "Second" } } }))
		local words_ = blocks(one)
		eq(#words_, 4)
		eq(words_[1]:GetText(), "Read this.\nAll of it.")
		eq(words_[2]:GetText(), "Loot")
		eq(words_[4]:GetText(), "Second")
		eq(one:GetWidth(), 280)
		truthy(one:GetHeight() >= words_[1]:GetStringHeight() + words_[2]:GetStringHeight())
		eq(one.kit.dotted, 0)
		near(gap(words_[1], words_[2]), 8, 0.01)
		one:Set("variant", "list")
		words_ = blocks(one)
		eq(one.kit.dotted, 2)
		truthy(one.kit.dots[1]:IsShown())
		truthy(words_[3]:GetLeft() > words_[1]:GetLeft(), "after its dot")
		near(gap(words_[3], words_[4]), 4, 0.01, "the lines of a list are closer")
		eq(words_[1]:GetLeft(), words_[2]:GetLeft(), "the text and a heading have no dot")
		one:Set("variant", "text")
		eq(one.kit.dotted, 0)
		falsy(one.kit.dots[1]:IsShown())
	end)

	it("has names and values side by side, the names as wide as the widest, at most half", function()
		local one = put(W.Sheet(UIParent, { variant = "name-and-value", rows = ROWS, width = 300 }))
		local words_ = blocks(one)
		eq(#words_, 7)
		local name, value = words_[2], words_[3]
		eq(name:GetText(), "Level")
		eq(value:GetText(), "70")
		near(name:GetTop(), value:GetTop(), 0.01)
		truthy(name:GetRight() < value:GetLeft())
		near(value:GetRight(), one:GetRight(), 0.01)
		truthy(name:GetWidth() <= 142, "at most half")
		truthy(words_[4]:GetStringHeight() > name:GetStringHeight() or words_[5]:GetStringHeight() > name:GetStringHeight(), "long lines go on")
		painted(Mock.Look(name).textColor, "text-3")
		painted(Mock.Look(words_[7]).textColor, "warning")
		near(words_[6]:GetWidth(), 300, 0.01, "a text is as wide as the page")
		one:Set("wrap", false)
		words_ = blocks(one)
		truthy(words_[5]:IsTruncated(), "cut on one line")
		eq(words_[5]:GetStringHeight(), name:GetStringHeight())
	end)

	it("shows a text the game hides on one line, and never reads it", function()
		local secret = Mock.Secret("a very long hidden text that would be more than one line in a narrow page")
		local one = put(W.Sheet(UIParent, { variant = "name-and-value", text = secret, width = 200,
			rows = { { text = secret, value = secret }, { title = secret }, secret } }))
		truthy(issecretvalue(blocks(one)[1]:GetText()))
		truthy(one:GetHeight() < 200)
		one:Set("wrap", true)
		one:Set("variant", "list")
		deepEq(Mock.errors, {})
	end)

	it("scrolls what does not fit where its height or its anchors hold it", function()
		local rows = {}
		for i = 1, 30 do rows[i] = "Line " .. i end
		local one = put(W.Sheet(UIParent, { rows = rows, width = 200, height = 100 }))
		eq(one:GetHeight(), 100)
		truthy(one.kit.pane.bar:IsShown())
		near(blocks(one)[1]:GetWidth(), 200 - Kit.Scroll.LANE, 0.01)
		Mock.Wheel(one.kit.pane.frame, -1)
		truthy(one.kit.pane:Offset() > 0)
		one:Set("rows", { "Only one" })
		falsy(one.kit.pane.bar:IsShown())
		eq(one.kit.pane:Offset(), 0)
		near(blocks(one)[1]:GetWidth(), 200, 0.01)
		one:Set("height", nil)
		truthy(one:GetHeight() < 100)
		one:SetPoint("BOTTOM", UIParent, "TOP", 0, -400)
		eq(one:GetHeight(), 390, "as high as its anchors")
	end)

	it("measures its names again after a hidden one, and hides what is left of the page before", function()
		local rows = { { text = "Level", value = "70" } }
		local one = put(W.Sheet(UIParent, { variant = "name-and-value", width = 300, rows = rows }))
		local left = blocks(one)[2]:GetLeft()
		one:Set("rows", { { text = Mock.Secret("x"), value = "1" } })
		truthy(blocks(one)[2]:GetLeft() > left, "a hidden name has half the page")
		one:Set("rows", rows)
		eq(blocks(one)[2]:GetLeft(), left)
		one:Set("rows", { "a", "b", "c" })
		local third = blocks(one)[3]
		one:Set("rows", { "a" })
		falsy(third:IsShown())
		eq(third:GetText(), nil)
		deepEq(Mock.errors, {})
	end)

	it("is released and used again empty", function()
		local one = put(W.Sheet(UIParent, { variant = "list", rows = { "One", "Two" }, text = "Head", height = 30, width = 100 }))
		one:Release()
		local again = put(W.Sheet(UIParent))
		eq(again, one)
		eq(again.kit.used, 0)
		falsy(again.kit.words[1]:IsShown())
		falsy(again.kit.dots[1]:IsShown())
		eq(again.kit.pane:Offset(), 0)
		eq(again:GetWidth(), 280)
	end)
end)
