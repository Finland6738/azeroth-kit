-- The lines of a chart: each run of a series as short straight lines, a dot for a value alone, and the marks on its points. Lua 5.1. GPL-3.0.
-- From LineChart.lua, where it was until a chart of columns needed a line too. It is a part a chart holds, not a component. After ChartGround.lua.
--
--   local lines = Kit.ChartLines.New(plot, layer, sublevel, halo)   once, in `build`: where on the plot the lines are drawn. With `halo` each
--                                                     line has the ground of the chart around it, and is told from what it crosses
--   local ends, endOf = lines:Draw(spec)              draws them; `ends` are the ends of the lines, { y, text, token } for each named one,
--                                                     and endOf[i] the series of ends[i]. `spec`:
--       series          those of ChartData.Series
--       skip(one, i)    true for a series that is not drawn
--       along(x)        where an x is along the line; it grows with x
--       across(y)       where a value is, the other way
--       place(a, c)     the point of the plot, from its lower left corner; without it (a, c)
--       length          how long `along` is: more points than that are thinned
--   lines:Fade(at)                                    the opacity of each series: at(one)
--   lines:Rest()                                      all of it away
--   Kit.ChartLines.Mark(pool, i, plot, x, y, side, token, sublevel)   a round mark of a series at (x, y) of the plot
local _, ns = ...
local Kit = ns.Kit
local D, Class, Theme = Kit.ThemeData, Kit.Class, Kit.Theme
local Ground = Kit.ChartGround
local shown = Kit.ChartData.Shown

local Lines = Class.New("ChartLines")
Kit.ChartLines = Lines

local MARK, DOT = 8, 5                   -- the point under the pointer, a value alone
local HALO = 6                           -- the ground around a line that crosses fills, two points on each side of it
Lines.MARK = MARK

function Lines.New(plot, layer, sublevel, halo)
	return Class.Object(Lines, { plot = plot, layer = layer or "ARTWORK", sublevel = sublevel or 0, halo = halo,
		lines = {}, dots = {}, halos = {}, lineOf = {}, dotOf = {} })
end

function Lines.Mark(pool, i, plot, x, y, side, token, sublevel)
	local one = Ground.Take(pool, i, function()
		local texture = plot:CreateTexture(nil, "OVERLAY", nil, sublevel)
		Theme.Shape(texture, "circle")
		return texture
	end)
	one:SetSize(side, side)
	Theme.Tint(one, token)
	one:ClearAllPoints()
	one:SetPoint("CENTER", plot, "BOTTOMLEFT", x, y)
	return one
end

local function segment(self, pool, i, sublevel, thick, x1, y1, x2, y2, token)
	local plot = self.plot
	local line = Ground.Take(pool, i, function() return plot:CreateLine(nil, self.layer, nil, sublevel) end)
	Theme.Fill(line, token)
	line:SetThickness(thick)
	line:SetStartPoint("BOTTOMLEFT", plot, x1, y1)
	line:SetEndPoint("BOTTOMLEFT", plot, x2, y2)
end

-- Of the points of one run, when there are more than room: the least and the greatest of each two points of the width.
local function thinned(run)
	local out, bucket, low, high = {}, nil, nil, nil
	local function flush()
		if not bucket then return end
		if low == high then
			out[#out + 1] = low
		elseif low.n < high.n then
			out[#out + 1], out[#out + 2] = low, high
		else
			out[#out + 1], out[#out + 2] = high, low
		end
	end
	for i, one in ipairs(run) do
		one.n = i
		local at = math.floor(one.x / 2)
		if at ~= bucket then
			flush()
			bucket, low, high = at, one, one
		else
			if one.y < low.y then low = one end
			if one.y > high.y then high = one end
		end
	end
	flush()
	if out[1] ~= run[1] then table.insert(out, 1, run[1]) end
	if out[#out] ~= run[#run] then out[#out + 1] = run[#run] end
	return out
end

-- The runs of a series: lists of { x = along, y = across } without a hole.
local function runsOf(one, along, across)
	local runs, run = {}, nil
	for _, p in ipairs(one.points) do
		if p.y then
			if not run then
				run = {}
				runs[#runs + 1] = run
			end
			run[#run + 1] = { x = along(p.x), y = across(p.y) }
		else
			run = nil
		end
	end
	return runs
end

local function same(a, c) return a, c end

function Lines:Draw(spec)
	local plot, place = self.plot, spec.place or same
	local lines, dots, ends, endOf = 0, 0, {}, {}
	for index, one in ipairs(spec.series) do
		local runs = spec.skip(one, index) and {} or runsOf(one, spec.along, spec.across)
		for _, run in ipairs(runs) do
			if #run > spec.length then run = thinned(run) end
			if #run == 1 then
				dots = dots + 1
				local x, y = place(run[1].x, run[1].y)
				Lines.Mark(self.dots, dots, plot, x, y, DOT, one.token)
				self.dotOf[dots] = one
			end
			for i = 2, #run do
				lines = lines + 1
				local x1, y1 = place(run[i - 1].x, run[i - 1].y)
				local x2, y2 = place(run[i].x, run[i].y)
				if self.halo then segment(self, self.halos, lines, self.sublevel - 1, HALO, x1, y1, x2, y2, "surface-1") end
				segment(self, self.lines, lines, self.sublevel, D.line.chosen, x1, y1, x2, y2, one.token)
				self.lineOf[lines] = one
			end
		end
		local last = runs[#runs]
		if last and shown(one.text) then
			ends[#ends + 1] = { y = last[#last].y, text = one.text, token = one.token }
			endOf[#ends] = one
		end
	end
	Ground.Rest(self.lines, lines + 1)
	Ground.Rest(self.halos, lines + 1)
	Ground.Rest(self.dots, dots + 1)
	return ends, endOf
end

function Lines:Fade(at)
	for i, line in ipairs(self.lines) do
		local one = line:IsShown() and self.lineOf[i]
		if one then Theme.Fill(line, one.token, at(one)) end
	end
	for i, dot in ipairs(self.dots) do
		local one = dot:IsShown() and self.dotOf[i]
		if one then Theme.Tint(dot, one.token, at(one)) end
	end
end

function Lines:Rest()
	Ground.Rest(self.lines, 1)
	Ground.Rest(self.halos, 1)
	Ground.Rest(self.dots, 1)
end
