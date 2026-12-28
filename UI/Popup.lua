-- The base of the components: the one menu that is open over the page (Menu, Select, the menu of a button, the tabs that do not fit), and how
-- it closes. Lua 5.1. GPL-3.0. Written for the kit. One menu shared by the addon, over everything, in the scale of what it hangs on, comes from
-- Azeroth Unspoken (UI/Widgets/Fields.lua); that it closes when a fight starts and with what it hangs on from Azeroth Unspoken and Azeroth
-- Accord; same owner, GPL-3.0. After Place.lua and MenuPanel.lua.
--
--   Kit.Popup.Show(owner, spec)      opens it for `owner`, a component; the one that was open closes. For the same owner again: other things in
--                                    it, and the place in the list, the row of the keyboard and the search stay. Whether it is open
--   Kit.Popup.Shut(owner, told)      closes that of `owner`; `told`: the player did it, and spec.closed hears it
--   Kit.Popup.Of(owner)              whether it is open for it
--   Kit.Popup.Pointed()              whether the pointer is on the open one
-- `spec` is what a MenuPanel shows, and:
--   at        what it hangs on, a region: the owner when it is not said. fn(owner) when that may change
--   by        the button whose click opens and closes it: the owner when it is not said
--   area      the part of `by` that its click takes, a region: all of it when it is not said (words under a box are not part of it)
--   placement      "bottom" when it is not said; pointer = true: where the pointer is
--   pick      fn(owner, choice, button)           turned   fn(owner, on), at each opening and closing           closed   fn(owner)
--
-- It closes by itself: with a choice (not with `ticks`), Escape or Tab, a press outside, its owner hidden or released, what it hangs on disabled
-- or scrolled out of sight, a fight that starts, another menu. A press outside is only heard (GLOBAL_MOUSE_DOWN), never taken: it does its work
-- where it falls. A press on the button it hangs on does not close it: the click that follows does, and so does not open it again.
--
-- Opened during a fight it works with the mouse. The keys are the game's then: Escape closes it, with what the game closes too, the search does
-- not take the keyboard by itself, and it stays when the fight ends.
--
-- Behaviours.opensMenu, the option `menu` of a button, is here: so the family Actions needs no other family for it.
local _, ns = ...
local Kit = ns.Kit
local D, Behaviours, Client, Keys, MenuPanel = Kit.ThemeData, Kit.Behaviours, Kit.Client, Kit.Keys, Kit.MenuPanel
local Motion, Options, Place, States, Theme, Tip = Kit.Motion, Kit.Options, Kit.Place, Kit.States, Kit.Theme, Kit.Tip

local Popup = {}
Kit.Popup = Popup

local GAP = D.space.xs
local STRATA = "FULLSCREEN_DIALOG"
local HEARD = setmetatable({}, { __mode = "k" })   -- the owners whose OnHide is followed

local panel
local open   -- { owner, options, spec, placement, point, seen }: `options` is the life of the owner, another table once it is released

local function live(one) return not one.owner.kit.released and one.owner.kit.options == one.options end

local function shut(told, gone)
	local one = open
	if not one then return end
	open = nil
	panel:Rest()   -- first: its field lets the keyboard go
	Keys.Closed(panel, gone)
	panel:Hide()
	Motion.Finish(panel)
	if not live(one) then return end
	one.spec.turned(one.owner, false)
	if told and one.spec.closed and live(one) then one.spec.closed(one.owner) end
end

-- --- where ------------------------------------------------------------------------------------------------------------------

local function hanger(one)
	local at = one.spec.at
	if type(at) == "function" then return at(one.owner) end
	return at or one.owner
end
local function opener(one) return one.spec.by or one.owner end

-- The rectangle it opens beside. Where the pointer was at the opening for a menu of the pointer, and for a thing without a place: not
-- anchored yet, or in a place the game hides.
local function beside(one, scale)
	local at = not one.spec.pointer and Place.Of(hanger(one), scale)
	if at then return at end
	one.point = one.point or Place.Pointer(1)
	local x, y = one.point.left / scale, one.point.top / scale
	return { left = x, right = x, top = y, bottom = y }
end

local function place()
	local one = open
	local spec, scale = one.spec, one.owner:GetEffectiveScale()
	local at = beside(one, scale)
	local wide, high = Place.Screen(scale)
	one.seen = { at.left, at.right, at.top, at.bottom, scale, wide, high }
	local by = scale / UIParent:GetEffectiveScale()
	if panel:GetScale() ~= by then
		panel:SetScale(by)
		panel.kit.edge:Measure()
	end
	local width, height, least = panel:Natural()
	local placement = one.placement or spec.pointer and "right" or spec.placement or "bottom"
	local to = Place.Beside(width, height, at, wide, high, placement, spec.pointer and 0 or GAP, least)
	one.placement = to.placement   -- a search that leaves fewer rows does not move it to the other side
	panel:ClearAllPoints()
	panel:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", to.left, to.top)
	panel:Lay(to.width, to.height)
end

