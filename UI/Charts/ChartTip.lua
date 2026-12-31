-- What a chart says under the pointer: the tooltip of the kit, with a line for each series, and one of the addon when it has one; and which
-- point is the nearest. Lua 5.1. GPL-3.0. From LineChart.lua, where it was until the other charts needed it. It is a part a chart holds, not a
-- component. After ChartGround.lua.
--
--   Kit.ChartTip.Options(more)                 adds to `more` the options of a chart with a tooltip, and gives it
--   local tip = Kit.ChartTip.New(plot, hover)  once, in `build`. `plot`: what is said is beside a point of it; `hover`: the frame that takes the
--                                              pointer. `tip.point` is where the tooltip is
--   tip:Say(options, at, x, y)                 says `at` beside the point (x, y) of the plot: { x, text, values = { { id, text, value, to,
--                                              mark, token, share, said }, ... }, total }: `text` the words over the values, `to` the end of a value that goes to
--                                              another, `share` its part of the whole, already written, `mark` and `token` the shape and the colour drawn beside the line, `said`
--                                              the value as a chart writes it itself, in place of `format`, `total` a line under them,
--                                              already written
--   tip:Hush()                                 nothing is said
--   Kit.ChartTip.Near(series, gone, g, x, y)   the point of the drawn series nearest to (x, y) of the plot, and those at the same place:
--                                              { { series = i, point = p, x, y }, ... }. Empty when none is within REACH
--
-- `tipText(at)` gives one more line, or some in a text with new lines, or nothing: a text, or { text, token }. It gets a table of its own, made
-- each time. An error in it goes to the game, and the chart says what it says without it.
local _, ns = ...
local Kit = ns.Kit
local D, Class, Client, Tip = Kit.ThemeData, Kit.Class, Kit.Client, Kit.Tip
local Scale, shown = Kit.ChartScale, Kit.ChartData.Shown

local ChartTip = Class.New("ChartTip")
Kit.ChartTip = ChartTip

local REACH = 12                 -- a point is pointed at from this far
local SAME = 0.5                 -- two points this near are at one place
local SPOT = D.space.sm          -- what the tooltip is beside

function ChartTip.Options(more)
	more.tip = { kind = "choice", values = { "all", "point", "none" }, usual = "all" }
	more.tipText = { kind = "call" }
	return more
end

function ChartTip.New(plot, hover)
	local point = CreateFrame("Frame", nil, plot)
	point:SetSize(SPOT, SPOT)
	-- the pointer over the chart is over it too. Something is said once and taken away, so that the tooltip knows of the point before there is
	-- anything to say: who comes on the chart far from every point, and then near one, is told of it
	Tip.Part(point, hover)
	Tip.Attach(point, " ")
	Tip.Attach(point, nil)
	return Class.Object(ChartTip, { plot = plot, point = point })
end

-- The line of the addon, or nothing.
local function more(options, at)
	local ask = options.tipText
	if not ask then return end
	local said
	Client.Call(function() said = ask(at) end)
	if Client.IsSecret(said) then return said end
	local kind = type(said)
	if kind == "string" or kind == "number" or kind == "table" then return said end
end

function ChartTip:Say(options, at, x, y)
	local lines = { title = at.text }
	for _, one in ipairs(at.values) do
		local said = one.said or Scale.Words(options, one.value)
		if one.to ~= nil then said = said .. " \226\128\147 " .. Scale.Words(options, one.to) end   -- an en dash
		if one.share then said = said .. " \194\183 " .. one.share end                                 -- a dot in the middle
		local line = shown(one.text) and one.text .. ": " .. said or said
		if one.mark then line = { text = line, mark = { shape = one.mark, token = one.token } } end
		lines[#lines + 1] = line
	end
	if at.total then lines[#lines + 1] = at.total end
	-- the words are made first: the addon may change what it is given
	local line = more(options, at)
	if Client.IsSecret(line) or line ~= nil then lines[#lines + 1] = line end
	self.point:ClearAllPoints()
	self.point:SetPoint("CENTER", self.plot, "BOTTOMLEFT", x, y)
	Tip.Attach(self.point, lines, "right")
end

function ChartTip:Hush() Tip.Attach(self.point, nil) end

-- --- the nearest point ------------------------------------------------------------------------------------------------------

-- The first of `points`, in the order of x, that is not before `from` on the plot.
local function first(points, g, from)
	local low, high = 1, #points + 1
	while low < high do
		local middle = math.floor((low + high) / 2)
		if g.x(points[middle].x) < from then low = middle + 1 else high = middle end
	end
	return low
end

function ChartTip.Near(series, gone, g, x, y)
	local found, best = {}, nil
	for i, one in ipairs(series) do
		if not gone[i] then
			local mine
			local points = one.points
			for k = first(points, g, x - REACH), #points do
				local point = points[k]
				local px = g.x(point.x)
				if px > x + REACH then break end
				if point.y then
					local py = g.y(point.y)
					local far = (px - x) ^ 2 + (py - y) ^ 2
					if far <= REACH ^ 2 and (not mine or far < mine.far) then mine = { series = i, point = point, x = px, y = py, far = far } end
				end
			end
			if mine then
				found[#found + 1] = mine
				if not best or mine.far < best.far then best = mine end
			end
		end
	end
	local out = {}
	for _, one in ipairs(found) do
		if math.abs(one.x - best.x) <= SAME and math.abs(one.y - best.y) <= SAME then out[#out + 1] = one end
	end
	return out
end
