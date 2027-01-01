-- The base of the components: what the states draw (ADR 0003, point 1; docs/look.md, "States"). Lua 5.1. GPL-3.0. Written for the kit.
-- After the services. The states of a component are flags, and one function, States.Pick, chooses what is drawn from them, in the order of
-- ThemeData.stateOrder. No component asks "is the pointer over it, and is it not disabled, and...".
--
-- What a state changes is written in three places, the nearest first:
--   description.variants[n].look[state]     only that variant          { fill = "accent-hover", layer = 0 }
--   description.look[state]                 the whole component        { fill = false }: here this state says nothing of the ground
--   ThemeData.states[state]                 every component
-- and at rest the entry of the variant itself: fill, text, ink (an icon), line, lineWidth, fillOpacity, textOpacity. `noLine = true` in a
-- state takes the line of the variant away (a chosen chip).
--
-- What is painted is in `frame.kit.parts`, each part only if the component has it:
--   ground, layer    textures in the shape of the component          States.Box makes them
--   edge             its line, made when a state or the variant wants one
--   ring             the ring of the keyboard focus, made at the first focus
--   texts, icons     lists of FontStrings and textures that take the colour of the state
local _, ns = ...
local Kit = ns.Kit
local D, Client, Theme, Motion = Kit.ThemeData, Kit.Client, Kit.Theme, Kit.Motion

local States = {}
Kit.States = States

-- What cannot be clicked does not answer to the mouse or to the keyboard, whatever they do.
local ANSWERS = { hover = true, pressed = true, dragged = true, focus = true }

function States.CanClick(widget)
	for name in pairs(widget.kit.flags) do
		if D.states[name].click == false then return false end
	end
	return true
end

-- What is drawn now for `key` (fill, text, line, layer...), and the state that says it: none when it is the variant, at rest.
function States.Pick(widget, key)
	local kit = widget.kit
	local flags = kit.flags
	if next(flags) ~= nil then
		local ofVariant, ofAll = kit.variant.look, kit.component.look
		local clicks = States.CanClick(widget)
		for _, name in ipairs(D.stateOrder) do
			if flags[name] and (clicks or not ANSWERS[name]) then
				local value = ofVariant and ofVariant[name] and ofVariant[name][key]
				if value == nil then value = ofAll and ofAll[name] and ofAll[name][key] end
				if value == nil then value = D.states[name][key] end
				if value then return value, name end
			end
		end
	end
	return kit.variant[key]
end

-- --- the parts --------------------------------------------------------------------------------------------------------------

-- Gives a component the box its states are drawn on: `shape` is a kind of thing (ThemeData.radius), `height` that of a round one. The box
-- is as large as the component, or as `area`, a region of it (the header of an Accordion): the ground, the layer and the ring are there.
function States.Box(widget, shape, height, area)
	local parts = widget.kit.parts
	parts.shape, parts.height, parts.area = shape, height, area
	parts.ground = widget:CreateTexture(nil, "BACKGROUND")
	parts.layer = widget:CreateTexture(nil, "BORDER")
	for _, texture in ipairs({ parts.ground, parts.layer }) do
		texture:SetAllPoints(area or widget)   -- never a nil: that is the screen (G12)
		Theme.Shape(texture, "fill", shape, height)
	end
	Theme.Ink(parts.layer, "text-1")
	parts.layer:SetAlpha(0)
	parts.opacity = 0
end

-- The box has another height: what is round follows it.
function States.Height(widget, height)
	local parts = widget.kit.parts
	if parts.height == height then return end
	parts.height = height
	if parts.ground then
		Theme.Shape(parts.ground, "fill", parts.shape, height)
		Theme.Shape(parts.layer, "fill", parts.shape, height)
	end
	if parts.edge then parts.edge:SetRound(height) end
	if parts.ring then parts.ring:SetRound(height + 2 * parts.out) end
end

local function drawGround(widget, parts)
	local fill, state = States.Pick(widget, "fill")
	parts.ground:SetShown(fill ~= nil)
	if fill then
		local opacity = state and D.states[state].fillOpacity or not state and widget.kit.variant.fillOpacity or 1
		Theme.Tint(parts.ground, fill, opacity)
	end
	local opacity = States.Pick(widget, "layer") or 0
	if opacity ~= parts.opacity then
		parts.opacity = opacity
		Motion.Fade(parts.layer, opacity, "fast")
	end
	return state
end

-- A disabled box has a ground and no line, and a variant may have none in a state (a chosen chip): but the one of an error is always there.
local function drawEdge(widget, parts, ground)
	local line, state = States.Pick(widget, "line")
	if state ~= "error" and (ground == "disabled" or States.Pick(widget, "noLine")) then line = nil end
	if not line then
		if parts.edge then parts.edge:Hide() end
		return
	end
	local pixels = state and D.states[state].lineWidth or widget.kit.variant.lineWidth or D.line.edge
	if parts.edge then
		parts.edge:SetPixels(pixels)
		Theme.Tint(parts.edge, line)
		parts.edge:Show()
	else
		parts.edge = Theme.Edge(widget, parts.shape, line, pixels, parts.height)
		if parts.area then parts.edge:SetAllPoints(parts.area) end
	end
