-- What the pointer does at a stop of the walk (Tour.lua): the gallery finds out by itself what reached each box and each pane, so that the
-- owner only plays. Counts and the last of each thing, in a few lines of the report. They are for who develops, in English, and never on the
-- screen. No text the player writes is in them: only how many bytes the cursor went.
--
--   Pointer.Watch(top, box)   from now: every edit box and pane in the frame `top`, and the edit box `box` when there is one
--   Pointer.Lines()           what was seen since then, as a list of texts
--   Pointer.Stop()
--
-- It only hooks. Of the scripts of the mouse, only those a frame of the kit has already: one more could make it take the mouse from what is
-- under it. A hook stays for as long as its frame, which the kit uses again, so each looks for what is watched now.
--
-- Of a box of many lines it counts apart, before and after the first letter the player writes, what the client tells and what is written on
-- the box: in the game words could be selected before it and not after. An edit box of the gallery's own is watched too, by its `galleryName`.
local _, ns = ...
local Client = ns.Kit.Client

local Pointer = {}
ns.Pointer = Pointer

local now      -- { top, boxes, panes, of = frame -> thing, press = what was on top -> times, held = the same a frame later, window = times }
local hooked = setmetatable({}, { __mode = "k" })   -- frame -> script -> true

-- `fn(thing, ...)` when `script` of `frame` runs while it is watched.
local function hook(frame, script, fn)
	local done = hooked[frame] or {}
	hooked[frame] = done
	if done[script] then return end
	done[script] = true
	frame:HookScript(script, function(self, ...)
		local thing = now and now.of[self]
		if thing then fn(thing, ...) end
	end)
end

local function add(thing, key, by) thing[key] = (thing[key] or 0) + (by or 1) end
local function round(value) return ("%.0f"):format(value or 0) end

-- Where the pointer is in `frame`, from its top left, and how large that is.
local function place(frame)
	local left, top = Client.Plain(frame:GetLeft()), Client.Plain(frame:GetTop())
	if not (left and top) then return "?" end
	return ("%s,%s of %sx%s"):format(round(Client.CursorX(frame) - left), round(top - Client.CursorY(frame)),
		round(Client.Plain(frame:GetWidth())), round(Client.Plain(frame:GetHeight())))
end

local function over(region) return region:IsVisible() and Client.Plain(region:IsMouseOver(), false) or false end

-- How far the pointer went from where it was pressed, at most, in points, and how far up and down.
local function hand(thing, frame)
	local x, y = Client.CursorX(frame), Client.CursorY(frame)
	if not thing.fromX then thing.fromX, thing.fromY, thing.hand, thing.up, thing.down = x, y, 0, 0, 0 end
	thing.up, thing.down = math.max(thing.up, y - thing.fromY), math.max(thing.down, thing.fromY - y)
	thing.hand = math.max(thing.hand, math.abs(x - thing.fromX), thing.up, thing.down)
end

-- The component of the kit a frame is in, the nearest; nothing for another frame.
local function component(frame)
	for _ = 1, 20 do
		if not frame or frame:IsForbidden() then return end
		local one = type(frame.kit) == "table" and frame.kit.component
		if one and one.name ~= "part" then return one.name end   -- a pressed part of a component is in it
		frame = frame:GetParent()
	end
end

-- What a frame is: its kind and the component of the kit it is in, or its name. Of a frame the game keeps for itself, nothing.
local function named(frame)
	if not frame then return "nothing" end
	if frame == _G.WorldFrame then return "the world" end
	if frame:IsForbidden() then return "a forbidden frame" end
	local kind, of = frame:GetObjectType(), component(frame)
	return of and kind .. " of " .. of or kind .. " " .. (Client.Plain(frame:GetName()) or "without a name")
end

-- What the client says is under the pointer. What this function gives on WoW Forever is not known: it is written, and nothing uses it.
local function focus()
	local fn = _G.GetMouseFoci
	if type(fn) ~= "function" then return "the client does not say" end
	local ok, words = pcall(function()
		local list = fn()
		return type(list) == "table" and named(list[1]) or "a " .. type(list)
	end)
	return ok and words or "an error"
end

