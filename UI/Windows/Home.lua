-- Where a window is, how large and at which scale (family Windows): the numbers, with no widget. Lua 5.1. GPL-3.0. Written for the kit, from
-- the main window of Azeroth Unspoken (UI/MainWindow.lua: the middle of the window from the middle of the screen, the largest scale at which the
-- smallest window fits, #383, the place that was chosen kept apart from the one that is shown) and the windows of Azeroth Accord (UI/Window.lua:
-- never out of the screen while it is moved or resized); same owner, GPL-3.0.
--
--   Kit.Home.Scale(minWidth, minHeight)            the scale the player chose, or a smaller one: the smallest window has to fit the screen
--   Kit.Home.Fit(want, minWidth, minHeight, scale) `want` = { x, y, width, height } brought into the screen: another table
--   Kit.Home.Moved(from, dx, dy, scale)            `from` moved by so many points of the screen, not out of it
--   Kit.Home.Sized(from, dx, dy, minWidth, minHeight, scale)   its bottom right corner moved: the top left one stays
--   Kit.Home.Read(id), Kit.Home.Write(id, place)   what is kept for the player: place, or nothing
--
-- `x` and `y` are where its middle is from the middle of the screen, in the units of UIParent; `width` and `height` are in the units of the
-- window. So it stays in the middle of a screen of another size, and is as large as it was at another scale. What is written is what the player
-- chose: a screen where it does not fit changes only what is shown.
local _, ns = ...
local Kit = ns.Kit
local Settings, Theme = Kit.Settings, Kit.Theme

local Home = {}
Kit.Home = Home

local function screen() return UIParent:GetWidth(), UIParent:GetHeight() end
local function within(value, least, most) return math.max(math.min(value, most), least) end

function Home.Scale(minWidth, minHeight)
	local wide, high = screen()
	return math.min(Theme.Now("scale") / 100, wide / math.max(minWidth, 1), high / math.max(minHeight, 1))
end

-- The middle of a window that is `size` large stays so near the middle of a screen that is `room` large, that none of it is out.
local function middle(at, size, room)
	local free = math.max((room - size) / 2, 0)
	return within(at, -free, free)
end

function Home.Fit(want, minWidth, minHeight, scale)
	local wide, high = screen()
	local width = within(want.width, minWidth, wide / scale)
	local height = within(want.height, minHeight, high / scale)
	return { width = width, height = height, x = middle(want.x, width * scale, wide), y = middle(want.y, height * scale, high) }
end

function Home.Moved(from, dx, dy, scale)
	local wide, high = screen()
	return { width = from.width, height = from.height, x = middle(from.x + dx, from.width * scale, wide),
		y = middle(from.y + dy, from.height * scale, high) }
end

function Home.Sized(from, dx, dy, minWidth, minHeight, scale)
	local wide, high = screen()
	local left, top = from.x - from.width * scale / 2, from.y + from.height * scale / 2
	local width = within(from.width + dx / scale, minWidth, (wide / 2 - left) / scale)
	local height = within(from.height - dy / scale, minHeight, (high / 2 + top) / scale)
	return { width = width, height = height, x = left + width * scale / 2, y = top - height * scale / 2 }
end

-- --- what is kept -----------------------------------------------------------------------------------------------------------

local MOST = 100000   -- a number beyond this is no place on a screen; what is no number at all (0/0) is neither more nor less than it

local function number(value, least)
	return type(value) == "number" and value > (least or -MOST) and value < MOST and value or nil
end

-- What the addon kept may be of an older version, or broken: a number that is none is left out, and without a place it is none.
function Home.Read(id)
	local kept = Settings.Get("window." .. id)
	if type(kept) ~= "table" then return end
	local x, y = number(kept.x), number(kept.y)
	if not (x and y) then return end
	return { x = x, y = y, width = number(kept.width, 0), height = number(kept.height, 0) }
end

local function short(value) return value and math.floor(value * 10 + .5) / 10 end

function Home.Write(id, place)
	Settings.Set("window." .. id, { x = short(place.x), y = short(place.y), width = short(place.width), height = short(place.height) })
end
