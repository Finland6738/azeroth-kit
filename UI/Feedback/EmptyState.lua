-- Component: what is shown where there is nothing to show (family Feedback): an icon, a title, a text and what to do. Lua 5.1. GPL-3.0. Written for the
-- kit, from the empty state of the tables of Azeroth Accord (UI/Widgets/DataTable.lua: an icon, the words, an action), same owner, GPL-3.0.
-- The look is that of the approved page of the looks.
--
--   Kit.Widgets.EmptyState(page, { variant = "empty", title = L["NO_ORDERS"], text = L["NO_ORDERS_HINT"], actions = { { text = L["NEW"],
--     onClick = new } } })
--
-- Each variant has its icon (empty, error, offline, no-permission); `icon` gives another. With `loading` the icon is a spinner and the
-- buttons answer to nothing. A button calls `onClick(button, "LeftButton")`; its variant is "secondary" when the action says none. As wide
-- as its anchors, else 280. An empty state that is released releases its buttons and its spinner.
local _, ns = ...
local Kit = ns.Kit
local D, Client, Registry, Theme, Widgets = Kit.ThemeData, Kit.Client, Kit.Registry, Kit.Theme, Kit.Widgets

local PAD, GAP = D.space.xl, D.space.md
local ICON = D.space.xxl * 1.5
local WIDTH = 280

local ICONS = { empty = "inbox", error = "error", offline = "power_settings_new", ["no-permission"] = "lock" }

local function press(button)
	local action = button.kit.action
	if action and action.onClick then action.onClick(button, "LeftButton") end
end

local function releaseButtons(self)
	local kit = self.kit
	for _, button in ipairs(kit.buttons or {}) do
		button.kit.action = nil
		button:Release()
	end
	kit.buttons = nil
end

local function setButtons(self, options)
	releaseButtons(self)
	local kit = self.kit
	kit.buttons = {}
	for i, action in ipairs(options.actions or {}) do
		local button = Widgets.Button(self, { text = action.text, variant = action.variant or "secondary", onClick = press,
			disabled = options.loading, form = options.form })
		button.kit.action = action
		kit.buttons[i] = button
	end
end

local function write(self, fontString, words, width, y)
	fontString:SetShown(words ~= nil)
	if words == nil then
		Theme.SetText(fontString, nil)
		return y
	end
	fontString:SetWidth(width)
	Theme.SetText(fontString, words)
	fontString:ClearAllPoints()
	fontString:SetPoint("TOP", self, "TOP", 0, -y)
	return y + math.ceil(Client.Plain(fontString:GetStringHeight(), 14)) + GAP
end

local function layout(self)
	local kit = self.kit
	local options = kit.options
	local room = (Registry.Room(self))
	kit.room = room
	local width = room or WIDTH
	local inner = math.max(width - 2 * PAD, 1)

	local loading = kit.flags.loading
	kit.icon:SetShown(not loading)
	if loading then
		if not kit.spinner then kit.spinner = Widgets.Spinner(self, {}) end
		kit.spinner:ClearAllPoints()
		kit.spinner:SetPoint("CENTER", self, "TOP", 0, -(PAD + ICON / 2))
	elseif kit.spinner then
		kit.spinner:Release()
		kit.spinner = nil
	end
	Theme.Icon(kit.icon, options.icon or ICONS[kit.variant.id], ICON)
	Theme.Tint(kit.icon, kit.variant.id == "error" and "danger" or "text-3")
	kit.icon:ClearAllPoints()
	kit.icon:SetPoint("TOP", self, "TOP", 0, -PAD)

	local y = PAD + ICON + GAP
	y = write(self, kit.title, options.title, inner, y)
	y = write(self, kit.text, options.text, inner, y)
	y = write(self, kit.note, options.note, inner, y)

	local total, high = 0, 0
	for i, button in ipairs(kit.buttons or {}) do
		local w, h = Registry.Size(button)
		total, high = total + w + (i > 1 and GAP or 0), math.max(high, h)
	end
	local at = math.max((width - total) / 2, 0)
	for _, button in ipairs(kit.buttons or {}) do
		local w = Registry.Size(button)
		button:ClearAllPoints()
		button:SetPoint("TOPLEFT", self, "TOPLEFT", at, -y)
		at = at + w + GAP
	end
	if high > 0 then y = y + high + GAP end
	Registry.Resize(self, width, y - GAP + PAD)
end

Registry.Add({
	name = "EmptyState", family = "Feedback",
	variants = { { id = "empty" }, { id = "error" }, { id = "offline" }, { id = "no-permission" } },
	states = { "loading" },
	options = {
		icon = { kind = "icon" },
		title = { kind = "text" },
		text = { kind = "text" },
		note = { kind = "text" },
		actions = { kind = "list" },
		form = { kind = "form" },
	},
}, {}, {
	build = function(self)
		local kit = self.kit
		kit.icon = self:CreateTexture(nil, "ARTWORK")
		kit.title, kit.text, kit.note = self:CreateFontString(nil, "ARTWORK"), self:CreateFontString(nil, "ARTWORK"), self:CreateFontString(nil, "ARTWORK")
		for _, one in ipairs({ kit.title, kit.text, kit.note }) do
			one:SetWordWrap(true)
			one:SetJustifyH("CENTER")
			one:SetJustifyV("TOP")
		end
		Theme.Font(kit.title, "title-medium")
		Theme.Font(kit.text, "body-medium")
		Theme.Font(kit.note, "body-small")
		Theme.Text(kit.title, "text-1")
		Theme.Text(kit.text, "text-2")
		Theme.Text(kit.note, "text-3")
	end,
	fill = function(self, options, changed)
		if changed.actions or changed.form then setButtons(self, options) end
		if changed.loading then
			for _, button in ipairs(self.kit.buttons or {}) do button:Set("disabled", options.loading) end
		end
		layout(self)
	end,
	look = layout,
	scripts = {
		OnSizeChanged = function(self)
			if Registry.Room(self) ~= self.kit.room then layout(self) end
		end,
	},
	clear = function(self)
		local kit = self.kit
		releaseButtons(self)
		if kit.spinner then
			kit.spinner:Release()
			kit.spinner = nil
		end
		Theme.SetText(kit.title, nil)
		Theme.SetText(kit.text, nil)
		Theme.SetText(kit.note, nil)
	end,
})
