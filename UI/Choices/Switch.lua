-- Component: a thing that is on or off at once, with its words (family Choices). Lua 5.1. GPL-3.0. Written for the kit, from the switch of Azeroth
-- Accord (UI/Widgets/Controls.lua: the handle that grows when on and slides), same owner, GPL-3.0; the look is that of the approved page.
--
-- The whole line is pressed, with the mouse or a key. The handle slides, at once with the animations off. The player's click turns `value` and
-- goes to onChange, never a Set. The words are those of the addon: a switch that says "on" and "off" gets them with each change.
local _, ns = ...
local Kit = ns.Kit
local D, Client, Motion, Registry, States, Theme = Kit.ThemeData, Kit.Client, Kit.Motion, Kit.Registry, Kit.States, Kit.Theme

local GAP = D.space.sm
local HIDDEN = 120

-- Where the handle is: its middle, from the left of the track.
local function spot(measures, on) return on and measures.width - measures.height / 2 or measures.height / 2 end

local function layout(self)
	local kit = self.kit
	local options, label = kit.options, kit.label
	local measures = Theme.Size("switch", options.size)
	local room = (Registry.Room(self))
	kit.room = room
	local high = measures.click
	local before = measures.clickWidth
	local text = options.text

	Theme.SetText(label, "")
	label:SetWidth(0)
	label:SetShown(text ~= nil)
	local said = 0
	if text ~= nil then
		before = before + GAP
		said = HIDDEN
		if not Client.IsSecret(text) then
			Theme.SetText(label, text)
			said = math.ceil(Client.Plain(label:GetStringWidth(), HIDDEN))
		end
	end
	local width = room or before + said
	if text ~= nil then
		local free = math.max(width - before, 1)
		if Client.IsSecret(text) or said > free then label:SetWidth(free) end
		Theme.SetText(label, text)
	end
	label:ClearAllPoints()
	label:SetPoint("LEFT", before, 0)

	kit.track:SetSize(measures.width, measures.height)
	kit.track:ClearAllPoints()
	kit.track:SetPoint("LEFT", (measures.clickWidth - measures.width) / 2, 0)
	States.Height(self, measures.height)
	Registry.Resize(self, width, high)
end

-- The handle is where the drawn state says, and slides there from where it was when that changed. Nothing happens otherwise: a slide that
-- runs is not stopped by the pointer.
local function paint(self)
	local kit = self.kit
	local on = kit.flags.on and true or false
	local measures = Theme.Size("switch", kit.options.size)
	local at, side = spot(measures, on), on and measures.handleOn or measures.handle
	if not States.CanClick(self) then
		Theme.Tint(kit.handle, "text-1", D.states.disabled.textOpacity)
	else
		Theme.Tint(kit.handle, on and "surface-1" or "text-2")
	end
	if at == kit.at and side == kit.side then return end
	local from = kit.at
	kit.at, kit.side = at, side
	kit.handle:SetSize(side, side)
	local function anchor()
		kit.handle:ClearAllPoints()
		kit.handle:SetPoint("CENTER", kit.track, "LEFT", at, 0)
	end
	if from and from ~= at then
		Motion.Slide(kit.handle, at - from, 0, anchor, "fast")
	else
		Motion.Finish(kit.handle)
		anchor()
	end
end

Registry.Add({
	name = "Switch", family = "Choices", kind = "Button",
	variants = { { id = "with-words", fill = "raised", line = "outline", text = "text-1",
		look = { on = { fill = "control-active", noLine = true, text = false } } } },
	sizes = { "sm", "md" },
	states = { "on" },
	behaviours = { "pressable", "focusable", "tooltip" },
	still = true,
	options = {
		text = { kind = "text" },
		value = { kind = "flag", usual = false },
		onChange = { kind = "call" },
		onClick = false,   -- it turns by itself, and tells onChange
	},
}, {}, {
	build = function(self)
		local kit = self.kit
		kit.track = self:CreateTexture(nil, "BACKGROUND")
		States.Box(self, "switch", Theme.Size("switch", "md").height, kit.track)
		kit.handle = self:CreateTexture(nil, "ARTWORK")
		Theme.Shape(kit.handle, "circle")
		kit.label = self:CreateFontString(nil, "ARTWORK")
		kit.label:SetWordWrap(false)
		kit.label:SetMaxLines(1)
		kit.parts.texts = { kit.label }
	end,
	fill = function(self, options, changed)
		local kit = self.kit
		kit.flags.on = options.value or nil
		if changed.size or changed.variant then
			Theme.Font(kit.label, "body-medium", options.size)
			kit.at = nil   -- another size: the handle is there at once
		end
		layout(self)
	end,
	paint = paint,
	look = layout,
	click = function(self)
		local options = self.kit.options
		self:Set("value", not options.value)
		if options.onChange then options.onChange(self, options.value) end
	end,
	scripts = {
		OnSizeChanged = function(self)
			if Registry.Room(self) ~= self.kit.room then layout(self) end
		end,
		OnHide = function(self) Motion.Finish(self.kit.handle) end,
	},
	clear = function(self)
		local kit = self.kit
		Motion.Finish(kit.handle)
		kit.at, kit.side = nil, nil
		Theme.SetText(kit.label, nil)
	end,
})
