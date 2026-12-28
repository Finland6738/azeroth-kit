-- Component: a window (family Windows): the title bar, the ground, the corner that is pulled, and room for what the addon puts in it. Lua 5.1.
-- GPL-3.0. Written for the kit on UI/Windows/Stand.lua (where it is) and Order.lua (what is over what), from the windows of Azeroth Accord
-- (UI/Window.lua) and Azeroth Unspoken (UI/MainWindow.lua: brought back when the screen changes, also while it is closed); same owner, GPL-3.0. The
-- look is that of the approved page of the looks.
--
--   local window = Kit.Widgets.Window(UIParent, { id = "main", title = L["TITLE"], minWidth = 480, minHeight = 320, onClose = closed })
--   local pages = Kit.Widgets.Navigation(window:Content(), { choices = PAGES, width = 200, form = window:Form(), onChange = show })
--   pages:SetPoint("TOPLEFT")     pages:SetPoint("BOTTOMLEFT")
--   local ask = Kit.Widgets.Dialog(window, { title = L["LEAVE"], open = true, actions = ... })
--
--   window:Content()    the frame for the things of the addon, inside the margins; what goes out of the window is cut. `children` are put there
--                       by the window, in a column that scrolls when it is higher: use one of the two
--   window:Above()      as large as Content() and over what is in it, for a Message or a Notice that lies on the page for a while
--   window:TitleBar()   for buttons of its own: window:TitleBar():Add(button)
--   window:Form()       the order of Tab, the `form` of the things in it. Those of `children` are in it by themselves, the cross is always its last
--   window:Open()   window:Close()   window:IsOpen()      as Show, Hide and IsShown of the client, for a window that may hold something
--                       protected: see "In a fight". Open on an open one brings it over the others. No `onClose` is told
-- A Dialog and a SidePanel are made on the window itself, not on its content: they cover it with its title bar.
--
-- On UIParent it is a real window, open as soon as it is made. On anything else it lies in the page where it is put, and none of what follows is
-- true for it. It takes the place kept as "window.<id>" (KitSettings.get), or the middle of the screen: nobody gives it a point. It is moved by
-- its title bar (`movable`), pulled from its corner (`resizable`) down to `minWidth` and `minHeight`, neither when it is `locked`, and it is never
-- out of the screen. At the end of a move or of a pull its place is kept, and `onResize(window, width, height)` is told of a new size; one that is
-- broken off (hidden, released, locked, a fight) puts the window back. On a screen where it does not fit it is shown smaller, or at a smaller
-- scale, and what is kept stays as it was. The same `id` for two windows gives them one place.
--
-- The cross and Escape close it, not with `closable = false`; then `onClose(window)` is told. Escape closes first what is open on it. A press on
-- it, or on what is open on it, brings it over the other windows of the kit, those of other addons too.
--
-- In a fight an ordinary window does all of this. The client refuses to move, size, show and hide one with something protected in it (a secure
-- button) or anchored to it. Then a move is broken off when the fight starts, none begins, and the rest waits for its end: Open, Close, the
-- cross and Escape, a release, and what a Set or a change of the screen would move. Its texts change at once. Show and Hide of the client are
-- refused as ever: for such a window use Open and Close.
local _, ns = ...
local Kit = ns.Kit
local D, Client, Drag, Keys, Motion = Kit.ThemeData, Kit.Client, Kit.Drag, Kit.Keys, Kit.Motion
local Order, Registry, Scroll, Settings, Sheet = Kit.Order, Kit.Registry, Kit.Scroll, Kit.Settings, Kit.Sheet
local Stand, Theme, Widgets = Kit.Stand, Kit.Theme, Kit.Widgets

local IN_PAGE = { full = 320, compact = 220 }   -- how wide it is in a page, when nobody says it
local CORNER = 24            -- what is pulled, larger than its icon
local OVER = 60              -- the corner over what is in the window, under what opens on it
local RING = D.states.focus.ringGap + D.states.focus.ringWidth

local Window = {}

local function compact(self) return self.kit.variant.id == "compact" end

local function sizeOf(self)
	local options = self.kit.options
	return rawget(options, "size") or compact(self) and "sm" or options.size
end

-- --- laid out ---------------------------------------------------------------------------------------------------------------

