-- Component: a list of things to do, or of orders to sort by (family Navigation). Lua 5.1. GPL-3.0. Written for the kit on UI/MenuPanel.lua and
-- UI/Popup.lua, which say what comes from the menus of Azeroth Unspoken, Azeroth Accord and Azeroth Threatwarden (same owner, GPL-3.0). The
-- look is that of the approved page of the looks.
--
-- For a button of the kit its option `menu` is enough. This is for the rest: a row, a frame of the addon, a right click.
--   local menu = Kit.Widgets.Menu(row, { variant = "from-right-click", open = false, choices = { { id = "edit", text = L["EDIT"], onClick = fn } } })
--   row:SetScript("OnMouseUp", function(_, button) if button == "RightButton" then menu:Set("open", true) end end)
-- When the button goes up, and not down: the press closes the menu that is open.
-- `open`:
--   true          it is over the page: `from-right-click` where the pointer is, the others beside `placement` ("bottom") of where the menu was put with
--                 SetPoint, or of its parent. It closes as Popup.lua says, and then `open` is false. What is not on the screen does not open
--   false         closed: nothing is seen
--   not said      it lies in the page where it is put, as a part of it
--
-- A choice tells by itself: `onClick(menu, id)` of the choice. `chosen = true` of a choice marks it with a check, or in `for-sorting` with an arrow
-- down, and up with `descending = false`. A choice with `disabled` says why in its `note`. `{ header = true, text = L["GROUP"] }` is a title
-- over the choices after it. `onClose` speaks when the player closed it. From a
-- button of the client, the click that closes it is that of the button: `menu:Set("open", not menu:Get("open"))`.
local _, ns = ...
-- This list may be in a folder of its own, with its own ns: it takes only the core of its version (ADR 0001, point 16).
if not (ns.Kit and ns.Kit.version == "1.2.0") then
	local found = not ns.Kit and "no core" or "the core of " .. tostring(ns.Kit.version or "an older kit")
	local function refuse() error("AzerothKit: this family is of 1.2.0 and this folder has " .. found
		.. " in ns.Kit. Set ns.Kit to the Kit of the core before its lists, with every external of the kit at one tag (ADR 0001, point 16)", 0) end
	ns.Kit = setmetatable({}, { __index = refuse, __newindex = refuse })
end
ns.Kit.Family("Navigation", ns)
local Kit = ns.Kit
local Behaviours, MenuPanel, Options, Popup = Kit.Behaviours, Kit.MenuPanel, Kit.Options, Kit.Popup
local Registry, States, Widgets = Kit.Registry, Kit.States, Kit.Widgets

local function hanger(self) return self:GetNumPoints() > 0 and self or self:GetParent() end

local function turned(self, on) self.kit.options.open = on end

local function closed(self)
	local onClose = self.kit.options.onClose
	if onClose then onClose(self) end
end

local function content(self)
	local kit = self.kit
	local options, id = kit.options, kit.variant.id
	return { choices = kit.choices, chosen = Popup.Chosen(kit.choices), size = options.size, sort = id == "for-sorting",
		visibleRows = options.visibleRows, width = options.width, disabled = not States.CanClick(self),
		field = options.search and Widgets.TextBox or nil, at = hanger, by = self:GetParent(), placement = options.placement,
		pointer = id == "from-right-click", pick = Popup.Tell, turned = turned, closed = closed }
end

-- --- in the page ------------------------------------------------------------------------------------------------------------

local function lay(self)
	local kit = self.kit
	local wide, high = kit.panel:Natural()
	kit.room = (Registry.Room(self))
	wide = kit.options.width or kit.room or wide
	kit.panel:Lay(wide, high)
	Registry.Resize(self, wide, high)
end

local HOOKS = {
	pick = function(panel, choice) Popup.Tell(panel:GetParent(), choice) end,
	resized = function(panel) lay(panel:GetParent()) end,
}

local function inPage(self, of, again)
	local kit = self.kit
	if not kit.panel then
		kit.panel = MenuPanel.New(self, HOOKS)
		kit.panel:SetPoint("TOPLEFT")
	end
	kit.panel:Show()
	kit.panel:Fill(of, again and kit.laid)
	lay(self)
	if not (again and kit.laid) then
		kit.panel:Seen()
		kit.ringed = nil
	end
	kit.laid = true
end

local function rest(self)
	local kit = self.kit
	if kit.panel then
		kit.panel:Rest()
		kit.panel:Hide()
	end
	kit.laid, kit.ringed = nil, nil
end

local KEYS = {}
for key, fn in pairs(MenuPanel.KEYS) do
	KEYS[key] = function(self)
		if self.kit.laid then fn(self.kit.panel) end
	end
end

Registry.Add({
	name = "Menu", family = "Navigation", kind = "Button",
	variants = { { id = "from-button" }, { id = "from-right-click" }, { id = "for-sorting" } },
	sizes = { "sm", "md" },
	behaviours = { "disableable", "focusable" },
	options = {
		choices = { kind = "list", needed = true },
		open = { kind = "flag" },
		search = { kind = "flag", usual = false },
		placement = { kind = "choice", values = { "left", "right", "top", "bottom" } },
		visibleRows = { kind = "number", least = 1 },
		width = { kind = "number", least = 0 },
		onClose = { kind = "call" },
	},
}, {}, {
	build = function(self)
		self:EnableMouse(false)   -- its rows are pressed
		self.kit.choices = {}
	end,
	fill = function(self, options, changed)
		local kit = self.kit
		if changed.choices then
			options.choices = Options.Choices(options.choices, "Menu", true)
			kit.choices = options.choices
		end
		local can, any = States.CanClick(self), false
		for _, choice in ipairs(kit.choices) do any = any or not (choice.header or choice.disabled) end
		-- the keyboard goes on it only where it lies in the page
		Behaviours.Enable(self, can and any and options.open == nil)
		if options.open == nil then
			Popup.Shut(self)
			options.open = nil   -- the shut menu said false
			return inPage(self, content(self), not changed.variant)
		end
		rest(self)
		Registry.Resize(self, 1, 1)
		if options.open and can then
			options.open = Popup.Show(self, content(self))
		else
			Popup.Shut(self)
			options.open = false
		end
	end,
	paint = function(self)
		local kit = self.kit
		local on = kit.laid and kit.flags.focus and States.CanClick(self) or nil
		if on == kit.ringed then return end
		kit.ringed = on
		if on then kit.panel:Begin() elseif kit.laid then kit.panel:End() end
	end,
	look = function(self)
		if self.kit.laid then inPage(self, content(self), true) end
	end,
	keys = KEYS,
	scripts = {
		OnSizeChanged = function(self)
			if self.kit.laid and Registry.Room(self) ~= self.kit.room then lay(self) end
		end,
	},
	clear = function(self)
		rest(self)
		self.kit.choices = {}
		Behaviours.Enable(self, true)
	end,
})
