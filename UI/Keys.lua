-- Service: Escape, Tab and Enter (docs/adr/0007-escape-and-the-keyboard.md). ns.Kit.Keys. It knows no component. Lua 5.1. GPL-3.0.
-- After Class.lua, Signal.lua, Client.lua and Settings.lua. Ideas from UI/Widgets.lua of Azeroth Unspoken (what a fight does to the
-- keyboard) and UI/Widgets/Core.lua of Azeroth Accord (one Escape, one layer; Tab in a form), same owner, GPL-3.0; written again here.
--
--   Keys.Opened(frame, close, keys)   `frame` is open, over all that was: Escape calls close(frame), which hides it. `keys` = { UP = fn }:
--                                     fn(frame) for other keys, while nothing is over it. Called again, the frame is the newest again.
--                                     `close` false: Escape is not for it, and goes on to what is under it
--   Keys.Closes(frame, close)         what Escape does to it from now on; its place among what is open stays
--   Keys.Front(frame)                 it is over the rest again, and what is open in it over it, in the order it had
--   Keys.Copies()                     the stand-in of this copy, and a list of those of every copy of the kit (UI/Windows/Order.lua)
--   Keys.Closed(frame, gone)          it is no longer open. Not needed when it is hidden: only for one that takes time to go away. `gone`: the
--                                     player went on without the keyboard (a click elsewhere), so no control has it again
--   Keys.On()                         whether the keyboard is on a control: what opens now was opened by a key, and not by a click
--   Keys.Form(frame, confirm)         the order of Tab, and confirm(frame) for Enter
--     form:Add(widget, options)       the next one. An edit box after its scripts and SetMultiLine. For the others `options.focus(widget, on)`
--                                     draws the focus and `options.keys` = { SPACE = fn, ENTER = fn } are its keys, fn(widget)
--     form:Last(widget)               it stays the last one, whatever is added after it (the cross of a window)
--     form:Remove(widget)             it is not in the form any more
--     form:Focus(widget)              the keyboard goes there; without a widget, to the first. Gives whether it went
--
-- Out of a fight one frame, the ear, hears the keys, and only while something is open or a control has the focus. In a fight a key cannot
-- be kept from the game, so there is no ear: a frame that shows nothing, the stand-in, is in the list of those the game hides at Escape.
--
-- Nothing here holds a frame: the functions receive it, and must not be made around it.
local _, ns = ...
local Kit = ns.Kit
local Class, Client = Kit.Class, Kit.Client

local Keys = {}
Kit.Keys = Keys

local function weak(mode, from) return setmetatable(from or {}, { __mode = mode }) end

local pile = weak("k")      -- what is open -> { n, close, keys, away, was, back }. The highest n is over the others
local formOf = weak("k")    -- widget -> its form
local fields = weak("k")    -- the edit boxes of the forms, which have the three scripts below
local watched = weak("k")   -- the frames whose OnShow and OnHide are followed
local focus = weak("v")     -- widget: the control the keyboard is on, never an edit box: those have the focus of the client
local focusN = 0

local ear, standIn
local fighting = false
local busy = false          -- a press is being answered: ear and stand-in stay as they are until the next frame

local refresh

-- --- the copies of the kit ------------------------------------------------------------------------------------------------------

-- Each addon has its own copy of this file. They find each other in the list of the game, by the end of the name of their stand-in, and
-- read four numbers on it. The name and the numbers are the same in every version of the kit:
--   kitLast      the last number given here to something that was opened or got the focus. It never goes back
--   kitTop       that of the topmost thing open here that Escape closes, 0 for none
--   kitKeys      that of who wants the other keys here: the topmost, or the control with the focus
--   kitPressed   when this copy answered an Escape in a fight (GetTime)
--   kitWindows   the windows open here, of UI/Windows/Order.lua: a table, or nothing in a copy without them
local ENDING = "KitEscape"

local function highest(field)
	local most = 0
	for _, frame in ipairs(Client.ClosedByGame(ENDING)) do
		local n = frame[field]
		if type(n) == "number" and n > most then most = n end
	end
	return most