-- The column of `children`, in the whole content and as much around it as the ring of the keyboard needs.
local function column(self, width, height, pad)
	local part = self.kit.part
	if not part then return end
	local body, pane = part.body, part.pane
	pane.frame:SetShown(body ~= nil)
	if not body then return end
	body:Set("width", width)
	local high = select(2, Registry.Size(body))
	local lane = high > height + 0.5
	if lane then
		body:Set("width", math.max(width - Scroll.LANE, 1))
		high = select(2, Registry.Size(body))
	end
	-- the bar ends over the icon of the corner
	local sign = lane and self.kit.corner:IsShown() and Theme.Size("badge", sizeOf(self)).icon + D.space.xs + RING - pad or 0
	pane:Place(-RING, -RING, width + 2 * RING, height + 2 * RING - math.max(sign, 0), lane)
	pane:Length(high + 2 * RING)
	body:ClearAllPoints()
	body:SetPoint("TOPLEFT", pane.content, "TOPLEFT", RING, -RING)
end

local function dress(self)
	local kit = self.kit
	local shape = compact(self) and "compactWindow" or "window"
	if kit.shape ~= shape then
		kit.shape = shape
		Theme.Shape(kit.ground, "fill", shape)
		kit.edge:SetKind(shape)
	end
	local pulled = kit.pulled
	kit.edge:SetPixels(pulled and D.line.chosen or Theme.Frame("lineWidth"))
	Theme.Tint(kit.edge, pulled and "control-active" or Theme.Frame("line"))
	Theme.Tint(kit.sign, pulled and "control-active" or "text-3")
	local radius = Theme.Radius(shape)
	kit.light:SetShown(Theme.Frame("highlight") and true or false)
	kit.light:ClearAllPoints()
	kit.light:SetPoint("TOPLEFT", radius, -Client.Pixel(self))
	kit.light:SetPoint("TOPRIGHT", -radius, -Client.Pixel(self))
end

local function layout(self, measured)
	local kit = self.kit
	if kit.busy or kit.released then return end
	if Client.Locked(self) then return Client.AfterFight(self, layout) end
	kit.busy = true
	local options, size = kit.options, sizeOf(self)
	local pad = Theme.Size("window", size).padding
	local width, height
	if kit.real then
		width, height = Stand.Put(self, measured)
	else
		local wide, high = Registry.Room(self)
		kit.room = wide
		width, height = options.width or wide or IN_PAGE[kit.variant.id], options.height or high
	end
	local top = select(2, Registry.Size(kit.bar))
	kit.body:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -top)
	kit.content:SetPoint("TOPLEFT", pad, -pad)
	kit.content:SetPoint("BOTTOMRIGHT", -pad, pad)
	kit.above:SetPoint("TOPLEFT", pad, -top - pad)
	kit.above:SetPoint("BOTTOMRIGHT", -pad, pad)
	local inner = math.max(width - 2 * pad, 1)
	if not height then   -- in a page: as high as what is in it
		local body = kit.part and kit.part.body
		if body then body:Set("width", inner) end
		height = top + 2 * pad + (body and select(2, Registry.Size(body)) or 0)
	end
	if not kit.real then Registry.Resize(self, width, height) end
	if kit.bar.kit.wide ~= width then
		kit.bar.kit.wide = width
		kit.bar:Arrange()
	end
	column(self, inner, math.max(height - top - 2 * pad, 1), pad)
	Theme.Icon(kit.sign, "south_east", Theme.Size("badge", size).icon)
	dress(self)
	kit.busy = nil
end

-- --- opened and closed ------------------------------------------------------------------------------------------------------

local close

local function escape(self) return self.kit.options.closable and close end

local function opened(self)
	local kit = self.kit
	if not kit.real or kit.open or kit.released then return end
	kit.open = true
	Keys.Opened(self, escape(self))
	Order.In(self)
	if not Client.Locked(self) then Motion.Rise(self) end
	Motion.Update(self)
end

-- Not when the player hides the whole interface: it is open all the same.
local function hidden(self)
	local kit = self.kit
	Stand.Break(self)
	Motion.Update(self)
	if not kit.open or self:IsShown() then return end
	kit.open = nil
	Order.Out(self)
	Motion.Finish(self)
end

-- What waited for the end of the fight.
local function settle(self)
	local kit = self.kit
	local wish = kit.wish
	kit.wish = nil
	if not wish or kit.released then return end
	if wish == "open" then return self:Show() end
	self:Hide()
	local options = kit.options
	if wish == "told" and options.onClose then options.onClose(self) end
end

