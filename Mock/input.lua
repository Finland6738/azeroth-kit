-- Part 16: the mouse and the keyboard, given by the test.
--
-- Imitates: EnableMouse, EnableMouseWheel, SetMouseClickEnabled, IsMouseEnabled, IsMouseOver, EnableKeyboard,
-- SetPropagateKeyboardInput, IsKeyboardEnabled, GetPropagateKeyboardInput, IsShiftKeyDown, IsControlKeyDown, IsAltKeyDown,
-- IsMouseWheelEnabled, IsMouseButtonDown, GLOBAL_MOUSE_DOWN, UISpecialFrames. Facts G19, I1 to I16, I19 to I21, I24, I25, I27 and I28
-- of docs/client-facts.md.
--
-- For the tests: Mock.Hover, Mock.Unhover, Mock.MouseDown, Mock.MouseUp, Mock.Click, Mock.MoveMouse, Mock.Drag, Mock.Wheel,
-- Mock.Slide, Mock.PressAt, Mock.Select, Mock.Key, Mock.KeyUp, Mock.Type, Mock.Link, Mock.Modifiers, Mock.Under. A helper that acts on a widget the player could not reach
-- is an error of the test.
local Mock, G, H = ...
local lua = H.lua
local type, error, ipairs, pairs, tostring, select = lua.type, lua.error, lua.ipairs, lua.pairs, lua.tostring, lua.select
local sfind, supper, slower, sgmatch, sgsub, smatch = lua.string.find, lua.string.upper, lua.string.lower, lua.string.gmatch,
	lua.string.gsub, lua.string.match
local tsort = lua.table.sort

local ui = Mock.ui
local records = ui.records

-- The settings --------------------------------------------------------------------------------------------------------

local function switch(kind, method, field)
	kind.methods[method] = function(self, on)
		local record = ui.rec(self, method)
		if ui.blocked(record, method) then return end
		record[field] = ui.boolean(on)
	end
end
-- I25: EnableMouse sets the clicks and the movements both.
function ui.ScriptRegion.methods.EnableMouse(self, on)
	local record = ui.rec(self, "EnableMouse")
	if ui.blocked(record, "EnableMouse") then return end
	record.mouse, record.noClicks, record.mouseScript = ui.boolean(on), nil, nil
end
function ui.ScriptRegion.methods.EnableMouseWheel(self, on)
	local record = ui.rec(self, "EnableMouseWheel")
	if ui.blocked(record, "EnableMouseWheel") then return end
	record.wheel, record.wheelScript = ui.boolean(on), nil
end
-- I24: without its clicks a frame still hears the pointer come and go, and a press is for what is under it.
function ui.ScriptRegion.methods.SetMouseClickEnabled(self, on)
	local record = ui.rec(self, "SetMouseClickEnabled")
	if ui.blocked(record, "SetMouseClickEnabled") then return end
	record.noClicks = not ui.boolean(on) or nil
