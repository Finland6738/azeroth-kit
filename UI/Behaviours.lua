-- The base of the components: what several of them do (ADR 0006, point 5). Lua 5.1. GPL-3.0. Written for the kit. After Scroll.lua.
--
-- A component names its behaviours in its description, and nobody inherits from another: an icon button is not a kind of button, both are
-- pressable. A behaviour is a table, and each field is there only if it is needed:
--   options   the options it brings                        states    the states it brings
--   build     fn(widget), once, before that of the component
--   methods   added to the class                           scripts   script -> fn(widget, ...); the base puts them together, one for each script
--   fill      fn(widget, options, changed), before that of the component             clear   fn(widget), when it is released
--   gate      fn(widget), at each click, of the mouse or of a key: false stops it
--   clicked   fn(widget, button), after a click was told
--
--   pressable    the mouse over it, a press, a click. Only for a component whose kind is "Button"
--   focusable    the keyboard: a place in a form (Keys.Form), the ring, Space and Enter
--   selectable   the addon says that it is the chosen one
--   confirm      the option `confirm`: the first click arms it and shows those words, the second one acts. For a pressable one only. The
--                component draws the armed face in `how.armed(widget)`, where `widget.kit.armed` says it
--   disableable  the state `disabled` for what is not pressed as a whole (a group, a slider): a Button of the client, so that Keys.Form
--                does not stop on it. The component says with Behaviours.Enable whether anything in it answers
--   opensMenu    the option `menu`: a click opens a menu beside it. It is in Popup.lua, which it needs
--
-- Behaviours.Part is not a behaviour: it makes a part of a component that is pressed by itself (one choice of a group).
--
-- A key that is held down does not confirm: it relies on I16 of docs/client-facts.md (seen in the game), a held key runs OnKeyDown once. The
-- guard of 0.4 s alone would not stop a repeat that began after it.
--
-- A description with `still = true` does not shrink when it is pressed: what holds other things (a header of a Disclosure). One with
-- `plainWithoutClick = true` answers to the pointer, and is in its form, only when it has `onClick` (a Card).
local _, ns = ...
local Kit = ns.Kit
local Client, Motion, States, Scroll = Kit.Client, Kit.Motion, Kit.States, Kit.Scroll

local Behaviours = {}
Kit.Behaviours = Behaviours

-- --- pressable --------------------------------------------------------------------------------------------------------------

-- The mouse went away, or what was under it did.
local function rest(widget)
	local kit = widget.kit
	kit.flags.hover, kit.flags.pressed, kit.flags.dragged = nil, nil, nil
	Motion.Release(widget)
end

-- The client is told what the states say. What it answers with OnEnable and OnDisable is then not news.
local function tellClient(widget)
	local can = States.CanClick(widget)
	if widget:IsEnabled() == can then return end
	widget.kit.telling = true
	widget:SetEnabled(can)
	widget.kit.telling = nil
end

-- Somebody called Enable or Disable of the client: the option follows, so that it is drawn too.
local function onEnabled(widget)
	if widget.kit.telling or widget.kit.released then return end
	widget:Set("disabled", not widget:IsEnabled())
end

-- A component with `plainWithoutClick` (a card) is pressed only when it has `onClick`: without it, it does not answer to the pointer.
local function deaf(widget) return widget.kit.component.plainWithoutClick and not widget.kit.options.onClick end

-- A click, of the mouse or of a key. A component that does something by itself has `how.click`; the others tell the addon.
local function click(widget, button)
	if not States.CanClick(widget) then return end
	local kit = widget.kit
	for _, behaviour in ipairs(kit.component.behaviours) do
		if behaviour.gate and not behaviour.gate(widget) then return end
	end
	local options = kit.options
	local own, onClick = kit.component.how.click, options.onClick
	if own then own(widget, button) elseif onClick then onClick(widget, button) end
	for _, behaviour in ipairs(kit.component.behaviours) do
		if kit.options ~= options then return end   -- who heard the click released it
		if behaviour.clicked then behaviour.clicked(widget, button) end
	end