end

local function nextNumber()
	standIn.kitLast = highest("kitLast") + 1
	return standIn.kitLast
end

-- --- what is open ----------------------------------------------------------------------------------------------------------------

-- The topmost of what is open; with `closing`, of what Escape closes. What wants no key at all is passed over.
local function topmost(closing)
	local top, n = nil, 0
	for frame, entry in pairs(pile) do
		if entry.n > n and not entry.away and (entry.close or not closing and entry.keys) and frame:IsVisible() then top, n = frame, entry.n end
	end
	return top, n
end

local function fight()
	if Client.InCombat() then fighting = true end
	return fighting
end

-- The control loses the focus of the keyboard.
local function letGo()
	local widget = focus.widget
	if not widget then return end
	focus.widget = nil
	local item = formOf[widget].items[widget]
	if item.focus then Client.Call(item.focus, widget, false) end
end

-- The player went on without the keyboard: no control has the focus, and none gets it back.
local function forget()
	letGo()
	for _, entry in pairs(pile) do entry.back = nil end
end

-- The edit box of the kit where the player writes, if there is one.
local function edited()
	for box in pairs(fields) do
		if box:HasFocus() then return box end
	end
end

-- Whether `frame` is held by `holder`.
local function heldBy(frame, holder)
	local up = frame:GetParent()
	while up and up ~= holder do up = up:GetParent() end
	return up == holder
end

-- Out of the list. The control that had the focus when it was opened has it again; when something is over it, only after that.
-- One that is in what closes loses it first, or it would stay on it.
local function leave(frame)
	if focus.widget and heldBy(focus.widget, frame) then letGo() end
	local entry = pile[frame]
	pile[frame] = nil
	local top, n = topmost()
	if top and n > entry.n then
		pile[top].back = pile[top].back or entry.back
		return
	end
	local widget = entry.back and entry.back.widget
	if widget and formOf[widget] and not focus.widget and not edited() then formOf[widget]:Focus(widget) end
end

local function onHide(frame)
	local entry = pile[frame]
	if entry then
		if not frame:IsShown() then
			leave(frame)
		elseif Client.ScreenShown() then
			-- hidden with what holds it. When the player hides the whole interface, nothing was closed
			entry.away, entry.was = true, entry.n
		end
	end
	refresh()
end