-- --- a box --------------------------------------------------------------------------------------------------------------------------------

local function at(box) return Client.Plain(box.frame:GetCursorPosition(), 0) end

-- A moment of a press that is held: the place of the cursor at the first one is where the selection begins.
local function hold(box)
	local cursor = at(box)
	box.from = box.from or cursor
	box.went = math.abs(cursor - box.from)
	box.most = math.max(box.most or 0, box.went)
	hand(box, box.frame)
	local part = box.part
	part.went, part.hand = math.max(part.went or 0, box.went), math.max(part.hand or 0, box.hand)
	if not Client.MouseHeld("LeftButton") then box.holding = nil end
end

-- What is written on a box and on the pane that holds it, by the kit or by anybody. The name in the report is that of the call.
local WRITES = { "SetHeight", "SetWidth", "SetText", "SetCursorPosition", "HighlightText", "SetFontObject", "SetTextColor", "SetHighlightColor" }

local function count(list, words) list[words] = (list[words] or 0) + 1 end

local function wrote(box, call)
	local part = box.part
	count(part.calls, call)
	if Client.MouseHeld("LeftButton") and (box.holding or over(box.view or box.frame)) then count(part.held, call) end
end

local function hookCall(frame, call, words)
	local done = hooked[frame] or {}
	hooked[frame] = done
	if done[call] then return end
	done[call] = true
	hooksecurefunc(frame, call, function(self)
		local box = now and now.of[self]
		if box then wrote(box, words or call) end
	end)
end

local BOX = {
	OnEnter = function(box) add(box, "enter") end,
	OnMouseDown = function(box, button)
		if button ~= "LeftButton" then return end
		add(box, "press")
		add(box.part, "press")
		box.where, box.fromX, box.holding, box.from = place(box.frame), nil, true, nil
		hand(box, box.frame)
	end,
	OnMouseUp = function(box, button)
		if button ~= "LeftButton" then return end
		add(box, "release")
		if box.holding then hold(box) end
		box.holding = nil
	end,
	OnEditFocusGained = function(box) add(box, "gained") end,
	OnEditFocusLost = function(box) add(box, "lost") end,
	-- what the kit does with the first letter is counted before it: the hook comes after the kit
	OnTextChanged = function(box, byUser)
		if not byUser then return add(box.part, "changed") end
		add(box, "typed")
		box.part = box.after
	end,
	OnCursorChanged = function(box)
		add(box, "told")
		if box.frame:HasFocus() then add(box.part, "told") end
	end,
	OnSizeChanged = function(box) add(box.part, "sized") end,
}

-- --- a pane and its bar --------------------------------------------------------------------------------------------------------------------

-- Where the pane is: what the client says, or the pane itself when it places its rows by itself.
local function offset(one)
	local pane = one.pane
	return pane.virtual and pane.offset or Client.Plain(pane.view:GetVerticalScroll(), pane.offset)
end

local function wheel(one, way)
	add(one, "wheel")
	local before, after = one.last, offset(one)
	local most = math.max(one.pane.length - one.pane.high, 0)
	if after ~= before then
		add(one, "moved")
	elseif way > 0 and before <= 0.5 or way < 0 and before >= most - 0.5 then
		add(one, "ended")
	else
		add(one, "still")
	end
	one.last, one.wheelAt = after, place(one.frame)
	local turn, box = one.wheel, one.box
	-- the hook comes after the kit scrolled: what the cursor was told before that is what it was at the last frame
	if box then box.base = box.base or box.before end
	Client.NextFrame(function()
		if one.wheel ~= turn then return end
		if box then box.toldAfter, box.base = (box.toldAfter or 0) + (box.told or 0) - box.base, nil end
		local later = offset(one)
		if (after - before) * (later - after) < 0 then add(one, "undone") end
		one.notch = ("%s > %s > %s"):format(round(before), round(after), round(later))
	end)
end

local BAR = {
	OnEnter = function(one) add(one, "enter") end,
	OnMouseDown = function(one, button)
		if button ~= "LeftButton" then return end
		add(one, "press")
		one.where = place(one.pane.bar)
		if not one.pane.grab then return end
		add(one, "taken")
		one.fromX, one.dragging, one.grab, one.start, one.low, one.high = nil, true, one.pane.grab, one.last, one.last, one.last
		hand(one, one.pane.bar)
	end,
}

