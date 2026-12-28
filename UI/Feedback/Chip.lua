-- Component: a chip, a small thing to choose or to take away (family Feedback). Lua 5.1. GPL-3.0. Written for the kit, from the filter chip of
-- Azeroth Accord (UI/Widgets/Core.lua: the box of a filter, the check that appears when chosen), same owner, GPL-3.0.
--
-- `choice` has a line and is full when chosen, `filter` has a box like a checkbox and no line, `label` says a word. The addon says which one is
-- chosen (`chosen`): a click only tells (onClick). With `closable` it has a cross: a click on it, or Delete or Backspace with the keyboard,
-- hides the chip and calls onClose. `badge` is a number or a word on it, after its words, as on a choice of Tabs. With `error` its line is red:
-- that of its box for a filter. Held by its anchors from two sides it is as wide as they say, and the words are cut; Arrange(width) says a
-- width too, for who cannot wait for the anchors to be there. A badge that does not fit in it is not shown.
local _, ns = ...
local Kit = ns.Kit
local D, Behaviours, Client, Registry, States, Theme = Kit.ThemeData, Kit.Behaviours, Kit.Client, Kit.Registry, Kit.States, Kit.Theme
local Tip, Widgets = Kit.Tip, Kit.Widgets

local HIDDEN = 80

local function close(chip)
	local options = chip.kit.options
	if not (options.closable and States.CanClick(chip)) then return end
	chip:Hide()
	if options.onClose then options.onClose(chip) end
end

local function press(chip) Behaviours.Click(chip, "LeftButton") end

-- The badge is a component of its own: made when a chip has one, and given back with it, for any other that needs one.
local function dropBadge(kit)
	local badge = kit.badge
	kit.badge = nil
	if badge and not badge.kit.released then badge:Release() end
end

-- The badge of the chip, after its words, as wide as it is: not shown when it does not fit in `free`. Gives how wide it is, 0 without one.
local function badgeOf(self, free)
	local kit = self.kit
	local value = kit.options.badge
	if value == nil then
		dropBadge(kit)
		return 0
	end
	kit.badge = kit.badge or Widgets.Badge(self, { variant = "number" })
	local badge = kit.badge
	local count = type(value) == "number" and not Client.IsSecret(value) and value >= 0 and value or nil
	badge:Set("size", kit.options.size)
	badge:Set("count", count)
	badge:Set("text", not count and value or nil)
	local wide = (Registry.Size(badge))
	local shown = not free or wide <= free
	badge:SetShown(shown)
	return shown and wide or 0
end

local function layout(self)
	local kit = self.kit
	local options, label = kit.options, kit.label
	local measures = Theme.Size("control", options.size)
	local box = Theme.Size("checkbox", options.size)
	local filter = kit.variant.id == "filter"
	local chosen = options.chosen
	local check = chosen and not filter and not options.icon
	local pad, gap = measures.paddingIcon, measures.gap
	kit.room = (Registry.Room(self))
	local room = kit.fit or kit.room

	local x = pad
	kit.tick:SetShown(filter)
	if filter then
		kit.tick:SetSize(box.height, box.height)
		kit.tick:ClearAllPoints()
		kit.tick:SetPoint("LEFT", x, 0)
		Theme.Icon(kit.mark, "check", box.icon)
		x = x + box.height + gap
	end
	local sign = options.icon or check and "check"
	kit.icon:SetShown(sign and true or false)
	if sign then
		Theme.Icon(kit.icon, sign, measures.icon, options.icon and chosen or nil)
		kit.icon:ClearAllPoints()
		kit.icon:SetPoint("LEFT", x, 0)
		x = x + measures.icon + gap
	end
	local after = options.closable and gap + box.icon or 0

	Theme.SetText(label, "")
	label:SetWidth(0)
	local said = HIDDEN
	if not Client.IsSecret(options.text) then
		Theme.SetText(label, options.text)
		said = math.ceil(Client.Plain(label:GetStringWidth(), HIDDEN))
	end
	local badged = badgeOf(self, room and room - x - gap - after - pad)
	local extra = badged > 0 and gap + badged or 0
	local width = room or x + said + extra + after + pad
	local free = math.max(width - x - extra - after - pad, 1)
	if Client.IsSecret(options.text) or said > free then label:SetWidth(free) end
	Theme.SetText(label, options.text)
	label:ClearAllPoints()
	label:SetPoint("LEFT", x, 0)
	if badged > 0 then
		kit.badge:ClearAllPoints()
		kit.badge:SetPoint("LEFT", self, "LEFT", x + math.min(said, free) + gap, 0)
	end

	kit.cross:SetShown(options.closable and true or false)
	kit.close:SetShown(options.closable and true or false)
	if options.closable then
		Theme.Icon(kit.cross, "close", box.icon)
		kit.cross:ClearAllPoints()
		kit.cross:SetPoint("RIGHT", -pad, 0)
		kit.close:SetSize(box.icon + gap + pad, measures.height)
		kit.close:ClearAllPoints()
		kit.close:SetPoint("RIGHT")
		kit.over:ClearAllPoints()
		kit.over:SetPoint("CENTER", kit.cross, "CENTER")
		kit.over:SetSize(box.height, box.height)
		Theme.Shape(kit.over, "circle")
	end
	States.Height(self, measures.height)
	Registry.Resize(self, width, measures.height)
