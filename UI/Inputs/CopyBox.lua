-- Component: a text the player copies with Ctrl+C: a link, a code, a long report (family Inputs). Lua 5.1. GPL-3.0. Written for the kit on
-- UI/Field.lua, from the copy box of Azeroth Accord (UI/CopyBox.lua: all of it chosen as soon as the player is in it, what is typed put
-- back at once); same owner, GPL-3.0. The look is that of the approved page of the looks.
--
--   Kit.Widgets.CopyBox(parent, { value = link, text = L["How to copy it"] })
--   Kit.Widgets.CopyBox(parent, { variant = "text", value = report, height = 200 })
--
-- The variant "one-line" is a box with a button beside it; "text" a box of many lines with a button under it. The button, and a click in the
-- box, choose the whole text: the client copies it with Ctrl+C. Nothing typed stays. `text` is what stands over the box. The button says
-- the texts of the addon KIT_COPY (in its tooltip) and KIT_COPY_ALL (of many lines); without them, its icon alone.
--
-- It is as wide as `width` says or its anchors, else DEFAULT; the variant "text" as high as `height` or its anchors, else TALL.
local _, ns = ...
local Kit = ns.Kit
local D, Field, Registry, Settings, Theme, Widgets = Kit.ThemeData, Kit.Field, Kit.Registry, Kit.Settings, Kit.Theme, Kit.Widgets

local DEFAULT, TALL = 260, 160
local GAP, UNDER = D.space.sm, D.space.xs

-- The whole text chosen, for Ctrl+C.
local function choose(self)
	local field = self.kit.field
	Field.Focus(field)
	field.kit.edit:HighlightText()
end

local function clicked(button) choose(button:GetParent()) end

local function release(self)
	local kit = self.kit
	if kit.field then kit.field:Release() end
	if kit.button then kit.button:Release() end
	kit.field, kit.button, kit.shape = nil, nil, nil
end

-- The box and the button of the variant, made when there are none, and the button again when the addon's words for it appear or go.
local function parts(self, many)
	local kit = self.kit
	local words = many and Settings.Text("KIT_COPY_ALL") or nil
	local shape = (many and "text" or "line") .. (words and " words" or "")
	if kit.shape == shape then return words end
	release(self)
	kit.shape = shape
	if many then
		kit.field = Widgets.TextArea(self, { readonly = true })
	else
		kit.field = Widgets.TextBox(self, { readonly = true })
	end
	kit.field.kit.whole = true
	if words then
		kit.button = Widgets.Button(self, { variant = "secondary", icon = "content_copy", text = words, onClick = clicked })
	else
		kit.button = Widgets.IconButton(self, { variant = "filled", icon = "content_copy", onClick = clicked })
	end
	return words
end

local function layout(self)
	local kit = self.kit
	if kit.busy then return end
	kit.busy = true
	local options = kit.options
	local many = kit.variant.id == "text"
	local words = parts(self, many)
	local field, button, label = kit.field, kit.button, kit.label
	local wide, tall = Registry.Room(self)
	kit.roomWidth, kit.roomHeight = wide, tall
	local width = options.width or wide or DEFAULT
	local height = options.height or tall

	local above = 0
	label:SetShown(options.text ~= nil)
	Theme.Font(label, "label-medium", options.size)
	Theme.Text(label, "text-2")
	label:SetWidth(width)
	Theme.SetText(label, options.text)
	if options.text ~= nil then
		local _, size = label:GetFont()
		above = math.ceil(Kit.Client.Plain(label:GetStringHeight(), size)) + UNDER
	end

	field:Set({ value = options.value or "", size = options.size })
	button:Set({ size = options.size })
	if not words then button:Set("tooltip", Settings.Text("KIT_COPY")) end
	field:Set("form", options.form)
	button:Set("form", options.form)

	field:ClearAllPoints()
	button:ClearAllPoints()
	field:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -above)
	local total
	if many then
		local high = height and height - above - button:GetHeight() - GAP or TALL
		field:Set({ width = width, height = math.max(high, 1) })
		button:SetPoint("TOPRIGHT", self, "TOPLEFT", width, -above - field:GetHeight() - GAP)
		total = above + field:GetHeight() + GAP + button:GetHeight()
	else
		field:Set("width", math.max(width - button:GetWidth() - GAP, 1))
		button:SetPoint("TOPRIGHT", self, "TOPLEFT", width, -above)
		total = above + math.max(field:GetHeight(), button:GetHeight())
	end
	Registry.Resize(self, width, height or total)
	kit.busy = nil
end

Registry.Add({
	name = "CopyBox", family = "Inputs",
	variants = { { id = "one-line" }, { id = "text" } },
	sizes = { "md" },
	options = {
		width = { kind = "number", least = 0 },
		height = { kind = "number", least = 0 },
		value = { kind = "text" },
		text = { kind = "text" },
		form = { kind = "form" },
	},
}, {}, {
	build = function(self)
		local kit = self.kit
		kit.label = self:CreateFontString(nil, "ARTWORK")
		kit.label:SetPoint("TOPLEFT")
		kit.label:SetJustifyH("LEFT")
		kit.label:SetWordWrap(true)
	end,
	fill = layout,
	look = layout,
	scripts = {
		OnSizeChanged = function(self)
			local width, height = Registry.Room(self)
			if width ~= self.kit.roomWidth or height ~= self.kit.roomHeight then layout(self) end
		end,
	},
	clear = function(self)
		local kit = self.kit
		kit.busy = true
		release(self)
		Theme.SetText(kit.label, nil)
		kit.busy = nil
	end,
})
