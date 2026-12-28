-- The family Windows: Dialog and SidePanel, what each does beside what every component does (test_components.lua).
local ns, Kit, W, choose, prefixes = nil, nil, nil, nil, 0

local function load()
	prefixes = prefixes + 1
	local saved = {}
	ns = { KitSettings = { name = "Example Addon", prefix = "ExampleWindows" .. prefixes, path = "Interface\\AddOns\\ExampleAddon\\",
		get = function(key) return saved[key] end, set = function(key, value) saved[key] = value end, watch = function() end,
		text = function() end } }
	Mock.LoadList("Kit.xml", "ExampleAddon", ns)
	Mock.LoadList("UI/Windows/Windows.xml", "ExampleAddon", ns)
	Mock.LoadList("UI/Choices/Choices.xml", "ExampleAddon", ns)
	Mock.LoadList("UI/Inputs/Inputs.xml", "ExampleAddon", ns)
	Kit = ns.Kit
	W, choose = Kit.Widgets, function(key, value) Kit.Settings.Set(key, value) end
end

local LONG = "The quick brown fox jumps over the lazy dog, and then it comes back to see whether the dog is still there. "

local function window(width, height, scale)
	local frame = CreateFrame("Frame", nil, UIParent)
	frame:SetSize(width or 600, height or 400)
	frame:SetPoint("CENTER")
	frame:EnableMouse(true)
	frame:EnableMouseWheel(true)
	if scale then frame:SetScale(scale) end
	return frame
end

local function press(key)
	local who = Mock.Key(key)
	Mock.NextFrame()
	return who
end

-- The rectangle of `region` on the screen, in the units of UIParent.
local function rect(region)
	local by = region:GetEffectiveScale() / UIParent:GetEffectiveScale()
	local left, bottom, width, height = region:GetRect()
	return left * by, bottom * by, width * by, height * by
end

local function middle(region)
	local left, bottom, width, height = rect(region)
	return left + width / 2, bottom + height / 2
end

-- What is under a corner of the window, away from the box.
local function corner(frame, kind)
	local left, bottom = rect(frame)
	return Mock.Under(left + 3, bottom + 3, kind)
end

