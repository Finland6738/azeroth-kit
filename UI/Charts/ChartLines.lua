-- The lines of a chart: each run of a series as short straight lines, a dot for a value alone, and the marks on its points. Lua 5.1. GPL-3.0.
-- From LineChart.lua, where it was until a chart of columns needed a line too. It is a part a chart holds, not a component. The way between two
-- points and the dashes are those of ChartPaths.lua, the shapes those of ChartPoints.lua. After ChartGround.lua and ChartPaths.lua.
--
--   local lines = Kit.ChartLines.New(plot, layer, sublevel, halo, parent, dots)
--                                                     once, in `build`: where on the plot the lines are drawn. With `halo` each line has the
--                                                     ground of the chart around it, and is told from what it crosses. They are made on
--                                                     `parent` (the plot) and placed on the plot; `dots` is the sublevel of their shapes
--   local ends, endOf = lines:Draw(spec)              draws them; `ends` are the ends of the lines, { y, text, token } for each named one,
--                                                     and endOf[i] the series of ends[i]. `spec`:
--       series          those of ChartData.Series
--       skip(one, i)    true for a series that is not drawn
--       along(x)        where an x is along the line; it grows with x
--       across(y)       where a value is, the other way
--       place(a, c)     the point of the plot, from its lower left corner; without it (a, c)
--       length          how long `along` is: more points than that are thinned
--       curve           "straight" (without it), "smooth" or "step"
--       tokenOf(value, id, x)      the addon's: the token of the shape of a point
--       tokenBetween(value, id, x, to)   the addon's: that of the part from a value to the next. A part whose token is not that of its series
--                       is drawn in short dashes, so that it is not told by colour alone
--       every           true: `tokenOf` colours a value alone too, and a series with no shape has circles on its points for it
--       last            true: only the last point of each series has its shape, a circle without one: a small line
--   lines:Fade(at)                                    the opacity of each series: at(one)
--   lines:Rest()                                      all of it away
--   Kit.ChartLines.Mark(pool, i, plot, x, y, side, token, sublevel, shape, opacity, parent)
--                                                     a mark of a series at (x, y) of the plot: round, or the shape of D.marks
--
-- A series says of itself `dash` ("dashes" or "dots"), `gaps` (the longest hole in x that is joined with dots) and `point` (its shape).
local _, ns = ...
local Kit = ns.Kit
local D, Class, Theme = Kit.ThemeData, Kit.Class, Kit.Theme
local Ground, Paths = Kit.ChartGround, Kit.ChartPaths
local Data = Kit.ChartData
local shown = Data.Shown

local Lines = Class.New("ChartLines")
Kit.ChartLines = Lines

local MARK, DOT = 8, 5                   -- the point under the pointer, a value alone
local HALO = 6                           -- the ground around a line that crosses fills, two points on each side of it
-- on and off of a pattern, in points: a line of dashes, one of dots, a part that has another colour, a hole that is joined
local PATTERNS = { dashes = { 6, 4 }, dots = { 2, 5 }, part = { 5, 4 }, join = { 3, 6 } }
Lines.MARK = MARK
Lines.PATTERNS = PATTERNS

function Lines.New(plot, layer, sublevel, halo, parent, dots)
	local made = parent or plot
	return Class.Object(Lines, { plot = plot, parent = made, layer = layer or "ARTWORK", sublevel = sublevel or 0, halo = halo,
		lines = {}, dots = {}, halos = {}, lineOf = {}, lineToken = {}, lineFaint = {}, dotOf = {}, dotToken = {},
		points = Kit.ChartPoints.New(made, plot, dots or -2) })
end

function Lines.Mark(pool, i, plot, x, y, side, token, sublevel, shape, opacity, parent)
	local one = Ground.Take(pool, i, function() return (parent or plot):CreateTexture(nil, "OVERLAY", nil, sublevel) end)
	Theme.Mark(one, shape or "circle", token, opacity)
	one:SetSize(side, side)
	one:ClearAllPoints()
	one:SetPoint("CENTER", plot, "BOTTOMLEFT", x, y)
	return one
end

local function segment(self, pool, i, sublevel, thick, x1, y1, x2, y2, token, opacity)
	local plot, parent = self.plot, self.parent
	local line = Ground.Take(pool, i, function() return parent:CreateLine(nil, self.layer, nil, sublevel) end)
	Theme.Fill(line, token, opacity)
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

