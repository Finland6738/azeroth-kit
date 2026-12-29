-- The colour of a health by how much of it is left, green to yellow, orange and red (docs/look.md, "The frame of a unit"): for who chooses it in
-- place of whose the health is. Nothing on the screen. Lua 5.1. GPL-3.0. Written for the kit. The stops are ThemeData.woundScale. After Theme.lua.
--
--   local r, g, b = Kit.WoundScale.Colour(health / most)     when both can be read
--   local curve = Kit.WoundScale.Curve()                     the same as a curve of the client, for a health the game hides; nothing without curves
--
-- The game reads the curve for UnitHealthPercent(unit, true, curve) and gives a colour that is hidden too: it goes to a texture as it is.
local _, ns = ...
local Kit = ns.Kit
local Client, Theme, stops = Kit.Client, Kit.Theme, Kit.ThemeData.woundScale

local Scale = {}
Kit.WoundScale = Scale

function Scale.Colour(part)
	local before
	for _, stop in ipairs(stops) do
		if part <= stop[1] then
			local r, g, b = Theme.Colour(stop[2])
			if not before then return r, g, b end
			local r0, g0, b0 = Theme.Colour(before[2])
			local at = (part - before[1]) / (stop[1] - before[1])
			return r0 + (r - r0) * at, g0 + (g - g0) * at, b0 + (b - b0) * at
		end
		before = stop
	end
	local r, g, b = Theme.Colour(before[2])
	return r, g, b
end

local curves = {}   -- palette -> its curve, or false on a client that makes none

-- The colours are the same in every theme and change with the palette.
function Scale.Curve()
	local palette = Theme.Now("palette")
	if curves[palette] == nil then
		local points = {}
		for i, stop in ipairs(stops) do
			local r, g, b = Theme.Colour(stop[2])
			points[i] = { stop[1], r, g, b }
		end
		curves[palette] = Client.ColourCurve(points) or false
	end
	return curves[palette] or nil
end