end

-- The box of a filter: outline when not chosen, stronger under the pointer, full with its tick when chosen, faded when disabled, red with an
-- error. And the badge of any chip is faded with it.
local function paint(self)
	local kit = self.kit
	local on, off = kit.flags.on, not States.CanClick(self)
	local faded = off and D.states.disabled.textOpacity or 1
	if kit.badge then kit.badge:SetAlpha(faded) end
	if kit.variant.id ~= "filter" then return end
	local fill = off and "text-1" or "control-active"
	local wrong = kit.flags.error and D.states.error
	kit.box:SetShown(on and true or false)
	kit.mark:SetShown(on and true or false)
	kit.edge:SetShown(not on or wrong and true or false)
	kit.edge:SetPixels(wrong and wrong.lineWidth or D.line.edge)
	Theme.Tint(kit.box, fill, faded)
	Theme.Tint(kit.mark, "surface-1")
	if wrong then
		Theme.Tint(kit.edge, wrong.line)
	elseif off then
		Theme.Tint(kit.edge, "text-1", faded)
	else
		Theme.Tint(kit.edge, kit.flags.hover and "text-2" or "outline")
	end
end

-- Lays it again, after its anchors changed; with `width`, as that wide, whatever they say.
local Chip = {}
function Chip:Arrange(width)
	if Registry.Gone(self) then return end
	self.kit.fit = width
	layout(self)
end

Registry.Add({
	name = "Chip", family = "Feedback", kind = "Button",
	variants = {
		{ id = "choice", line = "outline", text = "text-2", look = { on = { noLine = true } } },
		{ id = "filter", text = "text-2", look = { on = { fill = false, text = "control-active" }, disabled = { fill = false },
			error = { line = false } } },
		{ id = "label", line = "border-strong", text = "text-1", look = { on = { noLine = true } } },
	},
	sizes = { "sm", "md" },
	states = { "error" },
	behaviours = { "pressable", "focusable", "selectable", "tooltip" },
	chosenAs = "on",
	options = {
		text = { kind = "text", needed = true },
		icon = { kind = "icon" },
		badge = { kind = "text" },
		closable = { kind = "flag", usual = false },
		onClose = { kind = "call" },
	},
}, Chip, {
	build = function(self)
		local kit = self.kit
		States.Box(self, "choiceChip", Theme.Size("control", "md").height)
		kit.label, kit.icon = self:CreateFontString(nil, "ARTWORK"), self:CreateTexture(nil, "ARTWORK")
		kit.cross = self:CreateTexture(nil, "ARTWORK")
		kit.label:SetWordWrap(false)
		kit.label:SetMaxLines(1)
		kit.parts.texts, kit.parts.icons = { kit.label }, { kit.icon, kit.cross }

		kit.tick = CreateFrame("Frame", nil, self)
		kit.box = kit.tick:CreateTexture(nil, "ARTWORK")
		kit.box:SetAllPoints()
		Theme.Shape(kit.box, "fill", "checkbox", Theme.Size("checkbox", "md").height)
		kit.edge = Theme.Edge(kit.tick, "checkbox", "outline")
		kit.mark = kit.tick:CreateTexture(nil, "OVERLAY")
		kit.mark:SetPoint("CENTER")

		-- the cross: a part of the chip, over its drawing, with its own click and its own layer under the pointer
		kit.close = CreateFrame("Button", nil, self)
		kit.over = kit.close:CreateTexture(nil, "BACKGROUND")
		Theme.Ink(kit.over, "text-1")
		kit.over:SetAlpha(0)
		kit.close:SetScript("OnEnter", function(button)
			kit.over:SetAlpha(States.CanClick(button:GetParent()) and D.states.hover.layer or 0)
		end)
		kit.close:SetScript("OnLeave", function() kit.over:SetAlpha(0) end)
		kit.close:SetScript("OnHide", function() kit.over:SetAlpha(0) end)
		kit.close:SetScript("OnClick", function(button) close(button:GetParent()) end)
		Tip.Part(self, kit.close)
	end,
	fill = function(self, options, changed)
		if changed.size or changed.variant then Theme.Font(self.kit.label, Theme.Size("control", options.size).font, options.size) end
		layout(self)
	end,
	paint = paint,
	look = layout,
	keys = { SPACE = press, ENTER = press, DELETE = close, BACKSPACE = close },
	scripts = {
		OnSizeChanged = function(self)
			if Registry.Room(self) ~= self.kit.room then layout(self) end
		end,
	},
	clear = function(self)
		local kit = self.kit
		kit.over:SetAlpha(0)
		kit.fit = nil
		dropBadge(kit)
		Theme.SetText(kit.label, nil)
	end,
})