local function drag(one)
	hand(one, one.pane.bar)
	local where = offset(one)
	one.low, one.high = math.min(one.low, where), math.max(one.high, where)
	if one.pane.grab then return end
	one.dragging, one.stop = nil, offset(one)
	Client.NextFrame(function() one.later = offset(one) end)
end

-- --- together ----------------------------------------------------------------------------------------------------------------------------

-- Each press of the left button in the window or in the box beside it: what it was made over, whether or not it arrived there. A press on
-- the buttons of the panel is not one.
local function pressed(_, button)
	if not now or button ~= "LeftButton" then return end
	local seen, counts = now, now.top and over(now.top)
	for _, box in ipairs(now.boxes) do
		if over(box.frame) and (not box.view or over(box.view)) then
			counts = true
			add(box, "made")
		end
	end
	for _, one in ipairs(now.panes) do
		if over(one.pane.bar) then add(one, "made") elseif over(one.frame) then add(one, "inside") end
	end
	if not counts then return end
	count(seen.press, focus())
	Client.NextFrame(function()
		if Client.MouseHeld("LeftButton") then count(seen.held, focus()) end
	end)
end

local driver = CreateFrame("Frame")
driver:Hide()
driver:SetScript("OnUpdate", function(_, elapsed)
	for _, box in ipairs(now.boxes) do
		if box.frame:HasFocus() then add(box.part, "seconds", elapsed) end
		if box.holding then hold(box) end
		box.before = box.told or 0
	end
	for _, one in ipairs(now.panes) do
		if one.dragging then drag(one) end
		one.last = offset(one)
	end
end)

-- Two of the same component have a number.
local function name(list, words)
	local n = 1
	for _, one in ipairs(list) do
		if one.of == words then n = n + 1 end
	end
	return words, n > 1 and words .. " " .. n or words
end

