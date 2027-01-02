-- Part 13: the types of frame that do something: buttons, edit box, slider, status bar, scroll frame.
--
-- Imitates: Button, CheckButton, EditBox, Slider, StatusBar, ScrollFrame and the template UIPanelScrollFrameTemplate (as a
-- plain scroll frame: what the template adds in the game is not here). Facts I1 to I5, I10, I22, I23, W15, W22, W23 and W25
-- of docs/client-facts.md.
--
-- Gives the parts after it: ui.click(record, button, down) and ui.insert(record, text) for what the player does,
-- ui.selectTo(record, from, to) and ui.disturb(record) for a selection with the mouse.
local Mock, G, H = ...
local lua = H.lua
local type, error, ipairs, floor, max, min = lua.type, lua.error, lua.ipairs, lua.math.floor, lua.math.max, lua.math.min
local sub, gsub, find, format = lua.string.sub, lua.string.gsub, lua.string.find, lua.string.format

local ui = Mock.ui
local records = ui.records

local function enabled(record) return record.enabled ~= false end
ui.enabled = enabled

-- A type CreateFrame makes. `setup(record)` is what a new one starts with.
local function type_(name, bases, setup)
	local kind = ui.kind(name, bases or { ui.Frame }, { name })
	ui.types[name] = { kind = kind, setup = setup }
	return kind, kind.methods
end

local function setEnabled(self, method, value)
	local record = ui.rec(self, method)
	if ui.blocked(record, method) then return end
	if enabled(record) == value then return end
	record.enabled = value
	ui.run(self, value and "OnEnable" or "OnDisable")
end

local function enabling(m)
	function m.SetEnabled(self, value) setEnabled(self, "SetEnabled", ui.boolean(value)) end
	function m.Enable(self) setEnabled(self, "Enable", true) end
	function m.Disable(self) setEnabled(self, "Disable", false) end
	function m.IsEnabled(self) return enabled(ui.rec(self, "IsEnabled")) end
end

local function withMouse(record) record.mouse = true end

-- Buttons ----------------------------------------------------------------------------------------------------------------

local button, b = type_("Button", nil, withMouse)
ui.scripts(button, "OnClick OnEnable OnDisable PreClick PostClick", "OnDoubleClick")
enabling(b)

-- The click itself: nothing on a disabled button (I1), and a check button changes before its scripts see it (I2).
function ui.click(record, mouseButton, down)
	if not enabled(record) then return end
	if ui.isa(record.kind, "CheckButton") then record.checked = not record.checked end
	ui.run(record.object, "PreClick", mouseButton, down)
	ui.run(record.object, "OnClick", mouseButton, down)
	ui.run(record.object, "PostClick", mouseButton, down)
end
function b.Click(self, mouseButton, down)
	ui.click(ui.rec(self, "Click"), mouseButton or "LeftButton", down or false)
end
function b.RegisterForClicks(self, ...)
	local record = ui.rec(self, "RegisterForClicks")
	if ui.blocked(record, "RegisterForClicks") then return end
	record.clicks = {}
	local given = {}   -- W23
	for i, word in ipairs({ ... }) do
		given[i] = ui.text(word, "RegisterForClicks")
		record.clicks[lua.string.lower(given[i])] = true
	end
	record.look.clicks = given
end
function b.SetText(self, value)
	local record = ui.rec(self, "SetText")
	if value ~= nil and not G.issecretvalue(value) then value = ui.text(value, "SetText") end
	record.text = value
end
function b.SetFormattedText(self, pattern, ...)
	ui.rec(self, "SetFormattedText").text = G.string.format(pattern, ...)
end
function b.GetText(self) return ui.rec(self, "GetText").text end
ui.keep(button, "SetMotionScriptsWhileDisabled", "motionWhileDisabled", ui.check.flag)

