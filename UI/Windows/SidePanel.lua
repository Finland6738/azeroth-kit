-- Component: a panel at the side of the window with the detail of one thing (family Windows). Lua 5.1. GPL-3.0. Written for the kit on
-- UI/Windows/Overlay.lua and Sheet.lua, from the side sheet of Azeroth Accord (UI/Widgets/Core.lua: a title, a cross, 400 at most) and of
-- Azeroth Unspoken (UI/Widgets/Controls.lua: it slides in from its side); same owner, GPL-3.0. The look is that of the approved page.
--
--   local detail = Kit.Widgets.SidePanel(window, { variant = "right", title = item.name, open = true, children = { note, field },
--     actions = { { text = L["REQUEST"], variant = "primary", onClick = ask } } })
--
-- Its window is the parent it is made on. `open`: true, it slides in over the window from its side (`side`, else the variant), as high as what
-- is seen of it; false, closed; not said, it lies in the page where it is put. With `veil` what is under it takes neither the mouse nor the
-- wheel; without it, the usual, the rest of the window is in use.
--
-- A button calls `onClick(button, "LeftButton")` of its action and leaves it open. The cross (not with `closable = false`) and Escape close
-- it: then `open` is false and `onClose(panel)` is told, as when its window is closed; never after a Set. With `closable = false` and no veil
-- Escape is for what is under it. The keyboard goes into it, out of a fight, when it has a veil or a key opened it, and is back where it was
-- when it goes. Higher than the window, its things scroll, and its title and buttons stay in sight. `width` is 260 when nobody says it, never
-- wider than what is seen of the window.
local _, ns = ...
local Kit = ns.Kit
local D, Keys, Motion, Overlay, Registry, Sheet = Kit.ThemeData, Kit.Keys, Kit.Motion, Kit.Overlay, Kit.Registry, Kit.Sheet

local PAD, GAP = D.space.lg, D.space.md
local WIDTH = math.floor(D.measures.panelWidth * .65)

local function sideOf(self) return self.kit.options.side == "left" and "left" or self.kit.options.side == "right" and "right" or self.kit.variant.id end

local function layout(self)
	local kit = self.kit
	local options, box = kit.options, kit.box
	if kit.busy or kit.released or options.open == false then return end
	kit.busy = true
	local room = (Registry.Room(self))
	kit.room = room
	if options.open then
		local wide, high, x, y = Overlay.Room(self:GetParent())
		local width = math.min(options.width or WIDTH, wide)
		Sheet.Lay(box, width, PAD, GAP, nil, high)
		box:SetSize(width, high)
		box:ClearAllPoints()
		local left = sideOf(self) == "left"
		if x then
			box:SetPoint("BOTTOMLEFT", kit.layer, "BOTTOMLEFT", left and x - wide / 2 or x + wide / 2 - width, y - high / 2)
		else
			box:SetPoint(left and "BOTTOMLEFT" or "BOTTOMRIGHT", kit.layer, left and "BOTTOMLEFT" or "BOTTOMRIGHT")
		end
	else
		local width = options.width or room or WIDTH
		local height = Sheet.Lay(box, width, PAD, GAP)
		box:SetSize(width, height)
		box:ClearAllPoints()
		box:SetPoint("TOPLEFT", self, "TOPLEFT")
		Registry.Resize(self, width, height)
	end
	kit.busy = nil
end

local function away(self, gone)
	Overlay.Close(self.kit.layer, gone)
	Motion.Finish(self.kit.box)
end

local function closed(self)
	away(self)
	self.kit.box:Hide()
	Registry.Resize(self, 1, 1)
end

local function close(self)
	local options = self.kit.options
	if options.open ~= true then return end
	options.open = false
	closed(self)
	if options.onClose then options.onClose(self) end
end

local function there() end   -- it is where it has to be already: the slide only draws the way

local function open(self)
	local kit = self.kit
	local box = kit.box
	local byKey = Keys.On()   -- asked before anything takes the keyboard away
	local veil = kit.options.veil and true or false
	box:SetParent(kit.layer)
	box:EnableMouse(true)
	box:EnableMouseWheel(true)
	kit.layer:SetClipsChildren(true)   -- it slides in from the edge of the window, not from outside it
	local fresh = Overlay.Open(kit.layer, veil, kit.options.closable)
	box:Show()
	layout(self)
	if not fresh then return end
	local width = box:GetWidth()
	Motion.Slide(box, sideOf(self) == "left" and width or -width, 0, there, "slow")
	local part = box.kitSheet
	local target = part.fields[1] and part.fields[1].kit.edit or part.buttons[1] or part.cross
	Overlay.Keyboard(kit.layer, target, veil or byKey)
end

local function show(self)
	local kit = self.kit
	local options, box = kit.options, kit.box
	if options.open == true then
		self:Show()   -- asked to be open: also one the addon had hidden
		return open(self)
	end
	if options.open == false then return closed(self) end
	away(self, true)
	box:SetParent(self)
	box:EnableMouse(false)
	box:EnableMouseWheel(false)
	box:Show()
	layout(self)
end

local HOOKS = {
	action = function(_, action, button)
		if action.onClick then action.onClick(button, "LeftButton") end
	end,
	cross = close,
}

local LAYER = {
	escape = function(self)
		if self.kit.options.closable == false then return end
		close(self)
	end,
	gone = function(self)
		if self.kit.released then return end
		if self:IsShown() then return close(self) end
		self.kit.options.open = false
		closed(self)
	end,
	confirm = function() end,
	resized = layout,
}

Registry.Add({
	name = "SidePanel", family = "Windows",
	variants = { { id = "right" }, { id = "left" } },
	options = {
		side = { kind = "choice", values = { "left", "right" } },
		title = { kind = "text" },
		actions = { kind = "list" },
		children = { kind = "children" },
		open = { kind = "flag" },
		closable = { kind = "flag", usual = true },
		veil = { kind = "flag", usual = false },
		width = { kind = "number", least = 0 },
		onClose = { kind = "call" },
	},
}, {}, {
	build = function(self)
		local kit = self.kit
		kit.layer = Overlay.New(self, LAYER)
		kit.box = Sheet.New(self, "panel", "surface-1", HOOKS)
	end,
	fill = function(self, options, changed)
		local kit = self.kit
		kit.busy = true
		Sheet.Fill(kit.box, options, changed, kit.layer.kitLayer.form, "column")
		kit.busy = nil
		show(self)
	end,
	look = layout,
	arrange = layout,
	drop = function(self, child)
		local part = self.kit.box.kitSheet
		if child == part.body then part.body = nil end
		if child == part.row then part.row = nil end
	end,
	scripts = {
		OnSizeChanged = function(self)
			if self.kit.options.open == nil and not self.kit.options.width and Registry.Room(self) ~= self.kit.room then layout(self) end
		end,
	},
	clear = function(self)
		local kit = self.kit
		kit.busy = true
		away(self)
		Sheet.Release(kit.box)
		kit.box:SetParent(self)
		kit.box:Hide()
		kit.layer:SetClipsChildren(false)
		kit.busy, kit.room = nil, nil
	end,
})
