-- The family Navigation: Menu, Tabs and Navigation, what each does beside what every component does (test_components.lua) and every menu (test_popup.lua).
local ns, Kit, W, choose, prefixes, words = nil, nil, nil, nil, 0, nil

local function load(style)
	prefixes = prefixes + 1
	local saved = {}
	words = { KIT_MORE = "More", KIT_NOTHING_FOUND = "Nothing found", KIT_SEARCH = "Search" }
	ns = { KitSettings = { name = "Example Addon", prefix = "ExampleNavigation" .. prefixes, style = style,
		path = "Interface\\AddOns\\ExampleAddon\\", get = function(key) return saved[key] end,
		set = function(key, value) saved[key] = value end, watch = function() end, text = function(key) return words[key] end } }
	Mock.LoadList("Kit.xml", "ExampleAddon", ns)
	Mock.LoadList("UI/Navigation/Navigation.xml", "ExampleAddon", ns)
	Kit = ns.Kit
	W, choose = Kit.Widgets, function(key, value) Kit.Settings.Set(key, value) end
end

local function panel()
	for _, child in ipairs({ UIParent:GetChildren() }) do
		if child.kit and child.kit.rows and child:IsShown() then return child end
	end
end

local function press(key)
	local who = Mock.Key(key)
	Mock.NextFrame()
	return who
end

local function window(width, height)
	local frame = CreateFrame("Frame", nil, UIParent)
	frame:SetSize(width or 300, height or 200)
	frame:SetPoint("CENTER")
	return frame
end

local function painted(region, token, alpha)
	local r, g, b = Kit.Theme.Colour(token)
	local look = Mock.Look(region)
	local have = look.textColor or look.vertexColor
	near(have[1], r, 1e-6, token)
	near(have[2], g, 1e-6, token)
	near(have[3], b, 1e-6, token)
	if alpha then near(have[4], alpha, 1e-6, token .. ": opacity") end
end

-- The words of the rows of a panel, in order.
local function said(of)
	local out = {}
	of.kit.rows:Each(function(part, index) out[index] = part.kit.label:GetText() end)
	return out
end

local function some(...)
	local out = {}
	for i, text in ipairs({ ... }) do out[i] = { id = text:lower(), text = text } end
	return out
end