-- The runs of a series: lists of { x = along, y = across, value, at = its x } without a hole.
local function runsOf(one, along, across)
	local runs, run = {}, nil
	for _, p in ipairs(one.points) do
		if p.y then
			if not run then
				run = {}
				runs[#runs + 1] = run
			end
			run[#run + 1] = { x = along(p.x), y = across(p.y), value = p.y, at = p.x }
		else
			run = nil
		end
	end
	return runs
end

local function same(a, c) return a, c end

local function lengthOf(path, place)
	local total, px, py = 0, nil, nil
	for _, vertex in ipairs(path) do
		local x, y = place(vertex.x, vertex.y)
		if px then total = total + math.sqrt((x - px) ^ 2 + (y - py) ^ 2) end
		px, py = x, y
	end
	return total
end

-- One piece of a line, in its colour; `faint` the opacity it has without a name pointed at.
local function piece(self, count, x1, y1, x2, y2, one, token, faint)
	local n = count.lines + 1
	count.lines = n
	segment(self, self.lines, n, self.sublevel, D.line.chosen, x1, y1, x2, y2, token, faint)
	self.lineOf[n], self.lineToken[n], self.lineFaint[n] = one, token, faint
end

-- The line of one run of two points or more.
local function drawRun(self, spec, count, one, run)
	local place = spec.place or same
	local path = Paths.Way(run, spec.curve)
	local tokens, patterns, dashed = {}, {}, false
	for k = 1, #run - 1 do
		local token, pattern = one.token, one.dash and PATTERNS[one.dash]
		if spec.tokenBetween then
			token = Data.Token(spec.tokenBetween, one.token, run[k].value, one.key, run[k].at, run[k + 1].value)
			if token ~= one.token then pattern = PATTERNS.part end
		end
		tokens[k], patterns[k], dashed = token, pattern, dashed or pattern ~= nil
	end
	local factor = 1
	if dashed then factor = Paths.Fit(lengthOf(path, place), PATTERNS.dots[1] + PATTERNS.dots[2]) end
	local at, pattern, token = 0, nil, nil
	local function emit(x1, y1, x2, y2) piece(self, count, x1, y1, x2, y2, one, token, 1) end
	local x1, y1 = place(path[1].x, path[1].y)
	for j = 2, #path do
		local vertex = path[j]
		local x2, y2 = place(vertex.x, vertex.y)
		if self.halo then
			count.halos = count.halos + 1
			segment(self, self.halos, count.halos, self.sublevel - 1, HALO, x1, y1, x2, y2, "surface-1")
		end
		token = tokens[vertex.k]
		if patterns[vertex.k] ~= pattern then pattern, at = patterns[vertex.k], 0 end
		if pattern then
			at = Paths.Dash(x1, y1, x2, y2, pattern[1] * factor, pattern[2] * factor, at, emit)
		else
			emit(x1, y1, x2, y2)
		end
		x1, y1 = x2, y2
	end
end

-- A hole that is not longer than the series says: dots from the last value before it to the first after it, weaker than the line.
local function join(self, spec, count, one, before, after)
	local a, b = before[#before], after[1]
	if not (one.gaps and b.at - a.at <= one.gaps) then return end
	local place = spec.place or same
	local x1, y1 = place(a.x, a.y)
	local x2, y2 = place(b.x, b.y)
	local pattern = PATTERNS.join
	local factor = Paths.Fit(math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2), pattern[1] + pattern[2])
	Paths.Dash(x1, y1, x2, y2, pattern[1] * factor, pattern[2] * factor, 0,
		function(ax, ay, bx, by) piece(self, count, ax, ay, bx, by, one, one.token, D.veils.join) end)
end

local function putPoint(self, spec, one, point)
	local place = spec.place or same
	local x, y = place(point.x, point.y)
	self.points:Put(one, x, y, Data.Token(spec.tokenOf, one.token, point.value, one.key, point.at))
end

function Lines:Draw(spec)
	local plot, place = self.plot, spec.place or same
	local count, ends, endOf = { lines = 0, halos = 0, dots = 0 }, {}, {}
	self.points:Begin()
	for index, one in ipairs(spec.series) do
		local runs = spec.skip(one, index) and {} or runsOf(one, spec.along, spec.across)
		local shaped = one.point ~= nil or spec.every and spec.tokenOf ~= nil
		for r, run in ipairs(runs) do
			if #run > spec.length then
				run = thinned(run)
				runs[r] = run
			end
			if r > 1 then join(self, spec, count, one, runs[r - 1], run) end
			if #run > 1 then
				drawRun(self, spec, count, one, run)
			elseif not (shaped or spec.last and r == #runs) then
				count.dots = count.dots + 1
				local x, y = place(run[1].x, run[1].y)
				local token = spec.every and Data.Token(spec.tokenOf, one.token, run[1].value, one.key, run[1].at) or one.token
				Lines.Mark(self.dots, count.dots, plot, x, y, DOT, token, nil, nil, 1, self.parent)
				self.dotOf[count.dots], self.dotToken[count.dots] = one, token
			end
			if shaped and not spec.last then
				for _, point in ipairs(Kit.ChartPoints.Spaced(run)) do putPoint(self, spec, one, point) end
			end
		end
		local last = runs[#runs]
		if spec.last and last then putPoint(self, spec, one, last[#last]) end
		if last and shown(one.text) then
			ends[#ends + 1] = { y = last[#last].y, text = one.text, token = one.token }
			endOf[#ends] = one
		end
	end
	Ground.Rest(self.lines, count.lines + 1)
	Ground.Rest(self.halos, count.halos + 1)
	Ground.Rest(self.dots, count.dots + 1)
	self.points:End()
	return ends, endOf
end

function Lines:Fade(at)
	for i, line in ipairs(self.lines) do
		local one = line:IsShown() and self.lineOf[i]
		if one then Theme.Fill(line, self.lineToken[i], at(one) * self.lineFaint[i]) end
	end
	for i, dot in ipairs(self.dots) do
		local one = dot:IsShown() and self.dotOf[i]
		if one then Theme.Tint(dot, self.dotToken[i], at(one)) end
	end
	self.points:Fade(at)
end

function Lines:Rest()
	Ground.Rest(self.lines, 1)
	Ground.Rest(self.halos, 1)
	Ground.Rest(self.dots, 1)
	self.points:Rest()
end
