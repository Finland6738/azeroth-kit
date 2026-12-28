-- Component: one choice of a list, as round buttons one under the other (family Choices). Lua 5.1. GPL-3.0. Written for the kit; the look is that
-- of the approved page of the looks; the comparison of the addons names none to start from.
--
-- The group is one stop of Tab. The arrows move from the choice it is on and take the next one, as in a browser; Space takes the one it is on.
-- A choice with `disabled` is passed over. Of a choice it shows `text`; `icon`, `note`, `badge` and `new` are not drawn here. The player's
-- choice goes to onChange, never a Set.
local _, ns = ...
local Kit = ns.Kit
local D, Behaviours, Client, Options = Kit.ThemeData, Kit.Behaviours, Kit.Client, Kit.Options
local Registry, States, Theme = Kit.Registry, Kit.States, Kit.Theme

local PAD, GAP, BETWEEN = D.space.xs, D.space.sm, D.space.md
local HIDDEN = 120

local LOOK = { text = "text-1", look = { disabled = { fill = false } } }

-- Whether that choice is the one of `value`; a hidden value is that of none.
local function isValue(value, choice)
	return not Client.IsSecret(value) and value == choice.id
end

local function canChoose(group, choice) return States.CanClick(group) and not choice.disabled end

-- Where the keyboard is: on the chosen one, else on the first that can be chosen.
local function current(self)
	local choices, value = self.kit.choices, self.kit.options.value
	local first
	for i, choice in ipairs(choices) do
		if not choice.disabled then
			if isValue(value, choice) then return i end
			first = first or i
		end
	end
	return first
end

local function take(self, choice)
	local options = self.kit.options
	if not canChoose(self, choice) or isValue(options.value, choice) then return end
	self:Set("value", choice.id)
	if options.onChange then options.onChange(self, choice.id) end
end