end

-- The ring is outside the box, and as wide in points as the look says: a square one is of real pixels, so they are counted.
local function drawRing(widget, parts)
	local focus = D.states.focus
	local on = widget.kit.flags.focus and States.CanClick(widget)
	if not on then
		if parts.ring then parts.ring:Hide() end
		return
	end
	local pixels = math.max(focus.ringWidth, math.floor(focus.ringWidth / Client.Pixel(widget) + .5))
	if parts.ring then
		parts.ring:SetPixels(pixels)
		parts.ring:Show()
		return
	end
	local out = focus.ringGap + focus.ringWidth
	parts.out = out
	parts.ring = Theme.Edge(widget, parts.shape, focus.ring, pixels, parts.height and parts.height + 2 * out)
	parts.ring:ClearAllPoints()
	local area = parts.area or widget
	parts.ring:SetPoint("TOPLEFT", area, "TOPLEFT", -out, out)
	parts.ring:SetPoint("BOTTOMRIGHT", area, "BOTTOMRIGHT", out, -out)
end

local NONE = {}

local function drawWords(widget, parts)
	local text, state = States.Pick(widget, "text")
	local opacity = state and D.states[state].textOpacity or not state and widget.kit.variant.textOpacity or 1
	if text then
		for _, one in ipairs(parts.texts or NONE) do Theme.Text(one, text, opacity) end
	end
	local ink = not state and widget.kit.variant.ink or text
	if ink then
		for _, one in ipairs(parts.icons or NONE) do Theme.Tint(one, ink, opacity) end
	end
end

-- Paints a component as it is now: the parts above, then what only it knows (`how.paint`).
function States.Draw(widget)
	local kit = widget.kit
	local parts = kit.parts
	if parts.ground then drawEdge(widget, parts, (drawGround(widget, parts))) end
	-- a box without a ground of its own has a ring all the same: `parts.shape` says where
	if parts.shape then drawRing(widget, parts) end
	if parts.texts or parts.icons then drawWords(widget, parts) end
	local paint = kit.component.how.paint
	if paint then paint(widget, kit.options) end
end

-- The size of a small text that goes with the words of a component (a counter, what is wrong): that of the component, or, when the words
-- have a size of their own (`fontSize`), one point under it, as those kinds are under `body-medium`.
function States.SmallSize(options)
	local own = options.fontSize
	return own and own - 1 or options.size
end

-- The words under a component that say what is wrong (docs/look.md, "States"): the icon of the state and a line in its colour. Made at the
-- first words. `top` points under the top of the component and `left` from its left, in at most `room` when it is known, on more lines there.
-- Gives how wide and how high they are: 0 and 0 without words.
function States.Under(widget, words, top, room, left)
	local parts = widget.kit.parts
	local under = parts.under
	if words == nil or words == "" then
		if under then
			under.icon:Hide()
			under.text:Hide()
			Theme.SetText(under.text, nil)
		end
		return 0, 0
	end
	if not under then
		under = { icon = widget:CreateTexture(nil, "ARTWORK"), text = widget:CreateFontString(nil, "ARTWORK") }
		under.text:SetJustifyH("LEFT")
		under.text:SetJustifyV("TOP")
		parts.under = under
	end
	local state, size = D.states.error, widget.kit.options.size
	local side, gap = Theme.Size("badge", size).icon, D.space.xs
	Theme.Font(under.text, "body-small", States.SmallSize(widget.kit.options))
	Theme.Text(under.text, state.line)
	Theme.Icon(under.icon, state.icon, side, true)
	Theme.Tint(under.icon, state.line)
	under.icon:Show()
	under.text:Show()
	under.text:SetWordWrap(false)
	under.text:SetWidth(0)
	Theme.SetText(under.text, words)
	local wide = math.ceil(Client.Plain(under.text:GetStringWidth(), 0))
	local free = room and math.max(room - side - gap, 1)
	if free and wide > free then
		under.text:SetWordWrap(true)
		under.text:SetWidth(free)
		wide = free
	end
	under.icon:ClearAllPoints()
	under.icon:SetPoint("TOPLEFT", left or 0, -top)
	under.text:ClearAllPoints()
	under.text:SetPoint("TOPLEFT", (left or 0) + side + gap, -top)
	local high = math.ceil(Client.Plain(under.text:GetStringHeight(), side))
	return side + gap + wide, math.max(side, high)
end

-- A state begins or ends. For the behaviours, and for who has to show a state without the mouse (the gallery, the tests).
function States.Put(widget, name, on)
	local flags, component = widget.kit.flags, widget.kit.component
	if not component.has[name] then
		return Client.Wrong(("%s has no state %s: it has %s"):format(component.name, tostring(name), table.concat(component.states, ", ")), 2)
	end
	on = on and true or nil
	if flags[name] == on then return end
	flags[name] = on
	States.Draw(widget)
end