-- Gives `frame` the next number, and then what is open in it and was over it, in the order they had. `was`: the number each had.
local function overAgain(frame, was)
	local entry = pile[frame]
	local over = {}
	for other, one in pairs(pile) do
		if not one.away and one[was] and one[was] > entry[was] and other:IsVisible() and heldBy(other, frame) then over[#over + 1] = one end
	end
	table.sort(over, function(a, b) return a[was] < b[was] end)
	entry.n = nextNumber()
	for _, one in ipairs(over) do one.n = nextNumber() end
end

-- What comes back with its window is over it again. The client shows what a window holds before the window itself, so what came
-- back first and was opened after the window is numbered again, over it, in the order it had.
local function onShow(frame)
	local entry = pile[frame]
	if entry and entry.away then
		entry.away = nil
		overAgain(frame, "was")
	end
	refresh()
end

local function watch(frame)
	if watched[frame] then return end
	watched[frame] = true
	frame:HookScript("OnShow", onShow)
	frame:HookScript("OnHide", onHide)
end

-- --- the ear: out of a fight --------------------------------------------------------------------------------------------------------

local MODIFIERS = { LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true, LALT = true, RALT = true, LMETA = true, RMETA = true }

-- Who answers this key: a function and what it receives; nothing when the key is for the game or for another copy.
local function answer(key)
	if Client.IsHeld("control") or Client.IsHeld("alt") then return end
	local shift = Client.IsHeld("shift")
	if key == "ESCAPE" then
		local top, n = topmost(true)
		if top and not shift and n == highest("kitTop") then return pile[top].close, top end
		return
	end
	if standIn.kitKeys < highest("kitKeys") then return end
	local widget = focus.widget
	if widget then
		local form = formOf[widget]
		if key == "TAB" then return form.Move, form, widget, shift end
		if shift then return end
		local keys = form.items[widget].keys
		if keys and keys[key] and form:Takes(widget) then return keys[key], widget end
		if key == "ENTER" and form.confirm then return form.confirm, form.of.frame end
	end
	local top = topmost()
	local keys = top and not shift and pile[top].keys
	if keys then return keys[key], top end
end

local function rest()
	busy = false
	if ear and not fight() then Client.PassKeys(ear, true) end
	refresh()
end

local function onKeyDown(self, key)
	if key == "NUMPADENTER" then key = "ENTER" end
	if fight() then return refresh() end   -- at rest every key goes on, this one too
	local fn, a, b, c = answer(key)
	if not fn then
		if not MODIFIERS[key] then letGo() end   -- the player is playing: Space jumps again
		if busy then Client.PassKeys(self, true) end   -- a second key in the same frame
		return refresh()
	end
	-- The client asks at the end of this function whether the key goes on. For the next one, all go on again.
	busy = true
	Client.PassKeys(self, false)
	Client.NextFrame(rest)
	Client.Call(fn, a, b, c)
end

-- The ear is where the topmost thing is, so that a question of the game over it hears the key before.
local function listen(over)
	if not ear then
		if not over then return end
		ear = CreateFrame("Frame", nil, UIParent)
		ear:SetAllPoints(UIParent)
		ear:SetScript("OnKeyDown", onKeyDown)
		Client.PassKeys(ear, true)
	end
	if over then Client.PutBeside(ear, over) end
	Client.HearKeys(ear, over ~= nil)
end

-- --- the stand-in: in a fight --------------------------------------------------------------------------------------------------------

local waiting = false   -- the stand-in is shown, for the game to hide

local function stand(on)
	if waiting == on then return end
	waiting = on
	standIn:SetShown(on)
end

-- The game hid it, with every other frame of its list, those of the other copies too. Only the topmost of all closes something, and once.
local function onStandInHide(self)
	if not waiting then return end
	waiting, busy = false, true
	Client.NextFrame(rest)
	local top, n = topmost(true)
	local now = GetTime()
	if not top or n < highest("kitTop") or highest("kitPressed") == now then return end
	self.kitPressed = now
	Client.Call(pile[top].close, top)
end

-- --- together --------------------------------------------------------------------------------------------------------------------------

function refresh()
	if focus.widget and not focus.widget:IsVisible() then letGo() end
	local top, n = topmost()
	local widget = focus.widget
	local closes, closesN = topmost(true)
	standIn.kitTop, standIn.kitKeys = closesN, widget and focusN > n and focusN or n
	if busy then return end
	if fight() then
		if ear then Client.HearKeys(ear, false) end
		stand(closes ~= nil)
	else
		stand(false)
		listen(top or widget)
	end
end

-- PLAYER_REGEN_DISABLED comes before the client forbids anything: the last moment to give every key back.
local function onFight()
	if ear then Client.PassKeys(ear, true) end
	busy, fighting = false, true
	forget()
	refresh()
end

local function onPeace()
	fighting = false
	refresh()
end

local function start()
	if standIn then return end
	standIn = CreateFrame("Frame", Kit.Settings.prefix .. ENDING)
	standIn:Hide()
	standIn.kitLast, standIn.kitTop, standIn.kitKeys = 0, 0, 0
	standIn:SetScript("OnHide", onStandInHide)
	Client.LetGameClose(standIn)
	Client.Listen("PLAYER_REGEN_DISABLED", Keys, onFight)
	Client.Listen("PLAYER_REGEN_ENABLED", Keys, onPeace)
	Client.Listen("GLOBAL_MOUSE_DOWN", Keys, function()
		forget()
		refresh()
	end)
end

function Keys.Opened(frame, close, keys)
	if close ~= false and type(close) ~= "function" then error("Keys.Opened: the function that closes it is missing", 2) end
	start()
	watch(frame)
	local old = pile[frame]
	local back = old and old.back or focus.widget and weak("v", { widget = focus.widget })
	letGo()
	pile[frame] = { n = nextNumber(), close = close, keys = keys, back = back }
	refresh()
end

function Keys.Closed(frame, gone)
	if not pile[frame] then return end
	if gone then pile[frame].back = nil end
	leave(frame)
	refresh()
end

function Keys.Closes(frame, close)
	if not pile[frame] or pile[frame].close == close then return end
	pile[frame].close = close
	refresh()
end

function Keys.Front(frame)
	if not pile[frame] or pile[frame].away then return end
	overAgain(frame, "n")
	refresh()
end

function Keys.Copies()
	start()
	return standIn, Client.ClosedByGame(ENDING)
end

function Keys.On() return focus.widget ~= nil end

-- --- a form ------------------------------------------------------------------------------------------------------------------------------

local Form = Class.New("KeysForm")

function Keys.Form(frame, confirm)
	start()
	return Class.Object(Form, { count = 0, items = weak("k"), confirm = confirm, of = weak("v", { frame = frame }) })
end

local function onEscapePressed(box) box:ClearFocus() end
local function onTabPressed(box)
	if formOf[box] then formOf[box]:Move(box, Client.IsHeld("shift")) end
end
local function onEnterPressed(box)
	local form = formOf[box]
	if form and form.confirm then form.confirm(form.of.frame) end
end

function Form:Add(widget, options)
	local old = formOf[widget]
	if old then old.items[widget] = nil end
	self.count = self.count + 1
	self.items[widget] = { n = self.count, focus = options and options.focus, keys = options and options.keys }
	formOf[widget] = self
	self:Last(self.of.last)
	watch(widget)
	if widget:GetObjectType() == "EditBox" and not fields[widget] then
		fields[widget] = true
		widget:HookScript("OnEscapePressed", onEscapePressed)
		widget:HookScript("OnTabPressed", onTabPressed)
		if not widget:IsMultiLine() then widget:HookScript("OnEnterPressed", onEnterPressed) end   -- there Enter is a new line
	end
end

function Form:Last(widget)
	self.of.last = widget
	if not widget or not self.items[widget] then return end
	self.count = self.count + 1
	self.items[widget].n = self.count
end

-- Out of the form: Tab does not stop there any more. The scripts of an edit box stay, and do nothing.
function Form:Remove(widget)
	if formOf[widget] ~= self then return end
	if focus.widget == widget then letGo() end
	self.items[widget], formOf[widget] = nil, nil
	if self.of.last == widget then self.of.last = nil end
	refresh()
end

-- Whether the keyboard can go on this widget now. In a fight only on an edit box: the client gives it the keys by itself.
function Form:Takes(widget)
	return widget:IsVisible() and (not widget.IsEnabled or widget:IsEnabled()) and (widget:GetObjectType() == "EditBox" or not fight())
end

-- To the next one, or the one before, going round. Without `from`, to the first.
function Form:Move(from, back)
	local here = from and self.items[from].n or 0
	local best, least
	for widget, item in pairs(self.items) do
		if widget ~= from and self:Takes(widget) then
			local far = back and here - item.n or item.n - here
			if far < 0 then far = far + self.count end
			if not least or far < least then best, least = widget, far end
		end
	end
	return best ~= nil and self:Focus(best)
end

function Form:Focus(widget)
	if not widget then return self:Move() end
	if not (self.items[widget] and self:Takes(widget)) then return false end
	if focus.widget ~= widget then letGo() end
	if widget:GetObjectType() == "EditBox" then
		widget:SetFocus()
	else
		local box = edited()
		if box then box:ClearFocus() end
		local new = focus.widget ~= widget
		focus.widget, focusN = widget, nextNumber()
		local item = self.items[widget]
		if new and item.focus then Client.Call(item.focus, widget, true) end
	end
	refresh()
	return true
end