describe("a menu", function()
	before_boot(function() load() end)

	it("lies in the page while `open` is not said, and its choices tell by themselves", function()
		local heard = {}
		local list = some("Edit", "Copy")
		list[2].onClick = function(who, id) heard[#heard + 1] = { who, id } end
		local menu = W.Menu(window(), { choices = list })
		menu:SetPoint("TOPLEFT")
		isNil(panel())
		isNil(menu:Get("open"))
		deepEq(said(menu.kit.panel), { "Edit", "Copy" })
		eq(menu:GetHeight(), 2 * 32 + 8)
		Mock.Click(menu.kit.panel.kit.rows:Of(2))
		eq(heard[1][1], menu)
		eq(heard[1][2], "copy")
		isNil(list[1].index, "the list of the addon is not written in")
		raises(function() Mock.Wheel(menu.kit.panel, -1) end, "takes the wheel")   -- the page that holds it still scrolls
		menu:Set("open", true)
		Mock.Wheel(panel(), -1)   -- over the page it stops there
	end)

	it("opens beside its parent when it is told, tells nobody of a Set, and says when the player closed it", function()
		local closed = 0
		local row = W.Button(UIParent, { text = "Row" })
		row:SetPoint("CENTER")
		local menu = W.Menu(row, { choices = some("Edit", "Copy"), open = false, onClose = function(who)
			eq(who:Get("open"), false)
			closed = closed + 1
		end })
		isNil(panel())
		menu:Set("open", true)
		eq(menu:Get("open"), true)
		near(panel():GetTop(), row:GetBottom() - 4, 0.01)
		menu:Set("open", false)
		isNil(panel())
		eq(closed, 0)
		menu:Set("open", true)
		press("ESCAPE")
		isNil(panel())
		eq(menu:Get("open"), false)
		eq(closed, 1)
		-- the button of the addon that opens and closes it
		row:Set("onClick", function() menu:Set("open", not menu:Get("open")) end)
		Mock.Click(row)
		notNil(panel())
		Mock.Click(row)
		isNil(panel(), "the click that closes it does not open it again")
		menu:Set("side", "right")
		Mock.Click(row)
		near(panel():GetLeft(), row:GetRight() + 4, 0.01)
		row:Hide()
		isNil(panel())
	end)

	it("opens beside the place it was given, when it has one", function()
		local frame = window(400, 300)
		local menu = W.Menu(frame, { choices = some("Edit"), open = false })
		menu:SetPoint("TOPLEFT", 100, -50)
		menu:Set("open", true)
		near(panel():GetLeft(), frame:GetLeft() + 100, 0.01)
	end)

	it("from a right click opens at the pointer, inside the screen, and again elsewhere with the next one", function()
		local frame = window(600, 500)
		frame:EnableMouse(true)
		local menu = W.Menu(frame, { variant = "from-right-click", choices = some("Edit", "Copy", "Delete"), open = false })
		frame:SetScript("OnMouseUp", function(_, button) if button == "RightButton" then menu:Set("open", true) end end)
		local function at(x, y)
			Mock.MoveMouse(x, y)
			Mock.Fire("GLOBAL_MOUSE_DOWN", "RightButton")
			frame:GetScript("OnMouseUp")(frame, "RightButton")
		end
		at(300, 400)
		near(panel():GetLeft(), 300, 0.01)
		near(panel():GetTop(), 400, 0.01)
		at(500, 300)
		near(panel():GetLeft(), 500, 0.01, "the press closed the first")
		eq(menu:Get("open"), true)
		local wide = UIParent:GetWidth()
		at(wide - 5, 10)
		truthy(panel():GetRight() <= wide)
		truthy(panel():GetBottom() >= 0)
		-- it stays where it opened when the pointer goes to a choice
		local left = panel():GetLeft()
		Mock.MoveMouse(200, 200)
		Mock.NextFrame()
		near(panel():GetLeft(), left, 0.01)
		-- a left press on what it was opened from is a press outside
		Mock.MoveMouse(400, 384)
		Mock.Fire("GLOBAL_MOUSE_DOWN", "LeftButton")
		isNil(panel())
	end)

	it("draws the chosen one with a veil and a check, and for sorting with an arrow down or up", function()
		local list = some("Name", "Level")
		list[2].chosen = true
		local menu = W.Menu(window(), { choices = list })
		menu:SetPoint("TOPLEFT")
		local one, two = menu.kit.panel.kit.rows:Of(1).kit, menu.kit.panel.kit.rows:Of(2).kit
		falsy(one.sign:IsShown() or one.parts.ground:IsShown())
		truthy(two.sign:IsShown() and two.parts.ground:IsShown())
		painted(two.parts.ground, "control-active", Kit.ThemeData.veils.menuChosen)
		painted(two.label, "text-1")
		local function picture() return Mock.Look(two.sign).texCoord end
		local check = CopyTable(picture())
		menu:Set("variant", "for-sorting")
		local down = CopyTable(picture())
		falsy(down[1] == check[1] and down[3] == check[3])
		list[2].descending = false
		menu:Set("choices", list)
		falsy(picture()[1] == down[1] and picture()[3] == down[3])
	end)

	it("has the keys in the page too, where it is one stop of Tab; closed or over the page it is none", function()
		local frame, taken = window(), nil
		local form = Kit.Keys.Form(frame)
		local list = some("Edit", "Copy")
		list[2].onClick = function(_, id) taken = id end
		local menu = W.Menu(frame, { choices = list, form = form })
		menu:SetPoint("TOPLEFT")
		truthy(form:Focus())
		truthy(menu.kit.panel.kit.rows:Of(1).kit.flags.focus)
		press("DOWN")
		press("ENTER")
		eq(taken, "copy")
		press("ESCAPE")
		falsy(menu.kit.panel.kit.rows:Of(2).kit.flags.focus, "the keyboard left it")
		menu:Set("open", false)
		falsy(form:Focus())
		menu:Set("open", nil)
		truthy(form:Focus())
	end)

	it("searches: the letters filter, whatever their case and colour, and nothing found is said with the words of the addon", function()
		local row = window(100, 30)
		local list = some("Guerriero", "Élite", "Mago")
		list[3].text = "|cff112233Mago|r"
		local taken
		list[3].onClick = function(_, id) taken = id end
		local menu = W.Menu(row, { choices = list, search = true, open = false })
		menu:Set("open", true)
		local field = panel().kit.field
		eq(field:Get("placeholder"), "Search")
		truthy(field.kit.edit:HasFocus(), "the player writes at once")
		Mock.Type("é")
		deepEq(said(panel()), { "Élite" })
		falsy(panel().kit.none:IsShown())
		field:Set("value", nil)
		Mock.Type("112")
		deepEq(said(panel()), {}, "the code of a colour is not a word")
		eq(panel().kit.none:GetText(), "Nothing found")
		truthy(panel().kit.none:IsShown())
		words.KIT_NOTHING_FOUND = nil
		Mock.Type("3")
		falsy(panel().kit.none:IsShown(), "no words of the kit")
		-- Escape closes the menu with one press, from the field
		press("ESCAPE")
		isNil(panel())
		-- nothing of the search stays, and Enter takes the first that was found
		menu:Set("open", true)
		eq(#said(panel()), 3)
		Mock.Type("ma")
		press("ENTER")
		eq(taken, "mago")
		isNil(panel())
		deepEq(Mock.errors, {})
	end)

	it("the arrows go from the field to the choices, and a hidden text stays in the search", function()
		local row = window(100, 30)
		local list = some("One", "Two", "Three")
		list[2].text = Mock.Secret("Two")
		local menu = W.Menu(row, { choices = list, search = true, open = true })
		press("DOWN")
		press("DOWN")
		truthy(panel().kit.rows:Of(2).kit.flags.focus)
		Mock.Type("thr")
		eq(#panel().kit.shown, 2)
		eq(menu:Get("open"), true)
		deepEq(Mock.errors, {})
	end)

	it("in a fight the search does not take the keyboard by itself", function()
		local menu = W.Menu(window(100, 30), { choices = some("One", "Two"), search = true, open = false })
		Mock.EnterCombat()
		menu:Set("open", true)
		falsy(panel().kit.field.kit.edit:HasFocus())
		menu:Set("open", false)
		Mock.LeaveCombat()
		deepEq(Mock.blocked, {})
	end)

	it("does not open when it is disabled, or its window is not on the screen", function()
		local frame = window()
		local menu = W.Menu(frame, { choices = some("One"), open = true, disabled = true })
		isNil(panel())
		eq(menu:Get("open"), false)
		frame:Hide()
		menu:Set({ disabled = false, open = true })
		eq(menu:Get("open"), false)
		frame:Show()
		menu:Set("open", true)
		notNil(panel())
		menu:Release()
		isNil(panel())
	end)
end)

describe("tabs", function()
	before_boot(function() load() end)

	local function tabs(options, parent)
		local out = { choices = some("Requests", "Income", "Log") }
		for key, value in pairs(options or {}) do out[key] = value end
		local one = W.Tabs(parent or UIParent, out)
		one:SetPoint("TOPLEFT", 20, -20)
		return one
	end
	local function tab(one, i) return one.kit.tabs[i] end
	-- The numbers of the tabs on the line.
	local function shown(one)
		local out = {}
		for i, part in ipairs(one.kit.tabs) do if part:IsShown() then out[#out + 1] = i end end
		return out
	end

	it("draw the chosen one with its ground and a line under it, and say what the player chose", function()
		local heard = {}
		local one = tabs({ value = "requests", onChange = function(who, id) heard[#heard + 1] = id eq(who:Get("value"), id) end })
		eq(one:GetHeight(), 48)
		painted(tab(one, 1).kit.parts.ground, "secondary-container")
		painted(tab(one, 1).kit.label, "on-secondary-container")
		painted(tab(one, 2).kit.label, "text-2")
		near(one.kit.bar:GetLeft(), tab(one, 1):GetLeft(), 0.01)
		near(one.kit.bar:GetWidth(), tab(one, 1):GetWidth(), 0.01)
		near(one.kit.bar:GetBottom(), one:GetBottom(), 0.01)
		eq(one.kit.bar:GetHeight(), 3)
		Mock.Click(tab(one, 2))
		Mock.Click(tab(one, 2))
		deepEq(heard, { "income" })
		near(one.kit.bar:GetLeft(), tab(one, 2):GetLeft(), 0.01)
		one:Set("value", "log")
		deepEq(heard, { "income" }, "never after a Set")
		one:Set("value", "nobody")
		falsy(one.kit.bar:IsShown())
	end)

	it("the line slides when the player chose, and only from where it was in the same layout", function()
		local slides = {}
		local one = tabs({ value = "requests" })
		local slide = Kit.Motion.Slide
		Kit.Motion.Slide = function(region, dx, ...)
			slides[#slides + 1] = dx
			return slide(region, dx, ...)
		end
		Mock.Click(tab(one, 2))
		deepEq(slides, { tab(one, 1):GetWidth() })
		one:Set("value", "log")
		eq(#slides, 1, "a Set only places it")
		-- other words: where it was is no longer a place of the line
		one:Set("choices", some("Very long words now", "Income", "Log"))
		eq(#slides, 1)
		near(one.kit.bar:GetLeft(), tab(one, 3):GetLeft(), 0.01)
		choose("animations", false)
		Mock.Click(tab(one, 1))
		near(one.kit.bar:GetLeft(), tab(one, 1):GetLeft(), 0.01)
	end)

	it("the line does not slide from a tab that went in the menu with the same choice", function()
		local slides = 0
		local one = tabs({ value = "settings", width = 330, choices = some("Requests", "Income", "Log", "Members", "Settings") })
		local slide = Kit.Motion.Slide
		Kit.Motion.Slide = function(...) slides = slides + 1 return slide(...) end
		Mock.Click(tab(one, 1))
		falsy(tab(one, 5):IsShown())
		eq(slides, 0)
		near(one.kit.bar:GetLeft(), tab(one, 1):GetLeft(), 0.01)
	end)

	it("the ones that do not fit are in a menu at the end, and the chosen one is always on the line", function()
		local heard = {}
		local one = tabs({ value = "requests", width = 260, choices = some("Requests", "Income", "Log", "Members", "Settings"),
			onChange = function(_, id) heard[#heard + 1] = id end })
		eq(one:GetWidth(), 260)
		truthy(one.kit.more:IsShown())
		eq(one.kit.more.kit.label:GetText(), "More")
		truthy(one.kit.more:GetRight() <= one:GetRight() + 0.01)
		local before = shown(one)
		eq(before[1], 1)
		Mock.Click(one.kit.more)
		local rows = said(panel())
		eq(#rows + #before, 5)
		eq(rows[#rows], "Settings")
		Mock.Click(panel().kit.rows:Of(#rows))
		isNil(panel())
		deepEq(heard, { "settings" })
		truthy(tab(one, 5):IsShown())
		truthy(one.kit.more:GetRight() <= one:GetRight() + 0.01)
		near(one.kit.bar:GetLeft(), tab(one, 5):GetLeft(), 0.01)
		-- the same button closes it
		Mock.Click(one.kit.more)
		Mock.Click(one.kit.more)
		isNil(panel())
		one:Set("width", 900)
		falsy(one.kit.more:IsShown())
		deepEq(shown(one), { 1, 2, 3, 4, 5 })
	end)

	it("the menu of the others follows new choices, and closes when all fit", function()
		local one = tabs({ value = "requests", width = 200, choices = some("Requests", "Income", "Log", "Members") })
		Mock.Click(one.kit.more)
		one:Set("choices", some("Requests", "Income", "Log", "Guests"))
		notNil(panel())
		eq(said(panel())[#said(panel())], "Guests")
		one:Set("width", 900)
		isNil(panel())
		deepEq(Mock.errors, {})
	end)

	it("the last tab has a dot when something new is in its menu, and no words when the addon gives none", function()
		local list = some("Requests", "Income", "Log", "Members")
		local one = tabs({ value = "requests", width = 200, choices = list })
		falsy(one.kit.more.kit.dot:IsShown())
		list[4].new = true
		words.KIT_MORE = nil
		one:Set("choices", list)
		truthy(one.kit.more.kit.dot:IsShown())
		falsy(one.kit.more.kit.label:IsShown())
	end)

	it("a number and a dot are after the words, and a disabled one is passed over", function()
		local list = some("Requests", "Income", "Log")
		list[1].badge, list[2].disabled, list[3].new = 120, true, true
		local one = tabs({ value = "requests", choices = list })
		eq(tab(one, 1).kit.badge.kit.label:GetText(), "99+")
		truthy(tab(one, 1).kit.badge:GetLeft() >= tab(one, 1).kit.label:GetRight())
		truthy(tab(one, 1).kit.badge:GetRight() <= tab(one, 1):GetRight())
		truthy(tab(one, 3).kit.dot:IsShown())
		painted(tab(one, 3).kit.dot, "err")
		Mock.Click(tab(one, 2))
		eq(one:Get("value"), "requests")
		list[1].badge = "3"
		one:Set("choices", list)
		eq(tab(one, 1).kit.badge.kit.label:GetText(), "3")
	end)

	it("are one stop of Tab: the arrows take the next one, also from the menu, and go round", function()
		local heard, frame = {}, window(600, 100)
		local form = Kit.Keys.Form(frame)
		local list = some("Requests", "Income", "Log", "Members")
		list[2].disabled = true
		local one = tabs({ value = "requests", width = 220, choices = list, form = form, onChange = function(_, id) heard[#heard + 1] = id end }, frame)
		local after = W.Button(frame, { text = "Next", form = form })
		after:SetPoint("BOTTOMLEFT")
		form:Focus()
		truthy(tab(one, 1).kit.flags.focus)
		for _, key in ipairs({ "RIGHT", "RIGHT", "RIGHT", "LEFT", "HOME", "END" }) do press(key) end
		deepEq(heard, { "log", "members", "requests", "members", "requests", "members" })
		truthy(tab(one, 4):IsShown() and tab(one, 4).kit.flags.focus)
		press("TAB")
		truthy(after.kit.flags.focus)
		falsy(tab(one, 4).kit.flags.focus)
	end)

	it("with wrap go on more lines, each with its line, and none in a menu", function()
		local one = tabs({ value = "members", width = 200, wrap = true, choices = some("Requests", "Income", "Log", "Members") })
		deepEq(shown(one), { 1, 2, 3, 4 })
		truthy(one:GetHeight() >= 96)
		eq(one:GetHeight() % 48, 0)
		for _, i in ipairs(shown(one)) do truthy(tab(one, i):GetRight() <= one:GetRight() + 0.01) end
		near(one.kit.bar:GetBottom(), tab(one, 4):GetBottom(), 0.01)
		isNil(one.kit.more)
		one:Set("width", 900)
		eq(one:GetHeight(), 48)
		falsy(one.kit.bases[2]:IsShown())
	end)

	it("show an icon, alone where there are no words, and are lower on the second level", function()
		local list = { { id = 1, icon = "home" }, { id = 2, icon = "list", text = "List" } }
		local one = tabs({ variant = "icon", choices = list, value = 1 })
		eq(tab(one, 1):GetWidth(), 2 * 16 + 18)
		truthy(tab(one, 2).kit.icon:IsShown() and tab(one, 2).kit.label:IsShown())
		one:Set("variant", "second-level")
		eq(one:GetHeight(), 36)
		falsy(tab(one, 2).kit.icon:IsShown())
		one:Set("size", "sm")
		eq(one:GetHeight(), 24)
		eq(one.kit.bar:GetHeight(), 2)
	end)

	it("as wide as its anchors, they follow them", function()
		local frame = window(900, 60)
		local one = W.Tabs(frame, { value = "requests", choices = some("Requests", "Income", "Log", "Members") })
		one:SetPoint("TOPLEFT")
		one:SetPoint("TOPRIGHT")
		Mock.NextFrame()
		deepEq(shown(one), { 1, 2, 3, 4 })
		frame:SetWidth(200)
		Mock.NextFrame()
		Mock.NextFrame()
		truthy(#shown(one) < 4)
		truthy(one.kit.more:IsShown())
	end)

	it("let go of from inside onChange, or with a hidden text, end well", function()
		local list = some("Requests", "Income", "Log", "Members")
		list[2].text = Mock.Secret("Income")
		list[1].badge = Mock.Secret("4")
		local one = tabs({ value = "requests", width = 200, choices = list, onChange = function(who) who:Release() end })
		Mock.Click(one.kit.more)
		Mock.Click(panel().kit.rows:Of(1))
		isNil(panel())
		truthy(one.kit.released)
		one = tabs({ choices = list, onChange = function(who) who:Release() end })
		Mock.Click(tab(one, 3))
		deepEq(Mock.errors, {})
	end)
end)

describe("the pages of a window", function()
	before_boot(function() load() end)

	local ICONS = { "home", "account_balance", "assignment", "receipt_long", "group_add" }
	local function pages(n)
		local out = {}
		for i = 1, n or 5 do out[i] = { id = i, text = "Page " .. i, icon = ICONS[(i - 1) % 5 + 1] } end
		return out
	end
	local function made(options, height, narrow)
		local frame = window(400, height or 300)
		options.choices = options.choices or pages()
		options.variant = narrow and "icons-only" or nil
		local one = W.Navigation(frame, options)
		one:SetPoint("TOPLEFT")
		if height then one:SetPoint("BOTTOMLEFT") end
		Mock.NextFrame()
		return one, frame
	end
	local function tip()
		for _, child in ipairs({ UIParent:GetChildren() }) do
			if child.kitTip and child:IsShown() then
				local out = {}
				for _, text in ipairs(child.kitTip.texts) do
					if text:IsShown() then out[#out + 1] = text:GetText() end
				end
				return table.concat(out, " / ")
			end
		end
	end
	-- How far a row is under the top of what is seen, and over the bottom of it.
	local function edges(one, index)
		local part, pane = one.kit.rows[index], one.kit.pane
		return pane.frame:GetTop() - part:GetTop(), part:GetBottom() - pane.frame:GetBottom()
	end

	it("tells the page the player chose, once, and not one of the addon", function()
		local told = {}
		local one = made({ value = 1, onChange = function(self, id) told[#told + 1] = id eq(self:Get("value"), id) end })
		eq(one:GetWidth(), 200)
		eq(one:GetHeight(), 5 * 32 + 4 * 4)
		Mock.Click(one.kit.rows[3])
		Mock.Click(one.kit.rows[3])
		one:Set("value", 2)
		deepEq(told, { 3 })
		truthy(one.kit.rows[2].kit.flags.selected)
		painted(one.kit.rows[2].kit.label, "on-secondary-container")
		painted(one.kit.rows[1].kit.label, "text-2")
		one:Release()
	end)

	it("is one stop of Tab: its keys go round, over what is disabled", function()
		local list = pages()
		list[1].disabled, list[4].disabled = true, true
		local told = {}
		local one, frame = made({ choices = list, onChange = function(_, id) told[#told + 1] = id end })
		local form = Kit.Keys.Form(frame)
		one:Set("form", form)
		form:Focus()
		truthy(one.kit.rows[2].kit.flags.focus, "on the first that can be chosen")
		press("SPACE")
		press("DOWN")
		press("DOWN")
		press("DOWN")
		press("UP")
		press("HOME")
		press("END")
		deepEq(told, { 2, 3, 5, 2, 5, 2, 5 })
		Mock.Click(one.kit.rows[4])
		eq(#told, 7)
		one:Set("disabled", true)
		Mock.Click(one.kit.rows[2])
		eq(#told, 7)
		falsy(form:Focus(one))
		one:Release()
	end)

	it("scrolls when it is lower than its rows, and shows the chosen one", function()
		local one, frame = made({ choices = pages(20), value = 15 }, 150)
		truthy(one.kit.pane.bar:IsShown())
		local above, below = edges(one, 15)
		truthy(above >= -0.5 and below >= -0.5, "the chosen one is seen when it opens")
		one:Set("value", 1)
		above = edges(one, 1)
		near(above, 0, 0.5)
		-- the player scrolls: a Set of something else leaves it there
		Mock.Wheel(one.kit.pane.frame, -1)
		local offset = one.kit.pane:Offset()
		truthy(offset > 0)
		one:Set("choices", pages(20))
		eq(one.kit.pane:Offset(), offset)
		frame:SetHeight(800)
		Mock.NextFrame()
		falsy(one.kit.pane.bar:IsShown())
		eq(one.kit.pane:Offset(), 0)
		one:Release()
	end)

	it("has a number or a dot, never both, and takes none away by itself", function()
		local list = pages()
		list[2].badge, list[2].new, list[3].new, list[4].badge = 3, true, true, Mock.Secret(4)
		local one = made({ choices = list, value = 1 })
		local rows = one.kit.rows
		eq(rows[2].kit.badge.kit.label:GetText(), "3")
		falsy(rows[2].kit.dot:IsShown())
		truthy(rows[3].kit.dot:IsShown())
		Mock.Click(rows[3])
		truthy(rows[3].kit.dot:IsShown())
		one:Set("choices", pages())
		falsy(rows[2].kit.badge:IsShown())
		falsy(rows[3].kit.dot:IsShown())
		one:Release()
		deepEq(Mock.errors, {})
	end)

	it("as icons alone says the words in a tooltip, under the pointer and with the keyboard", function()
		local list = pages()
		list[2].badge, list[3].note = 12, "Only for officers"
		local one, frame = made({ choices = list, value = 1 }, nil, true)
		eq(one:GetWidth(), 34)
		falsy(one.kit.rows[1].kit.label:IsShown())
		Mock.Hover(one.kit.rows[3])
		contains(tip(), "Page 3")
		contains(tip(), "Only for officers")
		Mock.Unhover(one.kit.rows[3])
		-- the number stands out of its row, and nothing cuts it
		local badge, pane = one.kit.rows[2].kit.badge, one.kit.pane
		truthy(badge:GetTop() > one.kit.rows[2]:GetTop())
		truthy(badge:GetRight() <= pane.view:GetRight() + 0.5)
		list = pages()
		list[1].badge = 12
		one:Set("choices", list)
		truthy(one.kit.rows[1].kit.badge:GetTop() <= pane.view:GetTop() + 0.5)
		local form = Kit.Keys.Form(frame)
		one:Set("form", form)
		form:Focus()
		contains(tip(), "Page 1")
		press("DOWN")
		contains(tip(), "Page 2")
		one:Release()
		isNil(tip())
	end)

	it("says in a tooltip only what is cut, or what a note adds", function()
		local list = pages()
		list[2].text, list[3].note = ("Page "):rep(20), "Only for officers"
		list[4].text = Mock.Secret("Hidden")
		local one = made({ choices = list, width = 160 })
		Mock.Hover(one.kit.rows[1])
		isNil(tip())
		Mock.Hover(one.kit.rows[2])
		contains(tip(), "Page Page")
		Mock.Hover(one.kit.rows[3])
		eq(tip(), "Only for officers")
		Mock.Hover(one.kit.rows[4])
		one:Release()
		deepEq(Mock.errors, {})
	end)
end)

describe("a title in a menu", function()
	before_boot(function()
		load()
		Mock.LoadList("UI/Choices/Choices.xml", "ExampleAddon", ns)   -- a list with ticks shares the rows of the menus
	end)

	local function title(text) return { header = true, text = text } end
	local function grouped()
		return { title("Items"), { id = "edit", text = "Edit" }, { id = "copy", text = "Copy" }, title("Danger"), { id = "drop", text = "Drop" } }
	end
	local function row(of, i) return of.kit.rows:Of(i) end
	-- Whether the pointer at its middle is on it.
	local function pointed(part)
		return Mock.Under(part:GetLeft() + part:GetWidth() / 2, part:GetBottom() + part:GetHeight() / 2, "mouse") == part
	end
	local function ringed(of)
		local out
		of.kit.rows:Each(function(part, index) if part.kit.flags.focus then out = index end end)
		return out
	end

	it("is small weak words that neither the pointer nor a click reaches", function()
		local list = grouped()
		-- whatever else it says is not kept: nothing can press or choose it
		list[1].id, list[1].chosen, list[1].icon, list[1].note = "title", true, "home", "a note"
		local heard = 0
		list[1].onClick = function() heard = heard + 1 end
		local menu = W.Menu(window(), { choices = list })
		menu:SetPoint("TOPLEFT")
		local of = menu.kit.panel
		deepEq(said(of), { "Items", "Edit", "Copy", "Danger", "Drop" })
		local head = row(of, 1)
		painted(head.kit.label, "text-3")
		falsy(head.kit.icon:IsShown() or head.kit.sign:IsShown() or head.kit.note:IsShown() or head.kit.parts.ground:IsShown())
		falsy(pointed(head))
		truthy(pointed(row(of, 2)))
		head:GetScript("OnClick")(head, "LeftButton")
		eq(heard, 0)
		eq(menu:GetHeight(), 5 * 32 + 8)
		list[1] = title("Other")
		menu:Set("choices", list)
		eq(said(of)[1], "Other")
		menu:Release()
		deepEq(Mock.errors, {})
	end)

	it("leaves nothing on a row that was one, and takes nothing from a row that was a choice", function()
		local menu = W.Menu(window(), { choices = { { id = "a", text = "A", note = "why", badge = "2", new = true, chosen = true, icon = "home" },
			{ id = "b", text = "B" } } })
		menu:SetPoint("TOPLEFT")
		local of = menu.kit.panel
		Mock.Hover(row(of, 1))
		menu:Set("choices", { title("Items"), { id = "b", text = "B" } })
		local head = row(of, 1).kit
		falsy(head.flags.hover or head.flags.selected)
		falsy(head.icon:IsShown() or head.sign:IsShown() or head.ending:IsShown() or head.note:IsShown() or head.dot:IsShown()
			or head.parts.ground:IsShown())
		menu:Set("choices", some("A", "B"))
		truthy(pointed(row(of, 1)))
		painted(row(of, 1).kit.label, "text-1")
		menu:Release()
	end)

	it("hides the tick box a list left on its row", function()
		local select = W.Select(window(), { choices = some("Edit", "Copy"), multiple = true, open = true })
		select:SetPoint("TOPLEFT")
		truthy(row(panel(), 1).kit.box:IsShown())
		select:Set("open", false)
		local menu = W.Menu(window(100, 30), { choices = grouped(), open = true })
		falsy(row(panel(), 1).kit.box:IsShown())
		menu:Release()
		select:Release()
	end)

	it("is passed over by every key, and Home shows the one over the first choice", function()
		local taken = {}
		local list = grouped()
		for _, choice in ipairs(list) do
			if not choice.header then choice.onClick = function(_, id) taken[#taken + 1] = id end end
		end
		local frame = window()
		local form = Kit.Keys.Form(frame)
		local menu = W.Menu(frame, { choices = list, form = form, visibleRows = 2 })
		menu:SetPoint("TOPLEFT")
		local of = menu.kit.panel
		truthy(form:Focus())
		eq(ringed(of), 2)
		press("UP")
		eq(ringed(of), 2)
		press("DOWN")
		press("DOWN")
		eq(ringed(of), 5)
		press("PAGEUP")
		truthy(ringed(of) ~= 1 and ringed(of) ~= 4)
		press("END")
		eq(ringed(of), 5)
		press("HOME")
		eq(ringed(of), 2)
		eq(of.kit.pane:Offset(), 0, "the title over it is seen")
		press("END")
		press("UP")
		press("ENTER")
		deepEq(taken, { "copy" })
		menu:Release()
	end)

	it("is seen with the chosen one under it when a long menu opens", function()
		local list = {}
		for i = 1, 12 do list[#list + 1] = { id = i, text = "Choice " .. i } end
		table.insert(list, 9, title("Late"))
		list[10].chosen = true
		local menu = W.Menu(window(100, 30), { choices = list, visibleRows = 2, open = true })
		local of = panel()
		eq(of.kit.pane:Offset(), 8 * 32, "the title at the top, its chosen one under it")
		menu:Release()
	end)

	it("is not drawn with nothing under it, and a menu of only titles does not open", function()
		local menu = W.Menu(window(), { choices = { title("Empty"), title("Items"), { id = "a", text = "A" }, title("Last") } })
		menu:SetPoint("TOPLEFT")
		deepEq(said(menu.kit.panel), { "Items", "A" })
		menu:Set("choices", { { header = true }, { id = "a", text = "A" } })
		deepEq(said(menu.kit.panel), { "A" }, "one without words is none")
		menu:Set("choices", { title("One"), title("Two") })
		deepEq(said(menu.kit.panel), {})
		falsy(menu:IsEnabled())
		menu:Set({ choices = { title("One"), { id = "a", text = "A", disabled = true } } })
		falsy(menu:IsEnabled(), "a title is nothing to stop on")
		menu:Set({ choices = { title("One") }, open = true })
		isNil(panel())
		eq(menu:Get("open"), false)
		menu:Release()
		deepEq(Mock.errors, {})
	end)

	it("goes away in a search that leaves nothing under it, and Enter takes the first choice", function()
		local taken
		local list = grouped()
		list[5].onClick = function(_, id) taken = id end
		local menu = W.Menu(window(100, 30), { choices = list, search = true, open = true })
		Mock.Type("dr")
		deepEq(said(panel()), { "Danger", "Drop" })
		Mock.Type("zz")
		deepEq(said(panel()), {})
		eq(panel().kit.none:GetText(), "Nothing found")
		panel().kit.field:Set("value", nil)
		Mock.Type("co")
		deepEq(said(panel()), { "Items", "Copy" })
		panel().kit.field:Set("value", nil)
		Mock.Type("items")
		deepEq(said(panel()), {}, "the words of a title are not searched")
		panel().kit.field:Set("value", nil)
		Mock.Type("dro")
		press("ENTER")
		eq(taken, "drop")
		menu:Release()
	end)

	it("keeps the keyboard on its choice when the choices are given again with titles", function()
		local menu = W.Menu(window(100, 30), { choices = some("Edit", "Copy"), open = true })
		press("DOWN")
		press("DOWN")
		local list = grouped()
		menu:Set("choices", list)
		eq(ringed(panel()), 3)
		menu:Release()
	end)

	it("is cut when it is long, widens a menu, and may be hidden by the game", function()
		local long = ("A very long title of a group "):rep(4)
		local menu = W.Menu(window(100, 30), { choices = { title("Items and much more than that"), { id = "a", text = "A" } }, open = true })
		local head = row(panel(), 1)
		truthy(panel():GetWidth() > 112, "as wide as the title")
		truthy(head.kit.label:GetStringWidth() <= head.kit.label:GetWidth() + 0.01)
		-- it begins at the edge of the menu, not after the icons of the choices
		local words = "Items and much more than that"
		menu:Set("choices", { title(words), { id = "a", text = "A", icon = "home" } })
		head = row(panel(), 1)
		near(panel():GetWidth(), math.ceil(head.kit.label:GetStringWidth()) + 2 + 2 * 12, 0.01)
		menu:Set("choices", { title(long), { id = "a", text = "A" } })
		head = row(panel(), 1)
		eq(panel():GetWidth(), 320)
		truthy(head.kit.label:GetWidth() <= head:GetWidth())
		menu:Set("choices", { title(Mock.Secret("Hidden")), { id = "a", text = "A" } })
		menu:Release()
		deepEq(Mock.errors, {})
	end)

	it("changes with the theme while it is seen, fades with a disabled menu, and opens in a fight", function()
		local menu = W.Menu(window(), { choices = grouped() })
		menu:SetPoint("TOPLEFT")
		choose("palette", "red-green")
		choose("theme", "comet")
		painted(row(menu.kit.panel, 1).kit.label, "text-3")
		menu:Set("disabled", true)
		painted(row(menu.kit.panel, 1).kit.label, "text-3", Kit.ThemeData.states.disabled.textOpacity)
		menu:Set({ disabled = false, open = false })
		Mock.EnterCombat()
		menu:Set("open", true)
		deepEq(said(panel()), { "Items", "Edit", "Copy", "Danger", "Drop" })
		falsy(pointed(row(panel(), 1)))
		menu:Set("open", false)
		Mock.LeaveCombat()
		menu:Release()
		deepEq(Mock.blocked, {})
		deepEq(Mock.errors, {})
	end)

	it("is one in the menu of a button, and nothing to a Select or to tabs", function()
		local button = W.Button(UIParent, { text = "Do", menu = grouped() })
		button:SetPoint("CENTER")
		Mock.Click(button)
		falsy(pointed(row(panel(), 1)))
		eq(#said(panel()), 5)
		button:Set("menu", { title("Only") })
		isNil(panel())
		Mock.Click(button)
		isNil(panel(), "as an empty one")
		button:Release()

		-- where titles are not for, `header` says nothing: the choice is one as the others
		local list = some("Edit", "Copy")
		list[1].header = true
		local tabs = W.Tabs(UIParent, { choices = list, value = "edit" })
		eq(tabs:Get("choices")[1].id, "edit")
		isNil(tabs:Get("choices")[1].header)
		tabs:Release()
		local kept = Kit.Options.Choices(list, "Select")
		eq(#kept, 2)
		isNil(kept[1].header)
	end)
end)

describe("a title over pages", function()
	before_boot(function() load() end)

	local function title(text) return { header = true, text = text } end
	local function grouped()
		return { title("Guild"), { id = 1, text = "Home", icon = "home" }, { id = 2, text = "Bank", icon = "account_balance" },
			title("Yours"), { id = 3, text = "Requests", icon = "assignment" }, title("Nothing under it") }
	end
	local function made(options, height, narrow)
		local frame = window(400, height or 300)
		options.choices = options.choices or grouped()
		options.variant = narrow and "icons-only" or nil
		local one = W.Navigation(frame, options)
		one:SetPoint("TOPLEFT")
		if height then one:SetPoint("BOTTOMLEFT") end
		Mock.NextFrame()
		return one, frame
	end
	-- How far under the top of the first thing.
	local function under(one, region) return one.kit.pane.content:GetTop() - region:GetTop() end

	it("is small weak words over the pages after it, which count as before", function()
		local told = {}
		local one = made({ value = 1, onChange = function(_, id) told[#told + 1] = id end })
		local rows, heads = one.kit.rows, one.kit.heads
		eq(#rows, 3)
		eq(heads[1].words:GetText(), "Guild")
		eq(heads[3].words:GetText(), "Yours")
		painted(heads[1].words, "text-3")
		falsy(heads[1].line:IsShown())
		eq(one:GetHeight(), 5 * 32 + 4 * 4)
		near(under(one, rows[1]), 36, 0.01)
		near(under(one, rows[3]), 4 * 36, 0.01)
		truthy(heads[3].words:GetTop() <= rows[2]:GetBottom() and heads[3].words:GetBottom() >= rows[3]:GetTop())
		eq(Mock.Under(rows[1]:GetLeft() + 20, rows[1]:GetTop() + 20, "mouse"), nil)
		Mock.Click(rows[3])
		deepEq(told, { 3 })
		truthy(rows[3].kit.flags.selected)
		one:Release()
	end)

	it("is passed over by the keys", function()
		local told = {}
		local one, frame = made({ onChange = function(_, id) told[#told + 1] = id end })
		local form = Kit.Keys.Form(frame)
		one:Set("form", form)
		form:Focus()
		for _, key in ipairs({ "SPACE", "DOWN", "DOWN", "DOWN", "UP", "END", "HOME" }) do press(key) end
		deepEq(told, { 1, 2, 3, 1, 3, 1 })
		one:Release()
	end)

	it("is a thin line where there is no room for words, and none over the first page", function()
		local one = made({ value = 1 }, nil, true)
		local heads = one.kit.heads
		isNil(heads[1])
		truthy(heads[3].line:IsShown())
		falsy(heads[3].words:IsShown())
		truthy(heads[3].line:GetHeight() <= 2)
		painted(heads[3].line, "border-subtle")
		near(under(one, one.kit.rows[1]), 4, 0.01)   -- the room of a number over the first
		near(under(one, one.kit.rows[3]), 4 + 2 * 36 + 8, 0.01)
		eq(one:GetHeight(), 3 * 32 + 2 * 4 + 8)
		truthy(heads[3].line:GetTop() <= one.kit.rows[2]:GetBottom() and heads[3].line:GetBottom() >= one.kit.rows[3]:GetTop())
		one:Set("variant", "side-menu")
		truthy(heads[1].words:IsShown() and heads[3].words:IsShown())
		falsy(heads[3].line:IsShown())
		one:Set("choices", { { id = 1, text = "Home" } })
		falsy(heads[1].words:IsShown() or heads[3].words:IsShown())
		one:Release()
		deepEq(Mock.errors, {})
	end)

	it("comes into sight with its chosen page", function()
		local list = {}
		for i = 1, 20 do list[#list + 1] = { id = i, text = "Page " .. i } end
		table.insert(list, 15, title("Late"))
		local one = made({ choices = list, value = 20 }, 150)
		one:Set("value", 15)
		eq(one.kit.pane:Offset(), 14 * 36, "the title at the top, the page under it")
		one:Release()
	end)

	it("is cut when long, may be hidden, changes with the theme, fades with the rest, and is used again", function()
		local one = made({ choices = { title(("A very long title "):rep(6)), { id = 1, text = "Home" } }, width = 120 })
		local words = one.kit.heads[1].words
		truthy(words:GetWidth() <= 120)
		choose("theme", "aurora")
		painted(words, "text-3")
		one:Set("disabled", true)
		painted(words, "text-3", Kit.ThemeData.states.disabled.textOpacity)
		one:Set({ disabled = false, choices = { title(Mock.Secret("Hidden")), { id = 1, text = "Home" } } })
		truthy(words:IsShown())
		Mock.EnterCombat()
		one:Set("choices", grouped())
		Mock.LeaveCombat()
		one:Release()
		falsy(words:IsShown())
		isNil(words:GetText(), "it keeps nothing of the addon")
		isNil(next(one.kit.titles))
		local again = made({ choices = { { id = 1, text = "Home" } } })
		for _, head in pairs(again.kit.heads) do falsy(head.words:IsShown() or head.line:IsShown()) end
		again:Release()
		deepEq(Mock.errors, {})
		deepEq(Mock.blocked, {})
	end)
end)