-- It is closed as far as the keyboard knows; the client lets it go at the end of the fight.
local function closeLater(self, wish)
	self.kit.wish = wish
	Keys.Closed(self)
	Client.AfterFight(self, settle)
end

-- The player closes it.
close = function(self)
	local kit = self.kit
	if not kit.open then return end
	if Client.Locked(self) then return closeLater(self, "told") end
	local options = kit.options
	self:Hide()
	if kit.options == options and options.onClose then options.onClose(self) end
end

local function cross(button) close(button:GetParent().kitWindow) end

function Window:Open()
	if Registry.Gone(self) then return end
	local kit = self.kit
	if Client.Locked(self) then
		if not self:IsShown() then
			kit.wish = "open"
			Client.AfterFight(self, settle)
		elseif kit.wish then
			kit.wish = nil
			Keys.Opened(self, escape(self))
		end
	elseif self:IsShown() then
		if kit.real then Order.Front(self) end
	else
		self:Show()
	end
end

function Window:Close()
	if Registry.Gone(self) then return end
	local kit = self.kit
	if not Client.Locked(self) then
		self:Hide()
	elseif self:IsShown() then
		closeLater(self, "closed")
	else
		kit.wish = nil
	end
end

-- Whether it is open, or will be when the fight ends.
function Window:IsOpen()
	local wish = self.kit.wish
	if wish then return wish == "open" end
	return self:IsShown()
end

function Window:Content() return self.kit.content end
function Window:Above() return self.kit.above end
function Window:TitleBar() return self.kit.bar end
function Window:Form() return self.kit.form end

-- --- what happens around it -------------------------------------------------------------------------------------------------

local function onScreen(self)
	if not self.kit.real or self.kit.released then return end
	Stand.Break(self)
	layout(self)
end

-- The client forbids nothing yet: the last moment to put it back.
local function onFight(self)
	if self.kit.going and Client.Protected(self) then Stand.Break(self) end
end

-- --- the component ----------------------------------------------------------------------------------------------------------

-- What moves nothing that could be protected: done at once, in a fight too.
local function words(self, options, changed)
	local kit = self.kit
	if not kit.bar then
		kit.bar = Widgets.TitleBar(self, { variant = options.variant })
		kit.bar:SetPoint("TOPLEFT")
		kit.bar.kitWindow, kit.bar.kit.grab, kit.bar.kit.let = self, Stand.Grab, Drag.Stop
		Registry.Hold(self, kit.bar)
	end
	kit.bar:Set("size", sizeOf(self))
	Registry.Pass(options, kit.bar, "variant", "title", "note", "icon")
	if not options.closable and kit.cross then
		kit.cross:Release()
		kit.cross = nil
	elseif options.closable then
		if not kit.cross then
			kit.cross = Widgets.IconButton(kit.bar, { icon = "close", variant = "close", onClick = cross, form = kit.form })
			kit.form:Last(kit.cross)
			kit.bar:Add(kit.cross, { last = true })
		end
		kit.cross:Set("size", sizeOf(self))
	end
	if changed.closable then Keys.Closes(self, escape(self)) end
	if kit.going and (options.locked or not options[kit.pulled and "resizable" or "movable"]) then Stand.Break(self) end
	kit.corner:SetShown(options.resizable and not options.locked)
end

-- The rest, which waits when something protected is in it.
local function rest(self)
	local kit = self.kit
	if kit.released or not kit.late then return end
	if Client.Locked(self) then return Client.AfterFight(self, rest) end
	local changed, options = kit.late, kit.options
	kit.late = nil
	kit.busy = true
	-- a size the addon gives now takes the place of the one the player pulled
	if changed.id then
		Stand.Read(self)
	else
		if changed.width then kit.own.width = nil end
		if changed.height then kit.own.height = nil end
	end
	if changed.children and (options.children or kit.part) then
		kit.part = kit.part or { owner = self, pane = Scroll.New(kit.content), fields = {} }
		Sheet.Children(kit.part, options.children, kit.form)
	end
	kit.busy = nil
	layout(self)
end

local WAIT = { "id", "width", "height", "children" }

