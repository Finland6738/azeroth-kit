-- Component: a chip, a small thing to choose or to take away (family Feedback). Lua 5.1. GPL-3.0. Written for the kit, from the filter chip of
-- Azeroth Accord (UI/Widgets/Core.lua: the box of a filter, the check that appears when chosen), same owner, GPL-3.0.
--
-- `choice` has a line and is full when chosen, `filter` has a box like a checkbox and no line, `label` says a word. The addon says which one is
-- chosen (`chosen`): a click only tells (onClick). With `closable` it has a cross: a click on it, or Delete or Backspace with the keyboard,
-- hides the chip and calls onClose. Held by its anchors from two sides it is as wide as they say, and the words are cut.
local _, ns = ...
local Kit = ns.Kit
local D, Behaviours, Client, Registry, States, Theme = Kit.ThemeData, Kit.Behaviours, Kit.Client, Kit.Registry, Kit.States, Kit.Theme
local Tip = Kit.Tip

local HIDDEN = 80

local function close(chip)
	local options = chip.kit.options
	if not (options.closable and States.CanClick(chip)) then return end
	chip:Hide()
	if options.onClose then options.onClose(chip) end
end

local function press(chip) Behaviours.Click(chip, "LeftButton") end

local function layout(self)
	local kit = self.kit
	local options, label = kit.options, kit.label
	local measures = Theme.Size("control", options.size)
	local box = Theme.Size("checkbox", options.size)
	local filter = kit.variant.id == "filter"
	local chosen = options.chosen
	local check = chosen and not filter and not options.icon
	local pad, gap = measures.paddingIcon, measures.gap
	local room = (Registry.Room(self))
	kit.room = room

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
	local width = room or x + said + after + pad
	local free = math.max(width - x - after - pad, 1)
	if Client.IsSecret(options.text) or said > free then label:SetWidth(free) end
	Theme.SetText(label, options.text)
	label:ClearAllPoints()
	label:SetPoint("LEFT", x, 0)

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

-- The box of a filter: outline when not chosen, stronger under the pointer, full with its tick when chosen, faded when disabled.
local function paintTick(self)
	local kit = self.kit
	if kit.variant.id ~= "filter" then return end
	local on, off = kit.flags.on, not States.CanClick(self)
	local faded = off and D.states.disabled.textOpacity or 1
	local fill = off and "text-1" or "control-active"
	kit.box:SetShown(on and true or false)
	kit.mark:SetShown(on and true or false)
	kit.edge:SetShown(not on)
	Theme.Tint(kit.box, fill, faded)
	Theme.Tint(kit.mark, "surface-1")
	if off then
		Theme.Tint(kit.edge, "text-1", faded)
	else
		Theme.Tint(kit.edge, kit.flags.hover and "text-2" or "outline")
	end
end

Registry.Add({
	name = "Chip", family = "Feedback", kind = "Button",
	variants = {
		{ id = "choice", line = "outline", text = "text-2", look = { on = { noLine = true } } },
		{ id = "filter", text = "text-2", look = { on = { fill = false, text = "control-active" }, disabled = { fill = false } } },
		{ id = "label", line = "border-strong", text = "text-1", look = { on = { noLine = true } } },
	},
	sizes = { "sm", "md" },
	behaviours = { "pressable", "focusable", "selectable", "tooltip" },
	chosenAs = "on",
	options = {
		text = { kind = "text", needed = true },
		icon = { kind = "icon" },
		closable = { kind = "flag", usual = false },
		onClose = { kind = "call" },
	},
}, {}, {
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
	paint = paintTick,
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
		Theme.SetText(kit.label, nil)
	end,
})
