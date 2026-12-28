-- Component: a warning or a word inside the page, that stays while it is needed (family Feedback). Lua 5.1. GPL-3.0. Written for the kit; the look is
-- that of the approved page of the looks: a bar in the colour of its tone, the icon of the tone, the words, its buttons and a cross.
--
--   Kit.Widgets.Alert(page, { variant = "danger", text = L["NO_DATA"], actions = { { text = L["RETRY"], onClick = retry } } })
--
-- It does not go away by itself. The cross (not with `closable = false`) hides it and calls `onClose`; a button of `actions` calls its
-- `onClick(button, "LeftButton")` and leaves it, the addon hides it. Its buttons are of the variant "text" when the action says none. As
-- wide as its anchors, else as its words up to the width of a toast; where there is no room beside them, the buttons go under the words.
-- A notice that is released releases its buttons.
local _, ns = ...
local Kit = ns.Kit
local D, Client, Registry, Theme, Widgets = Kit.ThemeData, Kit.Client, Kit.Registry, Kit.Theme, Kit.Widgets

local PAD_X, PAD_Y, GAP, TIGHT = D.space.md, D.space.sm, D.space.md, D.space.xs
local NARROW = 120   -- the buttons go under words that would have less than this beside them, and need it
local HIDDEN = 120

local TONES = {
	info = { icon = "info", token = "accent-text" }, success = { icon = "check_circle", token = "success" },
	warning = { icon = "warning", token = "warning" }, danger = { icon = "error", token = "danger" },
}

local function close(self)
	local options = self.kit.options
	self:Hide()
	if options.onClose then options.onClose(self) end
end

local function clickCross(button) close(button:GetParent()) end

local function press(button)
	local action = button.kit.action
	if action and action.onClick then action.onClick(button, "LeftButton") end
end

-- --- the buttons --------------------------------------------------------------------------------------------------------------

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
		local button = Widgets.Button(self, { text = action.text, variant = action.variant or "text", size = "sm", onClick = press,
			form = options.form })
		button.kit.action = action
		kit.buttons[i] = button
	end
end

local function setCross(self, options)
	local kit = self.kit
	if kit.cross then
		kit.cross:Release()
		kit.cross = nil
	end
	if options.closable then
		kit.cross = Widgets.IconButton(self, { icon = "close", variant = "close", size = "sm", onClick = clickCross, form = options.form })
	end
end

-- --- drawn --------------------------------------------------------------------------------------------------------------------

-- How wide a text is on one line.
local function wide(fontString, words)
	if words == nil then return 0 end
	fontString:SetWordWrap(false)
	fontString:SetWidth(0)
	Theme.SetText(fontString, words)
	if Client.IsSecret(words) then return HIDDEN end
	return math.ceil(Client.Plain(fontString:GetStringWidth(), HIDDEN))
end

local function write(self, fontString, words, width, x, y)
	fontString:SetShown(words ~= nil)
	if words == nil then
		Theme.SetText(fontString, nil)
		return 0
	end
	fontString:SetWordWrap(true)
	fontString:SetWidth(width)
	Theme.SetText(fontString, words)
	fontString:ClearAllPoints()
	fontString:SetPoint("TOPLEFT", self, "TOPLEFT", x, -y)
	return math.ceil(Client.Plain(fontString:GetStringHeight(), 14))
end

