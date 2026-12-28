-- Component: a row of chips to choose from, on more lines where there is no room (family Choices). Lua 5.1. GPL-3.0. Written for the kit; each
-- choice is a Chip (UI/Feedback/Chip.lua), drawn by nobody else.
--
--   Kit.Widgets.ChipGroup(parent, { variant = "filter", multiple = true, choices = { { id = "ore", text = L["ORE"], badge = 3 } } })
--
-- `choice` and `filter` are those of a Chip. With `multiple` the value is a list of ids; without it one id, and a click on the chosen one
-- leaves it chosen, as in a RadioGroup and a ButtonGroup. The group is one stop of Tab: the arrows move along the choices, and take the one
-- they reach when only one can be chosen; Space takes, or with `multiple` turns, the one they are on; Enter is left to the window. Of a choice
-- it draws `text`, `icon` and `badge`; `note` and `new` are not drawn here, and a choice cannot be taken away. It is as wide as `width` says
-- or its anchors, else all on one line; a chip wider than that is cut. `error`, true or words, turns the lines of the chips red, and the words
-- are under them. The player's choice goes to onChange, never a Set.
local _, ns = ...
local Kit = ns.Kit
local D, Behaviours, Options, Registry = Kit.ThemeData, Kit.Behaviours, Kit.Options, Kit.Registry
local States, Theme, Widgets = Kit.States, Kit.Theme, Kit.Widgets

local GAP = D.space.sm   -- between two chips, and between two lines of them

-- Where the keyboard is: where it moved to, else on the first chosen one, else on the first that can be chosen.
local function current(self)
	local kit = self.kit
	local moved = kit.at and kit.choices[kit.at]
	if moved and not moved.disabled and kit.options.multiple then return kit.at end
	local first
	for i, choice in ipairs(kit.choices) do
		if not choice.disabled then
			if Options.IsChosen(kit.options.value, choice.id) then return i end
			first = first or i
		end
	end
	return first
end

-- The player takes the choice `i`: one that is off is never reached, for its chip answers to nothing and the keys pass over it.
local function take(self, i)
	local options, choice = self.kit.options, self.kit.choices[i]
	self.kit.at = i
	local value = Options.Picked(self.kit.choices, options.value, choice.id, options.multiple)
	if value == nil then return end
	self:Set("value", value)
	if options.onChange then options.onChange(self, value) end
end

local function move(self, step)
	local choices, at = self.kit.choices, current(self)
	if not at then return end
	for k = 1, #choices - 1 do
		local i = (at - 1 + step * k) % #choices + 1
		if not choices[i].disabled then
			if not self.kit.options.multiple then return take(self, i) end
			self.kit.at = i
			return States.Draw(self)
		end
	end
end

-- --- the chips --------------------------------------------------------------------------------------------------------------

local function pressed(chip)
	local group = chip:GetParent()
	take(group, group.kit.indexOf[chip])
end

local function make(self, i)
	local chip = Widgets.Chip(self, { text = "", onClick = pressed })
	self.kit.chips[i], self.kit.indexOf[chip] = chip, i
	return chip
end

-- Says to the chip of a choice what the choice and the group say now.
local function dress(self, chip, choice)
	local kit = self.kit
	chip:Set({ variant = kit.variant.id, size = kit.options.size, chosen = Options.IsChosen(kit.options.value, choice.id),
		disabled = choice.disabled or not States.CanClick(self), error = kit.flags.error == true })
	-- apart: a table carries no nil
	chip:Set("text", choice.text)
	chip:Set("icon", choice.icon)
	chip:Set("badge", choice.badge)
end

local function release(chip)
	if not chip.kit.released then chip:Release() end
end

-- --- the group --------------------------------------------------------------------------------------------------------------

