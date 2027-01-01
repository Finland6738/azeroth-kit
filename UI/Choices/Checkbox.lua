-- Component: a box to say yes, no or a bit of both, with its words (family Choices). Lua 5.1. GPL-3.0. Written for the kit; the look is that of
-- the approved page of the looks; the comparison of the addons names no checkbox to start from.
--
-- The whole line is pressed, with the mouse or a key. The player's click turns `value`; from `indeterminate` it goes to yes. The addon hears it
-- with onChange, never for its own Set. With `error` as words, they are under the box. It is as wide as its anchors say, else as its content.
local _, ns = ...
-- This list may be in a folder of its own, with its own ns: it takes only the core of its version (ADR 0001, point 16).
if not (ns.Kit and ns.Kit.version == "1.1.0") then
	local found = not ns.Kit and "no core" or "the core of " .. tostring(ns.Kit.version or "an older kit")
	local function refuse() error("AzerothKit: this family is of 1.1.0 and this folder has " .. found
		.. " in ns.Kit. Set ns.Kit to the Kit of the core before its lists, with every external of the kit at one tag (ADR 0001, point 16)", 0) end
	ns.Kit = setmetatable({}, { __index = refuse, __newindex = refuse })
end
ns.Kit.Family("Choices", ns)
local Kit = ns.Kit
local D, Client, Registry, States, Theme = Kit.ThemeData, Kit.Client, Kit.Registry, Kit.States, Kit.Theme

local PAD, GAP = D.space.xs, D.space.sm
local HIDDEN = 120

local function layout(self)
	local kit = self.kit
	local options, label = kit.options, kit.label
	local measures = Theme.Size("checkbox", options.size)
	local room = (Registry.Room(self))
	kit.room = room
	local side, high = measures.height, measures.click
	local before = PAD + side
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
	local width = room or before + said + PAD
	if text ~= nil then
		local free = math.max(width - before - PAD, 1)
		if Client.IsSecret(text) or said > free then label:SetWidth(free) end
		Theme.SetText(label, text)
	end

	kit.head:SetHeight(high)
	States.Height(self, high)
	kit.box:SetSize(side, side)
	kit.box:ClearAllPoints()
	kit.box:SetPoint("LEFT", kit.head, "LEFT", PAD, 0)
	kit.edge:SetRound(side)
	label:ClearAllPoints()
	label:SetPoint("LEFT", kit.head, "LEFT", before, 0)

	local words = type(options.error) == "string" and options.error or nil
	local wide, tall = States.Under(self, words, high + D.space.xs, room)
	if not room then width = math.max(width, wide) end
	local height = tall > 0 and high + D.space.xs + tall or high
	self:SetHitRectInsets(0, 0, 0, height - high)
	Registry.Resize(self, width, height)
end

-- The box: an outline when it says no, full with its sign when it says yes or a bit of both.
local function paint(self)
	local kit = self.kit
	local flags = kit.flags
	local off = not States.CanClick(self)
	local faded = off and D.states.disabled.textOpacity or 1
	local sign = flags.indeterminate and D.states.indeterminate.icon or flags.on and "check" or nil
	kit.fill:SetShown(sign ~= nil)
	kit.mark:SetShown(sign ~= nil)
	if sign then
		Theme.Icon(kit.mark, sign, Theme.Size("checkbox", kit.options.size).icon)
		Theme.Tint(kit.fill, off and "text-1" or "control-active", faded)
		Theme.Tint(kit.mark, "surface-1")
	end
	local line, pixels, opacity = "outline", D.line.edge, 1
	if flags.error then
		line, pixels = D.states.error.line, D.states.error.lineWidth
	elseif off then
		line, opacity = "text-1", faded
	elseif flags.hover then
		line = "text-2"
	end
	kit.edge:SetPixels(pixels)
	kit.edge:SetShown(flags.error or not sign)
	Theme.Tint(kit.edge, line, opacity)
end

Registry.Add({
	name = "Checkbox", family = "Choices", kind = "Button",
	variants = { { id = "with-text", text = "text-1" } },
	sizes = { "sm", "md" },
	states = { "on", "indeterminate", "error" },
	behaviours = { "pressable", "focusable", "tooltip" },
	still = true,
	-- the row says nothing of these: the box does
	look = { on = { fill = false, text = false }, indeterminate = { fill = false, text = false }, disabled = { fill = false },
		error = { line = false } },
	options = {
		text = { kind = "text" },
		value = { kind = "flag", usual = false },
		onChange = { kind = "call" },
		onClick = false,   -- it turns by itself, and tells onChange
	},
}, {}, {
	build = function(self)
		local kit = self.kit
		kit.head = self:CreateTexture(nil, "BACKGROUND")
		kit.head:SetPoint("TOPLEFT")
		kit.head:SetPoint("TOPRIGHT")
		States.Box(self, "checkbox", Theme.Size("checkbox", "md").click, kit.head)

		kit.box = CreateFrame("Frame", nil, self)
		kit.fill = kit.box:CreateTexture(nil, "ARTWORK")
		kit.fill:SetAllPoints()
		Theme.Shape(kit.fill, "fill", "checkbox", Theme.Size("checkbox", "md").height)
		kit.edge = Theme.Edge(kit.box, "checkbox", "outline", D.line.edge, Theme.Size("checkbox", "md").height)
		kit.mark = kit.box:CreateTexture(nil, "OVERLAY")
		kit.mark:SetPoint("CENTER")

		kit.label = self:CreateFontString(nil, "ARTWORK")
		kit.label:SetWordWrap(false)
		kit.label:SetMaxLines(1)
		kit.parts.texts = { kit.label }
	end,
	fill = function(self, options, changed)
		local kit = self.kit
		kit.flags.on = options.value or nil
		if changed.size or changed.variant then Theme.Font(kit.label, "body-medium", options.size) end
		layout(self)
	end,
	paint = paint,
	look = layout,
	click = function(self)
		local options = self.kit.options
		if options.indeterminate then
			self:Set({ indeterminate = false, value = true })
		else
			self:Set("value", not options.value)
		end
		if options.onChange then options.onChange(self, options.value) end
	end,
	scripts = {
		OnSizeChanged = function(self)
			if Registry.Room(self) ~= self.kit.room then layout(self) end
		end,
	},
	clear = function(self)
		Theme.SetText(self.kit.label, nil)
		States.Under(self, nil)
		self:SetHitRectInsets(0, 0, 0, 0)
	end,
})
