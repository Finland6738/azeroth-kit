-- Where a Window stands (family Windows): it is put there, moved by its title bar and pulled from its corner, and what the player did is kept. Lua
-- 5.1. GPL-3.0. Written for the kit on UI/Windows/Home.lua, which has the numbers, from the windows of Azeroth Unspoken (UI/MainWindow.lua: the
-- corner stays under the pointer and the opposite one still, only a size the player pulled is kept) and Azeroth Threatwarden (UI/Window.lua:
-- locked); same owner, GPL-3.0.
--
--   Kit.Stand.Put(window, measured)    where the player has it now, or where it should be, as far as the screen lets, with its size and scale.
--                                      Gives how wide and high it is. `measured`: who calls measures the lines (Theme.Measure)
--   Kit.Stand.Read(window)             takes what is kept for its `id`; without it, the middle of the screen
--   Kit.Stand.Grab(handle), Kit.Stand.Pull(handle, button)   a press on the title bar, on the corner: `handle.kitWindow` is the window
--   Kit.Stand.Break(window)            puts an end to a move or a pull as if it had not been: the window goes back, nothing is kept
--   Kit.Stand.Told(window, key)        a value of the settings changed (Settings.Listen)
--
-- In `window.kit`: `own`, what the player chose: x, y and, if the player pulled it, width and height; `at`, what is shown; while it is held `held`,
-- how it was, `going`, how it is now, and `pulled`. The window gives `layout(window)`, which calls Put.
local _, ns = ...
local Kit = ns.Kit
local Client, Drag, Home, Settings, States, Theme = Kit.Client, Kit.Drag, Kit.Home, Kit.Settings, Kit.States, Kit.Theme

local Stand = {}
Kit.Stand = Stand

-- The size of a window nobody gave one, and the smallest it is pulled to.
local USUAL = {
	full = { width = 760, height = 520, minWidth = 480, minHeight = 320 },
	compact = { width = 320, height = 240, minWidth = 200, minHeight = 120 },
}
local MOVED = 0.5   -- less than this is no move

-- The smallest size: never more than the one the addon gives.
local function least(self)
	local options, usual = self.kit.options, USUAL[self.kit.variant.id]
	return options.minWidth or math.min(usual.minWidth, options.width or usual.minWidth),
		options.minHeight or math.min(usual.minHeight, options.height or usual.minHeight)
end

-- The place and the size it should have: what the player chose, else what the addon says.
local function wanted(self)
	local options, usual, own = self.kit.options, USUAL[self.kit.variant.id], self.kit.own
	return { x = own.x or 0, y = own.y or 0, width = options.resizable and own.width or options.width or usual.width,
		height = options.resizable and own.height or options.height or usual.height }
end

-- Puts it at `kit.going`, where the player has it now, or where it should be, as far as the screen lets. `measured`: who calls measures the lines.
function Stand.Put(self, measured)
	local kit = self.kit
	local minWidth, minHeight = least(self)
	local scale = Home.Scale(minWidth, minHeight)
	local again = math.abs(self:GetScale() - scale) > 0.0001
	if again then self:SetScale(scale) end
	local at = Home.Fit(kit.going or wanted(self), minWidth, minHeight, scale)
	kit.at = at
	self:SetSize(at.width, at.height)
	self:ClearAllPoints()
	self:SetPoint("CENTER", UIParent, "CENTER", at.x / scale, at.y / scale)
	if again and not measured then Theme.Measure() end   -- a pixel has another size in it
	return at.width, at.height
end

function Stand.Read(self)
	local id = self.kit.options.id
	self.kit.own = id and Home.Read(id) or {}
end

-- --- moved and pulled -------------------------------------------------------------------------------------------------------

local function may(self, option)
	local options = self.kit.options
	return self.kit.real and options[option] and not options.locked and not Client.Locked(self)
end

-- The points of the screen the pointer went since it took hold.
local function way(kit) return Client.CursorX(UIParent) - kit.fromX, Client.CursorY(UIParent) - kit.fromY end

local function show(self, going)
	local kit = self.kit
	local before = kit.going
	kit.going = going
	if math.abs(going.width - before.width) + math.abs(going.height - before.height) > 0.01 then return kit.layout(self) end
	local scale = self:GetScale()
	self:SetPoint("CENTER", UIParent, "CENTER", going.x / scale, going.y / scale)
end

local function moving(handle)
	local self = handle.kitWindow
	local dx, dy = way(self.kit)
	show(self, Home.Moved(self.kit.held, dx, dy, self:GetScale()))
end

local function pulling(handle)
	local self = handle.kitWindow
	local dx, dy = way(self.kit)
	local minWidth, minHeight = least(self)
	show(self, Home.Sized(self.kit.held, dx, dy, minWidth, minHeight, self:GetScale()))
end

local function differs(a, b) return math.abs(a - b) >= MOVED end

-- The hand is off. What the player did is kept, unless it was broken off: then the window goes back where it was.
local function done(handle)
	local self = handle.kitWindow
	local kit = self.kit
	local going, held, broken, pulled = kit.going, kit.held, kit.broken, kit.pulled
	kit.going, kit.held, kit.broken, kit.pulled = nil, nil, nil, nil
	if kit.stale and broken then Stand.Read(self) end
	kit.stale = nil
	States.Put(kit.bar, "dragged", false)
	local wider, higher = differs(going.width, held.width), differs(going.height, held.height)
	local across, upwards = differs(going.x, held.x), differs(going.y, held.y)
	local sized = not broken and pulled and (wider or higher)
	local moved = not broken and (sized or across or upwards)
	if moved then
		-- each only when the player changed it: what a small screen made of the others is not what he chose
		local own = kit.own
		own.x, own.y = across and going.x or own.x or 0, upwards and going.y or own.y or 0
		if sized and wider then own.width = going.width end
		if sized and higher then own.height = going.height end
	end
	kit.layout(self)
	local options = kit.options
	if moved and options.id then
		kit.writes = true
		Home.Write(options.id, kit.own)
		kit.writes = nil
	end
	if sized and kit.options == options and options.onResize then options.onResize(self, going.width, going.height) end
end

local function take(self, handle, step, pulled)
	local kit = self.kit
	kit.held, kit.going, kit.pulled = kit.at, kit.at, pulled
	kit.fromX, kit.fromY = Client.CursorX(UIParent), Client.CursorY(UIParent)
	Drag.Start(handle, step, done)
end

-- Puts an end to a move or a pull, as if it had not been.
function Stand.Break(self)
	local kit = self.kit
	if not kit.going then return end
	kit.broken = true
	Drag.Stop(kit.bar)
	Drag.Stop(kit.corner)
end

function Stand.Grab(bar)
	local self = bar.kitWindow
	if self.kit.going or not may(self, "movable") then return end
	take(self, bar, moving)
	States.Put(bar, "dragged", true)
end

function Stand.Pull(corner, button)
	local self = corner.kitWindow
	if button ~= "LeftButton" or self.kit.going or not may(self, "resizable") then return end
	take(self, corner, pulling, true)
	self.kit.layout(self)
end

-- Another profile, a reset, the values that come when the player enters the game.
function Stand.Told(self, key)
	local kit = self.kit
	local id = kit.options.id
	if kit.released or not kit.real or not id or key ~= nil and key ~= "window." .. id then return end
	if kit.writes then return end
	if kit.going then
		kit.stale = true
		return
	end
	Stand.Read(self)
	kit.layout(self)
end
