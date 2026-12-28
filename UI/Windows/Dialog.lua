-- Component: a dialog (family Windows): a message, a confirmation, a question with a field, or one that leaves the window under it in use. Lua 5.1.
-- GPL-3.0. Written for the kit on UI/Windows/Overlay.lua and Sheet.lua, from the dialog of Azeroth Accord (UI/Widgets/Core.lua: one Escape for
-- one layer, Tab inside, the keyboard on Cancel when it is dangerous) and of Azeroth Unspoken (UI/Widgets/Controls.lua: the Enter that opened
-- it does not answer it, it goes when its window is closed), and the one without backdrop of Azeroth Threatwarden; same owner, GPL-3.0. The look
-- is that of the approved page of the looks.
--
--   local ask = Kit.Widgets.Dialog(window, { variant = "confirmation", title = L["LEAVE"], text = L["LEAVE_HINT"], open = true,
--     actions = { { text = L["CANCEL"], variant = "outline" }, { text = L["LEAVE"], variant = "danger", onClick = leave } } })
--
-- Its window is the parent it is made on. `open`:
--   true          it is over the window, in the middle of what is seen of it, over the dialogs opened before it. With the backdrop (not in
--                 `without-backdrop`, or with `backdrop = false`) what is under takes neither the mouse nor the wheel
--   false         closed: nothing is seen
--   not said      it lies in the page where it is put, as a part of it
--
-- A button calls `onClick(button, "LeftButton")` of its action, then the dialog closes, unless that gave false. `closable = true` adds a cross;
-- `closable = false` leaves only the buttons: Escape does nothing to it. With the backdrop it does nothing under it either; without, it closes
-- what is under it. Closed by the player (a button, the cross,
-- Escape, its window closed), `open` is false and `onClose(dialog)` is told; never after a Set. A release closes it and says nothing. Hidden
-- with the whole interface, it stays.
--
-- The keyboard goes into it when it opens, out of a fight: to the first field, else to the first button that is not `danger` when one is,
-- else to the one of the variant "primary". Space and Enter do nothing for 0.4 seconds, so that the key that opened it does not answer it.
-- Enter in a field presses the "primary" one. Tab stays in it; when it goes, the keyboard is back where it was. In a fight it takes no key:
-- the mouse works, and Escape closes it as the game does (docs/adr/0007-escape-and-the-keyboard.md). It stays open when a fight starts.
-- Higher than what is seen of the window, its text and things scroll, and its title and buttons stay in sight. `movable`: the player drags it.
local _, ns = ...
local Kit = ns.Kit
local D, Client, Drag, Motion, Overlay, Place = Kit.ThemeData, Kit.Client, Kit.Drag, Kit.Motion, Kit.Overlay, Kit.Place
local Registry, Sheet, States, Theme = Kit.Registry, Kit.Sheet, Kit.States, Kit.Theme

local GAP, MARGIN = D.space.lg, D.space.lg
local WIDEST = 560
local GUARD = 0.4

local function backdropOf(self)
	local backdrop = self.kit.options.backdrop
	if backdrop == nil then return self.kit.variant.id ~= "without-backdrop" end
	return backdrop
end

-- --- the place -------------------------------------------------------------------------------------------------------------------

-- The box in the middle of what is seen of the window, moved by what the player dragged it, and never out of the screen.
local function place(self, wide, high, x, y)
	local kit = self.kit
	local box = kit.box
	local dx, dy = kit.dx or 0, kit.dy or 0
	local function put()
		box:ClearAllPoints()
		if x then
			box:SetPoint("CENTER", kit.layer, "BOTTOMLEFT", x + dx, y + dy)
		else
			box:SetPoint("CENTER", kit.layer, "CENTER", dx, dy)
		end
	end
	put()
	if dx == 0 and dy == 0 then return end
	local scale = box:GetEffectiveScale()
	local at = Place.Of(box, scale)
	if not at then return end
	local screenWide, screenHigh = Place.Screen(scale)
	local across = at.left < 0 and -at.left or at.right > screenWide and screenWide - at.right or 0
	local down = at.bottom < 0 and -at.bottom or at.top > screenHigh and screenHigh - at.top or 0
	if across == 0 and down == 0 then return end
	dx, dy = dx + across, dy + down
	kit.dx, kit.dy = dx, dy
	put()
end

local function layout(self)
	local kit = self.kit
	local options, box = kit.options, kit.box
	if kit.busy or kit.released or options.open == false then return end
	kit.busy = true
	local over = options.open == true
	local measures = Theme.Size("dialog", options.size)
	local pad = measures.padding
	local room = (Registry.Room(self))
	kit.room = room

	local wide, high, x, y
	if over then wide, high, x, y = Overlay.Room(self:GetParent()) end
	local width = options.width or not over and room
	if not width then width = math.min(math.max(measures.width, Sheet.Natural(box) + 2 * pad), WIDEST) end
	if over then width = math.min(width, math.max(wide - 2 * MARGIN, 1)) end
	local most = over and math.max(high - 2 * MARGIN, 1) or nil
	local fixed = options.height and most and math.min(options.height, most) or options.height
	local height = Sheet.Lay(box, width, pad, GAP, most, fixed)
	box:SetSize(width, height)
	if over then
		place(self, wide, high, x, y)
	else
		box:ClearAllPoints()
		box:SetPoint("TOPLEFT", self, "TOPLEFT")
		Registry.Resize(self, width, height)
	end
	kit.busy = nil