end

-- For a component with keys of its own (`how.keys`): what Space and Enter do in the others.
Behaviours.Click = click

Behaviours.pressable = {
	options = { onClick = { kind = "call" } },
	states = { "hover", "pressed", "disabled" },
	scripts = {
		OnEnter = function(widget)
			if not deaf(widget) then States.Put(widget, "hover", true) end
		end,
		OnLeave = function(widget) States.Put(widget, "hover", false) end,
		OnMouseDown = function(widget, button)
			if button ~= "LeftButton" or not States.CanClick(widget) or deaf(widget) then return end
			if not widget.kit.component.still then Motion.Press(widget) end
			States.Put(widget, "pressed", true)
		end,
		OnMouseUp = function(widget)
			Motion.Release(widget)
			States.Put(widget, "pressed", false)
		end,
		OnClick = click,
		OnEnable = onEnabled,
		OnDisable = onEnabled,
		-- hidden under the pointer: the client does not always say that the pointer left
		OnHide = function(widget)
			rest(widget)
			States.Draw(widget)
			Motion.Finish(widget)
			local layer = widget.kit.parts.layer
			if layer then Motion.Finish(layer) end
		end,
	},
	build = function(widget) widget:SetMotionScriptsWhileDisabled(true) end,   -- a tooltip says why it is disabled
	fill = function(widget)
		tellClient(widget)
		if deaf(widget) then widget.kit.flags.hover, widget.kit.flags.pressed = nil, nil end
		if not States.CanClick(widget) and widget.kit.flags.pressed then
			widget.kit.flags.pressed = nil
			Motion.Release(widget)
		end
	end,
}

-- --- disableable ------------------------------------------------------------------------------------------------------------

Behaviours.disableable = {
	states = { "disabled" },
	scripts = { OnEnable = onEnabled, OnDisable = onEnabled },
}

-- Whether the client takes the keyboard on it. What it answers with OnEnable and OnDisable is then not news.
function Behaviours.Enable(widget, can)
	if widget:IsEnabled() == can then return end
	widget.kit.telling = true
	widget:SetEnabled(can)
	widget.kit.telling = nil
end

-- --- a part -----------------------------------------------------------------------------------------------------------------

local ANY = setmetatable({}, { __index = function() return true end })   -- a part has every state its component gives it

local function partDown(part, button)
	if button == "LeftButton" and States.CanClick(part) then States.Put(part, "pressed", true) end
end

local function partRest(part)
	part.kit.flags.hover, part.kit.flags.pressed = nil, nil
	States.Draw(part)
	local layer = part.kit.parts.layer
	if layer then Motion.Finish(layer) end
end

local function partEnter(part) States.Put(part, "hover", true) end
local function partLeave(part) States.Put(part, "hover", false) end
local function partUp(part) States.Put(part, "pressed", false) end
local function partClick(part, button)
	if States.CanClick(part) then part.kit.click(part, button) end
end

-- A button inside a component: it answers to the pointer and is drawn by States as a component is, but it is none: it has no options, and
-- the component says what it shows. `look` is what a variant is (States.Pick), `paint(part)` what States does not draw by itself, and
-- `onClick(part, button)` runs at a click it can take. Both are one function for all the parts: what differs is in `part.kit`.
function Behaviours.Part(owner, look, paint, onClick)
	local part = CreateFrame("Button", nil, owner)
	part.kit = { options = {}, flags = {}, parts = {}, variant = look, click = onClick,
		component = { name = "part", has = ANY, states = {}, how = { paint = paint } } }
	part:SetScript("OnEnter", partEnter)
	part:SetScript("OnLeave", partLeave)
	part:SetScript("OnMouseDown", partDown)
	part:SetScript("OnMouseUp", partUp)
	part:SetScript("OnHide", partRest)
	part:SetScript("OnClick", partClick)
	return part
end

-- A part that is not needed now: hidden, and nothing of the mouse or of the state stays on it.
function Behaviours.Rest(part)
	part:Hide()
	for name in pairs(part.kit.flags) do part.kit.flags[name] = nil end
	partRest(part)