-- The next one that can be chosen, `step` 1 down or -1 up, from the one the keyboard is on; over the end it begins again.
local function move(self, step)
	local choices, at = self.kit.choices, current(self)
	if not at then return end
	for k = 1, #choices - 1 do
		local choice = choices[(at - 1 + step * k) % #choices + 1]
		if not choice.disabled then return take(self, choice) end
	end
end

local function space(self)
	local at = current(self)
	if at then take(self, self.kit.choices[at]) end
end

-- --- one choice -------------------------------------------------------------------------------------------------------------

-- The circle: an outline, a ring and a dot when it is the chosen one.
local function paintChoice(part)
	local kit = part.kit
	local off = not States.CanClick(part)
	local faded = off and D.states.disabled.textOpacity or 1
	local line, pixels, opacity = "outline", D.line.edge, 1
	if kit.picked then line, pixels = "control-active", D.line.chosen end
	if off then line, opacity = "text-1", faded end
	if kit.wrong then line, pixels, opacity = D.states.error.line, D.states.error.lineWidth, 1 end
	kit.ring:SetPixels(pixels)
	Theme.Tint(kit.ring, line, opacity)
	kit.dot:SetShown(kit.picked and true or false)
	Theme.Tint(kit.dot, off and "text-1" or "control-active", faded)
end

local function clickChoice(part) take(part:GetParent(), part.kit.choice) end

local function make(self)
	local part = Behaviours.Part(self, LOOK, paintChoice, clickChoice)
	local kit = part.kit
	States.Box(part, "row", Theme.Size("checkbox", "md").click)
	kit.circle = CreateFrame("Frame", nil, part)
	kit.circle:SetPoint("LEFT", PAD, 0)
	kit.ring = Theme.Edge(kit.circle, "radio", "outline", D.line.edge, Theme.Size("checkbox", "md").height)
	kit.dot = kit.circle:CreateTexture(nil, "ARTWORK")
	kit.dot:SetPoint("CENTER")
	Theme.Shape(kit.dot, "circle")
	kit.label = part:CreateFontString(nil, "ARTWORK")
	kit.label:SetWordWrap(false)
	kit.label:SetMaxLines(1)
	kit.parts.texts = { kit.label }
	return part
end

-- --- the group --------------------------------------------------------------------------------------------------------------

local function layout(self)
	local kit = self.kit
	local options, choices = kit.options, kit.choices
	local measures = Theme.Size("checkbox", options.size)
	local side, high = measures.height, measures.click
	local room = (Registry.Room(self))
	kit.room = room
	local before = PAD + side + GAP

	local widest = 1
	for i, choice in ipairs(choices) do
		local part = kit.choiceParts[i]
		if not part then
			part = make(self)
			kit.choiceParts[i] = part
		end
		part.kit.choice = choice
		local label = part.kit.label
		Theme.Font(label, "body-medium", options.size)
		Theme.SetText(label, "")
		label:SetWidth(0)
		local said = HIDDEN
		if not Client.IsSecret(choice.text) then
			Theme.SetText(label, choice.text)
			said = math.ceil(Client.Plain(label:GetStringWidth(), HIDDEN))
		end
		part.kit.said = said
		widest = math.max(widest, before + said + PAD)
	end

	local width, y = room or widest, 0
	local free = math.max(width - before - PAD, 1)
	for i, choice in ipairs(choices) do
		local part = kit.choiceParts[i]
		local label = part.kit.label
		if Client.IsSecret(choice.text) or part.kit.said > free then label:SetWidth(free) end
		Theme.SetText(label, choice.text)
		label:ClearAllPoints()
		label:SetPoint("LEFT", before, 0)
		part.kit.circle:SetSize(side, side)
		part.kit.ring:SetRound(side)
		part.kit.dot:SetSize(side / 2, side / 2)
		States.Height(part, high)
		part:SetSize(width, high)
		part:ClearAllPoints()
		part:SetPoint("TOPLEFT", 0, -y)
		part:Show()
		y = y + high + BETWEEN
	end
	for i = #choices + 1, #kit.choiceParts do Behaviours.Rest(kit.choiceParts[i]) end

	local height = math.max(y - BETWEEN, high)
	local words = type(options.error) == "string" and options.error or nil
	local wide, tall = States.Under(self, words, height + BETWEEN, room)
	if tall > 0 then
		height = height + BETWEEN + tall
		if not room then width = math.max(width, wide) end
	end
	Registry.Resize(self, width, height)
end

local function paint(self)
	local kit = self.kit
	local at = current(self)
	for i, choice in ipairs(kit.choices) do
		local part = kit.choiceParts[i]
		local flags = part.kit.flags
		flags.disabled = not canChoose(self, choice) or nil
		flags.focus = kit.flags.focus and i == at or nil
		part.kit.picked = isValue(kit.options.value, choice)
		part.kit.wrong = kit.flags.error
		States.Draw(part)
	end
end

Registry.Add({
	name = "RadioGroup", family = "Choices", kind = "Button",
	variants = { { id = "group" } },
	sizes = { "sm", "md" },
	states = { "error" },
	behaviours = { "disableable", "focusable" },
	options = {
		choices = { kind = "list", needed = true },
		value = { kind = "text" },
		onChange = { kind = "call" },
	},
}, {}, {
	build = function(self)
		self:EnableMouse(false)   -- the choices are pressed, not the room between them
		self.kit.choiceParts, self.kit.choices = {}, {}
	end,
	fill = function(self, options, changed)
		local kit = self.kit
		if changed.choices then
			options.choices = Options.Choices(options.choices, "RadioGroup")
			kit.choices = options.choices
		end
		local any = false
		for _, choice in ipairs(kit.choices) do any = any or not choice.disabled end
		Behaviours.Enable(self, any and States.CanClick(self))
		layout(self)
	end,
	paint = paint,
	look = layout,
	keys = {
		UP = function(self) move(self, -1) end,
		LEFT = function(self) move(self, -1) end,
		DOWN = function(self) move(self, 1) end,
		RIGHT = function(self) move(self, 1) end,
		SPACE = space,
	},
	scripts = {
		OnSizeChanged = function(self)
			if Registry.Room(self) ~= self.kit.room then
				layout(self)
				paint(self)
			end
		end,
	},
	clear = function(self)
		local kit = self.kit
		for _, part in ipairs(kit.choiceParts) do
			Behaviours.Rest(part)
			Theme.SetText(part.kit.label, nil)
		end
		kit.choices = {}
		States.Under(self, nil)
		Behaviours.Enable(self, true)
	end,
})
