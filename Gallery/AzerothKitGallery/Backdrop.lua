-- The ground of the theme behind everything the gallery shows to be judged, so that the game's world is never seen around it: one frame as
-- large as the screen, under every window, opaque, in `bg`. It takes neither the mouse nor the wheel. Each thing that wants it says so under
-- its own name: Backdrop.Want("look", true). It stays away where the world is needed: in a fight, with the bars over the real units, and at
-- a stop that asks for a fight (Backdrop.World). The lines of the checks want none: what they show is on the world.
local _, ns = ...
local Theme, Client = ns.Kit.Theme, ns.Kit.Client

local Backdrop = {}
ns.Backdrop = Backdrop

local wanted = {}
local frame, fighting, world

local function refresh()
	local show = next(wanted) ~= nil and not world and not fighting and not (ns.Plates and ns.Plates.on)
	if show and not frame then
		frame = CreateFrame("Frame", "AzerothKitGalleryBackdrop", UIParent)
		frame:SetFrameStrata("BACKGROUND")
		frame:SetFrameLevel(0)
		frame:SetAllPoints()
		local ground = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
		ground:SetAllPoints()
		Theme.Fill(ground, "bg")
		frame.ground = ground
	end
	if frame then frame:SetShown(show) end
end
Backdrop.Refresh = refresh

function Backdrop.Want(name, on)
	if on and not next(wanted) then fighting = Client.InCombat() end
	wanted[name] = on or nil
	refresh()
end

-- The world is to be seen now, whatever is wanted, or not any more.
function Backdrop.World(on)
	world = on or nil
	refresh()
end

-- In the first event the client does not say yet that there is a fight: the events are what is followed.
Client.Listen("PLAYER_REGEN_DISABLED", Backdrop, function() fighting = true refresh() end)
Client.Listen("PLAYER_REGEN_ENABLED", Backdrop, function() fighting = false refresh() end)