local check, c = type_("CheckButton", { button }, withMouse)
function c.SetChecked(self, value) ui.rec(self, "SetChecked").checked = ui.boolean(value) end
function c.GetChecked(self) return ui.rec(self, "GetChecked").checked or false end

-- EditBox ----------------------------------------------------------------------------------------------------------------

local edit, e = type_("EditBox", nil, function(record)
	record.mouse, record.text, record.cursor = true, "", 0
end)
ui.fontMethods(edit)
ui.scripts(edit, "OnTextChanged OnTextSet OnEnterPressed OnEscapePressed OnTabPressed OnArrowPressed OnCursorChanged "
	.. "OnEditFocusGained OnEditFocusLost", "OnChar OnSpacePressed OnInputLanguageChanged OnCharComposition")
enabling(e)

local CHARACTER = "[%z\1-\127\194-\244][\128-\191]*"
local function letters(text) return (lua.select(2, gsub(text, CHARACTER, ""))) end
local function cut(text, most)
	if not most or most == 0 or letters(text) <= most then return text end
	local n, at = 0, 0
	for _ = 1, most do
		local _, last = find(text, CHARACTER, at + 1)
		at, n = last, n + 1
	end
	return sub(text, 1, at)
end

-- OnCursorChanged(x, y, width, height): where the cursor is, with the measure of the mock client (X5).
local function cursorMoved(record)
	if G.issecretvalue(record.text) or not ui.has(record.object, "OnCursorChanged") then return end
	local set = ui.fontValue(record, "font")
	local size = set and set[2] or 0
	local before = sub(record.text, 1, record.cursor)
	local line = lua.select(2, gsub(before, "\n", ""))
	ui.run(record.object, "OnCursorChanged", ui.textWidth(lua.string.match(before, "[^\n]*$"), size), -line * size, 2, size)
end

