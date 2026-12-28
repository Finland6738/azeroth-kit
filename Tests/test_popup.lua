-- What opens over the page: UI/Place.lua, UI/MenuPanel.lua and UI/Popup.lua, through the menu of a Button, on the mock client. What each
-- component does with it is in the file of its family.
local ns, Kit, W, prefixes, words = nil, nil, nil, 0, nil

local function load()
	prefixes = prefixes + 1
	local saved = {}
	words = {}
	ns = { KitSettings = { name = "Example Addon", prefix = "ExamplePopup" .. prefixes, path = "Interface\\AddOns\\ExampleAddon\\",
		get = function(key) return saved[key] end, set = function(key, value) saved[key] = value end, watch = function() end,
		text = function(key) return words[key] end } }
	Mock.LoadList("Kit.xml", "ExampleAddon", ns)
	Mock.LoadFamily("UI/Inputs/Inputs.xml", "ExampleAddon", ns)
	Kit = ns.Kit
	W = Kit.Widgets
end

local function choices(count, more)
	local out = {}
	for i = 1, count do out[i] = { id = i, text = "Choice " .. i } end
	for i, one in pairs(more or {}) do
		for key, value in pairs(one) do out[i][key] = value end
	end
	return out
end

-- The panel over the page, when there is one.
local function panel()
	for _, child in ipairs({ UIParent:GetChildren() }) do
		if child.kit and child.kit.rows and child:IsShown() then return child end
	end
end

local function row(index) return panel().kit.rows:Of(index) end

