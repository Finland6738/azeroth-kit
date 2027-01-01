-- Component: a choice in a list that opens, one or more than one, with a search when it asks for it (family Choices). Lua 5.1. GPL-3.0.
-- Written for the kit on UI/Popup.lua, from the select of Azeroth Unspoken (UI/Widgets/Fields.lua: the list is as wide as the box or as its
-- longest words, `disabled` closes it) and of Azeroth Accord (UI/Widgets/Controls.lua: the list opens on the chosen one, and stays open when
-- the choices are given again, issue 556); same owner, GPL-3.0. The look is that of the approved page of the looks.
--
-- In it is what is chosen: the words of one, "3 chosen" of more, with the words of the addon (KIT_CHOSEN; without them, the names). An id
-- that is not among the choices is written as it is, weaker: something was chosen and is no longer there. It stays in the value until the
-- player takes another; with `multiple`, also when he turns one of the others. With nothing chosen, `placeholder`.
--
-- With `multiple`, or in the variant `more-than-one`, the value is a list of ids and the menu stays open. With `search`, or in the variant
-- `with-search`, a field over the choices filters them. The player's choice goes to onChange, never a Set; `open` too can be set, and then
-- onOpen and onClose are not told. The words of `error` are under the box, and what is under the box is not pressed.
local _, ns = ...
local Kit = ns.Kit
local D, Client, Motion, Options, Popup = Kit.ThemeData, Kit.Client, Kit.Motion, Kit.Options, Kit.Popup
local Registry, Settings, States, Theme, Widgets = Kit.Registry, Kit.Settings, Kit.States, Kit.Theme, Kit.Widgets

local DEFAULT = 200   -- as wide as a text box

local function several(self) return self.kit.options.multiple or self.kit.variant.id == "more-than-one" end

-- The ids that are chosen, in a list: one at most when only one can be.
local function ids(self)
	local value = self.kit.options.value
	if value == nil then return {} end
	if type(value) ~= "table" then return { value } end
	return several(self) and value or { value[1] }
end

-- --- what is written in it --------------------------------------------------------------------------------------------------

local function nameOf(self, id)
	local choice = self.kit.byId[id]
	if choice and choice.text ~= nil then return choice.text, "text-1" end
	return tostring(id), "text-2"
end

