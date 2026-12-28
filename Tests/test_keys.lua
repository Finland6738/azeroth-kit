-- Escape, Tab and Enter: UI/Keys.lua (ADR 0007), on the mock client. A protected call in a fight fails a test by itself (Mock/combat.lua).
local FILES = { "UI/ThemeData.lua", "UI/Class.lua", "UI/Signal.lua", "UI/Client.lua", "UI/Settings.lua", "UI/Keys.lua" }

-- A copy of the kit, in the addon with this prefix.
local function load(prefix)
	prefix = prefix or "ExampleAddon"
	local ns = { KitSettings = { name = "Example Addon", prefix = prefix, path = "Interface\\AddOns\\" .. prefix .. "\\",
		get = function() end, set = function() end, watch = function() end, text = function() end } }
	for _, file in ipairs(FILES) do Mock.Load(file, prefix, ns) end
	return ns.Kit.Keys
end

local function hide(frame) frame:Hide() end

-- Something that opens over the rest, as a component would: it says so each time it is shown.
local function thing(Keys, parent, keys)
	local frame = CreateFrame("Frame", nil, parent or UIParent)
	frame:SetSize(200, 100)
	frame:SetPoint("CENTER")
	Keys.Opened(frame, hide, keys)
	return frame
end

-- One press: who took it, then the next frame.
local function press(key)
	local who = Mock.Key(key or "ESCAPE")
	Mock.NextFrame()
	return who
end

