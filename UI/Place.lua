-- The base of the components: where a thing goes that opens over the page beside something (a menu, a tooltip). Lua 5.1. GPL-3.0. Written for
-- the kit; that a menu opens on the other side when the screen ends comes from Azeroth Unspoken (UI/Widgets/Fields.lua), and that sizes are
-- compared in one scale from Azeroth Accord (UI/Widgets/Controls.lua, issue 457); same owner, GPL-3.0. After Client.lua.
--
--   Kit.Place.Of(region, scale)       its rectangle { left, right, top, bottom } counted from the bottom left of the screen, in the units of a
--                                     frame whose effective scale is `scale`. Nothing when it has no place yet, or the game hides it
--   Kit.Place.Pointer(scale)          the same for the pointer: a rectangle of no size
--   Kit.Place.Screen(scale)           the width and the height of the screen in those units
--   Kit.Place.Beside(width, height, at, wide, high, placement, gap, least)
--                                     where a thing goes beside the rectangle `at`, on a screen `wide` by `high`: { left, top, width, height,
--                                     placement }. On the other side when `placement` has no room for it and the other has more; shorter when neither
--                                     has, but not under `least`; never outside the screen
--   Kit.Place.InSight(region)         false when a scroll frame that holds it cuts it all off
--
-- It places nothing: who opens the thing does. No thing over the page is anchored to what it hangs on, because that may be of a kind the game
-- protects in a fight, or have a place the game hides.
local _, ns = ...
local Kit = ns.Kit
local D, Client = Kit.ThemeData, Kit.Client

local Place = {}
Kit.Place = Place

local MARGIN = D.space.xs   -- from the edge of the screen
local OTHER = { top = "bottom", bottom = "top", left = "right", right = "left" }

function Place.Of(region, scale)
	local left, right = Client.Plain(region:GetLeft()), Client.Plain(region:GetRight())
	local top, bottom = Client.Plain(region:GetTop()), Client.Plain(region:GetBottom())
	if not (left and right and top and bottom) then return end
	local by = region:GetEffectiveScale() / scale
	return { left = left * by, right = right * by, top = top * by, bottom = bottom * by }
end

function Place.Pointer(scale)
	local by = UIParent:GetEffectiveScale() / scale
	local x, y = Client.CursorX(UIParent) * by, Client.CursorY(UIParent) * by
	return { left = x, right = x, top = y, bottom = y }
end

function Place.Screen(scale)
	local by = UIParent:GetEffectiveScale() / scale
	return UIParent:GetWidth() * by, UIParent:GetHeight() * by
end

local function within(value, least, most) return math.max(math.min(value, most), least) end

function Place.Beside(width, height, at, wide, high, placement, gap, least)
	local room = { bottom = at.bottom - gap - MARGIN, top = high - MARGIN - at.top - gap,
		left = at.left - gap - MARGIN, right = wide - MARGIN - at.right - gap }
	local upright = placement == "top" or placement == "bottom"
	width = math.min(width, wide - 2 * MARGIN)
	if (upright and height or width) > room[placement] and room[OTHER[placement]] > room[placement] then placement = OTHER[placement] end
	height = math.min(height, upright and math.max(room[placement], least or 0) or height, high - 2 * MARGIN)
	local left, top
	if upright then
		left = at.left
		if left + width > wide - MARGIN then left = at.right - width end
		top = placement == "bottom" and at.bottom - gap or at.top + gap + height
	else
		left = placement == "right" and at.right + gap or at.left - gap - width
		top = at.top
	end
	return { placement = placement, width = width, height = height, left = within(left, MARGIN, wide - MARGIN - width),
		top = within(top, MARGIN + height, high - MARGIN) }
end

function Place.InSight(region)
	local at = Place.Of(region, 1)
	local up = region:GetParent()
	while at and up do
		if up:GetObjectType() == "ScrollFrame" then
			local view = Place.Of(up, 1)
			if view and (at.bottom >= view.top - 1 or at.top <= view.bottom + 1 or at.left >= view.right - 1 or at.right <= view.left + 1) then
				return false
			end
		end
		up = up:GetParent()
	end
	return true
end
