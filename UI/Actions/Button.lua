-- Component: a button (family Actions). Lua 5.1. GPL-3.0. Written for the kit, from the buttons of Azeroth Accord (UI/Widgets/Core.lua: the
-- paddings, the minimum width, a fixed width that grows for a longer label, UI-11) and Azeroth Unspoken (UI/Widgets.lua: the text that is cut,
-- never wider than its anchors); same owner, GPL-3.0. Its two clicks (`confirm`) are a behaviour (Behaviours.lua).
--
-- It is as large as its label, at least `minWidth` (64, or 32 in `sm`), and never narrower than `width`: a longer label makes it wider. Held by
-- its anchors from two sides it is as wide as they say, and the label is cut. While it waits (`loading`) a ring takes the place of the icon, or
-- of the words, and the width does not change. When it asks for the second click it is drawn as `danger` with the words of `confirm`, and it
-- only grows: it does not move from under the pointer. With `menu` it has an arrow after the words, and a click opens the menu under it, after
-- `onClick` was told (Popup.lua).
-- With `fontSize` its words have a size of their own, and it is as much higher as they are larger.
local _, ns = ...
-- This list may be in a folder of its own, with its own ns: it takes only the core of its version (ADR 0001, point 16).
if not (ns.Kit and ns.Kit.version == "1.0.0") then
	local found = not ns.Kit and "no core" or "the core of " .. tostring(ns.Kit.version or "an older kit")
	local function refuse() error("AzerothKit: this family is of 1.0.0 and this folder has " .. found
		.. " in ns.Kit. Set ns.Kit to the Kit of the core before its lists, with every external of the kit at one tag (ADR 0001, point 16)", 0) end
	ns.Kit = setmetatable({}, { __index = refuse, __newindex = refuse })
end
ns.Kit.Family("Actions", ns)
local Kit = ns.Kit
local Client, Motion, Registry, States, Theme, Widgets = Kit.Client, Kit.Motion, Kit.Registry, Kit.States, Kit.Theme, Kit.Widgets

local HIDDEN = 120                -- as wide as a label the game hides
local LEAST = { sm = 32 }         -- the least width in points, unless `minWidth` or `width` say: 64 in the other sizes
local OTHERWISE = 64

-- The face that asks for the second click: that of `danger`, also over a chosen button, whose state `on` would else win.
local ASKS = { fill = "danger", text = "on-danger", look = { on = { fill = "danger", text = "on-danger" } } }

local Button = {}

-- How wide the words are: nothing for those the game hides.
local function wide(label, words)
	if Client.IsSecret(words) then return end
	Theme.SetText(label, words)
	label:SetWidth(0)
	return math.ceil(Client.Plain(label:GetStringWidth(), HIDDEN))
end

local function layout(self)
	local kit = self.kit
	local options, label, icon = kit.options, kit.label, kit.icon
	local measures = Theme.Size("control", options.size)
	-- the face it has at rest says the paddings also when it is armed
	local variant = kit.component.byId[options.variant]
	local lead = (options.icon or variant.flat) and measures.paddingIcon or measures.padding
	local trail = (kit.menu or variant.flat) and measures.paddingIcon or measures.padding
	local tail = kit.menu and measures.gap + measures.icon or 0
	local room = (Registry.Room(self))
	kit.room = room

	local words = options.text
	local said = wide(label, words)
	if kit.armed then
		words = options.confirm
		local asked = wide(label, words)
		said = said and asked and math.max(said, asked) or said or asked
	end
	local side = options.icon and measures.icon + (words ~= nil and measures.gap or 0) or 0
	local natural = lead + side + (said or HIDDEN) + tail + trail
	local width = room or math.max(natural, options.width or options.minWidth or LEAST[options.size] or OTHERWISE, options.minWidth or 0)
	if not said then width = room or options.width or math.max(natural, options.minWidth or 0) end

	-- the words that do not fit are cut, and so are those nobody can measure
	local free = math.max(width - lead - side - tail - trail, 1)
	Theme.SetText(label, "")
	label:SetWidth(0)
	if Client.IsSecret(words) or (said or 0) > free then label:SetWidth(free) end
	Theme.SetText(label, words)
	label:ClearAllPoints()
	label:SetPoint("CENTER", self, "CENTER", (side + lead - tail - trail) / 2, 0)

	local loading = options.loading
	label:SetShown(not (loading and not options.icon))
	icon:SetShown(options.icon ~= nil and not loading)
	if options.icon then
		Theme.Icon(icon, options.icon, measures.icon)
		icon:ClearAllPoints()
		if words == nil then
			icon:SetPoint("CENTER", self, "CENTER")
		else
			icon:SetPoint("RIGHT", label, "LEFT", -measures.gap, 0)
		end
	end
	if kit.arrow then kit.arrow:SetShown(kit.menu ~= nil and label:IsShown()) end
	if kit.menu then
		Theme.Icon(kit.arrow, "expand_more", measures.icon)
		kit.arrow:ClearAllPoints()
		kit.arrow:SetPoint("LEFT", label, "RIGHT", measures.gap, 0)
	end
	if kit.spinner then
		kit.spinner:ClearAllPoints()
		kit.spinner:SetPoint("CENTER", options.icon and icon or self, "CENTER")
	end
	local height = measures.height
	if options.fontSize and words ~= nil then height = Theme.Grown(label, measures.font, options.size, height) end
	States.Height(self, height)
	Registry.Resize(self, width, height)