end

-- --- focusable --------------------------------------------------------------------------------------------------------------

-- `kit.heldUntil`: a key pressed before that time does nothing: what just opened is not answered by the key that was on its way (a dialog).
local function onKey(widget)
	local held = widget.kit.heldUntil
	if held and GetTime() < held then return end
	click(widget, "LeftButton")
end

-- What the keyboard goes on comes into sight in the areas that hold it.
local function focused(widget, on)
	States.Put(widget, "focus", on)
	if on then Scroll.Reveal(widget) end
	local told = widget.kit.focusTold   -- its tooltip
	if told then told(widget, on) end
end

local inForm = {
	focus = focused,
	keys = { SPACE = onKey, ENTER = onKey },
}

Behaviours.focusable = {
	options = { form = { kind = "form" } },
	states = { "focus" },
	fill = function(widget, options, changed)
		if not (changed.form or changed.onClick) then return end
		local kit = widget.kit
		-- what does nothing is not a stop of Tab: out of the form, and the ring with it
		local form = not deaf(widget) and options.form or nil
		if kit.form == form then return end
		if kit.form then kit.form:Remove(widget) end
		kit.form = form
		-- a component with other keys (a slider, a menu) has them in `how.keys`
		local keys = kit.component.how.keys
		if form then form:Add(widget, keys and { focus = inForm.focus, keys = keys } or inForm) end
	end,
	clear = function(widget)
		local kit = widget.kit
		if kit.form then kit.form:Remove(widget) end
		kit.form = nil
	end,
}

-- To the end of its form: for Tab, after what it holds that came into the form later (the search field of a table).
function Behaviours.Again(widget)
	local kit = widget.kit
	if not kit.form then return end
	kit.form:Remove(widget)
	kit.form = nil
	Behaviours.focusable.fill(widget, kit.options, { form = true })
end

-- --- selectable -------------------------------------------------------------------------------------------------------------

-- What is chosen is drawn as the state `selected`, a quiet ground, or as `on`, a full one: `chosenAs` in the description says it.
Behaviours.selectable = {
	options = { chosen = { kind = "flag", usual = false } },
}

-- --- confirm ----------------------------------------------------------------------------------------------------------------

-- A click that comes this soon after the one that armed it, or after one that was not taken, is the second of a double click: not taken
-- (the guard of 0.4 s of Azeroth Accord, UI-03; same owner, GPL-3.0). After STAYS seconds without a click it is as before (8 s is what
-- Accord and Threatwarden wait today).
local GUARD, STAYS = 0.4, 8

local function redraw(widget)
	local show = widget.kit.component.how.armed
	if show then show(widget) end
	States.Draw(widget)
end

local function disarm(widget)
	local kit = widget.kit
	if not kit.armed then return end
	kit.armed = nil
	redraw(widget)
end

local function gate(widget)
	local kit = widget.kit
	if not kit.options.confirm then return true end
	local now = GetTime()
	if kit.armed then
		if now - kit.armed < GUARD then
			kit.armed = now
			return false
		end
		disarm(widget)
		return true
	end
	kit.armed, kit.arms = now, (kit.arms or 0) + 1
	local arms = kit.arms
	redraw(widget)
	Client.After(STAYS, function()
		if kit.arms == arms then disarm(widget) end
	end)
	return false
end

-- What the second click would do is no longer the same, or nothing can click it: it is as before.
local DISARM = { "confirm", "text", "onClick" }

Behaviours.confirm = {
	options = { confirm = { kind = "text" } },
	gate = gate,
	scripts = { OnHide = disarm },
	fill = function(widget, _, changed)
		local kit = widget.kit
		if not kit.armed then return end
		if not States.CanClick(widget) then kit.armed = nil end
		for _, option in ipairs(DISARM) do
			if changed[option] then kit.armed = nil end
		end
	end,
	clear = function(widget)
		local kit = widget.kit
		kit.armed, kit.arms = nil, (kit.arms or 0) + 1
	end,
}