-- How the chips go in lines: the numbers of those of each, and the widest of them. A chosen `choice` chip without an icon has a check in front:
-- room is kept for it, or the lines would break in another place at each choice.
local function lines(self, room, wide, check)
	local options, choices = self.kit.options, self.kit.choices
	local out, line, used, spare, widest = {}, {}, 0, 0, 1
	for i, choice in ipairs(choices) do
		local plain = wide[i] - (Options.IsChosen(options.value, choice.id) and check[i] or 0)
		local need = plain + (options.multiple and check[i] or 0)
		local more = options.multiple and 0 or check[i]
		local width = used + (line[1] and GAP or 0) + need
		if line[1] and room and width + math.max(spare, more) > room then
			out[#out + 1], line, width, spare = line, {}, need, 0
		end
		line[#line + 1], used, spare = i, width, math.max(spare, more)
		widest = math.max(widest, used + spare)
	end
	if line[1] then out[#out + 1] = line end
	return out, widest
end

local function layout(self)
	local kit = self.kit
	local options, choices = kit.options, kit.choices
	local measures = Theme.Size("control", options.size)
	local high = measures.height
	local anchored = (Registry.Room(self))
	kit.room = anchored
	local room = options.width or anchored

	-- each with one anchor first, as wide as its content
	local wide, check = {}, {}
	for i, choice in ipairs(choices) do
		local chip = kit.chips[i] or make(self, i)
		chip:ClearAllPoints()
		chip:SetPoint("TOPLEFT", self, "TOPLEFT")
		dress(self, chip, choice)
		chip:Arrange()
		wide[i] = (Registry.Size(chip))
		check[i] = kit.variant.id == "choice" and not choice.icon and measures.gap + measures.icon or 0
	end
	for i = #kit.chips, #choices + 1, -1 do
		local chip = kit.chips[i]
		kit.chips[i], kit.indexOf[chip] = nil, nil
		release(chip)
	end

	local rows, widest = lines(self, room, wide, check)
	local y = 0
	for r, line in ipairs(rows) do
		y = r > 1 and y + high + GAP or y
		local x = 0
		for _, i in ipairs(line) do
			local chip = kit.chips[i]
			-- more than one chosen where one can be: there is a check the line did not keep room for
			if room and x > 0 and x + wide[i] > room then x, y = 0, y + high + GAP end
			chip:ClearAllPoints()
			chip:SetPoint("TOPLEFT", self, "TOPLEFT", x, -y)
			if room and wide[i] > room then chip:Arrange(room) end
			x = x + wide[i] + GAP
		end
	end

	local width, height = room or widest, y + high
	local words = type(options.error) == "string" and options.error or nil
	local said, tall = States.Under(self, words, height + GAP, room)
	if tall > 0 then
		height = height + GAP + tall
		if not room then width = math.max(width, said) end
	end
	Registry.Resize(self, width, height)
end

-- The ring is on the chip the keyboard is on.
local function paint(self)
	local kit = self.kit
	local at = current(self)
	for i, chip in ipairs(kit.chips) do States.Put(chip, "focus", kit.flags.focus and i == at) end
end

Registry.Add({
	name = "ChipGroup", family = "Choices", kind = "Button",
	variants = { { id = "choice" }, { id = "filter" } },
	sizes = { "sm", "md" },
	states = { "error" },
	behaviours = { "disableable", "focusable" },
	options = {
		choices = { kind = "list", needed = true },
		value = { kind = "ids" },
		multiple = { kind = "flag", usual = false },
		width = { kind = "number", least = 0 },
		onChange = { kind = "call" },
	},
}, {}, {
	build = function(self)
		self:EnableMouse(false)   -- the chips are pressed, not the room between them
		local kit = self.kit
		kit.chips, kit.indexOf, kit.choices = {}, {}, {}
	end,
	fill = function(self, options, changed)
		local kit = self.kit
		if changed.choices then
			options.choices = Options.Choices(options.choices, "ChipGroup")
			kit.choices, kit.at = options.choices, nil
		end
		if changed.value and type(options.value) == "table" then
			local copy = {}
			for i, id in ipairs(options.value) do copy[i] = id end
			options.value = copy
		end
		local any = false
		for _, choice in ipairs(kit.choices) do any = any or not choice.disabled end
		Behaviours.Enable(self, any and States.CanClick(self))
		layout(self)
	end,
	paint = paint,
	look = layout,
	keys = {
		LEFT = function(self) move(self, -1) end,
		UP = function(self) move(self, -1) end,
		RIGHT = function(self) move(self, 1) end,
		DOWN = function(self) move(self, 1) end,
		SPACE = function(self)
			local at = current(self)
			if at then take(self, at) end
		end,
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
		for _, chip in ipairs(kit.chips) do release(chip) end
		kit.chips, kit.indexOf, kit.choices, kit.at = {}, {}, {}, nil
		States.Under(self, nil)
		Behaviours.Enable(self, true)
	end,
})
