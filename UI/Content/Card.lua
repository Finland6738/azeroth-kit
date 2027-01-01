-- Component: a card that groups things (family Content). Lua 5.1. GPL-3.0. Written for the kit, from the card of Azeroth Accord (16 of padding,
-- radius 12) and the title and icon of that of Azeroth Unspoken (UI/Widgets.lua); same owner, GPL-3.0.
--
-- In order: the title with its icon or its picture of the game, the note, the things in it (`children`, one under the other; what takes a width and
-- is not pressed fills the line) and the buttons (`actions`), at the end. `with-title` is drawn as `outlined`, for a card that says what it is
-- about. In `with-number` the title is a small label and the note comes after the things in it, where the addon puts the number.
--
-- It is pressed only when it has `onClick`: then it answers to the pointer and is a stop of Tab. Its buttons are in its `form` too, after it.
-- `width` is 220 when nobody says it. A card that is released releases the components in it. A picture the game hides is not shown: the client
-- does not take it.
local _, ns = ...
-- This list may be in a folder of its own, with its own ns: it takes only the core of its version (ADR 0001, point 16).
if not (ns.Kit and ns.Kit.version == "1.1.0") then
	local found = not ns.Kit and "no core" or "the core of " .. tostring(ns.Kit.version or "an older kit")
	local function refuse() error("AzerothKit: this family is of 1.1.0 and this folder has " .. found
		.. " in ns.Kit. Set ns.Kit to the Kit of the core before its lists, with every external of the kit at one tag (ADR 0001, point 16)", 0) end
	ns.Kit = setmetatable({}, { __index = refuse, __newindex = refuse })
end
ns.Kit.Family("Content", ns)
local Kit = ns.Kit
local D, Client, Options, Registry, States, Theme, Widgets = Kit.ThemeData, Kit.Client, Kit.Options, Kit.Registry, Kit.States, Kit.Theme, Kit.Widgets

local WIDTH = 220
local GAP = D.space.sm
local FADED = D.states.disabled.textOpacity

-- A text of the card, wrapped in `width`: how high it is.
local function place(self, text, words, y, x, width)
	text:ClearAllPoints()
	text:SetPoint("TOPLEFT", self, "TOPLEFT", x, -y)
	text:SetWidth(width)
	Theme.SetText(text, words)
	-- the words the game hides are not measured: they are given one line
	local height = not Client.IsSecret(words) and Client.Plain(text:GetStringHeight())
	return math.ceil(height or select(2, text:GetFont()))
end

local function layout(self)
	local kit = self.kit
	if kit.busy then return end
	kit.busy = true
	local options = kit.options
	local number = kit.variant.id == "with-number"
	local padding = Options.Space(options.padding)
	local wide, high = Registry.Room(self)
	kit.roomWidth, kit.roomHeight = wide, high
	local width = options.width or wide or WIDTH
	local inner = math.max(width - 2 * padding, 1)
	local y = padding

	local picture, icon = options.texture, options.icon
	if Client.IsSecret(picture) then picture = nil end   -- the client takes no hidden picture
	local points = Theme.Size("control", "md").icon
	local head = picture ~= nil or icon ~= nil or options.title ~= nil
	kit.picture:SetShown(picture ~= nil)
	kit.icon:SetShown(picture == nil and icon ~= nil)
	kit.title:SetShown(options.title ~= nil)
	if head then
		local x, tall = padding, 0
		if picture ~= nil or icon ~= nil then
			local shown = picture ~= nil and kit.picture or kit.icon
			if picture ~= nil then
				shown:SetTexture(picture)
				shown:SetSize(points, points)
			else
				Theme.Icon(shown, icon, points)
			end
			shown:ClearAllPoints()
			shown:SetPoint("TOPLEFT", self, "TOPLEFT", x, -y)
			x, tall = x + points + GAP, points
		end
		if options.title ~= nil then
			tall = math.max(tall, place(self, kit.title, options.title, y, x, math.max(width - x - padding, 1)))
		end
		y = y + tall + GAP
	end

	local function note()
		kit.note:SetShown(options.note ~= nil)
		if options.note ~= nil then y = y + place(self, kit.note, options.note, y, padding, inner) + GAP end
	end
	local function hang(part)
		if not part then return end
		part:Set("width", inner)
		part:ClearAllPoints()
		part:SetPoint("TOPLEFT", self, "TOPLEFT", padding, -y)
		y = y + select(2, Registry.Size(part)) + GAP
	end
	if number then
		hang(kit.body)
		note()
	else
		note()
		hang(kit.body)
	end
	hang(kit.row)

	if y > padding then y = y - GAP end
	Registry.Resize(self, width, options.height or high or y + padding)
	kit.busy = nil
end

local function release(self, key, keep)
	local part = self.kit[key]
	if not part then return end
	self.kit[key] = nil
	if keep then part:Set("children", {}) end   -- the addon's things are only taken out
	part:Release()