end
-- I25: true when the clicks and the movements are both on. A script for the mouse may turn it on in the client, and that was not
-- seen: without EnableMouse nobody knows the answer.
local MOUSE_SCRIPTS = { OnEnter = true, OnLeave = true, OnMouseDown = true, OnMouseUp = true }
ui.watchers[#ui.watchers + 1] = function(record, name)
	if MOUSE_SCRIPTS[name] and record.scripts[name] then record.mouseScript = true end
	if name == "OnMouseWheel" and record.scripts[name] then record.wheelScript = true end
end
-- I27: as the mouse (I25), and a template of the game may turn the wheel on.
function ui.ScriptRegion.methods.IsMouseWheelEnabled(self)
	local record = ui.rec(self, "IsMouseWheelEnabled")
	if record.wheel == nil and record.template then
		error("IsMouseWheelEnabled: EnableMouseWheel was not called, and what " .. record.template .. " does in the client is not known "
			.. "(I27)", 2)
	end
	if record.wheelScript and not record.wheel then
		error("IsMouseWheelEnabled: the " .. record.kind.name .. " has a script for the wheel and no EnableMouseWheel after it, and "
			.. "whether the script turns the wheel on is not known (I27)", 2)
	end
	return record.wheel or false
end
function ui.ScriptRegion.methods.IsMouseEnabled(self)
	local record = ui.rec(self, "IsMouseEnabled")
	if record.noClicks then return false end
	if record.mouseScript and not record.mouse then
		error("IsMouseEnabled: the " .. record.kind.name .. " has a script for the mouse and no EnableMouse after it, and whether the "
			.. "script turns the mouse on is not known (I25)", 2)
	end
	return record.mouse or false
end
switch(ui.Frame, "EnableKeyboard", "keyboard")
switch(ui.Frame, "SetPropagateKeyboardInput", "propagate")
function ui.Frame.methods.IsKeyboardEnabled(self) return ui.rec(self, "IsKeyboardEnabled").keyboard or false end
function ui.Frame.methods.GetPropagateKeyboardInput(self)
	return ui.rec(self, "GetPropagateKeyboardInput").propagate or false
end

-- G19: the cursor and ui.rect are both in the points of the screen, so neither is scaled here.
local function over(record)
	local left, bottom, width, height = ui.rect(record.object)
	if not left then return false end
	local x, y = ui.cursor.x, ui.cursor.y
	return x >= left and x <= left + width and y >= bottom and y <= bottom + height
end

-- Whether a press at this point of the screen falls on it: its rectangle, less its hit insets (more, where they are under 0).
local function takes(record, x, y)
	local left, bottom, width, height = ui.rect(record.object)
	if not left then return false end
	local insets, scale = record.look.hitInsets or {}, ui.effectiveScale(record.object)
	local function inset(i) return (insets[i] or 0) * scale end
	return x >= left + inset(1) and x <= left + width - inset(2) and y >= bottom + inset(4) and y <= bottom + height - inset(3)
end
function ui.ScriptRegion.methods.IsMouseOver(self)
	local record = ui.rec(self, "IsMouseOver")
	return ui.visible(self) and over(record)
end

ui.scripts(ui.Frame, "OnEnter OnLeave OnMouseDown OnMouseUp OnMouseWheel OnDragStart OnDragStop OnKeyDown OnKeyUp",
	"OnReceiveDrag")

-- What the player can do ------------------------------------------------------------------------------------------------

local function seen(widget, helper)
	local record = records[widget]
	if not record then error(helper .. ": not a widget", 3) end
	if not ui.visible(widget) then error(helper .. ": the " .. record.kind.name .. " is not on the screen", 3) end
	return record
end

local function clickable(widget, helper)
	local record = records[widget]
	if not record then error(helper .. ": not a widget", 3) end
	if not ui.visible(widget) then error(helper .. ": the " .. record.kind.name .. " is not on the screen", 3) end
	if not record.mouse or record.noClicks then error(helper .. ": the mouse is not enabled on this " .. record.kind.name .. " (I6)", 3) end
	return record
end

local held = {}
local modifiers = {}

-- A disabled button gets no OnEnter and no OnLeave unless it asked for them (I12).
local function moves(record)
	return ui.enabled(record) or record.look.motionWhileDisabled
end

-- I6: a script for the mouse coming or going is enough to be told of its movements; a click still asks EnableMouse.
local function hoverable(widget, helper)
	local record = records[widget]
	if record and (ui.has(widget, "OnEnter") or ui.has(widget, "OnLeave")) then return seen(widget, helper) end
	return clickable(widget, helper)
end

function Mock.Hover(widget)
	local record = hoverable(widget, "Mock.Hover")
	local left, bottom, width, height = ui.rect(widget)
	if left then ui.cursor.x, ui.cursor.y = left + width / 2, bottom + height / 2 end   -- G19
	if moves(record) then ui.run(widget, "OnEnter", true) end
end
function Mock.Unhover(widget)
	local record = seen(widget, "Mock.Unhover")
	if moves(record) then ui.run(widget, "OnLeave", true) end
end

function Mock.MouseDown(widget, button)
	local record = clickable(widget, "Mock.MouseDown")
	button = button or "LeftButton"
	held[button] = record
	Mock.Fire("GLOBAL_MOUSE_DOWN", button)   -- I15
	if ui.enabled(record) then
		ui.run(widget, "OnMouseDown", button)
		if record.clicks and (record.clicks[slower(button) .. "down"] or record.clicks.anydown) then
			ui.click(record, button, true)
		end
	end
end
function Mock.MouseUp(widget, button)
	local record = records[widget]
	button = button or "LeftButton"
	if not record or held[button] ~= record then error("Mock.MouseUp: the button was not pressed on this widget", 2) end
	held[button] = nil
	if ui.enabled(record) and ui.visible(widget) then
		ui.run(widget, "OnMouseUp", button, true)
		local clicks = record.clicks
		if record.kind.name == "Button" or record.kind.name == "CheckButton" then
			local wanted = clicks and (clicks[slower(button) .. "up"] or clicks.anyup)
				or (not clicks and button == "LeftButton")
			if wanted then ui.click(record, button, false) end
		end
	end
end
function Mock.Click(widget, button)
	local record = clickable(widget, "Mock.Click")
	Mock.Hover(widget)
	if ui.isa(record.kind, "EditBox") then widget:SetFocus() end
	Mock.MouseDown(widget, button)
	-- A script of the press can hide the widget: then the release reaches nothing.
	Mock.MouseUp(widget, button)
end

function Mock.MoveMouse(x, y)
	local dx, dy = x - ui.cursor.x, y - ui.cursor.y
	ui.cursor.x, ui.cursor.y = x, y
	ui.follow(dx, dy)
end

function Mock.Drag(widget, dx, dy, button)
	local record = clickable(widget, "Mock.Drag")
	button = button or "LeftButton"
	if not (record.drag and (record.drag[button] or record.drag.AnyButton)) then
		error("Mock.Drag: the widget did not register for a drag with " .. button, 2)
	end
	Mock.Hover(widget)
	held[button] = record
	Mock.Fire("GLOBAL_MOUSE_DOWN", button)
	ui.run(widget, "OnMouseDown", button)
	ui.run(widget, "OnDragStart", button)
	Mock.MoveMouse(ui.cursor.x + dx, ui.cursor.y + dy)
	Mock.NextFrame()
	held[button] = nil
	ui.run(widget, "OnMouseUp", button, false)
	ui.run(widget, "OnDragStop")
end

function Mock.Wheel(widget, delta)
	if delta ~= 1 and delta ~= -1 then error("Mock.Wheel: delta is 1 (up) or -1 (down)", 2) end
	local record = seen(widget, "Mock.Wheel")
	while record and not record.wheel do record = record.parent and records[record.parent] end
	if not record then error("Mock.Wheel: no widget here takes the wheel", 2) end
	ui.run(record.object, "OnMouseWheel", delta)
end

function Mock.Slide(slider, value)
	local record = clickable(slider, "Mock.Slide")
	if record.kind.name ~= "Slider" then error("Mock.Slide: not a Slider", 2) end
	if not ui.enabled(record) then return end
	if record.obeyStep and record.step and record.step > 0 then
		local low = record.min or 0
		value = low + lua.math.floor((value - low) / record.step + 0.5) * record.step
	end
	ui.setValue(record, value, true)
end

function Mock.Modifiers(down)
	for name in pairs(down or {}) do
		if name ~= "shift" and name ~= "control" and name ~= "alt" then
			error("Mock.Modifiers: shift, control and alt", 2)
		end
	end
	modifiers = down or {}
end
-- The edit box that has the keyboard of the client, nil without one (I20).
function G.GetCurrentKeyBoardFocus() return ui.focus and ui.focus.object or nil end

function G.IsShiftKeyDown() return modifiers.shift and true or false end
function G.IsControlKeyDown() return modifiers.control and true or false end
function G.IsAltKeyDown() return modifiers.alt and true or false end
function G.IsMouseButtonDown(button)
	if button then return held[button] ~= nil end
	return lua.next(held) ~= nil
end

-- The keyboard -----------------------------------------------------------------------------------------------------------

G.UISpecialFrames = {}

-- Whether `x` is drawn over `y`: strata, then level (I14).
local function above(x, y)
	local a, b = ui.strataRank[ui.strata(x.object)], ui.strataRank[ui.strata(y.object)]
	if a ~= b then return a > b end
	a, b = ui.level(x.object), ui.level(y.object)
	if a ~= b then return a > b end
	a, b = x.raised or 0, y.raised or 0
	if a ~= b then return a > b end
	return x.made > y.made
end

-- The frames that hear the keyboard, the one above first (I14).
local function listeners()
	local list = {}
	for _, record in pairs(records) do
		if record.keyboard and ui.visible(record.object) then list[#list + 1] = record end
	end
	tsort(list, above)
	return list
end

-- The frame the client gives a click ("mouse") or a notch of the wheel ("wheel") at this point of the screen, in screen units: the
-- one above of those that take it (I19). Nothing when none does. What a scroll frame cuts off is not left out here.
function Mock.Under(x, y, kind)
	if kind ~= "mouse" and kind ~= "wheel" then error('Mock.Under: "mouse" or "wheel"', 2) end
	local top
	for _, record in pairs(records) do
		if record[kind] and not (kind == "mouse" and record.noClicks) and ui.visible(record.object) then
			if takes(record, x, y) and (not top or above(record, top)) then top = record end
		end
	end
	return top and top.object
end

-- A press at this point of the screen, given to who is there and not to whom the test would like. Gives that frame, for Mock.MouseUp.
function Mock.PressAt(x, y, button)
	Mock.MoveMouse(x, y)
	local widget = Mock.Under(x, y, "mouse")
	if widget then Mock.MouseDown(widget, button) end
	return widget
end

-- The player selects with the mouse, from after the byte `from` to after the byte `to` of an edit box. Gives the text that is selected at the
-- end: "" when a script disturbed the client while it selected (ui.disturb in controls.lua, stricter than what is known).
function Mock.Select(widget, from, to)
	local record = clickable(widget, "Mock.Select")
	if not ui.isa(record.kind, "EditBox") then error("Mock.Select: not an edit box", 2) end
	Mock.Hover(widget)
	held.LeftButton = record
	ui.selecting = record
	widget:SetFocus()
	ui.selectTo(record, from, from)
	Mock.MouseDown(widget)
	Mock.NextFrame()
	ui.selectTo(record, from, to)
	Mock.NextFrame()
	local whole = ui.selecting == record
	ui.selecting = nil
	Mock.MouseUp(widget)
	return whole and lua.string.sub(record.text, lua.math.min(from, to) + 1, lua.math.max(from, to)) or ""
end

-- The game's own function: every shown frame of the list is hidden at once (I8). Game code is not stopped by the protection.
local function closeSpecialWindows()
	local found = false
	for _, name in pairs(G.UISpecialFrames) do
		local frame = lua.rawget(G, name)
		local record = frame and records[frame]
		if record and record.shown then
			ui.setShown(frame, false)
			found = true
		end
	end
	return found
end

local EDIT_KEYS = { UP = true, DOWN = true, LEFT = true, RIGHT = true }

local function editKey(box, key)
	local object = box.object
	if key == "ENTER" then
		if box.multiLine then ui.insert(box, "\n") else ui.run(object, "OnEnterPressed") end
	elseif key == "ESCAPE" then
		ui.run(object, "OnEscapePressed")
	elseif key == "TAB" then
		ui.run(object, "OnTabPressed")
	elseif key == "BACKSPACE" then
		ui.backspace(box)
	elseif EDIT_KEYS[key] then
		ui.run(object, "OnArrowPressed", key)
	end
end

-- One key, pressed once. Returns who took it: "edit", "frame", "windows" or "game".
function Mock.Key(key)
	if type(key) ~= "string" or key ~= supper(key) then error("Mock.Key: the name of a key, in capitals", 2) end
	local box = ui.focus
	if box and ui.visible(box.object) then
		editKey(box, key)
		return "edit"
	end
	for _, record in ipairs(listeners()) do
		if ui.visible(record.object) then
			record.propagate = record.propagate or false
			ui.run(record.object, "OnKeyDown", key)
			if not record.propagate then return "frame" end
		end
	end
	if key == "ESCAPE" and closeSpecialWindows() then return "windows" end
	return "game"
end

-- I28: a key let go. Which frames the client tells, in which order, and what SetPropagateKeyboardInput does to it are not known, so
-- the test names the frame: one that hears the keyboard and is on the screen.
function Mock.KeyUp(widget, key)
	if type(key) ~= "string" or key ~= supper(key) then error("Mock.KeyUp: the name of a key, in capitals", 2) end
	local record = seen(widget, "Mock.KeyUp")
	if not record.keyboard then error("Mock.KeyUp: the keyboard is not enabled on this " .. record.kind.name .. " (I28)", 2) end
	ui.run(widget, "OnKeyUp", key)
end

-- Text typed in the edit box that has the focus.
function Mock.Type(text)
	local box = ui.focus
	if not (box and ui.visible(box.object)) then error("Mock.Type: no edit box has the focus", 2) end
	for letter in sgmatch(text, "[%z\1-\127\194-\244][\128-\191]*") do
		if ui.focus ~= box then break end
		ui.insert(box, letter)
	end
end

-- A click on a link in a text. The widget must have links enabled and the link must be in its text.
function Mock.Link(widget, link, text, button)
	local record = seen(widget, "Mock.Link")
	if record.look.hyperlinks == false then error("Mock.Link: the links of this widget are off", 2) end
	if text == nil then
		local written = record.text or ""
		if record.look.messages then
			local all = {}
			for index, message in ipairs(record.look.messages) do all[index] = tostring(message.text) end
			written = lua.table.concat(all, "\n")
		end
		local plain = sgsub(link, "%p", "%%%0")
		local from = sfind(written, "|H" .. plain .. "|h")
		if not from then error("Mock.Link: the link '" .. link .. "' is not in the text of the widget", 2) end
		text = smatch(written, "(|H" .. plain .. "|h.-|h)", from)
	end
	ui.run(widget, "OnHyperlinkClick", link, text, button or "LeftButton")
end
