-- What a Dialog and a Drawer share when they are over their window (family Windows): the layer that covers it, the backdrop, the keyboard. Lua
-- 5.1. GPL-3.0. Written for the kit; that a dialog takes the wheel too and is raised over an older one comes from Azeroth Accord
-- (UI/Widgets/Core.lua) and Azeroth Unspoken (UI/Widgets/Controls.lua), that it goes when its window is closed and stays when the whole
-- interface is hidden from Azeroth Unspoken; same owner, GPL-3.0.
--
--   Kit.Overlay.New(widget, hooks)     the layer of `widget`, hidden; its window is the parent of `widget`. hooks, one table for all:
--                                      escape(widget) the player pressed Escape; gone(widget) the window was closed, or the addon hid
--                                      the widget; confirm(widget) Enter; resized(widget) the window has another size
--   Kit.Overlay.Open(layer, backdrop, closable)   it covers the window, over what was open before. With `backdrop`, what is under it takes
--                                      neither the mouse nor the wheel, and is dimmed. Without it, one that is not `closable` leaves Escape
--                                      to what is under it. Again, only these two change. Gives whether it opened now
--   Kit.Overlay.Keyboard(layer, target, wanted)   Escape is its, and Tab goes in `layer.kitLayer.form`; with `wanted`, out of a fight,
--                                      the keyboard goes to `target`. After Open
--   Kit.Overlay.Close(layer, gone)     it goes, and the keyboard goes back to what had it (not with `gone`)
--   Kit.Overlay.Room(window)           how wide and high what is seen of the window is, in its units, and where its middle is from the
--                                      bottom left of the window (nothing when the game does not say)
--   Kit.Overlay.Under(window)          whether the pointer is on something that is open on that window: it may stand out of it
--
-- It is in the strata DIALOG, under the menus and the tooltips, so that a Select in it opens over it. On a Window (`kit.ranked`) it is in that of
-- the window, within the levels that are its own (Order.lua): another window that is brought over that one covers it too. It is a child of the
-- widget: it is hidden with the window.
local _, ns = ...
-- This list may be in a folder of its own, with its own ns: it takes only the core of its version (ADR 0001, point 16).
if not (ns.Kit and ns.Kit.version == "1.2.0") then
	local found = not ns.Kit and "no core" or "the core of " .. tostring(ns.Kit.version or "an older kit")
	local function refuse() error("AzerothKit: this family is of 1.2.0 and this folder has " .. found
		.. " in ns.Kit. Set ns.Kit to the Kit of the core before its lists, with every external of the kit at one tag (ADR 0001, point 16)", 0) end
	ns.Kit = setmetatable({}, { __index = refuse, __newindex = refuse })
end
ns.Kit.Family("Windows", ns)
local Kit = ns.Kit
local Client, Keys, Place, Theme, Tip = Kit.Client, Kit.Keys, Kit.Place, Kit.Theme, Kit.Tip

local Overlay = {}
Kit.Overlay = Overlay

local count, order = 0, 0   -- how many are open, and the number of the last one
local opened = setmetatable({}, { __mode = "k" })   -- the layers that are open

local function nothing() end

-- Whether `frame` is `holder`, or in it.
local function within(frame, holder)
	while frame do
		if frame == holder then return true end
		frame = frame:GetParent()
	end
	return false
end

local HIGH = { FULLSCREEN = true, FULLSCREEN_DIALOG = true, TOOLTIP = true }

function Overlay.Room(window)
	local scale = window:GetEffectiveScale()
	local wide, high = Place.Screen(scale)
	local at = window ~= UIParent and Place.Of(window, scale)
	if at then
		local left, right = math.max(at.left, 0), math.min(at.right, wide)
		local bottom, top = math.max(at.bottom, 0), math.min(at.top, high)
		if right - left >= 1 and top - bottom >= 1 then
			return right - left, top - bottom, (left + right) / 2 - at.left, (bottom + top) / 2 - at.bottom
		end
	end
	return wide, high
end

local function confirm(layer)
	local data = layer.kitLayer
	data.hooks.confirm(data.widget)
end

local function escape(layer)
	local data = layer.kitLayer
	data.hooks.escape(data.widget)
end

local function closes(data) return not data.passes and escape end

