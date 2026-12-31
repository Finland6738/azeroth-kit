-- The base of the frames of the units: a place on the screen that the player moves while it is unlocked, and that stays (docs/look.md, "The frames on the
-- screen"). Lua 5.1. GPL-3.0. Written for the kit, from the drawing the owner approved; how a thing is held and what is kept is as in
-- UI/Windows/Stand.lua.
--
--   local place = Kit.Movable.New({ id = "player", text = "KIT_PLACE_PLAYER", home = function() return x, y end })
--   place.holder               a frame of that size, for what stands there, protected things too. Nothing is seen of it
--   place:Size(width, height)  how large what stands there is; it is put again where it should be
--   place:Unlock()             over it a line and its name: it is moved with the mouse, or, after a click, with the arrows, by STEP
--   place:Lock()               nothing moves any more. A move that was going on is as if it had not been
--   place:Home()               back to the usual place: what was kept is forgotten
--   place.unlocked
--
-- A place is the top left corner, counted from the middle of the screen in the units of UIParent. It is kept in the settings of the addon as
-- "frame.<id>" = { x, y }, only when the player moved it: a screen where it does not fit changes only what is shown.
--
-- What is in the holder may be protected, and then the holder is too: it is made, sized and moved only out of a fight, and who calls looks before. The
-- line is not: it lies over the holder and is no part of it. A fight that begins locks everything, a moment before the client forbids it.
local _, ns = ...
local Kit = ns.Kit
local Class, Client, Drag, Keys, Settings, Theme = Kit.Class, Kit.Client, Kit.Drag, Kit.Keys, Kit.Settings, Kit.Theme

local Movable = Class.New("Movable")
Kit.Movable = Movable

local STEP = 5                              -- points, for an arrow
local MOVED = .5                            -- less than this is no move
local OUT, LINE = 3, 2                      -- the line around it: how far outside, and its width in pixels
local FAINT = .55                           -- the line of one the arrows do not move
local LABEL = { across = 3, up = 5, side = 6, tall = 20 }   -- from the corner of the line to the name, and around the name
local MOST = 100000                         -- a number beyond this is no place on a screen

local places = setmetatable({}, { __mode = "k" })
local held                                  -- the one the arrows move

local function within(value, least, most) return math.max(math.min(value, most), least) end
local function number(value) return type(value) == "number" and value > -MOST and value < MOST and value or nil end
local function key(self) return "frame." .. self.id end

-- What is kept may be of an older version, or broken: without two numbers it is none.
local function read(self)
	local kept = Settings.Get(key(self))
	if type(kept) ~= "table" or not (number(kept.x) and number(kept.y)) then return end
	return { x = kept.x, y = kept.y }
end

-- `at` brought into the screen.
local function fit(self, at)
	local wide, high = UIParent:GetWidth() / 2, UIParent:GetHeight() / 2
	return { x = within(at.x, -wide, math.max(wide - self.width, -wide)), y = within(at.y, math.min(self.height - high, high), high) }
end

local function put(self, at)
	self.at = fit(self, at)
	self.holder:ClearAllPoints()
	self.holder:SetPoint("TOPLEFT", UIParent, "CENTER", self.at.x, self.at.y)
end

-- Where it should be now: in a fight, when the fight ends.
local function place(self)
	if Client.Locked(self.holder) then return Client.AfterFight(self, place) end
	local at = read(self)
	if not at then
		local x, y = self.home()
		at = { x = x, y = y }
	end
	put(self, at)
end

local function told(self, name)
	if self.going or name ~= nil and name ~= key(self) then return end
	place(self)
end

function Movable.New(how)
	local self = Class.Object(Movable, { id = how.id, text = how.text, home = how.home, width = 1, height = 1, unlocked = false })
	self.holder = CreateFrame("Frame", nil, UIParent)
	self.holder:SetSize(1, 1)
	places[self] = true
	Settings.Listen(self, told)
	for _, event in ipairs({ "UI_SCALE_CHANGED", "DISPLAY_SIZE_CHANGED" }) do Client.Listen(event, self, function(one) told(one) end) end
	place(self)
	return self
end

function Movable:Size(width, height)
	self.width, self.height = width, height
	self.holder:SetSize(width, height)
	if not self.going then place(self) end
end

-- --- moved ------------------------------------------------------------------------------------------------------------------------------

-- `at` is what the player chose: kept as it is shown, to a tenth of a point.
local function keep(self, at)
	local function short(value) return math.floor(value * 10 + .5) / 10 end
	Settings.Set(key(self), { x = short(at.x), y = short(at.y) })
end

local function moving(handle)
	local self = handle.kitPlace
	local from = self.going
	put(self, { x = from.x + Client.CursorX(UIParent) - from.fromX, y = from.y + Client.CursorY(UIParent) - from.fromY })
end

local function done(handle)
	local self = handle.kitPlace
	local from, at = self.going, self.at
	self.going = nil
	if self.broken or math.abs(at.x - from.x) < MOVED and math.abs(at.y - from.y) < MOVED then return place(self) end
	keep(self, at)
end

local function arrow(dx, dy)
	return function(handle)
		local self = handle.kitPlace
		if self.going or not self.unlocked or Client.Locked(self.holder) then return end
		local at = fit(self, { x = self.at.x + dx * STEP, y = self.at.y + dy * STEP })
		if at.x ~= self.at.x or at.y ~= self.at.y then keep(self, at) end
	end
end
local ARROWS = { LEFT = arrow(-1, 0), RIGHT = arrow(1, 0), UP = arrow(0, 1), DOWN = arrow(0, -1) }

local function draw(self)
	Theme.Tint(self.handle.line, "control-active", held == self and 1 or FAINT)
end

local function release(self)
	if held ~= self then return end
	held = nil
	Keys.Closed(self.handle)
	draw(self)
end

-- The arrows are its own until Escape, another one, or the lock.
local function take(self)
	if held == self then return end
	if held then release(held) end
	held = self
	Keys.Opened(self.handle, function(handle) release(handle.kitPlace) end, ARROWS)
	draw(self)
end

local function pressed(handle, button)
	local self = handle.kitPlace
	if button ~= "LeftButton" or Client.Locked(self.holder) then return end
	take(self)
	self.broken = nil
	self.going = { x = self.at.x, y = self.at.y, fromX = Client.CursorX(UIParent), fromY = Client.CursorY(UIParent) }
	Drag.Start(handle, moving, done)
end

-- --- unlocked -----------------------------------------------------------------------------------------------------------------------------

local function build(self)
	local handle = CreateFrame("Frame", nil, UIParent)
	handle.kitPlace, self.handle = self, handle
	handle:Hide()
	handle:SetFrameStrata("HIGH")
	handle:SetPoint("TOPLEFT", self.holder, "TOPLEFT", -OUT, OUT)
	handle:SetPoint("BOTTOMRIGHT", self.holder, "BOTTOMRIGHT", OUT, -OUT)
	handle:EnableMouse(true)
	handle:SetScript("OnMouseDown", pressed)
	handle:SetScript("OnHide", Drag.Stop)
	handle.line = Theme.Edge(handle, "bar", "control-active", LINE)
	handle.label = CreateFrame("Frame", nil, handle)
	handle.label:SetClampedToScreen(true)   -- one at the top of the screen still has its name
	handle.label:SetPoint("BOTTOMLEFT", handle, "TOPLEFT", -LABEL.across, LABEL.up)
	handle.label.ground = handle.label:CreateTexture(nil, "BACKGROUND")
	handle.label.ground:SetAllPoints()
	Theme.Fill(handle.label.ground, "control-active")
	handle.label.words = handle.label:CreateFontString(nil, "OVERLAY")
	handle.label.words:SetPoint("CENTER")
	Theme.Font(handle.label.words, "label-medium")
	Theme.Text(handle.label.words, "surface-1")   -- the pair of the look for what is on
	return handle
end

local function name(self)
	local label, words = self.handle.label, Settings.Text(self.text)
	label:SetShown(words ~= nil)
	Theme.SetText(label.words, words)
	label:SetSize(math.max(label.words:GetStringWidth(), 1) + 2 * LABEL.side, LABEL.tall)
end

local hearing

function Movable:Unlock()
	if Client.InCombat() then return false end
	if not hearing then
		hearing = true
		Client.Listen("PLAYER_REGEN_DISABLED", Movable, function()
			for one in pairs(places) do one:Lock() end
		end)
	end
	self.unlocked = true
	if not self.handle then build(self) end
	name(self)
	draw(self)
	self.handle:Show()
	return true
end

function Movable:Lock()
	if not self.unlocked then return end
	self.unlocked = false
	self.broken = true
	release(self)
	self.handle:Hide()   -- its drag ends with it
end

function Movable:Home()
	if self.going then return end
	Settings.Set(key(self), nil)   -- who listens to the settings puts it back
end
