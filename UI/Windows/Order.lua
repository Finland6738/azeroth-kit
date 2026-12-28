-- The windows of every addon with the kit, one over the other (family Windows). Lua 5.1. GPL-3.0. Written for the kit; that a click brings a
-- window over the others comes from Azeroth Unspoken (UI/Windows.lua), same owner, GPL-3.0.
--
--   Kit.Order.In(window)      it is open, over the others
--   Kit.Order.Out(window)     it is closed
--   Kit.Order.Front(window)   it goes over the others, with what is open on it: on the screen and for Escape. A protected one stays in a fight
--   Kit.Order.Pointed()       the window under the pointer, of any copy of the kit: the topmost, or nothing
--
-- They are all in one strata, each with a range of levels of its own: a hundred for what is in it, the rest for the dialogs, the side panels and
-- the messages on it (Overlay.lua). So what is open on a window goes under the window that is brought over it.
--
-- The copies of the kit find each other as in UI/Keys.lua: each keeps the set of its open windows on its stand-in, `kitWindows`.
local _, ns = ...
local Kit = ns.Kit
local Client, Keys, Overlay, Popup = Kit.Client, Kit.Keys, Kit.Overlay, Kit.Popup

local Order = { STRATA = "HIGH" }
Kit.Order = Order

-- The level of the lowest, over the ordinary frames of that strata, with what is in them; how many each has; where they are counted again.
local FIRST, RANGE, MOST = 500, 400, 7600

local function own()
	local standIn = Keys.Copies()
	standIn.kitWindows = standIn.kitWindows or setmetatable({}, { __mode = "k" })
	return standIn.kitWindows
end

-- The open windows of every copy, the lowest first.
local function all()
	local out = {}
	local _, copies = Keys.Copies()
	for _, copy in ipairs(copies) do
		if type(copy.kitWindows) == "table" then
			for window in pairs(copy.kitWindows) do
				if window:IsShown() then out[#out + 1] = window end
			end
		end
	end
	table.sort(out, function(a, b) return a:GetFrameLevel() < b:GetFrameLevel() end)
	return out
end

-- `fresh`: it was closed, and the level it had says nothing.
local function lift(window, fresh)
	local list, top = all(), nil
	for i = #list, 1, -1 do
		if list[i] == window then table.remove(list, i) else top = top or list[i]:GetFrameLevel() end
	end
	local now = window:GetFrameLevel()
	if fresh or top and now < top then
		local level = top and top + RANGE or FIRST
		if level > MOST then   -- after many clicks: from the lowest again
			level = FIRST
			for _, one in ipairs(list) do
				if not Client.Locked(one) then
					Client.SetLevel(one, level)
					level = level + RANGE
				end
			end
		end
		Client.SetLevel(window, level)
	end
	Keys.Front(window)
end

function Order.Front(window)
	if not Client.Locked(window) then lift(window) end
end

-- A press on a window, or on what is open on it, brings it over the others. It is only heard: it does its work where it falls. Each copy looks for
-- the topmost of all of them, and lifts it when it is its own.
local function pressed()
	if Popup.Pointed() then return end   -- a menu is over every window
	local window = Order.Pointed()
	if window and own()[window] then Order.Front(window) end
end

function Order.In(window)
	Client.Listen("GLOBAL_MOUSE_DOWN", Order, pressed)
	window:SetFrameStrata(Order.STRATA)
	own()[window] = true
	lift(window, true)
end

function Order.Out(window) own()[window] = nil end

function Order.Pointed()
	local list = all()
	for i = #list, 1, -1 do
		if Client.Plain(list[i]:IsMouseOver(), false) or Overlay.Under(list[i]) then return list[i] end
	end
end