-- Tab with the keyboard on nothing goes to the first control of what is open.
local KEYS = { TAB = function(layer) layer.kitLayer.form:Focus() end }

-- Hidden while open: the window was closed, or the addon hid the widget. Not when the player hides the whole interface.
local function left(layer)
	local data = layer.kitLayer
	if data.open and layer:IsShown() and Client.ScreenShown() then data.hooks.gone(data.widget) end
end

local function resized(layer)
	local data = layer.kitLayer
	if data.open then data.hooks.resized(data.widget) end
end

function Overlay.New(widget, hooks)
	local layer = CreateFrame("Frame", nil, widget)
	layer:Hide()
	local backdrop = layer:CreateTexture(nil, "BACKGROUND")
	backdrop:SetAllPoints()
	Theme.Fill(backdrop, "scrim")
	layer.kitLayer = { widget = widget, hooks = hooks, backdrop = backdrop, form = Keys.Form(layer, confirm) }
	layer:SetScript("OnMouseWheel", nothing)
	layer:SetScript("OnHide", left)
	layer:SetScript("OnSizeChanged", resized)
	return layer
end

-- The level over the window, and over what was opened on it before. On a Window there is room for fifteen (Order.lua).
local function levelOf(window, ranked)
	if not ranked then return math.min(window:GetFrameLevel() + 100 + 20 * order, 9000) end
	local highest = window:GetFrameLevel() + 80
	for other in pairs(opened) do
		if other.kitLayer.widget:GetParent() == window then highest = math.max(highest, other:GetFrameLevel()) end
	end
	return math.min(highest + 20, window:GetFrameLevel() + 380)
end

function Overlay.Open(layer, backdrop, closable)
	local data = layer.kitLayer
	data.passes = not backdrop and closable == false
	Keys.Closes(layer, closes(data))
	data.backdrop:SetShown(backdrop)
	layer:EnableMouse(backdrop)
	layer:EnableMouseWheel(backdrop)
	if data.open then return false end
	local window = data.widget:GetParent()
	data.open = true
	count = count + 1
	order = count == 1 and 1 or order + 1
	layer:ClearAllPoints()
	layer:SetAllPoints(window)
	local strata, ranked = window:GetFrameStrata(), window.kit and window.kit.ranked
	layer:SetFrameStrata((ranked or HIGH[strata]) and strata or "DIALOG")
	Client.SetLevel(layer, levelOf(window, ranked))
	if ranked then   -- the round corners of a Window are dimmed as they are
		Theme.Shape(data.backdrop, "fill", window.kit.shape)
		Theme.Tint(data.backdrop, "scrim")
	else
		Theme.Fill(data.backdrop, "scrim")
	end
	opened[layer] = true
	Tip.Hide()
	layer:Show()
	return true
end

function Overlay.Keyboard(layer, target, wanted)
	local data = layer.kitLayer
	local window = data.widget:GetParent()
	local fight = Client.InCombat()
	-- the player writes: in a box of the window, which is under now, or elsewhere (the chat), which is left alone
	local typed = Client.Focused()
	local under = typed and window ~= UIParent and within(typed, window) and not within(typed, layer)
	if under and not fight then
		data.typed = typed
		typed:ClearFocus()
	end
	Keys.Opened(layer, closes(data), KEYS)
	if wanted and target and not fight and (under or not typed) then data.form:Focus(target) end
end

function Overlay.Close(layer, gone)
	local data = layer.kitLayer
	if not data.open then return end
	data.open, opened[layer] = nil, nil
	count = count - 1
	-- a box in it that is written in loses the keyboard now, so that what had it gets it back
	local box = Client.Focused()
	if box and within(box, layer) then box:ClearFocus() end
	Keys.Closed(layer, gone)
	layer:Hide()
	local typed = data.typed
	data.typed = nil
	if typed and not gone and not Client.InCombat() and not Client.Focused() and typed:IsVisible() then typed:SetFocus() end
end

function Overlay.Under(window)
	for layer in pairs(opened) do
		local widget = layer.kitLayer.widget
		if widget:GetParent() == window and widget.kit.box:IsVisible() and Client.Plain(widget.kit.box:IsMouseOver(), false) then return true end
	end
	return false
end