-- The rows with the ring of the keyboard.
local function ringed()
	local out = {}
	panel().kit.rows:Each(function(part, index) if part.kit.flags.focus then out[#out + 1] = index end end)
	return out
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

local function button(parent, options)
	local out = { text = "Actions", menu = choices(3) }
	for key, value in pairs(options or {}) do out[key] = value end
	local one = W.Button(parent or UIParent, out)
	one:SetPoint("CENTER")
	return one
end

-- The rectangle of a frame in points of the screen.
local function rect(frame)
	local by = frame:GetEffectiveScale() / UIParent:GetEffectiveScale()
	return frame:GetLeft() * by, frame:GetRight() * by, frame:GetTop() * by, frame:GetBottom() * by
end

local function inside(note)
	local left, right, top, bottom = rect(panel())
	truthy(left >= 0 and bottom >= 0 and right <= UIParent:GetWidth() + 0.01 and top <= UIParent:GetHeight() + 0.01, note)
end

describe("the place beside something", function()
	before_boot(function() load() end)
	local function at(left, right, top, bottom) return { left = left, right = right, top = top, bottom = bottom } end

	it("is on the side that was asked, on the other when there is only room there, and shorter when there is room on none", function()
		local Beside = Kit.Place.Beside
		deepEq(Beside(100, 200, at(300, 380, 500, 470), 1000, 800, "bottom", 4), { placement = "bottom", width = 100, height = 200, left = 300, top = 466 })
		deepEq(Beside(100, 200, at(300, 380, 130, 100), 1000, 800, "bottom", 4), { placement = "top", width = 100, height = 200, left = 300, top = 334 })
		deepEq(Beside(100, 200, at(300, 380, 780, 750), 1000, 800, "top", 4), { placement = "bottom", width = 100, height = 200, left = 300, top = 746 })
		-- 92 points over it, 72 under it
		deepEq(Beside(100, 200, at(300, 380, 100, 80), 1000, 200, "bottom", 4), { placement = "top", width = 100, height = 92, left = 300, top = 196 })
		deepEq(Beside(100, 50, at(300, 380, 500, 470), 1000, 800, "right", 4), { placement = "right", width = 100, height = 50, left = 384, top = 500 })
		deepEq(Beside(100, 50, at(900, 980, 500, 470), 1000, 800, "right", 4), { placement = "left", width = 100, height = 50, left = 796, top = 500 })
	end)

	it("never leaves the screen, whatever is asked", function()
		for _, placement in ipairs({ "bottom", "top", "left", "right" }) do
			for _, x in ipairs({ -50, 0, 480, 990, 1100 }) do
				for _, y in ipairs({ -40, 0, 300, 590, 700 }) do
					for _, size in ipairs({ { 40, 20 }, { 300, 580 }, { 1200, 900 } }) do
						local to = Kit.Place.Beside(size[1], size[2], at(x, x + 60, y + 20, y), 1000, 600, placement, 4, 90)
						local note = ("%s at %d, %d, %d wide"):format(placement, x, y, size[1])
						truthy(to.left >= 0 and to.left + to.width <= 1000 and to.top <= 600 and to.top - to.height >= 0 and to.height > 0, note)
					end
				end
			end
		end
	end)

	it("lines up with the end of what it hangs on where the screen ends", function()
		eq(Kit.Place.Beside(200, 50, at(900, 980, 500, 470), 1000, 800, "bottom", 4).left, 780)
	end)
end)

describe("rows that are not as high as each other", function()
	before_boot(function() load() end)

	it("lie one after the other, and only those in sight are made", function()
		local owner = window(200, 100)
		local made = 0
		local pane = Kit.Scroll.New(owner)
		local rows
		rows = Kit.Rows.New(owner, pane, function(_, parent)
			made = made + 1
			return CreateFrame("Frame", nil, parent)
		end, function(_, one, index) one.index = index end)
		pane.scrolled = function() rows:Place() end
		pane:Place(0, 0, 200, 100, true)
		local heights = {}
		for i = 1, 200 do heights[i] = i % 3 == 0 and 40 or 20 end
		rows:Set(200, 20, heights)
		local function check()
			local top
			for index = 1, 200 do
				local one = rows:Of(index)
				if one then
					eq(one.index, index)
					near(one:GetHeight(), heights[index], 0.01)
					if top then near(one:GetTop(), top, 0.01, "under the one before") end
					top = one:GetBottom()
				end
			end
		end
		check()
		near(rows:Of(4):GetTop(), owner:GetTop() - 80, 0.01)
		rows:Show(200)
		check()
		near(rows:Of(200):GetBottom(), owner:GetBottom(), 0.01)
		pane:To(1005)
		check()
		truthy(made <= 7, made)
		rows:Set(200, 20)
		near(pane.length, 4000, 0.01, "all alike again")
	end)
end)

describe("an open menu", function()
	before_boot(function() load() end)

	it("hangs under what it opened from, on the same side, and has its choices", function()
		local one = button()
		Mock.Click(one)
		local left, _, top = rect(panel())
		near(left, one:GetLeft(), 0.01)
		near(top, one:GetBottom() - 4, 0.01)
		eq(row(2).kit.label:GetText(), "Choice 2")
		isNil(row(4))
		falsy(panel():GetParent() == one, "it is over the page")
		eq(panel():GetFrameStrata(), "FULLSCREEN_DIALOG")
	end)

	it("is on the screen at every scale, of the interface and of its window, in every corner", function()
		for _, scale in ipairs({ 0.64, 1, 1.15 }) do
			Mock.SetScreen(1920, 1080, scale)
			for _, own in ipairs({ 0.6, 1, 1.5 }) do
				for _, corner in ipairs({ "TOPLEFT", "TOPRIGHT", "BOTTOMLEFT", "BOTTOMRIGHT", "CENTER" }) do
					local frame = window(200, 60)
					frame:SetScale(own)
					frame:ClearAllPoints()
					frame:SetPoint(corner)
					local one = button(frame, { menu = choices(30) })
					one:ClearAllPoints()
					one:SetPoint(corner)
					local note = ("interface %s, window %s, %s"):format(scale, own, corner)
					Mock.Click(one)
					inside(note)
					near(panel():GetEffectiveScale(), one:GetEffectiveScale(), 1e-6, note)
					local _, _, top, bottom = rect(panel())
					local _, _, over, under = rect(one)
					truthy(top <= under or bottom >= over, note .. ": it covers its button")
					frame:Hide()
					isNil(panel())
				end
			end
		end
	end)

	it("is shorter where neither side has room, and scrolls", function()
		local frame = window()
		frame:SetScale(2)   -- 384 points from the top of the screen to its bottom
		local one = button(frame, { menu = choices(8) })
		Mock.Click(one)
		inside()
		truthy(panel():GetHeight() < 8 * 32)
		truthy(panel().kit.pane.bar:IsShown())
		for _ = 1, 9 do press("DOWN") end
		notNil(row(8), "the keyboard brings the last one into sight")
	end)

	it("follows what it hangs on, its scale and the screen, and closes when that is scrolled away", function()
		local frame = window()
		local one = button(frame)
		Mock.Click(one)
		frame:ClearAllPoints()
		frame:SetPoint("CENTER", 150, 60)
		Mock.NextFrame()
		near((rect(panel())), (rect(one)), 0.01)
		frame:SetScale(0.7)
		Mock.NextFrame()
		near((rect(panel())), (rect(one)), 0.01)
		near(panel():GetEffectiveScale(), one:GetEffectiveScale(), 1e-6)
		frame:ClearAllPoints()
		frame:SetPoint("BOTTOM")
		one:ClearAllPoints()
		one:SetPoint("BOTTOM")
		Mock.NextFrame()
		truthy(select(4, rect(panel())) >= select(3, rect(one)), "on the other side")

		local area = Kit.Scroll.New(frame)
		area:Place(0, 0, 300, 100, true)
		area:Length(1000)
		local inner = W.Button(area.content, { text = "In", menu = choices(2) })
		inner:SetPoint("TOPLEFT", 0, -20)
		Mock.Click(inner)
		area:To(20)
		Mock.NextFrame()
		notNil(panel(), "still in sight")
		area:To(300)
		Mock.NextFrame()
		isNil(panel())
	end)

	it("closes with a choice, and tells it once, after it closed", function()
		local heard = {}
		local menu = choices(3)
		menu[2].onClick = function(who, id) heard[#heard + 1] = { who, id, panel() } end
		local one = button(nil, { menu = menu })
		Mock.Click(one)
		Mock.Click(row(2))
		isNil(panel())
		eq(#heard, 1)
		eq(heard[1][1], one)
		eq(heard[1][2], 2)
		isNil(heard[1][3])
	end)

	it("closes with its button, and does not open again with the same click", function()
		local one = button()
		Mock.Click(one)
		Mock.MouseDown(one)
		notNil(panel(), "the press leaves it to the click")
		Mock.MouseUp(one)
		isNil(panel())
		Mock.Click(one)
		notNil(panel())
	end)

	it("closes with a press outside, which does its work there; not with one inside", function()
		local one, clicks = button(), 0
		local other = W.Button(UIParent, { text = "Other", onClick = function() clicks = clicks + 1 end })
		other:SetPoint("TOPLEFT")
		Mock.Click(one)
		Mock.MouseDown(panel())
		Mock.MouseUp(panel())
		notNil(panel())
		Mock.Click(other)
		isNil(panel())
		eq(clicks, 1)
	end)

	it("a press outside does not bring back the keyboard, which would scroll the page under the pointer", function()
		local frame = window()
		frame:EnableMouse(true)
		local form = Kit.Keys.Form(frame)
		local one = button(frame, { form = form })
		form:Focus()
		press("ENTER")
		notNil(panel())
		-- the menu and the keyboard hear of the press in no order: so the menu says it
		local closed, said = Kit.Keys.Closed, nil
		Kit.Keys.Closed = function(which, gone)
			said = gone
			return closed(which, gone)
		end
		Mock.MouseDown(frame)
		isNil(panel())
		eq(said, true)
		falsy(one.kit.flags.focus)
	end)

	it("Escape closes it alone, and Tab too; the keyboard is again on what opened it", function()
		local frame = window()
		Kit.Keys.Opened(frame, function(which) which:Hide() end)
		local form = Kit.Keys.Form(frame)
		local one = button(frame, { form = form })
		for _, key in ipairs({ "ESCAPE", "TAB" }) do
			form:Focus(one)
			press("SPACE")
			notNil(panel())
			falsy(one.kit.flags.focus)
			press(key)
			isNil(panel(), key)
			truthy(frame:IsShown(), key)
			truthy(one.kit.flags.focus, key)
		end
		press("ESCAPE")
		falsy(frame:IsShown())
	end)

	it("closes when its button is hidden, disabled or released, or its window closes", function()
		for _, how in ipairs({
			function(one) one:Hide() end, function(one) one:Set("disabled", true) end, function(one) one:Disable() end,
			function(one) one:Release() end, function(_, frame) frame:Hide() end, function(one) one:Set("menu", nil) end,
			function(one) one:Set("menu", {}) end, function(one) one:Set("loading", true) end,
		}) do
			local frame = window()
			local one = button(frame)
			Mock.Click(one)
			notNil(panel())
			how(one, frame)
			isNil(panel())
			frame:Hide()
		end
		deepEq(Mock.errors, {})
	end)

	it("closes when a fight starts, without a blocked call and with every key given back", function()
		local one = button(nil, { form = Kit.Keys.Form(UIParent) })
		one:Get("form"):Focus()
		press("ENTER")
		Mock.EnterCombat()
		isNil(panel())
		falsy(one.kit.flags.focus)
		eq(Mock.Key("SPACE"), "game", "the player jumps")
		deepEq(Mock.blocked, {})
		deepEq(Mock.errors, {})
	end)

	it("opened during a fight works with the mouse, closes with Escape, leaves the keys to the game, and stays when the fight ends", function()
		local taken = {}
		local menu = choices(3)
		menu[1].onClick = function(_, id) taken[#taken + 1] = id end
		local one = button(nil, { menu = menu })
		Mock.EnterCombat()
		Mock.Click(one)
		notNil(panel())
		eq(press("DOWN"), "game")
		deepEq(ringed(), {})
		Mock.Click(row(1))
		deepEq(taken, { 1 })
		Mock.Click(one)
		press("ESCAPE")
		isNil(panel())
		Mock.Click(one)
		Mock.LeaveCombat()
		Mock.NextFrame()
		notNil(panel())
		press("DOWN")
		deepEq(ringed(), { 1 })
		press("ESCAPE")
		isNil(panel())
		deepEq(Mock.blocked, {})
	end)

	it("is one at a time in the addon", function()
		local a, b = button(), W.Button(UIParent, { text = "B", menu = choices(2) })
		b:SetPoint("TOPLEFT")
		Mock.Click(a)
		b:Click()
		falsy(Kit.Popup.Of(a))
		truthy(Kit.Popup.Of(b))
		isNil(row(3))
		falsy(a.kit.opened)
	end)

	it("the keys go along those that can be taken, to the ends, and take the one they are on", function()
		local taken = {}
		local menu = choices(20, { [1] = { disabled = true }, [3] = { disabled = true } })
		menu[4].onClick = function(_, id) taken[#taken + 1] = id end
		local form = Kit.Keys.Form(UIParent)
		local one = button(nil, { menu = menu, form = form })
		form:Focus()
		press("ENTER")
		deepEq(ringed(), { 2 }, "opened by a key, it is on the first")
		press("DOWN")
		deepEq(ringed(), { 4 })
		press("END")
		deepEq(ringed(), { 20 })
		press("DOWN")
		deepEq(ringed(), { 20 })
		press("PAGEUP")
		deepEq(ringed(), { 13 })
		press("HOME")
		deepEq(ringed(), { 2 })
		press("UP")
		deepEq(ringed(), { 2 })
		press("DOWN")
		press("SPACE")
		deepEq(taken, { 4 })
		truthy(one.kit.flags.focus)
	end)

	it("opened by the mouse shows no ring until a key moves, from the chosen one", function()
		local one = button(nil, { menu = choices(5, { [3] = { chosen = true } }) })
		Mock.Click(one)
		deepEq(ringed(), {})
		press("DOWN")
		deepEq(ringed(), { 4 })
		Mock.Click(one)
		Mock.Click(one)
		press("ENTER")
		deepEq(ringed(), { 3 }, "the first Enter only shows where it is")
		notNil(panel())
	end)

	it("a disabled choice does nothing, and says why under its words", function()
		local menu = choices(3, { [2] = { disabled = true, note = "Only an officer can" } })
		menu[2].onClick = function() fail("it was taken") end
		Mock.Click(button(nil, { menu = menu }))
		Mock.Click(row(2))
		notNil(panel())
		eq(row(2).kit.note:GetText(), "Only an officer can")
		truthy(row(2):GetHeight() > row(1):GetHeight(), "only that one is higher")
		near(row(2):GetTop(), row(1):GetBottom(), 0.01)
		near(row(3):GetTop(), row(2):GetBottom(), 0.01)
	end)

	it("choices given again leave the place in the list and the row of the keyboard", function()
		local one = button(nil, { menu = choices(40) })
		Mock.Click(one)
		press("END")
		press("UP")
		local offset = panel().kit.pane:Offset()
		truthy(offset > 0)
		one:Set("menu", choices(40, { [39] = { text = "Another name" } }))
		eq(panel().kit.pane:Offset(), offset)
		deepEq(ringed(), { 39 })
		eq(row(39).kit.label:GetText(), "Another name")
		one:Set("menu", choices(2))
		eq(panel().kit.pane:Offset(), 0)
		deepEq(ringed(), {})
		eq(row(2).kit.label:GetText(), "Choice 2")
	end)

	it("is as wide as its longest words, within its limits, and cuts what is longer", function()
		local one = button()
		Mock.Click(one)
		eq(panel():GetWidth(), 112)
		one:Set("menu", { { id = 1, text = ("long "):rep(40) } })
		eq(panel():GetWidth(), 320)
		truthy(row(1).kit.label:GetRight() <= row(1):GetRight())
	end)

	it("does not raise for words the game hides", function()
		local one = button(nil, { menu = choices(3, { [2] = { text = Mock.Secret("Hidden"), note = Mock.Secret("why"), badge = Mock.Secret("2") } }) })
		Mock.Click(one)
		eq(row(1).kit.label:GetText(), "Choice 1")
		truthy(panel():GetWidth() >= 112)
		press("DOWN")
		deepEq(Mock.errors, {})
	end)

	it("of something whose place the game hides opens at the pointer, and closes as the others", function()
		local one = button()
		-- as what hangs on the fill of a bar with a hidden value (V13 of docs/client-facts.md)
		for _, name in ipairs({ "GetLeft", "GetRight", "GetTop", "GetBottom" }) do one[name] = function() return Mock.Secret(100) end end
		Mock.MoveMouse(300, 500)
		one:Click()
		notNil(panel())
		near(panel():GetLeft(), 300, 0.01)
		Mock.NextFrame()
		near(panel():GetLeft(), 300, 0.01)
		Mock.Fire("GLOBAL_MOUSE_DOWN", "LeftButton")
		isNil(panel())
		deepEq(Mock.errors, {})
	end)

	it("follows a look that changes while it is open", function()
		local one = button(nil, { menu = choices(3, { [2] = { text = "Words that make the menu wide" } }) })
		Mock.Click(one)
		local before = panel():GetWidth()
		Kit.Settings.Set("theme", "comet")
		Kit.Settings.Set("textSize", 130)
		local r = Kit.Theme.Colour("surface-3")
		near(Mock.Look(panel().kit.ground).vertexColor[1], r, 1e-6)
		truthy(panel():GetWidth() > before, "larger words")
		inside()
	end)

	it("ends well when who hears of it lets the button go, or opens another", function()
		local one
		local menu = choices(2)
		menu[1].onClick = function(who) who:Release() end
		one = button(nil, { menu = menu })
		Mock.Click(one)
		Mock.Click(row(1))
		isNil(panel())
		-- released by onClick itself: the menu does not open for another one's button
		local again
		one = button(nil, { onClick = function(who)
			who:Release()
			again = button()
		end })
		Mock.Click(one)
		eq(again, one)
		isNil(panel())
		local other = W.Button(UIParent, { text = "B", menu = choices(2) })
		other:SetPoint("TOPLEFT")
		menu[2].onClick = function() other:Click() end
		one = button(nil, { menu = menu })
		Mock.Click(one)
		Mock.Click(row(2))
		truthy(Kit.Popup.Of(other))
		deepEq(Mock.errors, {})
	end)

	it("does not open for something that is not on the screen, or without choices", function()
		local frame = window()
		frame:Hide()
		local one = button(frame)
		one:Click()
		isNil(panel())
		frame:Show()
		one:Set("menu", {})
		Mock.Click(one)
		isNil(panel())
	end)
end)
