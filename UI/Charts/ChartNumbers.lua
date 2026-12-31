-- The numbers a chart of columns writes at their ends, with its option `values`: of each column its value, of each pile its total when all of
-- it is known. One that has no room is left out: a number is never cut. Lua 5.1. GPL-3.0. Written for the kit. It is a part a chart holds, not
-- a component. After ChartGround.lua, ChartColumns.lua and ChartPiles.lua.
--
--   Kit.ChartNumbers.Widest(chart, lanes, stacked)        how wide the widest is: the room to keep for them beside the highest
--   Kit.ChartNumbers.Write(chart, lanes, groups, slot, stacked)   writes them, after the columns. In its private values the chart has probe, a
--       text of its own to measure with, said (the labels, on its plot), saidOf, and of the drawing: geometry, lying, across, width,
--       over_top and over_right, the room kept
local _, ns = ...
local Kit = ns.Kit
local D, Theme = Kit.ThemeData, Kit.Theme
local Ground, Scale, Piles = Kit.ChartGround, Kit.ChartScale, Kit.ChartPiles

local Numbers = {}
Kit.ChartNumbers = Numbers

local XS = D.space.xs
local GAP = Kit.ChartColumns.GAP

local function widthOf(self, words)
	local kit = self.kit
	Theme.Font(kit.probe, "number-small", kit.options.size)
	Theme.SetText(kit.probe, words)
	return Ground.Width(kit.probe, words, Ground.NAMES)
end

-- What `values` writes: for each pile its total, when all of it is known, else for each column its value.
local function numbersOf(pile, stacked)
	if not stacked then return pile end
	if not (pile.whole and pile[1]) then return {} end
	local total = pile.up + pile.down
	return { { total = true, value = total, down = pile.up == 0 and pile.down < 0, from = 0,
		to = pile.up > 0 and pile.up or pile.down } }
end

function Numbers.Widest(self, lanes, stacked)
	local kit, wide = self.kit, 0
	for _, column in ipairs(kit.columns) do
		for _, lane in ipairs(lanes) do
			for _, one in ipairs(numbersOf(Piles.Pile(column, lane, stacked), stacked)) do
				wide = math.max(wide, widthOf(self, Scale.Words(kit.options, one.value)))
			end
		end
	end
	return wide
end

function Numbers.Write(self, lanes, groups, slot, stacked)
	local kit, used = self.kit, 0
	local g, plot, high = kit.geometry, kit.plot, kit.ground:High("number-small")
	-- what a number has across, beside its neighbours
	local room = #lanes == 1 and slot - 2 or kit.width + 2 * GAP
	for _, group in ipairs(groups) do
		for j in ipairs(lanes) do
			local pile = group.piles[j]
			for _, one in ipairs(#group.columns == 1 and numbersOf(pile, stacked) or {}) do
				local words = Scale.Words(kit.options, one.value)
				local down = one.down
				if down == nil then down = one.value < 0 end
				local wide = widthOf(self, words)
				if (kit.lying and high or wide) <= room then
					used = used + 1
					local label = Ground.Take(kit.said, used, function() return plot:CreateFontString(nil, "OVERLAY") end)
					Theme.Font(label, "number-small", kit.options.size)
					Theme.Text(label, "text-2")
					label:SetWordWrap(false)
					Theme.SetText(label, words)
					label:ClearAllPoints()
					local a = group.start + (j - 1) * (kit.width + GAP) + kit.width / 2
					local c = kit.across(one.to)
					if not one.total and not down then c = math.max(c, kit.across(0) + 1) end
					if kit.lying then
						local x = down and math.max(c - XS, wide) or math.min(c + XS, g.wide + kit.over_right - wide)
						label:SetPoint(down and "RIGHT" or "LEFT", plot, "BOTTOMLEFT", x, g.tall - a)
					else
						local y = down and math.max(c - 2, high) or math.min(c + 2, g.tall + kit.over_top - high)
						label:SetPoint(down and "TOP" or "BOTTOM", plot, "BOTTOMLEFT", a, y)
					end
					kit.saidOf[used] = not one.total and kit.series[one.i] or false
				end
			end
		end
	end
	Ground.Rest(kit.said, used + 1)
end
