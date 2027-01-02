-- Component: a small label that says how something is, or how many (family Feedback). Lua 5.1. GPL-3.0. Written for the kit, from the badge of
-- Azeroth Accord (UI/Widgets/Core.lua: the opaque base under the tone, issue 495; the dot) and of Azeroth Unspoken (the sign before success, warning and
-- danger, so a colour is never alone); same owner, GPL-3.0.
--
-- A tone is its colour at 16 % over a solid surface-1, so it reads on any ground. `number` is solid, with 99+ above 99. `dot` is a dot with the
-- words beside it, and the dot alone without them. Held by its anchors from two sides it is as wide as they say, and the words are cut.
-- With `fontSize` its words have a size of their own, and it is as much higher as they are larger.
local _, ns = ...
-- This list may be in a folder of its own, with its own ns: it takes only the core of its version (ADR 0001, point 16).
if not (ns.Kit and ns.Kit.version == "1.2.0") then
	local found = not ns.Kit and "no core" or "the core of " .. tostring(ns.Kit.version or "an older kit")
	local function refuse() error("AzerothKit: this family is of 1.2.0 and this folder has " .. found
		.. " in ns.Kit. Set ns.Kit to the Kit of the core before its lists, with every external of the kit at one tag (ADR 0001, point 16)", 0) end
	ns.Kit = setmetatable({}, { __index = refuse, __newindex = refuse })
end
ns.Kit.Family("Feedback/Chip", ns)
local Kit = ns.Kit
local D, Client, Registry, Theme = Kit.ThemeData, Kit.Client, Kit.Registry, Kit.Theme

local HIDDEN, MOST = 40, 99
local GAP = D.space.xs

-- What is written: the count, or the words.
local function words(self)
	local options = self.kit.options
	local count = options.count
	if self.kit.variant.id == "number" then
		if count then return count > MOST and MOST .. "+" or tostring(math.floor(count)) end
		return options.text
	end
	if options.text ~= nil then return options.text end
	if count then return tostring(count) end
end

local function layout(self)
	local kit = self.kit
	local options, variant, label = kit.options, kit.variant, kit.label
	local measures = Theme.Size("badge", options.size)
	local height = measures.height
	local text = words(self)
	local dot, number = variant.id == "dot", variant.id == "number"
	local icon = not dot and (options.icon or variant.sign and D.signs[variant.sign])
	local room = (Registry.Room(self))
	kit.room = room
	if options.fontSize and text ~= nil then height = Theme.Grown(label, measures.font, options.size, height) end

	local pad = number and GAP or measures.padding
	local before = dot and measures.dot + (text ~= nil and GAP or 0) or (icon and measures.icon + (text ~= nil and GAP or 0) or 0)
	local said = 0
	label:SetShown(text ~= nil)
	Theme.SetText(label, "")
	label:SetWidth(0)
	if text ~= nil then
		if Client.IsSecret(text) then
			said = HIDDEN
		else
			Theme.SetText(label, text)
			said = math.ceil(Client.Plain(label:GetStringWidth(), HIDDEN))
		end
	end
	local side = dot and 0 or pad
	local width = side + before + said + side
	if number then width = math.max(width, height) end
	if dot and text == nil then height = measures.dot end
	if room then width = room end
	local free = math.max(width - 2 * side - before, 1)
	if text ~= nil then
		if Client.IsSecret(text) or said > free then label:SetWidth(free) end
		Theme.SetText(label, text)
	end

	kit.base:SetShown(not dot)
	kit.tone:SetShown(not dot)
	kit.dot:SetShown(dot)
	kit.icon:SetShown(icon and true or false)
	if not dot then
		Theme.Shape(kit.base, "fill", "badge", height)
		Theme.Shape(kit.tone, "fill", "badge", height)
	end
	if dot then
		kit.dot:SetSize(measures.dot, measures.dot)
		kit.dot:ClearAllPoints()
		kit.dot:SetPoint("LEFT")
	end
	label:ClearAllPoints()
	if dot then
		label:SetPoint("LEFT", before, 0)
	else
		label:SetPoint("CENTER", self, "CENTER", before / 2, 0)
	end
	if icon then
		Theme.Icon(kit.icon, icon, measures.icon, variant.sign and not options.icon or nil)
		kit.icon:ClearAllPoints()
		if text ~= nil then
			kit.icon:SetPoint("RIGHT", label, "LEFT", -GAP, 0)
		else
			kit.icon:SetPoint("CENTER", self, "CENTER")
		end
	end
	Registry.Resize(self, width, height)
end

Registry.Add({
	name = "Badge", family = "Feedback",
	variants = {
		{ id = "neutral", token = "text-2" },
		{ id = "accent", token = "accent-text" },
		{ id = "success", token = "success", sign = "success" },
		{ id = "warning", token = "warning", sign = "warning" },
		{ id = "danger", token = "danger", sign = "danger" },
		{ id = "number", token = "danger" },
		{ id = "dot", token = "success" },
	},
	sizes = { "sm", "md" },
	options = {
		text = { kind = "text" },
		icon = { kind = "icon" },
		count = { kind = "number", least = 0 },
		fontSize = { kind = "number", least = 0 },
	},
}, {}, {
	build = function(self)
		local kit = self.kit
		kit.base = self:CreateTexture(nil, "BACKGROUND")
		kit.tone = self:CreateTexture(nil, "BORDER")
		kit.dot = self:CreateTexture(nil, "ARTWORK")
		kit.icon = self:CreateTexture(nil, "ARTWORK")
		kit.label = self:CreateFontString(nil, "ARTWORK")
		kit.base:SetAllPoints()
		kit.tone:SetAllPoints()
		kit.label:SetWordWrap(false)
		kit.label:SetMaxLines(1)
		Theme.Shape(kit.dot, "circle")
	end,
	fill = function(self, options, changed)
		if changed.size or changed.variant or changed.fontSize then
			Theme.Font(self.kit.label, Theme.Size("badge", options.size).font, options.fontSize or options.size)
		end
		layout(self)
	end,
	paint = function(self)
		local kit = self.kit
		local variant = kit.variant
		local token = variant.token
		Theme.Tint(kit.base, "surface-1")
		if variant.id == "number" then
			Theme.Tint(kit.tone, token)
			Theme.Text(kit.label, "on-danger")
			Theme.Tint(kit.icon, "on-danger")
		else
			Theme.Tint(kit.tone, token, D.veils.badge)
			Theme.Text(kit.label, variant.id == "dot" and "text-2" or token)
			Theme.Tint(kit.icon, token)
		end
		Theme.Tint(kit.dot, token)
	end,
	look = layout,
	scripts = {
		OnSizeChanged = function(self)
			if Registry.Room(self) ~= self.kit.room then layout(self) end
		end,
	},
	clear = function(self) Theme.SetText(self.kit.label, nil) end,
})
