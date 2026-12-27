-- The base of the components: what several of them do (ADR 0006, point 5). Lua 5.1. GPL-3.0. Written for the kit. After States.lua.
--
-- A component names its behaviours in its description, and nobody inherits from another: an icon button is not a kind of button, both are
-- pressable. A behaviour is a table, and each field is there only if it is needed:
--   options   the options it brings                        states    the states it brings
--   build     fn(widget), once, before that of the component
--   methods   added to the class                           scripts   script -> fn(widget, ...); the base puts them together, one for each script
--   fill      fn(widget, options, changed), before that of the component             clear   fn(widget), when it is released
--
--   pressable    the mouse over it, a press, a click. Only for a component whose kind is "Button"
--   focusable    the keyboard: a place in a form (Keys.Form), the ring, Space and Enter
--   selectable   the addon says that it is the chosen one
local _, ns = ...
local Kit = ns.Kit
local Client, Motion, States = Kit.Client, Kit.Motion, Kit.States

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

-- A click, of the mouse or of a key. A component that does something by itself has `how.click`; the others tell the addon.
local function click(widget, button)
	if not States.CanClick(widget) then return end
	local kit = widget.kit
	local own, onClick = kit.component.how.click, kit.options.onClick
	if own then own(widget, button) elseif onClick then onClick(widget, button) end
end

-- For a component with keys of its own (`how.keys`): what Space and Enter do in the others.
Behaviours.Click = click

Behaviours.pressable = {
	options = { onClick = { kind = "call" } },
	states = { "hover", "pressed", "disabled" },
	scripts = {
		OnEnter = function(widget) States.Put(widget, "hover", true) end,
		OnLeave = function(widget) States.Put(widget, "hover", false) end,
		OnMouseDown = function(widget, button)
			if button ~= "LeftButton" or not States.CanClick(widget) then return end
			Motion.Press(widget)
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
		if not States.CanClick(widget) and widget.kit.flags.pressed then
			widget.kit.flags.pressed = nil
			Motion.Release(widget)
		end
	end,
}

-- --- focusable --------------------------------------------------------------------------------------------------------------

local function onKey(widget) click(widget, "LeftButton") end

local inForm = {
	focus = function(widget, on) States.Put(widget, "focus", on) end,
	keys = { SPACE = onKey, ENTER = onKey },
}

Behaviours.focusable = {
	options = { form = { kind = "form" } },
	states = { "focus" },
	fill = function(widget, options, changed)
		if not changed.form then return end
		local kit = widget.kit
		if kit.form == options.form then return end
		if kit.form then kit.form:Remove(widget) end
		kit.form = options.form
		-- a component with other keys (a slider, a menu) has them in `how.keys`
		local keys = kit.component.how.keys
		if kit.form then kit.form:Add(widget, keys and { focus = inForm.focus, keys = keys } or inForm) end
	end,
	clear = function(widget)
		local kit = widget.kit
		if kit.form then kit.form:Remove(widget) end
		kit.form = nil
	end,
}

-- --- selectable -------------------------------------------------------------------------------------------------------------

-- What is chosen is drawn as the state `selected`, a quiet ground, or as `on`, a full one: `chosenAs` in the description says it.
Behaviours.selectable = {
	options = { chosen = { kind = "flag", usual = false } },
}