local function heard()
	local list = {}
	return list, function(widget) list[#list + 1] = widget end
end

local function ask(parent, options)
	local out = { title = "Leave", text = "Are you sure?", open = true,
		actions = { { text = "Cancel", variant = "outline" }, { text = "Leave", variant = "danger" } } }
	for key, value in pairs(options or {}) do out[key] = value end
	return W.Dialog(parent, out)
end

local function buttons(widget) return widget.kit.box.kitSheet.buttons end
-- The control of a dialog or a panel with the ring of the keyboard.
local function focused(widget)
	local part = widget.kit.box.kitSheet
	for _, one in ipairs(part.buttons) do
		if one.kit.flags.focus then return one end
	end
	if part.cross and part.cross.kit.flags.focus then return part.cross end
end

-- The animation groups made for `region` from now on, and whether one of them plays.
local function watch(region)
	local made, create = {}, region.CreateAnimationGroup
	region.CreateAnimationGroup = function(self, ...)
		local group = create(self, ...)
		made[#made + 1] = group
		return group
	end
	return made
end

local function moving(groups)
	for _, group in ipairs(groups) do
		if group:IsPlaying() then return true end
	end
	return false
end

local function drag(region, dx, dy)
	local x, y = middle(region)
	Mock.MoveMouse(x, y)
	Mock.MouseDown(region)
	Mock.MoveMouse(x + dx, y + dy)
	Mock.NextFrame()
	Mock.MouseUp(region)
end

-- A window of the addon's own, open and with a form, as an addon makes it.
local function opened()
	local frame = window()
	Kit.Keys.Opened(frame, function(self) self:Hide() end)
	local form = Kit.Keys.Form(frame)
	local under = W.Button(frame, { text = "Under", form = form, onClick = function() end })
	under:SetPoint("TOPLEFT")
	return frame, form, under
end

local function later() Mock.Advance(0.5) end

describe("what is under a dialog", function()
	before_boot(function() load() end)

	it("does not answer to the mouse or to the wheel: the veil takes both", function()
		local frame = window()
		local under = W.Button(frame, { text = "Under", onClick = function() end })
		under:SetPoint("BOTTOMLEFT")
		eq(corner(frame, "mouse"), under)
		local one = ask(frame)
		later()
		eq(corner(frame, "mouse"), one.kit.layer)
		eq(corner(frame, "wheel"), one.kit.layer)
		truthy(one.kit.layer.kitLayer.veil:IsShown())
		eq(one.kit.layer:GetFrameStrata(), "DIALOG")
		truthy(one.kit.layer:GetFrameLevel() > under:GetFrameLevel() + 50)
		one:Release()
		eq(corner(frame, "mouse"), under)
		eq(corner(frame, "wheel"), frame)
	end)

	it("answers to them under one without veil", function()
		local frame = window()
		local under = W.Button(frame, { text = "Under", onClick = function() end })
		under:SetPoint("BOTTOMLEFT")
		local one = ask(frame, { variant = "without-veil" })
		later()
		eq(corner(frame, "mouse"), under)
		eq(corner(frame, "wheel"), frame)
		falsy(one.kit.layer.kitLayer.veil:IsShown())
		local x, y = middle(one.kit.box)
		eq(Mock.Under(x, y, "mouse"), one.kit.box, "the box itself takes the mouse")
		one:Set("veil", true)
		eq(corner(frame, "mouse"), one.kit.layer)
		one:Release()
	end)

	it("does not answer to the keyboard: Tab stays inside, and Space presses nothing under it", function()
		local frame, form, under = opened()
		form:Focus(under)
		truthy(under.kit.flags.focus)
		local one = ask(frame)
		later()
		falsy(under.kit.flags.focus, "the keyboard left what is under")
		eq(focused(one), buttons(one)[1], "it is on the button that is not the dangerous one")
		local seen = {}
		for _ = 1, 4 do
			press("TAB")
			local on = focused(one)
			truthy(on == buttons(one)[1] or on == buttons(one)[2], "Tab stayed inside")
			seen[on] = true
			falsy(under.kit.flags.focus)
		end
		truthy(seen[buttons(one)[1]] and seen[buttons(one)[2]])
		one:Release()
		truthy(under.kit.flags.focus, "the keyboard is back where it was")
		frame:Hide()
	end)

	it("takes the keyboard from a box of the window and gives it back, and leaves alone a box outside it", function()
		local frame = window()
		local box = W.TextBox(frame, {})
		box:SetPoint("TOP")
		box.kit.edit:SetFocus()
		local one = ask(frame)
		falsy(box.kit.edit:HasFocus())
		one:Set("open", false)
		truthy(box.kit.edit:HasFocus())
		box.kit.edit:ClearFocus()

		local chat = CreateFrame("EditBox", nil, UIParent)
		chat:SetFontObject(GameFontNormal)
		chat:SetAutoFocus(false)
		chat:SetFocus()
		one:Set("open", true)
		truthy(chat:HasFocus(), "the player keeps writing in the chat")
		eq(focused(one), nil)
		chat:ClearFocus()
		one:Release()
	end)
end)

describe("a dialog", function()
	before_boot(function() load() end)

	it("puts the keyboard away from what is dangerous, also when that comes first, else on the primary button", function()
		local frame = window()
		local one = ask(frame, { actions = { { text = "Delete", variant = "danger" }, { text = "Cancel", variant = "outline" } } })
		eq(focused(one), buttons(one)[2])
		one:Release()
		local other = ask(frame, { actions = { { text = "Later", variant = "outline" }, { text = "Save", variant = "primary" } } })
		eq(focused(other), buttons(other)[2])
		other:Release()
	end)

	it("gives the keyboard back to a control of its window also from a field of its own", function()
		local frame, form, under = opened()
		form:Focus(under)
		local field = W.TextBox(frame, {})
		local one = ask(frame, { variant = "question-with-text", children = { field } })
		truthy(field.kit.edit:HasFocus())
		one:Set("open", false)
		truthy(under.kit.flags.focus)
		one:Release()
		frame:Hide()
	end)

	it("is closed by Escape alone: its window stays", function()
		local frame = opened()
		local list, onClose = heard()
		local one = ask(frame, { onClose = onClose })
		later()
		press("ESCAPE")
		eq(one:Get("open"), false)
		eq(#list, 1)
		truthy(frame:IsShown())
		press("ESCAPE")
		falsy(frame:IsShown())
		one:Release()
	end)

	it("with closable false leaves only its buttons: Escape does nothing to it or under it", function()
		local frame = opened()
		local one = ask(frame, { closable = false })
		later()
		press("ESCAPE")
		press("ESCAPE")
		eq(one:Get("open"), true)
		truthy(frame:IsShown())
		eq(one.kit.box.kitSheet.cross, nil)
		one:Set("closable", true)
		truthy(one.kit.box.kitSheet.cross)
		Mock.Click(one.kit.box.kitSheet.cross)
		eq(one:Get("open"), false)
		one:Release()
		frame:Hide()
	end)

	it("closes at a button, unless its onClick gives false, and Set tells nobody", function()
		local frame = window()
		local list, onClose = heard()
		local clicked, stay = {}, true
		local one = ask(frame, { onClose = onClose, actions = { { text = "Save", variant = "primary", onClick = function(button, mouse)
			clicked[#clicked + 1] = { button, mouse }
			if stay then return false end
		end } } })
		later()
		Mock.Click(buttons(one)[1])
		eq(#clicked, 1)
		eq(clicked[1][1], buttons(one)[1])
		eq(clicked[1][2], "LeftButton")
		eq(one:Get("open"), true)
		stay = false
		Mock.Click(buttons(one)[1])
		eq(one:Get("open"), false)
		eq(#list, 1)
		one:Set("open", true)
		one:Set("open", false)
		eq(#list, 1)
		one:Release()
	end)

	it("can be released by the click of its own button", function()
		local frame = opened()
		local list, onClose = heard()
		local one
		one = ask(frame, { onClose = onClose, actions = { { text = "Gone", onClick = function() one:Release() end } } })
		later()
		Mock.Click(buttons(one)[1])
		truthy(one.kit.released)
		eq(#list, 0)
		eq(corner(frame, "mouse"), frame)
		press("ESCAPE")
		falsy(frame:IsShown(), "nothing of the dialog is left to close")
		deepEq(Mock.errors, {})
	end)

	it("guards the keys that may have opened it, for 0.4 seconds", function()
		local frame = window()
		local count = 0
		local function yes() count = count + 1 return false end
		local one = ask(frame, { actions = { { text = "Yes", variant = "primary", onClick = yes } } })
		eq(focused(one), buttons(one)[1])
		press("ENTER")
		press("SPACE")
		eq(count, 0)
		later()
		press("SPACE")
		eq(count, 1)
		press("ENTER")
		eq(count, 2)
		one:Release()
	end)

	it("puts the keyboard on the field of a question, and Enter there presses the primary button", function()
		local frame = window()
		local field = W.TextBox(frame, {})
		local count = 0
		local one = ask(frame, { variant = "question-with-text", children = { field },
			actions = { { text = "No", variant = "outline" }, { text = "Yes", variant = "primary", onClick = function() count = count + 1 end } } })
		truthy(field.kit.edit:HasFocus())
		press("ENTER")
		eq(count, 0, "too soon")
		later()
		field.kit.edit:SetFocus()
		press("ENTER")
		eq(count, 1)
		eq(one:Get("open"), false)
		one:Release()
		truthy(field.kit.released, "its children are released with it")
		eq(field.kit.options.form, nil)
	end)

	it("lets Enter confirm nothing when no button is primary", function()
		local frame = window()
		local field = W.TextBox(frame, {})
		local count = 0
		local one = ask(frame, { children = { field },
			actions = { { text = "Delete", variant = "danger", onClick = function() count = count + 1 end } } })
		later()
		field.kit.edit:SetFocus()
		press("ENTER")
		eq(count, 0)
		eq(one:Get("open"), true)
		one:Release()
	end)

	it("keeps the keyboard where it is when what it says changes", function()
		local frame = window()
		local one = ask(frame)
		later()
		press("TAB")
		local on = focused(one)
		one:Set("text", "Changed")
		eq(focused(one), on)
		one:Release()
	end)

	it("is over the one opened before it, and Escape closes the newer first", function()
		local frame = window()
		local first = ask(frame)
		later()
		local was = focused(first)
		local second = ask(frame, { title = "Again" })
		later()
		truthy(second.kit.layer:GetFrameLevel() > first.kit.layer:GetFrameLevel() + 10)
		eq(corner(frame, "mouse"), second.kit.layer)
		press("ESCAPE")
		eq(second:Get("open"), false)
		eq(first:Get("open"), true)
		eq(focused(first), was, "the keyboard is back in the first")
		press("ESCAPE")
		eq(first:Get("open"), false)
		first:Release()
		second:Release()
	end)

	it("goes when its window is closed, and stays when the whole interface is hidden", function()
		local frame = window()
		local list, onClose = heard()
		local one = ask(frame, { onClose = onClose })
		later()
		UIParent:Hide()
		UIParent:Show()
		eq(one:Get("open"), true)
		eq(#list, 0)
		frame:Hide()
		eq(one:Get("open"), false)
		eq(#list, 1)
		frame:Show()
		falsy(one.kit.box:IsVisible())
		one:Release()
	end)

	it("goes without a word when the addon hides it", function()
		local frame = window()
		local list, onClose = heard()
		local one = ask(frame, { onClose = onClose })
		one:Hide()
		eq(one:Get("open"), false)
		eq(#list, 0)
		one:Show()
		eq(corner(frame, "mouse"), frame)
		one:Hide()
		one:Set("open", true)
		truthy(one.kit.box:IsVisible(), "asked to be open after it was hidden")
		one:Release()
	end)

	it("stays when a fight starts: the mouse works, and Escape closes it as the game does", function()
		local frame = window()
		local count = 0
		local one = ask(frame, { actions = { { text = "Yes", variant = "primary", onClick = function() count = count + 1 return false end } } })
		later()
		Mock.EnterCombat()
		eq(one:Get("open"), true)
		eq(press("SPACE"), "game", "no key is taken from the player")
		Mock.Click(buttons(one)[1])
		eq(count, 1)
		press("ESCAPE")
		eq(one:Get("open"), false)
		Mock.LeaveCombat()
		deepEq(Mock.blocked, {})
		one:Release()
	end)

	it("takes no key when it opens in a fight", function()
		local frame = window()
		local box = W.TextBox(frame, {})
		Mock.EnterCombat()
		box.kit.edit:SetFocus()
		local one = ask(frame)
		truthy(box.kit.edit:HasFocus(), "a fight does not take the focus from what is written")
		eq(focused(one), nil)
		Mock.LeaveCombat()
		one:Release()
		deepEq(Mock.blocked, {})
	end)

	it("opens a select over itself, and its choices are pressed", function()
		local frame = window()
		local select = W.Select(frame, { choices = { { id = 1, text = "One" }, { id = 2, text = "Two" } } })
		local one = ask(frame, { variant = "message", children = { select } })
		later()
		Mock.Click(select)
		Mock.Advance(1)
		local menu
		for _, child in ipairs({ UIParent:GetChildren() }) do
			if child.kit and child.kit.rows and child:IsShown() then menu = child end
		end
		truthy(menu, "the menu is open")
		local row = menu.kit.rows:Of(2)
		local x, y = middle(row)
		eq(Mock.Under(x, y, "mouse"), row, "nothing of the dialog is over it")
		Mock.Click(row)
		eq(select:Get("value"), 2)
		eq(one:Get("open"), true)
		Mock.Click(select)
		press("ESCAPE")
		eq(select:Get("open"), false, "Escape closes the menu first")
		eq(one:Get("open"), true)
		one:Release()
	end)

	for _, scale in ipairs({ 0.64, 1, 1.5 }) do
		it("is in the middle of its window and inside the screen at scale " .. scale, function()
			local frame = window(500, 300, scale)
			local one = ask(frame)
			later()
			local x, y = middle(one.kit.box)
			local wx, wy = middle(frame)
			near(x, wx, 1)
			near(y, wy, 1)
			local left, bottom, width, height = rect(one.kit.box)
			truthy(left >= 0 and bottom >= 0 and left + width <= UIParent:GetWidth() + 0.5 and bottom + height <= UIParent:GetHeight() + 0.5)
			one:Release()
			frame:Hide()
		end)
	end

	it("higher than its window scrolls its text, and keeps its buttons in sight", function()
		local frame = window(400, 220)
		local one = ask(frame, { text = LONG:rep(6) })
		later()
		local _, bottom, _, height = rect(frame)
		local _, low, _, high = rect(one.kit.box)
		truthy(low >= bottom and low + high <= bottom + height + 0.5, "the box is inside the window")
		local _, at = rect(buttons(one)[1])
		truthy(at >= low, "the buttons are inside the box")
		local pane = one.kit.box.kitSheet.pane
		truthy(pane.bar:IsShown(), "the text scrolls")
		Mock.Wheel(pane.frame, -1)
		truthy(pane:Offset() > 0)
		one:Set("text", "Short")
		later()
		falsy(pane.bar:IsShown())
		one:Release()
	end)

	it("can be dragged when it is movable, never out of the screen, and begins in the middle again", function()
		local frame = window()
		local one = ask(frame, { movable = true })
		later()
		local x, y = middle(one.kit.box)
		drag(one.kit.box, 40, -20)
		local nx, ny = middle(one.kit.box)
		near(nx, x + 40, 1)
		near(ny, y - 20, 1)
		drag(one.kit.box, 5000, 5000)
		local left, bottom, width, height = rect(one.kit.box)
		truthy(left + width <= UIParent:GetWidth() + 0.5 and bottom + height <= UIParent:GetHeight() + 0.5)
		one:Set("open", false)
		one:Set("open", true)
		later()
		near((middle(one.kit.box)), x, 1)
		one:Set("movable", false)
		drag(one.kit.box, 40, 0)
		near((middle(one.kit.box)), x, 1)
		one:Release()
	end)

	it("lies in the page without open, where the mouse and the wheel go on to the page", function()
		local frame = window()
		local one = ask(frame, { open = false })
		eq(one:GetWidth(), 1)
		one:Set("open", nil)
		one:SetPoint("TOPLEFT")
		later()
		truthy(one:GetWidth() >= 280)
		eq(one.kit.box:GetParent(), one)
		local x, y = middle(one.kit.box)
		eq(Mock.Under(x, y, "mouse"), frame)
		eq(Mock.Under(x, y, "wheel"), frame)
		falsy(one.kit.layer:IsShown())
		one:Release()
	end)

	it("is at its place at once with the animations off", function()
		choose("animations", false)
		local frame = window()
		local one = ask(frame)
		local x, y = middle(one.kit.box)
		Mock.Advance(1)
		local nx, ny = middle(one.kit.box)
		near(nx, x, 0.01)
		near(ny, y, 0.01)
		eq(one.kit.box:GetAlpha(), 1)
		one:Release()
		choose("animations", true)
	end)
end)

describe("a side panel", function()
	before_boot(function() load() end)

	local function detail(parent, options)
		local out = { title = "Iron ore", open = true, actions = { { text = "Request", variant = "primary" } } }
		for key, value in pairs(options or {}) do out[key] = value end
		return W.SidePanel(parent, out)
	end

	it("is at the side of its window, as high as it, after it has slid in", function()
		for _, side in ipairs({ "right", "left" }) do
			load()   -- a new box: its animations are not made yet
			local frame = window()
			local one = detail(frame, { variant = side, open = false })
			local groups = watch(one.kit.box)
			one:Set("open", true)
			truthy(moving(groups), side .. ": it slides")
			truthy(Mock.Look(one.kit.layer).clipsChildren, "nothing of it is seen outside the window on its way")
			later()
			falsy(moving(groups))
			local left, bottom, width, height = rect(one.kit.box)
			local wl, wb, ww, wh = rect(frame)
			near(width, 260, 0.5, side)
			near(height, wh, 0.5, side)
			near(bottom, wb, 0.5, side)
			near(left, side == "right" and wl + ww - width or wl, 0.5, side)
			one:Release()
			frame:Hide()
		end
	end)

	it("is where it goes at once with the animations off", function()
		choose("animations", false)
		local frame = window()
		local one = detail(frame, { open = false })
		local groups = watch(one.kit.box)
		one:Set("open", true)
		falsy(moving(groups))
		one:Release()
		choose("animations", true)
	end)

	it("stays open at its buttons, and closes at its cross and at Escape", function()
		local frame = opened()
		local list, onClose = heard()
		local count = 0
		local one = detail(frame, { onClose = onClose, actions = { { text = "Request", onClick = function() count = count + 1 end } } })
		later()
		Mock.Click(buttons(one)[1])
		eq(count, 1)
		eq(one:Get("open"), true)
		Mock.Click(one.kit.box.kitSheet.cross)
		eq(one:Get("open"), false)
		eq(#list, 1)
		one:Set("open", true)
		later()
		press("ESCAPE")
		eq(one:Get("open"), false)
		eq(#list, 2)
		truthy(frame:IsShown())
		one:Set("open", true)
		one:Set("open", false)
		eq(#list, 2)
		one:Release()
		frame:Hide()
	end)

	it("leaves the rest of the window in use without a veil, and covers it with one", function()
		local frame, form, under = opened()
		under:ClearAllPoints()
		under:SetPoint("BOTTOMLEFT")
		form:Focus(under)
		local one = detail(frame)
		later()
		eq(corner(frame, "mouse"), under)
		one:Set("veil", true)
		eq(corner(frame, "mouse"), one.kit.layer)
		eq(corner(frame, "wheel"), one.kit.layer)
		one:Release()
		eq(corner(frame, "mouse"), under)
		frame:Hide()
	end)

	it("takes the keyboard when a key opened it, and gives it back", function()
		local frame, form, under = opened()
		form:Focus(under)
		local one = detail(frame)
		later()
		truthy(focused(one))
		press("ESCAPE")
		truthy(under.kit.flags.focus)
		one:Release()
		frame:Hide()
	end)

	it("goes when its window is closed", function()
		local frame = window()
		local list, onClose = heard()
		local one = detail(frame, { onClose = onClose, veil = true })
		later()
		frame:Hide()
		eq(one:Get("open"), false)
		eq(#list, 1)
		frame:Show()
		eq(corner(frame, "mouse"), frame)
		one:Release()
	end)

	for _, scale in ipairs({ 0.64, 1.5 }) do
		it("is at the side of its window at scale " .. scale, function()
			local frame = window(500, 300, scale)
			local one = detail(frame)
			later()
			local left, bottom, width, height = rect(one.kit.box)
			local wl, wb, ww, wh = rect(frame)
			near(left + width, wl + ww, 1)
			near(bottom, wb, 1)
			near(height, wh, 1)
			one:Release()
			frame:Hide()
		end)
	end

	it("can be released by the click of its own button", function()
		local frame = window()
		local one
		one = detail(frame, { actions = { { text = "Gone", onClick = function() one:Release() end } } })
		later()
		Mock.Click(buttons(one)[1])
		truthy(one.kit.released)
		eq(corner(frame, "mouse"), frame)
		deepEq(Mock.errors, {})
	end)

	it("is never wider than what is seen of its window", function()
		local frame = window(180, 300)
		local one = detail(frame)
		later()
		near(one.kit.box:GetWidth(), 180, 0.5)
		one:Release()
	end)
end)