Registry.Add({
	name = "Window", family = "Windows",
	variants = { { id = "full" }, { id = "compact" } },
	sizes = { "sm", "md" },
	options = {
		width = { kind = "number", least = 1 },
		height = { kind = "number", least = 1 },
		title = { kind = "text" },
		note = { kind = "text" },
		icon = { kind = "icon" },
		children = { kind = "children" },
		closable = { kind = "flag", usual = true },
		movable = { kind = "flag", usual = true },
		resizable = { kind = "flag", usual = true },
		locked = { kind = "flag", usual = false },
		minWidth = { kind = "number", least = 1 },
		minHeight = { kind = "number", least = 1 },
		id = { kind = "id" },
		onClose = { kind = "call" },
		onResize = { kind = "call" },
	},
}, Window, {
	build = function(self)
		local kit = self.kit
		kit.own, kit.layout = {}, layout
		kit.form = Keys.Form(self)
		Theme.Shadow(self)
		kit.ground = self:CreateTexture(nil, "BACKGROUND")
		kit.ground:SetAllPoints()
		Theme.Tint(kit.ground, "surface-1")
		kit.light = self:CreateTexture(nil, "ARTWORK")
		Theme.Line(kit.light)
		Theme.Fill(kit.light, "highlight")
		kit.edge = Theme.Edge(self, "window", "border")
		-- from edge to edge: the ring of what stands at the margin is not cut. Nothing hangs on the title bar, which moves in a fight
		kit.body = CreateFrame("Frame", nil, self)
		kit.body:SetPoint("BOTTOMRIGHT")
		kit.body:SetClipsChildren(true)
		kit.content = CreateFrame("Frame", nil, kit.body)
		kit.above = CreateFrame("Frame", nil, self)   -- hung on the window as the content is, not on it: that may be protected
		kit.corner = CreateFrame("Frame", nil, self)
		kit.corner:SetSize(CORNER, CORNER)
		kit.corner:SetPoint("BOTTOMRIGHT")
		kit.corner.kitWindow = self
		kit.corner:SetScript("OnMouseDown", Stand.Pull)
		kit.corner:SetScript("OnMouseUp", Drag.Stop)
		kit.sign = kit.corner:CreateTexture(nil, "ARTWORK")
		kit.sign:SetPoint("BOTTOMRIGHT", -D.space.xs, D.space.xs)
		Client.Listen("PLAYER_REGEN_DISABLED", self, onFight)
		Client.Listen("UI_SCALE_CHANGED", self, onScreen)
		Client.Listen("DISPLAY_SIZE_CHANGED", self, onScreen)
	end,
	fill = function(self, options, changed)
		local kit = self.kit
		local new = kit.real == nil
		if new then
			kit.real = self:GetParent() == UIParent
			kit.ranked = kit.real
			self:EnableMouse(kit.real)       -- a press on it is not one on the world behind it
			self:EnableMouseWheel(kit.real)
			kit.corner:EnableMouse(kit.real)
			if not kit.real then
				self:SetFrameStrata(self:GetParent():GetFrameStrata())
				Client.SetLevel(self, self:GetParent():GetFrameLevel() + 1)
			end
			kit.corner:SetFrameLevel(self:GetFrameLevel() + OVER)
			kit.above:SetFrameLevel(self:GetFrameLevel() + OVER + 1)
			Settings.Listen(self, Stand.Told)
		end
		words(self, options, changed)
		kit.late = kit.late or {}
		for _, name in ipairs(WAIT) do kit.late[name] = kit.late[name] or changed[name] end
		rest(self)
		if new then opened(self) end
	end,
	look = function(self, changed) layout(self, changed and changed.scale) end,
	arrange = function(self) layout(self) end,
	drop = function(self, child)
		local kit = self.kit
		if kit.part and child == kit.part.body then kit.part.body = nil end
		if child == kit.bar then kit.bar = nil end
	end,
	scripts = {
		OnShow = opened,
		OnHide = hidden,
		OnMouseWheel = function() end,
		OnSizeChanged = function(self)
			local kit = self.kit
			if kit.real == false and not kit.options.width and Registry.Room(self) ~= kit.room then layout(self) end
		end,
	},
	clear = function(self)
		local kit = self.kit
		kit.busy = true
		Settings.Changed:Leave(self)
		if kit.part then Sheet.Empty(kit.part) end
		if kit.cross then kit.cross:Release() end
		local bar = kit.bar
		bar.kitWindow = nil
		bar:Release()
		kit.bar, kit.cross = nil, nil
		if kit.real then self:SetScale(1) end
		kit.own, kit.real, kit.ranked, kit.at, kit.room, kit.late, kit.wish, kit.open, kit.busy = {}, nil, nil, nil, nil, nil, nil, nil, nil
	end,
})