end

local function setChildren(self, options)
	local kit = self.kit
	local list = options.children
	if not (list and list[1]) then return release(self, "body", true) end
	list = Registry.Stretched(list)
	if kit.body then
		kit.body:Set("children", list)
	else
		kit.body = Widgets.Layout(self, { variant = "column", children = list })
		Registry.Hold(self, kit.body)
	end
end

-- The buttons are in the form of the card, after it. `again`: the card entered the form after them, so they enter it once more.
local function inForm(self, form, again)
	local kit = self.kit
	for _, button in ipairs(kit.row and kit.buttons or {}) do
		local had = button.kit.flags.focus
		if again then button:Set("form", nil) end
		button:Set("form", form)
		if had and form then form:Focus(button) end
	end
end

local function setActions(self, options)
	local kit = self.kit
	release(self, "row")
	local list = options.actions
	if not (list and list[1]) then return end
	kit.row = Widgets.Layout(self, { variant = "row", justify = "end", children = {} })
	Registry.Hold(self, kit.row)
	kit.buttons = {}
	for i, action in ipairs(list) do
		kit.buttons[i] = Widgets.Button(kit.row, { text = action.text, variant = action.variant, onClick = action.onClick,
			disabled = options.disabled, form = options.form })
		kit.row:Add(kit.buttons[i])
	end
end

Registry.Add({
	name = "Card", family = "Content", kind = "Button",
	variants = {
		{ id = "plain", fill = "surface-1" },
		{ id = "outlined", fill = "surface-1", line = "border" },
		{ id = "with-title", fill = "surface-1", line = "border" },
		{ id = "with-number", fill = "surface-1", line = "border" },
	},
	behaviours = { "pressable", "focusable", "selectable" },
	look = { disabled = { fill = false } },
	plainWithoutClick = true,
	options = {
		title = { kind = "text" },
		note = { kind = "text" },
		icon = { kind = "icon" },
		texture = { kind = "text" },
		actions = { kind = "list" },
		children = { kind = "children" },
		padding = { kind = "space", usual = "card" },
		width = { kind = "number", least = 0 },
		height = { kind = "number", least = 0 },
	},
}, {}, {
	build = function(self)
		local kit = self.kit
		States.Box(self, "card")
		kit.title, kit.note = self:CreateFontString(nil, "ARTWORK"), self:CreateFontString(nil, "ARTWORK")
		kit.icon, kit.picture = self:CreateTexture(nil, "ARTWORK"), self:CreateTexture(nil, "ARTWORK")
		for _, text in ipairs({ kit.title, kit.note }) do
			text:SetWordWrap(true)
			text:SetJustifyH("LEFT")
			text:SetJustifyV("TOP")
		end
	end,
	fill = function(self, options, changed)
		local kit = self.kit
		kit.busy = true
		if changed.variant then Theme.Font(kit.title, kit.variant.id == "with-number" and "label-medium" or "title-medium") end
		if changed.variant then Theme.Font(kit.note, "body-small") end
		if changed.children then setChildren(self, options) end
		local late = options.onClick ~= nil and not kit.pressed
		kit.pressed = options.onClick ~= nil
		if changed.actions then
			setActions(self, options)
		elseif changed.form or late then
			inForm(self, options.form, late)
		end
		if changed.disabled then
			for _, button in ipairs(kit.row and kit.buttons or {}) do button:Set("disabled", options.disabled) end
		end
		if changed.onClick then self:EnableMouse(options.onClick ~= nil) end
		kit.busy = nil
		layout(self)
	end,
	paint = function(self)
		local kit = self.kit
		local ink, state = States.Pick(self, "text")
		local opacity = state and D.states[state].textOpacity or 1
		Theme.Text(kit.title, ink or (kit.variant.id == "with-number" and "text-3" or "text-1"), opacity)
		Theme.Text(kit.note, ink or "text-2", opacity)
		Theme.Tint(kit.icon, ink or "accent-text", opacity)
		local faded = kit.flags.disabled and FADED or 1
		if kit.body then kit.body:SetAlpha(faded) end
		if kit.row then kit.row:SetAlpha(faded) end
		kit.picture:SetAlpha(faded)
	end,
	look = layout,
	arrange = layout,
	drop = function(self, child)
		local kit = self.kit
		if child == kit.body then kit.body = nil end
		if child == kit.row then kit.row = nil end
	end,
	scripts = {
		OnSizeChanged = function(self)
			local width, height = Registry.Room(self)
			if width ~= self.kit.roomWidth or height ~= self.kit.roomHeight then layout(self) end
		end,
	},
	clear = function(self)
		local kit = self.kit
		kit.busy = true
		release(self, "body")
		release(self, "row")
		kit.busy, kit.buttons, kit.pressed = nil, nil, nil
		Theme.SetText(kit.title, nil)
		Theme.SetText(kit.note, nil)
		self:EnableMouse(true)
	end,
})