-- At each frame while it is open: what it hangs on moved, or cannot be used any more.
local function follow()
	local one = open
	if not one then return end
	local by = opener(one)
	if not one.spec.pointer and (by.IsEnabled and not by:IsEnabled() or not Place.InSight(hanger(one))) then return shut(true) end
	local scale, seen = one.owner:GetEffectiveScale(), one.seen
	local now = beside(one, scale)
	local wide, high = Place.Screen(scale)
	for i, value in ipairs({ now.left, now.right, now.top, now.bottom, scale, wide, high }) do
		if math.abs(value - seen[i]) > 0.01 then
			one.placement = nil
			return place()
		end
	end
end

-- --- what closes it ---------------------------------------------------------------------------------------------------------

local function over(region) return Client.Plain(region:IsMouseOver(), false) end

local function pressed(_, button)
	local one = open
	if not one or over(panel) then return end
	local by = opener(one)
	if button == "LeftButton" and not one.spec.pointer and by:GetObjectType():find("Button$") and over(one.spec.area or by) then return end
	shut(true, true)
end

local function close() shut(true) end

local function hidden(owner)
	if open and open.owner == owner then shut(true) end
end

-- A choice: the menu closes first, so that who hears of it may open another, or let the owner go.
local function pick(_, choice, button)
	local one = open
	if not one then return end
	if not one.spec.ticks then shut(true) end
	if live(one) then one.spec.pick(one.owner, choice, button) end
end

local KEYS = { TAB = close }
for key, fn in pairs(MenuPanel.KEYS) do KEYS[key] = fn end

-- Another look while it is open: other letters, and so another size.
local function again()
	if not open then return end
	panel:Fill(open.spec, true)
	place()
end

local function build()
	if panel then return end
	panel = MenuPanel.New(UIParent, { pick = pick, resized = place, escape = close })
	panel:Hide()
	panel:SetFrameStrata(STRATA)
	panel:SetScript("OnUpdate", follow)
	panel:EnableMouseWheel(true)   -- a wheel that has nothing to scroll here does not move the page under it
	panel:SetScript("OnMouseWheel", function() end)
	Client.Listen("GLOBAL_MOUSE_DOWN", Popup, pressed)
	Client.Listen("PLAYER_REGEN_DISABLED", Popup, close)
	Theme.Changed:Listen(Popup, again)
end

-- --- opened and closed ------------------------------------------------------------------------------------------------------

-- Whether the pointer is on the menu that is open.
function Popup.Pointed() return open ~= nil and over(panel) end

function Popup.Of(owner) return open ~= nil and open.owner == owner end
Tip.silent = Popup.Of   -- what has its menu open says nothing under the pointer

function Popup.Shut(owner, told)
	if Popup.Of(owner) then shut(told) end
end

function Popup.Show(owner, spec)
	local kit = owner.kit
	local options = kit.options
	if Popup.Of(owner) then
		if not spec.choices[1] then
			shut()
			return false
		end
		open.spec = spec
		again()
		return true
	end
	if kit.released or not spec.choices[1] or not owner:IsVisible() then return false end
	shut(true)
	-- who heard that the other one closed let this one go, or opened something
	if open or kit.released or kit.options ~= options then return false end
	build()
	if not HEARD[owner] then
		HEARD[owner] = true
		owner:HookScript("OnHide", hidden)
	end
	local byKey = Keys.On()   -- a press of the mouse would have taken the keyboard away
	open = { owner = owner, options = options, spec = spec }
	panel:Fill(spec)
	place()
	panel:Seen()
	Motion.FadeIn(panel, "fast")
	Tip.Hide()   -- a menu covers what the tooltip explains
	Keys.Opened(panel, close, KEYS)
	if not Client.InCombat() then
		if spec.field then panel:Write() elseif byKey then panel:Begin() end
	end
	spec.turned(owner, true)
	return true
end

-- --- the menu of a button ---------------------------------------------------------------------------------------------------

-- The ids of the choices that say `chosen`.
function Popup.Chosen(choices)
	local out = {}
	for _, choice in ipairs(choices) do
		if choice.chosen then out[choice.id] = true end
	end
	return out
end

-- A choice of a menu tells by itself: choice.onClick(widget, id).
function Popup.Tell(widget, choice)
	if choice.onClick then choice.onClick(widget, choice.id) end
end

local function turned(widget, on)
	widget.kit.opened = on or nil
	States.Draw(widget)
end

local function menuOf(widget)
	local kit = widget.kit
	return { choices = kit.menu, chosen = Popup.Chosen(kit.menu), size = kit.options.size == "sm" and "sm" or "md", pick = Popup.Tell,
		turned = turned }
end

-- `widget.kit.opened` says that its menu is open. The click is told first (onClick), so that the addon can give the menu of now.
Behaviours.opensMenu = {
	options = { menu = { kind = "list" } },
	fill = function(widget, options, changed)
		local kit = widget.kit
		if changed.menu then kit.menu = options.menu and Options.Choices(options.menu, kit.component.name, true) end
		if not Popup.Of(widget) then return end
		if not (kit.menu and States.CanClick(widget)) then
			Popup.Shut(widget)
		elseif changed.menu or changed.size then
			Popup.Show(widget, menuOf(widget))
		end
	end,
	clicked = function(widget)
		if Popup.Of(widget) then
			Popup.Shut(widget, true)
		elseif widget.kit.menu then
			Popup.Show(widget, menuOf(widget))
		end
	end,
	clear = function(widget) widget.kit.menu, widget.kit.opened = nil, nil end,
}
