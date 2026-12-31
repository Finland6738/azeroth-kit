-- The four zones of a chart of points, each with its name in its outer corner: a veil of the colour of the texts, stronger in two of them, so
-- that no zone is told by its colour. Lua 5.1. GPL-3.0. Written for the kit. It is a part a chart holds, not a component. After ChartScatter.lua.
--
--   local zones = Kit.ChartZones.New(plot)       once, in `build`: the veils are on the lowest layer of the plot, the names over the grid
--   zones:Draw(list, names, size)                the rectangles of ChartScatter.Zones; `names`: the words of the four, { topLeft, topRight,
--                                                bottomLeft, bottomRight }; `size`: that of the chart. A name is cut where its zone ends, and left
--                                                out where the zone is too small for one
--   zones:Rest()                                 all of it away
local _, ns = ...
local Kit = ns.Kit
local D, Class, Theme, Head = Kit.ThemeData, Kit.Class, Kit.Theme, Kit.ChartHead
local shown = Kit.ChartData.Shown
local take, rest, widthOf = Head.Take, Head.Rest, Head.Width

local Zones = Class.New("ChartZones")
Kit.ChartZones = Zones

local XS = D.space.xs
local LEAST = 24                        -- a zone narrower than this has no name

function Zones.New(plot)
	local zones = Class.Object(Zones, { plot = plot, veils = {}, names = {}, probe = plot:CreateFontString(nil, "BORDER") })
	zones.probe:Hide()
	return zones
end

local function corner(zone) return (zone.top and "top" or "bottom") .. (zone.right and "Right" or "Left") end

function Zones:Draw(list, names, size)
	local plot, probe = self.plot, self.probe
	Theme.Font(probe, "label-small", size)
	local high = select(2, probe:GetFont())
	local written = 0
	for i, zone in ipairs(list) do
		local veil = take(self.veils, i, function() return plot:CreateTexture(nil, "BACKGROUND", nil, -8) end)
		Theme.Fill(veil, "text-1", zone.dark and D.veils.zoneStrong or D.veils.zone)
		veil:ClearAllPoints()
		veil:SetPoint("BOTTOMLEFT", plot, "BOTTOMLEFT", zone.x, zone.y)
		veil:SetSize(zone.wide, zone.tall)

		local words = names and names[corner(zone)]
		if shown(words) and zone.wide >= LEAST and zone.tall >= high + 2 * XS then
			written = written + 1
			local label = take(self.names, written, function() return plot:CreateFontString(nil, "BORDER") end)
			Theme.Font(label, "label-small", size)
			Theme.Text(label, "text-2")
			label:SetWordWrap(false)
			label:SetMaxLines(1)
			label:SetJustifyH(zone.right and "RIGHT" or "LEFT")
			label:SetWidth(0)
			Theme.SetText(label, words)
			label:SetWidth(math.max(math.min(widthOf(label, words, zone.wide), zone.wide - 2 * XS), 1))
			label:ClearAllPoints()
			local point = (zone.top and "TOP" or "BOTTOM") .. (zone.right and "RIGHT" or "LEFT")
			local x = zone.x + (zone.right and zone.wide - XS or XS)
			local y = zone.y + (zone.top and zone.tall - XS or XS)
			label:SetPoint(point, plot, "BOTTOMLEFT", x, y)
		end
	end
	rest(self.veils, #list + 1)
	rest(self.names, written + 1)
end

function Zones:Rest()
	rest(self.veils, 1)
	rest(self.names, 1)
end