end

Registry.Add({
	name = "Button", family = "Actions", kind = "Button",
	variants = {
		{ id = "secondary", fill = "secondary-container", text = "on-secondary-container" },
		{ id = "primary", fill = "accent", text = "on-accent", look = { hover = { fill = "accent-hover", layer = 0 } } },
		{ id = "outline", line = "outline", text = "text-1" },
		{ id = "text", text = "accent-text", flat = true },
		{ id = "danger", fill = "danger", text = "on-danger" },
	},
	sizes = { "sm", "md", "lg" },
	states = { "loading" },
	behaviours = { "pressable", "focusable", "selectable", "confirm", "opensMenu", "tooltip" },
	chosenAs = "on",
	look = { on = { noLine = true } },
	widthIsLeast = true,
	options = {
		text = { kind = "text", needed = true },
		icon = { kind = "icon" },
		width = { kind = "number", least = 0 },
		minWidth = { kind = "number", least = 0 },
		fontSize = { kind = "number", least = 0 },
	},
}, Button, {
	build = function(self)
		local kit = self.kit
		States.Box(self, "button", Theme.Size("control", "md").height)
		kit.label, kit.icon = self:CreateFontString(nil, "ARTWORK"), self:CreateTexture(nil, "ARTWORK")
		kit.label:SetWordWrap(false)
		kit.label:SetMaxLines(1)
		kit.parts.texts, kit.parts.icons = { kit.label }, { kit.icon }
	end,
	fill = function(self, options, changed)
		local kit = self.kit
		if changed.size or changed.variant or changed.fontSize then
			Theme.Font(kit.label, Theme.Size("control", options.size).font, options.fontSize or options.size)
		end
		if options.loading and not kit.spinner then
			kit.spinner = Widgets.Spinner(self, { size = "sm" })
		elseif not options.loading and kit.spinner then
			kit.spinner:Release()
			kit.spinner = nil
		end
		if kit.menu and not kit.arrow then
			kit.arrow = self:CreateTexture(nil, "ARTWORK")
			kit.parts.icons[2] = kit.arrow
		end
		if kit.armed then kit.variant = ASKS end
		layout(self)
	end,
	armed = function(self)
		local kit = self.kit
		kit.variant = kit.armed and ASKS or kit.component.byId[kit.options.variant]
		layout(self)
	end,
	paint = function(self)
		local spinner = self.kit.spinner
		if spinner then spinner:Set("token", (States.Pick(self, "text"))) end
		local arrow = self.kit.arrow
		if arrow then Motion.Rotate(arrow, self.kit.opened and math.pi or 0) end
	end,
	look = layout,
	scripts = {
		OnSizeChanged = function(self)
			if Registry.Room(self) ~= self.kit.room then layout(self) end
		end,
	},
	clear = function(self)
		local kit = self.kit
		if kit.spinner then kit.spinner:Release() end
		kit.spinner = nil
		Theme.SetText(kit.label, nil)
		if kit.arrow then
			Motion.Rotate(kit.arrow, 0)
			Motion.Finish(kit.arrow)
		end
	end,
})