-- `view`: what the box is seen through.
local function watchBox(edit, words, pane, view)
	local box = { frame = edit, pane = pane, view = view, before = 0, first = { calls = {}, held = {} }, after = { calls = {}, held = {} } }
	box.part = box.first
	box.of, box.name = name(now.boxes, words)
	if edit.kitOwner and edit.kitOwner.kit.flags.readonly then box.name = box.name .. ", read only" end
	now.boxes[#now.boxes + 1], now.of[edit] = box, box
	for script, fn in pairs(BOX) do hook(edit, script, fn) end
	for _, call in ipairs(WRITES) do hookCall(edit, call) end
	if not pane then return end
	pane.box = box
	now.of[pane.pane.view], now.of[pane.pane.content] = box, box
	hookCall(pane.pane.view, "SetVerticalScroll")
	hookCall(pane.pane.content, "SetHeight", "SetHeight of the page")
end

local function watchPane(pane, words)
	local one = { frame = pane.frame, pane = pane }
	one.of, one.name = name(now.panes, words)
	one.last = offset(one)
	now.panes[#now.panes + 1], now.of[pane.frame], now.of[pane.bar] = one, one, one
	hook(pane.frame, "OnMouseWheel", wheel)
	for script, fn in pairs(BAR) do hook(pane.bar, script, fn) end
	return one
end

-- What was released stays in the frames it was in, hidden, until it is used again: it is not of this stop.
local function gone(frame) return type(frame.kit) == "table" and frame.kit.released end

local function look(frame, inside)
	for _, child in ipairs(gone(frame) and {} or { frame:GetChildren() }) do
		local pane, within = child.kitPane, inside
		if pane and pane.frame == child then within = watchPane(pane, component(child) or "frame") end
		if child.kitOwner and child:GetObjectType() == "EditBox" and not gone(child.kitOwner) then
			local words = child.kitOwner.kit.component.name
			local mine = inside and inside.of == words and inside or nil
			watchBox(child, words, mine, mine and mine.pane.view)
		elseif child.galleryName then
			watchBox(child, child.galleryName, nil, frame)
		end
		look(child, within)
	end
end

function Pointer.Watch(top, box)
	Client.Listen("GLOBAL_MOUSE_DOWN", Pointer, pressed)
	now = { top = top, boxes = {}, panes = {}, of = {}, press = {}, held = {} }
	if top then
		now.of[top] = now
		if top:GetScript("OnMouseWheel") then hook(top, "OnMouseWheel", function(all) add(all, "window") end) end
		look(top)
	end
	if box then watchBox(box, "the note of the panel") end
	driver:Show()
end

function Pointer.Stop()
	driver:Hide()
	now = nil
end

local function yes(value) return value and "yes" or "no" end

local function told(list, none)
	local out = {}
	for words, times in pairs(list) do out[#out + 1] = words .. " " .. times end
	table.sort(out)
	return #out > 0 and table.concat(out, ", ") or none
end

local function boxLine(box)
	return ("box %s: pointer came %d, presses %d (%d made over it%s), releases %d; keyboard taken %d, lost %d, there now %s; written %d; "
		.. "cursor told %d, within a frame of a wheel %d; held: cursor went %d bytes at most, %d at the end, hand %s"):format(box.name,
		box.enter or 0, box.press or 0, box.made or 0, box.where and ", last at " .. box.where or "", box.release or 0, box.gained or 0,
		box.lost or 0, yes(box.frame:HasFocus()), box.typed or 0, box.told or 0, box.toldAfter or 0, box.most or 0, box.went or 0,
		round(box.press and box.hand))
end

-- The same box before and after the first letter the player wrote.
local function partLine(part, words)
	local seconds = part.seconds or 0
	return ("    %s the first letter: keyboard for %.1f s, cursor told %s times each second; OnTextChanged without the player %d, "
		.. "OnSizeChanged %d; presses %d, held: cursor went %d bytes at most, hand %s at most; written on it: %s; of that while the button "
		.. "was held: %s"):format(words, seconds, seconds > 0 and ("%.1f"):format((part.told or 0) / seconds) or "?", part.changed or 0,
		part.sized or 0, part.press or 0, part.went or 0, round(part.hand), told(part.calls, "nothing"), told(part.held, "nothing"))
end

local function paneLine(one)
	local pane = one.pane
	return ("pane %s: %s long, %s seen, the client can scroll %s, bar %s; wheel %d (moved %d, undone %d, at its end %d, still %d%s%s); "
		.. "presses on what it holds %d"):format(one.name, round(pane.length), round(pane.high),
		round(Client.Plain(pane.view:GetVerticalScrollRange())), pane.bar:IsShown() and "shown" or "hidden", one.wheel or 0,
		one.moved or 0, one.undone or 0, one.ended or 0, one.still or 0, one.wheelAt and "; last at " .. one.wheelAt or "",
		one.notch and ", " .. one.notch or "", one.inside or 0)
end

local function barLine(one)
	return ("bar %s: pointer came %d, presses %d (%d made over it%s), thumb taken %d%s"):format(one.name, one.enter or 0, one.press or 0,
		one.made or 0, one.where and ", last at " .. one.where or "", one.taken or 0,
		one.taken and (", grab %s, hand %s (up %s, down %s), offset %s > %s (between %s and %s), a frame later %s"):format(round(one.grab),
			round(one.hand), round(one.up), round(one.down), round(one.start), round(one.stop or offset(one)), round(one.low),
			round(one.high), round(one.later or offset(one))) or "")
end

function Pointer.Lines()
	local out = {}
	if not now then return out end
	for _, box in ipairs(now.boxes) do
		out[#out + 1] = boxLine(box)
		if box.frame:IsMultiLine() then
			out[#out + 1] = partLine(box.first, "before")
			out[#out + 1] = box.typed and partLine(box.after, "after") or "    nothing was written in it"
		end
	end
	for _, one in ipairs(now.panes) do
		out[#out + 1] = paneLine(one)
		if one.pane.bar:IsShown() then out[#out + 1] = barLine(one) end
	end
	out[#out + 1] = "wheel that nothing took but the window: " .. (now.window or 0)
	out[#out + 1] = "GetMouseFoci at a press: " .. told(now.press, "no press") .. "; a frame later, held: "
		.. told(now.held, "no press")
	return out
end
