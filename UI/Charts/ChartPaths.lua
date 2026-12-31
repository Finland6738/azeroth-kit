-- The way of a line between its points, straight, curved or in steps, and its dashes. Plain numbers, nothing on the screen. Lua 5.1.
-- GPL-3.0. Written for the kit, with the cases of the drawing the owner approved; the slopes of the curve are those of Fritsch and Carlson, known
-- for monotone cubic interpolation. After ChartData.lua.
--
--   local path = Kit.ChartPaths.Way(run, curve)     the way through `run`, a list of { x, y } in the order of x: a list of { x, y, k }, where
--                                                   the piece that ends at path[j] lies between run[k] and run[k + 1]. `curve`: "smooth" never
--                                                   goes beyond the two values it joins, "step" holds a value until the next x, else straight
--   local run = Kit.ChartPaths.Thinned(run)         fewer points for the same look: the least and the greatest of each two points of the width
--   local factor = Kit.ChartPaths.Fit(length, period)      how much longer a pattern of `period` has to be, for a line `length` long
--   local at = Kit.ChartPaths.Dash(x1, y1, x2, y2, on, off, at, emit)
--                                                   the dashes of the piece from (x1, y1) to (x2, y2): emit(ax, ay, bx, by) for each. `at`: how
--                                                   far in the pattern it begins; gives where the piece after it begins
local _, ns = ...
local Kit = ns.Kit

local Paths = {}
Kit.ChartPaths = Paths

local TINY = 1e-6     -- two x this near are one
local ERROR = 0.3     -- how far in points a straight piece may be from the curve
local PIECE = 2       -- no piece of a curve is narrower than this
local MOST = 16       -- pieces between two points
local DASHES = 400    -- of one line: beyond, its pattern grows with it
local HAIR = 0.01     -- a dash shorter than this is none

-- The slope at each point of a curve that never leaves the two values of a piece: the mean of the two pieces beside it, none where the line
-- turns back, and at most three times the flatter of the two. `d[i]` is the slope of the chord from i to i + 1, nothing between two equal x.
local function slopes(run)
	local d, m = {}, {}
	for i = 1, #run - 1 do
		local h = run[i + 1].x - run[i].x
		if h > TINY then d[i] = (run[i + 1].y - run[i].y) / h end
	end
	for i = 1, #run do
		local a, b = d[i - 1], d[i]
		if not (a and b) then
			m[i] = a or b or 0
		elseif a * b <= 0 then
			m[i] = 0
		else
			local slope, limit = (a + b) / 2, 3 * math.min(math.abs(a), math.abs(b))
			if math.abs(slope) > limit then slope = slope > 0 and limit or -limit end
			m[i] = slope
		end
	end
	return d, m
end

-- As few pieces as the eye needs: one where the curve is as good as its chord.
local function piecesOf(h, d, from, to)
	if not d or h < 2 * PIECE then return 1 end
	local far = h * 4 / 27 * (math.abs(from - d) + math.abs(to - d))
	if far <= ERROR then return 1 end
	return math.max(math.min(math.ceil(math.sqrt(far / ERROR)), math.floor(h / PIECE), MOST), 1)
end

local function smooth(run, out)
	local d, m = slopes(run)
	for i = 1, #run - 1 do
		local a, b = run[i], run[i + 1]
		local h = b.x - a.x
		local low, high = math.min(a.y, b.y), math.max(a.y, b.y)
		local n = piecesOf(h, d[i], m[i], m[i + 1])
		for j = 1, n - 1 do
			local t = j / n
			local t2 = t * t
			local t3 = t2 * t
			local y = (2 * t3 - 3 * t2 + 1) * a.y + (t3 - 2 * t2 + t) * h * m[i] + (3 * t2 - 2 * t3) * b.y + (t3 - t2) * h * m[i + 1]
			-- the slopes keep it between the two already: this is for what a rounding adds
			out[#out + 1] = { x = a.x + h * t, y = math.min(math.max(y, low), high), k = i }
		end
		out[#out + 1] = { x = b.x, y = b.y, k = i }
	end
end

function Paths.Way(run, curve)
	local out = { { x = run[1].x, y = run[1].y } }
	if curve == "smooth" and #run > 2 then
		smooth(run, out)
		return out
	end
	for i = 1, #run - 1 do
		local a, b = run[i], run[i + 1]
		if curve == "step" then
			out[#out + 1] = { x = b.x, y = a.y, k = i }
			if a.y ~= b.y then out[#out + 1] = { x = b.x, y = b.y, k = i } end
		else
			out[#out + 1] = { x = b.x, y = b.y, k = i }
		end
	end
	return out
end

-- Of the points of one run, when there are more than room: the least and the greatest of each two points of the width.
function Paths.Thinned(run)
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

function Paths.Fit(length, period) return math.max(length / (period * DASHES), 1) end

function Paths.Dash(x1, y1, x2, y2, on, off, at, emit)
	local dx, dy = x2 - x1, y2 - y1
	local length = math.sqrt(dx * dx + dy * dy)
	local period, done = on + off, 0
	while length - done > HAIR do
		local drawn = at < on
		local step = math.min((drawn and on or period) - at, length - done)
		if drawn and step > HAIR then
			local from, to = done / length, (done + step) / length
			emit(x1 + dx * from, y1 + dy * from, x1 + dx * to, y1 + dy * to)
		end
		done, at = done + step, at + step
		-- on the edge of a part of the pattern it is over it, or a hair of a number would hold the walk for ever
		if drawn and on - at < HAIR then at = on end
		if period - at < HAIR then at = 0 end
	end
	return at
end