-- What the box holds after a change: cut to its letters, with the scripts of a change (I3, I4).
local function change(record, value, cursor, byUser)
	value = cut(value, record.maxLetters)
	local changed = value ~= record.text
	record.text, record.cursor = value, min(cursor, #value)
	if not byUser then ui.run(record.object, "OnTextSet") end
	if changed then ui.run(record.object, "OnTextChanged", byUser) end
	cursorMoved(record)
end

function ui.insert(record, typed)
	change(record, sub(record.text, 1, record.cursor) .. typed .. sub(record.text, record.cursor + 1), record.cursor + #typed, true)
end
function ui.backspace(record)
	if record.cursor == 0 then return end
	local from = record.cursor
	while from > 1 and find(sub(record.text, from, from), "^[\128-\191]") do from = from - 1 end
	change(record, sub(record.text, 1, from - 1) .. sub(record.text, record.cursor + 1), from - 1, true)
end

-- While the player selects with the mouse (Mock.Select) the client is at work in the box. What a script may do to it then without losing the
-- selection is not known (I21), so whatever sets the text, the cursor, the selection, the colours, the size or the place of the box loses it
-- here, and so does a new size or a scroll of what holds it.
function ui.disturb(record) if ui.selecting == record then ui.selecting = nil end end
local function disturbIn(holder)
	local up = ui.selecting and ui.selecting.object
	while up and up ~= holder do up = records[up].parent end
	if up then ui.selecting = nil end
end
for _, name in ipairs({ "SetTextColor", "SetFont", "SetFontObject" }) do
	local set = e[name]
	e[name] = function(self, ...)
		ui.disturb(ui.rec(self, name))
		return set(self, ...)
	end
end

-- The client moves the end of the selection, and tells where the cursor is.
function ui.selectTo(record, from, to)
	record.look.highlight, record.cursor = { from, to }, to
	cursorMoved(record)
end

function e.SetText(self, value)
	local record = ui.rec(self, "SetText")
	-- I17: refused, and the box keeps what it had. The words of the error are ours.
	if G.issecretvalue(value) then error("EditBox:SetText(): a secret value is refused", 2) end
	ui.disturb(record)
	value = ui.text(value, "SetText")
	change(record, value, #value, false)
end
function e.GetText(self) return ui.rec(self, "GetText").text end
function e.HasText(self) return ui.rec(self, "HasText").text ~= "" end
function e.GetCursorPosition(self) return ui.rec(self, "GetCursorPosition").cursor end   -- I18
function e.SetCursorPosition(self, at)
	local record = ui.rec(self, "SetCursorPosition")
	ui.disturb(record)
	record.cursor = max(0, min(floor(ui.number(at, "SetCursorPosition")), #record.text))
	cursorMoved(record)
end

local function loseFocus(record)
	if ui.focus ~= record then return end
	ui.focus = nil
	ui.run(record.object, "OnEditFocusLost")
end
function e.SetFocus(self)
	local record = ui.rec(self, "SetFocus")
	if ui.focus == record then return end
	if ui.focus then loseFocus(ui.focus) end
	ui.focus = record
	ui.run(self, "OnEditFocusGained")
end
function e.ClearFocus(self) loseFocus(ui.rec(self, "ClearFocus")) end
function e.HasFocus(self) return ui.focus == ui.rec(self, "HasFocus") end
ui.hidden[#ui.hidden + 1] = loseFocus   -- I10

function e.SetMaxLetters(self, most) ui.rec(self, "SetMaxLetters").maxLetters = ui.number(most, "SetMaxLetters") end
function e.SetMultiLine(self, value) ui.rec(self, "SetMultiLine").multiLine = ui.boolean(value) end
function e.IsMultiLine(self) return ui.rec(self, "IsMultiLine").multiLine or false end
ui.keep(edit, "SetAutoFocus", "autoFocus", ui.check.flag)
ui.keep(edit, "SetAltArrowKeyMode", "altArrowKeyMode", ui.check.flag)
ui.keep(edit, "SetHighlightColor", "highlightColor", ui.check.numbers(3))
local inkOf = e.SetHighlightColor
function e.SetHighlightColor(self, ...)
	ui.disturb(ui.rec(self, "SetHighlightColor"))
	return inkOf(self, ...)
end
ui.keep(edit, "SetTextInsets", "textInsets", ui.check.numbers(4))
function e.HighlightText(self, from, to)
	ui.disturb(ui.rec(self, "HighlightText"))
	ui.rec(self, "HighlightText").look.highlight = { ui.optional(from, "HighlightText") or 0, ui.optional(to, "HighlightText") or -1 }
end
function e.ClearHistory(self) ui.rec(self, "ClearHistory") end

-- Slider and status bar ---------------------------------------------------------------------------------------------------

-- W22: only what SetMinMaxValues was told is known; a hidden limit comes back hidden (W15).
local function givesLimits(m)
	function m.GetMinMaxValues(self)
		local record = ui.rec(self, "GetMinMaxValues")
		if not record.limited then
			error("GetMinMaxValues: SetMinMaxValues was not called, and what a new " .. record.kind.name .. " answers is not known "
				.. "(W22)", 2)
		end
		return record.minimum, record.maximum
	end
end

local slider, s = type_("Slider", nil, function(record)
	record.mouse, record.minimum, record.maximum, record.value = true, 0, 0, 0
end)
ui.scripts(slider, "OnValueChanged", "OnMinMaxChanged")
enabling(s)

-- A value inside the limits; `byUser` says who moved it (I5).
local function setValue(record, value, byUser)
	value = max(record.minimum, min(record.maximum, value))
	if value == record.value then return end
	record.value = value
	ui.run(record.object, "OnValueChanged", value, byUser)
end
ui.setValue = setValue

local function limits(record, low, high, name)
	ui.number(low, name)
	ui.number(high, name)
	if high < low then error(name .. ": the second is not smaller than the first", 3) end
	record.minimum, record.maximum = low, high
end
function s.SetMinMaxValues(self, low, high)
	local record = ui.rec(self, "SetMinMaxValues")
	limits(record, low, high, "SetMinMaxValues")
	record.limited = true
	setValue(record, record.value, false)
end
givesLimits(s)
function s.SetValue(self, value) setValue(ui.rec(self, "SetValue"), ui.number(value, "SetValue"), false) end
function s.GetValue(self) return ui.rec(self, "GetValue").value end
function s.SetValueStep(self, step) ui.rec(self, "SetValueStep").step = ui.number(step, "SetValueStep") end
function s.SetObeyStepOnDrag(self, value) ui.rec(self, "SetObeyStepOnDrag").obeyStep = ui.boolean(value) end
ui.keep(slider, "SetOrientation", "orientation", ui.check.one("HORIZONTAL VERTICAL"))

-- `layer` is the one the client is known to give it; without one the mock client cannot say which it is (G24).
local function part(record, field, asset, layer, method)
	local texture = record[field]
	if not texture then
		texture = record.object:CreateTexture(nil, layer or "ARTWORK")
		record[field] = texture
		if not layer then records[texture].layerUnknown = method end
	end
	if asset ~= nil then
		if ui.is(asset, "Texture") then
			record[field] = asset
		else
			texture:SetTexture(asset)
		end
	end
end
function s.SetThumbTexture(self, asset) part(ui.rec(self, "SetThumbTexture"), "thumb", asset, nil, "SetThumbTexture") end
function s.GetThumbTexture(self) return ui.rec(self, "GetThumbTexture").thumb end
-- LibDBIcon gives its button on the minimap one: a texture of the layer HIGHLIGHT.
function b.SetHighlightTexture(self, asset)
	part(ui.rec(self, "SetHighlightTexture"), "highlight", asset, "HIGHLIGHT")
end
-- W25: the texture of a pressed button, given back once one was set. Whether the client shows it is a matter of the press, not imitated.
function b.SetPushedTexture(self, asset)
	part(ui.rec(self, "SetPushedTexture"), "pushed", asset, nil, "SetPushedTexture")
end
function b.GetPushedTexture(self)
	local record = ui.rec(self, "GetPushedTexture")
	if not record.pushed then
		error("GetPushedTexture: SetPushedTexture was not called, and what a button without one answers is not known (W25)", 2)
	end
	return record.pushed
end

local bar, sb = type_("StatusBar", nil, function(record) record.minimum, record.maximum, record.value = 0, 0, 0 end)
ui.scripts(bar, "", "OnValueChanged OnMinMaxChanged")

-- A status bar takes a secret value and gives it back (W15); it does not clamp what it cannot read.
local function secretNumber(value) return G.issecretvalue(value) and G.type(value) == "number" end
function sb.SetMinMaxValues(self, low, high)
	local record = ui.rec(self, "SetMinMaxValues")
	if secretNumber(low) or secretNumber(high) then
		record.minimum, record.maximum = low, high
	else
		limits(record, low, high, "SetMinMaxValues")
	end
	record.limited, record.look.limits = true, { low, high }
end
givesLimits(sb)
function sb.SetValue(self, value)
	local record = ui.rec(self, "SetValue")
	if not secretNumber(value) then ui.number(value, "SetValue") end
	record.value = value
end
function sb.GetValue(self)
	local record = ui.rec(self, "GetValue")
	local value, low, high = record.value, record.minimum, record.maximum
	if secretNumber(value) or secretNumber(low) or secretNumber(high) then return value end
	return max(low, min(high, value))
end
function sb.SetStatusBarTexture(self, asset)
	local record = ui.rec(self, "SetStatusBarTexture")
	if record.barTexture then records[record.barTexture].fillOf = nil end
	part(record, "barTexture", asset, nil, "SetStatusBarTexture")
	records[record.barTexture].fillOf = self   -- for the size of what hangs on it (V13)
end
function sb.GetStatusBarTexture(self) return ui.rec(self, "GetStatusBarTexture").barTexture end
ui.keep(bar, "SetOrientation", "orientation", ui.check.one("HORIZONTAL VERTICAL"))
-- V16: kept only, since how long a fill is, is not worked out (V2). A hidden yes or no is refused, as its documentation says.
function sb.SetReverseFill(self, reverse)
	if G.issecretvalue(reverse) then error("SetReverseFill: a value that is not secret expected", 2) end
	ui.rec(self, "SetReverseFill").look.reverseFill = reverse and true or false
end
-- V22: the client then moves the fill by itself. Kept only: the object, how it is smoothed and which way it goes (0 grows, 1 goes down).
function sb.SetTimerDuration(self, duration, interpolation, direction)
	if duration == nil then error("SetTimerDuration: a duration expected", 2) end
	if G.issecretvalue(duration) then error("SetTimerDuration: a secret value is not allowed for tainted code", 2) end
	local look = ui.rec(self, "SetTimerDuration").look
	look.timerDuration, look.timerInterpolation = duration, ui.optional(interpolation, "SetTimerDuration") or 0
	look.timerDirection = ui.optional(direction, "SetTimerDuration") or 0
end

-- ScrollFrame -------------------------------------------------------------------------------------------------------------

local scroll, sf = type_("ScrollFrame", nil, function(record) record.vscroll = 0 end)
ui.scripts(scroll, "", "OnVerticalScroll OnHorizontalScroll OnScrollRangeChanged")
ui.templates.UIPanelScrollFrameTemplate = { type = "ScrollFrame" }

-- A box of many lines that has the keyboard is told its cursor at each frame, also where it was (I22). Mock.CursorAgain(true) is the harsh
-- client: it tells it again too when what holds the box scrolls, and it answers a size given to such a box, also the one it had, with
-- OnTextChanged, not of the player, and OnCursorChanged at the next frame. Whether the client does either is not known (I23).
local tellsAgain, sized = false, {}
function Mock.CursorAgain(on) tellsAgain = on and true or false end
local function again(scrolled)
	local box = ui.focus
	local up = box and box.parent
	while up and up ~= scrolled do up = records[up].parent end
	if up then cursorMoved(box) end
end
local SIZES = { SetHeight = true, SetWidth = true, SetSize = true }
function ui.placed(record, method)
	disturbIn(record.object)
	if tellsAgain and record.multiLine and SIZES[method] then sized[record] = true end
end
Mock.OnFrame(function()
	local list = sized
	sized = {}
	for record in lua.pairs(list) do
		ui.run(record.object, "OnTextChanged", false)
		cursorMoved(record)
	end
	local box = ui.focus
	if box and box.multiLine and ui.visible(box.object) then cursorMoved(box) end
end)

function sf.SetScrollChild(self, child)
	local record = ui.rec(self, "SetScrollChild")
	if ui.blocked(record, "SetScrollChild") then return end
	local inside = ui.widget(child, "Frame", "SetScrollChild")
	child:SetParent(self)
	if record.scrollChild then records[record.scrollChild].scrollParent = nil end
	record.scrollChild, inside.scrollParent = child, self
end
function sf.SetVerticalScroll(self, offset)
	local record = ui.rec(self, "SetVerticalScroll")
	if ui.blocked(record, "SetVerticalScroll") then return end
	local before = record.vscroll
	record.vscroll = ui.number(offset, "SetVerticalScroll")
	disturbIn(self)
	if tellsAgain and record.vscroll ~= before then again(self) end
end
function sf.GetVerticalScroll(self) return ui.rec(self, "GetVerticalScroll").vscroll end
function sf.GetVerticalScrollRange(self)
	local record = ui.rec(self, "GetVerticalScrollRange")
	if not record.scrollChild then return 0 end
	local _, inside = ui.size(record.scrollChild)
	local _, height = ui.size(self)
	return max(0, inside - height)
end
function sf.UpdateScrollChildRect(self) ui.rec(self, "UpdateScrollChildRect") end