-- The frames that `fn` makes.
local function made(fn)
	local out, create = {}, CreateFrame
	CreateFrame = function(...)
		out[#out + 1] = create(...)
		return out[#out]
	end
	fn()
	CreateFrame = create
	return out
end

-- How many of them hear the keyboard.
local function ears(frames)
	local n = 0
	for _, frame in ipairs(frames) do n = n + (frame:IsKeyboardEnabled() and 1 or 0) end
	return n
end

local function shown(...)
	local out = ""
	for _, frame in ipairs({ ... }) do out = out .. (frame:IsShown() and 1 or 0) end
	return out
end

describe("Escape", function()
	it("closes a menu over a dialog over a window, one for each press, and then is the game's", function()
		local Keys = load()
		local window = thing(Keys)
		local dialog = thing(Keys, window)
		local menu = thing(Keys)
		eq(press(), "frame")
		eq(shown(window, dialog, menu), "110")
		eq(press(), "frame")
		eq(shown(window, dialog, menu), "100")
		eq(press(), "frame")
		eq(shown(window, dialog, menu), "000")
		eq(press(), "game")
	end)

	it("follows the order of opening, whatever the strata and the level", function()
		local Keys = load()
		local first, second = thing(Keys), thing(Keys)
		first:SetFrameStrata("DIALOG")
		first:SetFrameLevel(90)
		press()
		eq(shown(first, second), "10")
		second:Show()
		Keys.Opened(second, hide)
		Keys.Opened(first, hide)   -- said again: the newest
		press()
		eq(shown(first, second), "01")
	end)

	it("does not see what was closed in another way", function()
		local Keys = load()
		local window, dialog, menu = thing(Keys), thing(Keys), thing(Keys)
		dialog:Hide()
		press()
		eq(shown(window, dialog, menu), "100")
		menu:Show()          -- it did not say that it is open
		Keys.Closed(window)  -- still on the screen while it fades
		eq(press(), "game")
		eq(shown(window, dialog, menu), "101")
		Keys.Closed(window)
	end)

	it("closes a window under its dialog when that went away with it, and the dialog first when both are back", function()
		local Keys = load()
		local window = thing(Keys)
		local dialog = thing(Keys, window)
		window:Hide()
		eq(press(), "game")
		window:Show()
		Keys.Opened(window, hide)
		window:Hide()
		window:SetScript("OnShow", nil)   -- also when who opens it is not a careful one
		Keys.Opened(window, hide)
		window:Show()
		press()
		eq(shown(window, dialog), "10")
	end)

	-- W6: the client shows what a window holds before the window itself.
	it("keeps what a window holds over it, in the order it was opened, when the window comes back", function()
		local Keys = load()
		local holder = CreateFrame("Frame", nil, UIParent)   -- what is closed by itself leaves the list
		local window = thing(Keys, holder)
		local dialog = thing(Keys, window)
		local inner = CreateFrame("Frame", nil, window)
		local menu = thing(Keys, inner)
		for _ = 1, 2 do
			holder:Hide()
			holder:Show()
		end
		press()
		eq(shown(window, dialog, menu), "110")
		press()
		eq(shown(window, dialog, menu), "100")
		press()
		eq(shown(window, dialog, menu), "000")
	end)

	it("finds everything in its order after the player hid the interface and called it back", function()
		local Keys = load()
		local menu, dialog, window = thing(Keys), thing(Keys), thing(Keys)
		Keys.Opened(dialog, hide)
		Keys.Opened(menu, hide)   -- not the order in which the client shows them again
		UIParent:Hide()
		eq(press(), "game")
		UIParent:Show()
		press()
		eq(shown(window, dialog, menu), "110")
		press()
		eq(shown(window, dialog, menu), "100")
	end)

	it("counts what is opened before it is on the screen only from then", function()
		local Keys = load()
		local frame = CreateFrame("Frame", nil, UIParent)
		frame:Hide()
		Keys.Opened(frame, hide)
		eq(press(), "game")
		frame:Show()
		eq(press(), "frame")
		falsy(frame:IsShown())
	end)

	it("can be answered with a question in place of closing", function()
		local Keys = load()
		local window, question = CreateFrame("Frame", nil, UIParent), nil
		Keys.Opened(window, function() question = thing(Keys) end)
		press()
		eq(shown(window, question), "11")
		press()
		eq(shown(window, question), "10")
	end)

	it("goes on after an error, which reaches the handler of the game", function()
		local Keys = load()
		local bad = CreateFrame("Frame", nil, UIParent)
		Keys.Opened(bad, function() error("wanted") end)
		eq(press(), "frame")
		contains(Mock.errors[1].message, "wanted")
		Mock.ClearErrors()
		local good = thing(Keys)
		press()
		falsy(good:IsShown())
		raises(function() Keys.Opened(bad) end, "the function that closes it is missing")
	end)

	it("leaves the field that is edited, and closes at the next press", function()
		local Keys = load()
		local window = thing(Keys)
		local box = CreateFrame("EditBox", nil, window)
		Keys.Form(window):Add(box)
		box:SetFocus()
		eq(press(), "edit")
		falsy(box:HasFocus())
		eq(shown(window), "1")
		press()
		eq(shown(window), "0")
	end)
end)

describe("the keys of the game", function()
	it("reach it, all but those the kit uses", function()
		local Keys = load()
		local window = thing(Keys)
		for _, key in ipairs({ "W", "SPACE", "TAB", "ENTER", "1", "LSHIFT", "UP" }) do eq(press(key), "game", key) end
		Mock.Modifiers({ control = true })
		eq(press("ESCAPE"), "game")
		Mock.Modifiers({ shift = true })
		eq(press("ESCAPE"), "game")
		Mock.Modifiers()
		eq(shown(window), "1")
	end)

	it("reach it also in the same frame as an Escape that the kit used", function()
		local Keys = load()
		thing(Keys)
		thing(Keys)
		eq(Mock.Key("ESCAPE"), "frame")
		eq(Mock.Key("W"), "game")
		Mock.NextFrame()
	end)

	it("are not even heard when nothing is open", function()
		local Keys = load()
		local window
		local frames = made(function() window = thing(Keys) end)
		eq(ears(frames), 1)
		window:Hide()
		eq(ears(frames), 0)
	end)

	it("go to the topmost when it asks for them, and to nobody under it", function()
		local Keys = load()
		local got = ""
		local keys = { UP = function() got = got .. "U" end, ENTER = function() got = got .. "E" end }
		local menu = thing(Keys, nil, keys)
		eq(press("UP"), "frame")
		eq(press("ENTER"), "frame")
		eq(press("DOWN"), "game")
		eq(got, "UE")
		thing(Keys)
		eq(press("UP"), "game")
		eq(got, "UE")
		truthy(menu:IsShown())
	end)

	it("reach a question of the game that is above", function()
		local Keys = load()
		local window = thing(Keys)
		local popup, heard = CreateFrame("Frame", nil, UIParent), nil
		popup:SetFrameStrata("DIALOG")
		popup:EnableKeyboard(true)
		popup:SetScript("OnKeyDown", function(_, key) heard = key end)
		press()
		eq(heard, "ESCAPE")
		eq(shown(window), "1")
		window:SetFrameStrata("FULLSCREEN")
		Keys.Opened(window, hide)
		heard = nil
		press()
		isNil(heard)
		eq(shown(window), "0")
	end)
end)

describe("a fight", function()
	-- What is open when the fight starts, from the window alone to the three of them.
	for count, name in ipairs({ "a window", "a dialog over a window", "a menu over a dialog over a window" }) do
		it("starts with " .. name .. " open: nothing forbidden is called, and one press closes one", function()
			local Keys = load()
			local list = { thing(Keys) }
			if count > 1 then list[2] = thing(Keys, list[1]) end
			if count > 2 then list[3] = thing(Keys) end
			Mock.EnterCombat()
			for _, key in ipairs({ "W", "TAB", "ENTER", "SPACE" }) do eq(press(key), "game", key) end
			for i = count, 1, -1 do
				eq(shown(unpack(list)), ("1"):rep(i) .. ("0"):rep(count - i))
				eq(press(), "windows")
			end
			eq(shown(unpack(list)), ("0"):rep(count))
			eq(press(), "game")
			Mock.LeaveCombat()
			eq(press(), "game")
			eq(#Mock.blocked, 0)
		end)

		it("ends with " .. name .. " open: the keyboard is back", function()
			local Keys = load()
			local list = { thing(Keys) }
			if count > 1 then list[2] = thing(Keys, list[1]) end
			if count > 2 then list[3] = thing(Keys) end
			Mock.EnterCombat()
			Mock.Advance(5)
			Mock.LeaveCombat()
			eq(press("W"), "game")
			for _ = 1, count do eq(press(), "frame") end
			eq(shown(unpack(list)), ("0"):rep(count))
			eq(press(), "game")
			eq(#Mock.blocked, 0)
		end)
	end

	it("does not keep a key that was being answered when it started", function()
		local Keys = load()
		local window, menu
		local frames = made(function() window, menu = thing(Keys), thing(Keys) end)
		eq(Mock.Key("ESCAPE"), "frame")
		eq(ears(frames), 1)
		Mock.EnterCombat()   -- in the same frame
		eq(ears(frames), 0)
		for _, frame in ipairs(frames) do   -- should it hear one all the same, the key goes on
			if frame:GetScript("OnKeyDown") then truthy(frame:GetPropagateKeyboardInput()) end
		end
		eq(Mock.Key("W"), "game")
		Mock.NextFrame()
		eq(press("W"), "game")
		eq(press(), "windows")
		eq(shown(window, menu), "00")
	end)

	it("sees the first thing ever opened, during it and after it", function()
		local Keys = load()
		Mock.EnterCombat()
		local window, menu = thing(Keys), thing(Keys)
		eq(press("W"), "game")
		eq(press(), "windows")
		eq(shown(window, menu), "10")
		Mock.LeaveCombat()
		eq(press("W"), "game")
		eq(press(), "frame")
		eq(shown(window, menu), "00")
	end)

	it("can start with an opening: the client forbids nothing yet, and then does", function()
		local Keys = load()
		local window
		local early = CreateFrame("Frame")
		early:RegisterEvent("PLAYER_REGEN_DISABLED")
		early:SetScript("OnEvent", function() window = thing(Keys) end)
		Mock.EnterCombat()
		eq(press("W"), "game")
		eq(press(), "windows")
		eq(shown(window), "0")
		eq(#Mock.blocked, 0)
	end)

	it("leaves the game its Escape as soon as nothing is open", function()
		local Keys = load()
		local window = thing(Keys)
		Mock.EnterCombat()
		window:Hide()
		eq(press(), "game")
	end)

	it("lets the player leave a field, then close", function()
		local Keys = load()
		local window = thing(Keys)
		local box = CreateFrame("EditBox", nil, window)
		Keys.Form(window):Add(box)
		box:SetFocus()
		Mock.EnterCombat()
		truthy(box:HasFocus(), "what is written does not become spells")
		eq(press(), "edit")
		eq(shown(window), "1")
		eq(press(), "windows")
		eq(shown(window), "0")
	end)

	it("out of one, the game closes none of ours with its own windows", function()
		local Keys = load()
		thing(Keys)
		for _, name in ipairs(UISpecialFrames) do falsy(_G[name]:IsShown(), name) end
	end)
end)

describe("two addons with a copy each", function()
	local function both() return load("ExampleAddon"), load("OtherAddon") end

	for _, fight in ipairs({ false, true }) do
		it("one press closes one thing, the last opened of all, " .. (fight and "in a fight" or "out of a fight"), function()
			local A, B = both()
			local a1, b1, a2, b2 = thing(A), thing(B), thing(A), thing(B)
			if fight then Mock.EnterCombat() end
			local taker = fight and "windows" or "frame"
			for _, left in ipairs({ "1110", "1100", "1000", "0000" }) do
				eq(press(), taker)
				eq(shown(a1, b1, a2, b2), left)
			end
			eq(press(), "game")
			eq(#Mock.blocked, 0)
		end)

		it("the same with the other one opened first, " .. (fight and "in a fight" or "out of a fight"), function()
			local A, B = both()
			local b1, a1 = thing(B), thing(A)
			b1:SetFrameStrata("DIALOG")
			if fight then Mock.EnterCombat() end
			press()
			eq(shown(b1, a1), "10")
			press()
			eq(shown(b1, a1), "00")
		end)
	end

	it("the numbers go on after a fight and after everything was closed", function()
		local A, B = both()
		thing(A):Hide()
		local b = thing(B)
		Mock.EnterCombat()
		local a = thing(A)
		Mock.LeaveCombat()
		press()
		eq(shown(a, b), "01")
	end)

	it("goes past one that it does not close, in a fight too, and comes back to it when it does", function()
		for _, fight in ipairs({ false, true }) do
			local Keys = load(fight and "ExampleFight" or "ExamplePeace")
			local window = thing(Keys)
			local panel = thing(Keys, window)
			local later = thing(Keys)
			Keys.Closes(panel, false)
			Keys.Closes(later, false)
			if fight then Mock.EnterCombat() end
			press()
			eq(shown(window, panel, later), fight and "011" or "011")
			window:Show()
			Keys.Opened(window, hide)
			Keys.Closes(later, hide)
			press()
			eq(shown(window, panel, later), "011", "the window is the newest again")
			press()
			eq(shown(window, panel, later), "010")
			if fight then Mock.LeaveCombat() end
			panel:Hide()
		end
	end)

	it("leaves the key to the game when nothing open is closed by it", function()
		local Keys = load()
		local frame = thing(Keys)
		Keys.Closes(frame, false)
		ne(press(), "KitKeys")
		truthy(frame:IsShown())
	end)

	it("one that is lifted closes before the others, after what is open in it", function()
		local Keys = load()
		local window = thing(Keys)
		local first, second = thing(Keys, window), thing(Keys, window)
		local other = thing(Keys)
		Keys.Front(window)
		press()
		eq(shown(window, first, second, other), "1101")
		press()
		eq(shown(window, first, second, other), "1001")
		press()
		eq(shown(window, first, second, other), "0001")
		press()
		eq(shown(other), "0")
	end)

	it("the other keys go to the last one that wants them", function()
		local A, B = both()
		local got = ""
		thing(A, nil, { UP = function() got = got .. "a" end })
		local b = thing(B, nil, { UP = function() got = got .. "b" end })
		press("UP")
		b:Hide()
		press("UP")
		eq(got, "ba")
	end)

	it("a control of the older window has its keys, when the player goes there", function()
		local A, B = both()
		local pressed = 0
		local a = thing(A)
		local form = A.Form(a)
		local button = CreateFrame("Button", nil, a)
		form:Add(button, { keys = { SPACE = function() pressed = pressed + 1 end } })
		thing(B, nil, { SPACE = function() error("not here") end })
		form:Focus(button)
		eq(press("SPACE"), "frame")
		eq(pressed, 1)
	end)
end)

describe("a form", function()
	it("has the keyboard again when what was over it closes, unless the player went on without it", function()
		local Keys = load()
		local window = thing(Keys)
		local form = Keys.Form(window)
		local button = CreateFrame("Button", nil, window)
		button:SetSize(80, 20)
		button:SetPoint("CENTER")
		local heard = {}
		form:Add(button, { focus = function(_, on) heard[#heard + 1] = on end })
		falsy(Keys.On())
		form:Focus(button)
		truthy(Keys.On())
		local menu = thing(Keys, window)
		falsy(Keys.On())
		Keys.Closed(menu)
		truthy(Keys.On())
		Keys.Opened(menu, hide)
		Keys.Closed(menu, true)
		falsy(Keys.On())
		deepEq(heard, { true, false, true, false })
	end)

	it("lets go what is taken out of it, with its focus and its keys", function()
		local Keys = load()
		local window, off = thing(Keys), 0
		local form = Keys.Form(window, function() end)
		local function add(kind, options)
			local one = CreateFrame(kind, nil, window)
			one:SetSize(80, 20)
			one:SetPoint("CENTER")
			form:Add(one, options)
			return one
		end
		local field = add("EditBox")
		local button = add("Button", { focus = function(_, on) if not on then off = off + 1 end end, keys = { SPACE = hide } })
		form:Focus(button)
		form:Remove(button)
		eq(off, 1)
		press("SPACE")
		truthy(button:IsShown())
		Keys.Form(window):Remove(field)   -- it is in another one
		truthy(form:Focus())
		truthy(field:HasFocus())
		form:Remove(field)
		press("TAB")
		press("ENTER")
		falsy(form:Focus())
		-- what was over the window when it was taken out does not look for it
		form:Add(button, { keys = { SPACE = hide } })
		form:Focus(button)
		local dialog = thing(Keys, window)
		form:Remove(button)
		dialog:Hide()
		deepEq(Mock.errors, {})
	end)

	it("does not take the keyboard to what is not in it", function()
		local Keys = load()
		local window = thing(Keys)
		local form = Keys.Form(window)
		local out = CreateFrame("Button", nil, window)
		out:SetSize(80, 20)
		out:SetPoint("CENTER")
		falsy(form:Focus(out))
		form:Add(out, { keys = { SPACE = hide } })
		truthy(form:Focus(out))
		form:Remove(out)
		falsy(form:Focus(out))
		press("SPACE")
		truthy(out:IsShown())
		deepEq(Mock.errors, {})
	end)

	-- A window with a field, a control, a text of several lines and a button. `log` tells what happened.
	local function form(Keys)
		local window, log = thing(Keys), {}
		local function note(word) return function() log[#log + 1] = word end end
		local f = Keys.Form(window, function(frame) log[#log + 1] = frame == window and "confirm" end)
		local name, tick = CreateFrame("EditBox", nil, window), CreateFrame("CheckButton", nil, window)
		local text, ok = CreateFrame("EditBox", nil, window), CreateFrame("Button", nil, window)
		for _, one in ipairs({ name, tick, text, ok }) do
			one:SetSize(80, 20)
			one:SetPoint("CENTER")
		end
		text:SetMultiLine(true)
		f:Add(name)
		f:Add(tick, { focus = function(_, on) log[#log + 1] = on and "tick on" or "tick off" end, keys = { SPACE = note("ticked") } })
		f:Add(text)
		f:Add(ok, { focus = function(_, on) log[#log + 1] = on and "ok on" or "ok off" end, keys = { SPACE = note("ok"), ENTER = note("ok") } })
		return f, log, name, tick, text, ok, window
	end

	it("Tab goes through it in its order and round, Shift and Tab the other way", function()
		local f, log, name, tick, text = form(load())
		truthy(f:Focus())
		truthy(name:HasFocus())
		eq(press("TAB"), "edit")
		falsy(name:HasFocus())
		deepEq(log, { "tick on" })
		eq(press("TAB"), "frame")
		truthy(text:HasFocus())
		press("TAB")
		press("TAB")
		truthy(name:HasFocus())
		deepEq(log, { "tick on", "tick off", "ok on", "ok off" })
		Mock.Modifiers({ shift = true })
		press("TAB")
		eq(log[5], "ok on")
		press("TAB")
		truthy(text:HasFocus())
		press("TAB")
		eq(log[#log], "tick on")
		truthy(tick)
	end)

	it("Tab skips what is hidden or disabled, and stays when there is nothing else", function()
		local f, _, name, tick, text, ok = form(load())
		tick:Hide()
		text:Disable()
		f:Focus(name)
		press("TAB")
		eq(press("SPACE"), "frame")
		press("TAB")
		truthy(name:HasFocus())
		ok:Disable()
		press("TAB")
		truthy(name:HasFocus())
		falsy(f:Focus(tick))
		falsy(f:Focus(ok))
	end)

	it("Enter confirms from a field and a control, is a new line in a text, and presses a button", function()
		local f, log, name, tick, text, ok = form(load())
		f:Focus(name)
		press("ENTER")
		deepEq(log, { "confirm" })
		f:Focus(tick)
		press("SPACE")
		press("NUMPADENTER")
		deepEq(log, { "confirm", "tick on", "ticked", "confirm" })
		f:Focus(text)
		press("ENTER")
		eq(text:GetText(), "\n")
		f:Focus(ok)
		press("ENTER")
		deepEq(log, { "confirm", "tick on", "ticked", "confirm", "tick off", "ok on", "ok" })
	end)

	it("puts no script for Enter on a text of several lines: a client could take the new line away for it", function()
		local Keys = load()
		local window, hooked = thing(Keys), {}
		for _, lines in ipairs({ false, true }) do
			local box = CreateFrame("EditBox", nil, window)
			box:SetMultiLine(lines)
			local hook = box.HookScript
			box.HookScript = function(self, name, fn)
				hooked[#hooked + 1] = name == "OnEnterPressed" and tostring(lines) or nil
				return hook(self, name, fn)
			end
			Keys.Form(window):Add(box)
		end
		deepEq(hooked, { "false" })
	end)

	it("a control loses the focus when the player goes back to the game: Space jumps again", function()
		local f, log, _, tick = form(load())
		f:Focus(tick)
		eq(press("LSHIFT"), "game")
		eq(#log, 1)
		eq(press("W"), "game")
		deepEq(log, { "tick on", "tick off" })
		eq(press("SPACE"), "game")
		f:Focus(tick)
		Mock.Fire("GLOBAL_MOUSE_DOWN", "LeftButton")
		eq(log[#log], "tick off")
		eq(press("ENTER"), "game")
		f:Focus(tick)
		tick:Hide()
		eq(log[#log], "tick off")
		eq(press("SPACE"), "game")
	end)

	it("Escape with a control in the focus closes the window", function()
		local f, log, _, tick, _, _, window = form(load())
		f:Focus(tick)
		press()
		falsy(window:IsShown())
		deepEq(log, { "tick on", "tick off" })
	end)

	it("a menu opened from a control gives the focus back when it closes, not after the mouse", function()
		local Keys = load()
		local f, log, _, tick = form(Keys)
		f:Focus(tick)
		local menu = thing(Keys)
		deepEq(log, { "tick on", "tick off" })
		eq(press("SPACE"), "game")
		press()
		falsy(menu:IsShown())
		eq(log[3], "tick on")
		eq(press("SPACE"), "frame")
		menu = thing(Keys)
		Mock.Fire("GLOBAL_MOUSE_DOWN", "LeftButton")
		menu:Hide()
		eq(log[#log], "tick off")
	end)

	it("a menu that opens a dialog and goes away gives the focus back only after the dialog", function()
		local Keys = load()
		local f, log, _, tick = form(Keys)
		f:Focus(tick)
		local menu = thing(Keys)
		local dialog = thing(Keys)
		menu:Hide()
		eq(#log, 2)
		dialog:Hide()
		eq(log[3], "tick on")
	end)

	it("what closes takes the keyboard off a control in it before what had it gets it back", function()
		local Keys = load()
		local f, log, _, tick = form(Keys)
		f:Focus(tick)
		local panel = CreateFrame("Frame", nil, UIParent)
		panel:SetSize(200, 100)
		panel:SetPoint("CENTER")
		local inside = CreateFrame("Frame", nil, panel)
		inside:SetSize(10, 10)
		inside:SetPoint("CENTER")
		Keys.Opened(panel, hide)
		local own = Keys.Form(panel)
		own:Add(inside)
		own:Focus(inside)
		eq(log[#log], "tick off")
		-- it says that it closes while it is still seen, as a dialog that gives the focus back before it is hidden
		Keys.Closed(panel)
		eq(log[#log], "tick on")
	end)

	it("in a fight Tab goes from field to field, and no control has the focus", function()
		local f, log, name, tick, text = form(load())
		f:Focus(tick)
		Mock.EnterCombat()
		deepEq(log, { "tick on", "tick off" })
		eq(press("SPACE"), "game")
		falsy(f:Focus(tick))
		f:Focus(name)
		press("ENTER")
		eq(log[3], "confirm")
		press("TAB")
		truthy(text:HasFocus())
		press("TAB")
		truthy(name:HasFocus())
		eq(#Mock.blocked, 0)
	end)

	it("without a function to confirm, Enter on a control is the game's", function()
		local Keys = load()
		local window = thing(Keys)
		local f, button = Keys.Form(window), CreateFrame("Button", nil, window)
		f:Add(button)
		f:Focus(button)
		eq(press("ENTER"), "game")
	end)

	it("a widget taken by another form leaves the first", function()
		local Keys = load()
		local window = thing(Keys)
		local one, two = Keys.Form(window), Keys.Form(window)
		local a, b, c = CreateFrame("EditBox", nil, window), CreateFrame("EditBox", nil, window), CreateFrame("EditBox", nil, window)
		one:Add(a)
		one:Add(b)
		two:Add(c)
		two:Add(b)
		one:Focus()
		press("TAB")
		truthy(a:HasFocus())
		two:Focus(b)
		press("TAB")
		truthy(c:HasFocus())
	end)
end)

describe("what is remembered", function()
	it("does not keep a frame alive", function()
		local Keys = load()
		local alive = setmetatable({}, { __mode = "k" })
		local methods = { HookScript = function() end, IsVisible = function() return true end, IsShown = function() return true end,
			GetFrameStrata = function() return "MEDIUM" end, GetFrameLevel = function() return 1 end,
			GetObjectType = function() return "Frame" end }
		methods.__index = methods
		do   -- stand-ins: the mock client holds its own widgets, as the game does
			for _ = 1, 20 do
				local window, control = setmetatable({}, methods), setmetatable({}, methods)
				alive[window], alive[control] = true, true
				Keys.Opened(window, hide, { UP = hide })
				window.form = Keys.Form(window, hide)
				control.window, window.control = window, control
				window.form:Add(control, { focus = hide, keys = { SPACE = hide } })
				control.Hide = function() end
				window.form:Focus(control)
				local menu = setmetatable({}, methods)
				alive[menu], control.menu = true, menu
				Keys.Opened(menu, hide)   -- it would give the focus back to the control
			end
		end
		collectgarbage()
		collectgarbage()
		isNil(next(alive))
		eq(press(), "game")
	end)
end)