local function layout(self)
	local kit = self.kit
	local options = kit.options
	local tone = TONES[kit.variant.id]
	local icon = Theme.Size("iconButton").icon
	local room = (Registry.Room(self))
	kit.room = room

	local buttons, tall = 0, 0
	for i, button in ipairs(kit.buttons or {}) do
		local w, h = Registry.Size(button)
		buttons, tall = buttons + w + (i > 1 and GAP or 0), math.max(tall, h)
	end
	local side, high = 0, 0
	if kit.cross then side, high = Registry.Size(kit.cross) end

	local x = PAD_X + icon + GAP
	local after = (kit.cross and GAP + side or 0) + PAD_X
	local beside = buttons > 0 and GAP + buttons or 0
	local words = math.max(wide(kit.title, options.title), wide(kit.text, options.text))
	local width = room or math.min(x + words + beside + after, D.measures.toastWidth)
	local below = buttons > 0 and width - x - beside - after < math.min(words, NARROW)
	if below then beside = 0 end
	local free = math.max(width - x - beside - after, 1)

	local said = write(self, kit.title, options.title, free, x, PAD_Y)
	said = said + (said > 0 and TIGHT or 0)
	said = said + write(self, kit.text, options.text, free, x, PAD_Y + said)
	local content = math.max(said, icon, below and 0 or tall, high)
	local height = content + (below and buttons > 0 and TIGHT + tall or 0) + 2 * PAD_Y

	kit.bar:SetWidth(TIGHT)
	Theme.Fill(kit.bar, tone.token)
	Theme.Icon(kit.icon, tone.icon, icon, true)
	Theme.Tint(kit.icon, tone.token)
	kit.icon:ClearAllPoints()
	kit.icon:SetPoint("LEFT", self, "TOPLEFT", PAD_X, -(PAD_Y + content / 2))
	if kit.cross then
		kit.cross:ClearAllPoints()
		kit.cross:SetPoint("RIGHT", self, "TOPRIGHT", -PAD_X + TIGHT, -(PAD_Y + content / 2))
	end
	local at = below and x or width - after - buttons
	for _, button in ipairs(kit.buttons or {}) do
		local w, h = Registry.Size(button)
		button:ClearAllPoints()
		button:SetPoint("TOPLEFT", self, "TOPLEFT", at, -(below and PAD_Y + content + TIGHT or PAD_Y + (content - h) / 2))
		at = at + w + GAP
	end
	Registry.Resize(self, width, height)
end

Registry.Add({
	name = "Alert", family = "Feedback",
	variants = { { id = "info" }, { id = "success" }, { id = "warning" }, { id = "danger" } },
	options = {
		text = { kind = "text", needed = true },
		title = { kind = "text" },
		actions = { kind = "list" },
		closable = { kind = "flag", usual = true },
		onClose = { kind = "call" },
		form = { kind = "form" },
	},
}, {}, {
	build = function(self)
		local kit = self.kit
		self:EnableMouse(true)
		kit.ground = self:CreateTexture(nil, "BACKGROUND")
		kit.ground:SetAllPoints()
		Theme.Fill(kit.ground, "surface-2")
		Theme.Edge(self, "bar", "border")
		kit.bar = self:CreateTexture(nil, "ARTWORK")
		kit.bar:SetPoint("TOPLEFT")
		kit.bar:SetPoint("BOTTOMLEFT")
		kit.icon = self:CreateTexture(nil, "ARTWORK")
		kit.title, kit.text = self:CreateFontString(nil, "ARTWORK"), self:CreateFontString(nil, "ARTWORK")
		for _, one in ipairs({ kit.title, kit.text }) do
			one:SetJustifyH("LEFT")
			one:SetJustifyV("TOP")
			Theme.Text(one, "text-1")
		end
		Theme.Font(kit.title, "title-small")
		Theme.Font(kit.text, "body-medium")
	end,
	fill = function(self, options, changed)
		if changed.actions or changed.form then setButtons(self, options) end
		if changed.closable or changed.form then setCross(self, options) end
		layout(self)
	end,
	look = layout,
	scripts = {
		OnSizeChanged = function(self)
			if Registry.Room(self) ~= self.kit.room then layout(self) end
		end,
	},
	clear = function(self)
		releaseButtons(self)
		if self.kit.cross then
			self.kit.cross:Release()
			self.kit.cross = nil
		end
		Theme.SetText(self.kit.title, nil)
		Theme.SetText(self.kit.text, nil)
	end,
})