-- The words, and their colour.
local function words(self)
	local chosen = ids(self)
	if #chosen == 0 then return self.kit.options.placeholder, "text-3" end
	if #chosen == 1 then return nameOf(self, chosen[1]) end
	local text = Settings.Text("KIT_CHOSEN")
	if text then return (text:gsub("%%d", #chosen)), "text-1" end
	local names = {}
	for i, id in ipairs(chosen) do
		names[i] = nameOf(self, id)
		if Client.IsSecret(names[i]) then return tostring(#chosen), "text-1" end   -- a name the game hides is not put with others
	end
	return table.concat(names, ", "), "text-1"
end

local function layout(self)
	local kit = self.kit
	local options = kit.options
	local measures = Theme.Size("control", options.size)
	local high, pad, icon = measures.height, measures.paddingIcon, measures.icon
	Theme.Font(kit.label, "body-medium", options.fontSize or options.size)
	if options.fontSize then high = Theme.Grown(kit.label, "body-medium", options.size, high) end
	kit.room = (Registry.Room(self))
	local width = options.width or kit.room or DEFAULT
	kit.wide = width
	kit.box:SetSize(width, high)
	Theme.Icon(kit.arrow, "expand_more", icon)
	kit.arrow:ClearAllPoints()
	kit.arrow:SetPoint("RIGHT", kit.box, "RIGHT", -pad, 0)
	local text, token = words(self)
	kit.token = token
	kit.label:SetWidth(math.max(width - 2 * pad - measures.gap - icon, 1))
	Theme.SetText(kit.label, text)
	kit.label:ClearAllPoints()
	kit.label:SetPoint("LEFT", kit.box, "LEFT", pad, 0)

	local said = type(options.error) == "string" and options.error or nil
	local _, under = States.Under(self, said, high + D.space.xs, width)
	local height = under > 0 and high + D.space.xs + under or high
	self:SetHitRectInsets(0, 0, 0, height - high)
	States.Height(self, high)
	Registry.Resize(self, width, height)
end

-- --- the menu ---------------------------------------------------------------------------------------------------------------

-- The value once the player took `id`: with more than one, in the order of the choices, then those that are not among them.
local function after(self, id)
	if not several(self) then return id end
	local kit, was, out = self.kit, {}, {}
	for _, one in ipairs(ids(self)) do was[one] = true end
	was[id] = not was[id] or nil
	for _, choice in ipairs(kit.choices) do
		if was[choice.id] then out[#out + 1] = choice.id end
	end
	for _, one in ipairs(ids(self)) do
		if was[one] and not kit.byId[one] then out[#out + 1] = one end
	end
	return out
end

local function take(self, choice)
	local options = self.kit.options
	if not several(self) and ids(self)[1] == choice.id then return end
	local value = after(self, choice.id)
	self:Set("value", value)
	if options.onChange then options.onChange(self, value) end
end

local function turned(self, on)
	self.kit.options.open = on
	States.Draw(self)
end

local function closed(self)
	local onClose = self.kit.options.onClose
	if onClose then onClose(self) end
end

local function content(self)
	local kit = self.kit
	local options, chosen = kit.options, {}
	for _, id in ipairs(ids(self)) do chosen[id] = true end
	return { choices = kit.choices, chosen = chosen, size = options.size, ticks = several(self), visibleRows = options.visibleRows,
		least = kit.wide, field = (options.search or kit.variant.id == "with-search") and Widgets.TextBox or nil, at = kit.box, area = kit.box,
		pick = take, turned = turned, closed = closed }
end

local function click(self)
	if Popup.Of(self) then return Popup.Shut(self, true) end
	local options = self.kit.options
	if Popup.Show(self, content(self)) and options.onOpen then options.onOpen(self) end
end

local BOX = { fill = "surface-1", line = "outline" }
local function variant(id) return { id = id, fill = BOX.fill, line = BOX.line } end

Registry.Add({
	name = "Select", family = "Choices", kind = "Button",
	variants = { variant("one"), variant("more-than-one"), variant("with-search") },
	sizes = { "sm", "md" },
	states = { "error" },
	behaviours = { "pressable", "focusable", "tooltip" },
	look = { hover = { line = "text-2" }, pressed = { line = "text-1", layer = D.states.hover.layer } },
	still = true,
	options = {
		onClick = false,
		choices = { kind = "list", needed = true },
		value = { kind = "ids" },
		placeholder = { kind = "text" },
		multiple = { kind = "flag", usual = false },
		search = { kind = "flag", usual = false },
		open = { kind = "flag", usual = false },
		visibleRows = { kind = "number", least = 1 },
		width = { kind = "number", least = 0 },
		fontSize = { kind = "number", least = 0 },
		onChange = { kind = "call" },
		onOpen = { kind = "call" },
		onClose = { kind = "call" },
	},
}, {}, {
	build = function(self)
		local kit = self.kit
		kit.box = self:CreateTexture(nil, "BACKGROUND")   -- a place and not a picture: what is drawn is around it
		kit.box:SetPoint("TOPLEFT")
		States.Box(self, "select", Theme.Size("control", "md").height, kit.box)
		kit.label, kit.arrow = self:CreateFontString(nil, "ARTWORK"), self:CreateTexture(nil, "ARTWORK")
		kit.label:SetWordWrap(false)
		kit.label:SetMaxLines(1)
		kit.label:SetJustifyH("LEFT")
		kit.choices, kit.byId = {}, {}
	end,
	fill = function(self, options, changed)
		local kit = self.kit
		if changed.choices then
			options.choices = Options.Choices(options.choices, "Select")
			kit.choices, kit.byId = options.choices, {}
			for _, choice in ipairs(kit.choices) do kit.byId[choice.id] = choice end
		end
		if changed.value and type(options.value) == "table" then
			local copy = {}
			for i, id in ipairs(options.value) do copy[i] = id end
			options.value = copy
		end
		layout(self)
		if options.open and States.CanClick(self) then
			options.open = Popup.Show(self, content(self))   -- what is not on the screen, or has no choices, does not open
		else
			Popup.Shut(self)
			options.open = false
		end
	end,
	paint = function(self, options)
		local kit = self.kit
		local off = kit.flags.disabled
		local faded = off and D.states.disabled.textOpacity or 1
		Theme.Text(kit.label, off and "text-1" or kit.token, faded)
		Theme.Tint(kit.arrow, off and "text-1" or "text-2", faded)
		Motion.Rotate(kit.arrow, options.open and math.pi or 0)
		if options.open and not kit.flags.error then
			kit.parts.edge:SetPixels(D.line.chosen)
			Theme.Tint(kit.parts.edge, "control-active")
		end
	end,
	click = click,
	look = layout,
	scripts = {
		OnSizeChanged = function(self)
			if not self.kit.options.width and Registry.Room(self) ~= self.kit.room then layout(self) end
		end,
	},
	clear = function(self)
		local kit = self.kit
		Theme.SetText(kit.label, nil)
		States.Under(self, nil)
		kit.choices, kit.byId = {}, {}
		self:SetHitRectInsets(0, 0, 0, 0)
		Motion.Rotate(kit.arrow, 0)
		Motion.Finish(kit.arrow)
	end,
})