end

-- --- opened and closed -------------------------------------------------------------------------------------------------------

-- The button of that variant.
local function ofVariant(self, variant)
	for _, button in ipairs(self.kit.box.kitSheet.buttons) do
		if button:Get("variant") == variant then return button end
	end
end

local function target(self)
	local part = self.kit.box.kitSheet
	for _, field in ipairs(part.fields) do
		if field.kit.edit then return field.kit.edit end
	end
	if ofVariant(self, "danger") then
		for _, button in ipairs(part.buttons) do
			if button:Get("variant") ~= "danger" then return button end
		end
	end
	return ofVariant(self, "primary") or part.buttons[1] or part.cross
end

-- What is in it is hidden from the screen, and the keyboard goes back.
local function away(self, gone)
	local kit = self.kit
	Drag.Stop(kit.box)
	Overlay.Close(kit.layer, gone)
	Motion.Finish(kit.box)
	kit.dx, kit.dy, kit.held = nil, nil, nil
end

local function closed(self)
	away(self)
	self.kit.box:Hide()
	Registry.Resize(self, 1, 1)
end

-- The player closes it.
local function close(self)
	local options = self.kit.options
	if options.open ~= true then return end
	options.open = false
	closed(self)
	if options.onClose then options.onClose(self) end
end

local function open(self)
	local kit = self.kit
	local box = kit.box
	box:SetParent(kit.layer)
	box:EnableMouse(true)
	box:EnableMouseWheel(true)
	local fresh = Overlay.Open(kit.layer, backdropOf(self), kit.options.closable)
	box:Show()
	layout(self)
	if not fresh then return end
	Motion.Rise(box)
	kit.held = GetTime() + GUARD
	local part = box.kitSheet
	for _, button in ipairs(part.buttons) do button.kit.heldUntil = kit.held end
	if part.cross then part.cross.kit.heldUntil = kit.held end
	Overlay.Keyboard(kit.layer, target(self), true)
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
	box:EnableMouse(false)   -- a part of the page: the page scrolls and is pressed as around it
	box:EnableMouseWheel(false)
	box:Show()
	layout(self)
end

-- --- the player ------------------------------------------------------------------------------------------------------------------

local function press(self, action, button)
	local options = self.kit.options
	local stay
	if action.onClick then stay = action.onClick(button, "LeftButton") == false end
	if self.kit.released or self.kit.options ~= options or stay then return end
	close(self)
end

local HOOKS = {
	action = press,
	cross = close,
}

local LAYER = {
	escape = function(self)
		if self.kit.options.closable == false then return end
		close(self)
	end,
	gone = function(self)
		if self.kit.released then return end
		if self:IsShown() then return close(self) end   -- its window was closed
		self.kit.options.open = false                  -- the addon hid it
		closed(self)
	end,
	confirm = function(self)
		local kit = self.kit
		if kit.held and GetTime() < kit.held then return end
		local button = ofVariant(self, "primary")
		if button and States.CanClick(button) then press(self, button.kit.action, button) end
	end,
	resized = layout,
}

local function drag(box)
	local self = box.kitOwner
	local kit = self.kit
	local x, y = Client.CursorX(box), Client.CursorY(box)
	kit.dx, kit.dy = (kit.dx or 0) + x - kit.atX, (kit.dy or 0) + y - kit.atY
	kit.atX, kit.atY = x, y
	layout(self)
end

local function grab(box, button)
	local self = box.kitOwner
	local kit = self.kit
	if button ~= "LeftButton" or not kit.options.movable or kit.options.open ~= true then return end
	kit.atX, kit.atY = Client.CursorX(box), Client.CursorY(box)
	Drag.Start(box, drag)
end

local function drop(box) Drag.Stop(box) end

Registry.Add({
	name = "Dialog", family = "Windows",
	variants = { { id = "message" }, { id = "confirmation" }, { id = "question-with-text" }, { id = "without-backdrop" } },
	sizes = { "sm", "md" },
	options = {
		title = { kind = "text" },
		text = { kind = "text" },
		actions = { kind = "list" },
		children = { kind = "children" },
		open = { kind = "flag" },
		closable = { kind = "flag" },
		backdrop = { kind = "flag" },
		movable = { kind = "flag", usual = false },
		width = { kind = "number", least = 0 },
		height = { kind = "number", least = 0 },
		onClose = { kind = "call" },
	},
}, {}, {
	build = function(self)
		local kit = self.kit
		kit.layer = Overlay.New(self, LAYER)
		kit.box = Sheet.New(self, "dialog", "surface-3", HOOKS)
		kit.box.kitOwner = self
		kit.box:SetScript("OnMouseDown", grab)
		kit.box:SetScript("OnMouseUp", drop)
	end,
	fill = function(self, options, changed)
		local kit = self.kit
		kit.busy = true
		Sheet.Fill(kit.box, options, changed, kit.layer.kitLayer.form, "flow")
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
		kit.busy, kit.room = nil, nil
	end,
})
