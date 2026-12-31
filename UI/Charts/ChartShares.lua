-- The parts of a round chart: which there are, what each is worth in each ring, its share of the whole and how wide its slice is. Plain
-- numbers, nothing on the screen. Lua 5.1. GPL-3.0. Written for the kit. After ChartData.lua.
--
--   Kit.ChartShares.Parts(series, columns, word)   from ChartData.Series, where a series is a ring and an x is a part, the same in every ring:
--                                          { key, text, token, x, values, unknown } for each. values[r] is what it is worth in the ring r. With
--                                          more than MOST the first five stay and the others are one, called `word`
--   Kit.ChartShares.Ring(parts, r, gone)   { total, slices }, a slice { part = its place, value, share } for each part over zero that is drawn, in
--                                          their order. total is nothing when one of the parts is not known
--   Kit.ChartShares.Spread(slices, turn, from, least)   gives each slice its `from` and `to`, in radians: together they are `turn`, and none is
--                                          under `least`, so that a small part is still seen; the others give up what it takes
--
-- What the game hides, what is no number and what is under zero has no share: it is a hole, with no slice, and the total and the shares of its ring are
-- not known. A part a ring does not name at all is not in it, and changes nothing.
local _, ns = ...
local Kit = ns.Kit
local Client, Options, Data = Kit.Client, Kit.Options, Kit.ChartData

local Shares = {}
Kit.ChartShares = Shares

local MOST = 6   -- as many as the colours of the series
Shares.MOST = MOST

-- What a part is called by: its `id`, else its name, else its place, as a series.
local function keyOf(id, text, place, used)
	for _, one in ipairs({ { id }, { text }, { place } }) do
		local key = one[1]
		if not Client.IsSecret(key) and (type(key) == "string" or type(key) == "number") and not used[key] then
			used[key] = true
			return key
		end
	end
end

-- The points of each series by their x.
local function placed(series)
	local out = {}
	for r, one in ipairs(series) do
		out[r] = {}
		for _, point in ipairs(one.points) do out[r][point.x] = point end
	end
	return out
end

-- Puts in `part` what the point is worth in the ring r.
local function add(part, r, point)
	local value = point.y
	if not value then
		part.unknown[r] = true
	else
		if value < 0 then part.unknown[r] = true end
		part.values[r] = (part.values[r] or 0) + value
	end
end

function Shares.Parts(series, columns, word)
	local out, used, points = {}, {}, placed(series)
	local many = #columns > MOST
	for i, column in ipairs(columns) do
		local rest = many and i >= MOST
		local part = rest and out[MOST] or { x = column.x, values = {}, unknown = {}, mark = "square" }
		local id, token
		for r = 1, #series do
			local point = points[r][column.x]
			if point then
				if id == nil then id = point.id end
				if token == nil then token = point.token end
				add(part, r, point)
			end
		end
		if rest and not out[MOST] then
			part.key, part.text, part.token = keyOf("others", nil, MOST, used), word, "series-" .. MOST
		elseif not rest then
			if token == nil or Options.Wrong({ kind = "token" }, token) then token = "series-" .. i end
			part.key, part.text, part.token = keyOf(id, column.text, i, used), column.text, token
		end
		out[math.min(i, MOST)] = part
	end
	if many then   -- some values of which one is not known are no number to write
		local last = out[MOST]
		for r in pairs(last.unknown) do last.values[r] = nil end
	end
	return out
end

function Shares.Ring(parts, r, gone)
	local slices, most, known = {}, 0, true
	for i, part in ipairs(parts) do
		if not gone[i] then
			local value = part.values[r]
			if part.unknown[r] then
				known = false
			elseif value and value > 0 then
				slices[#slices + 1] = { part = i, value = value }
				most = math.max(most, value)
			end
		end
	end
	-- in parts of the largest: values near the end of the numbers there are would add up to none
	local sum = 0
	for _, slice in ipairs(slices) do sum = sum + slice.value / most end
	for _, slice in ipairs(slices) do slice.share = slice.value / most / sum end
	return { slices = slices, total = known and Data.Number(sum * most) or nil, known = known }
end

function Shares.Spread(slices, turn, from, least)
	local n = #slices
	least = math.min(least, turn / math.max(2 * n, 1))
	local held, free, weight, again = {}, turn, 1, true
	while again do
		again = false
		for i, slice in ipairs(slices) do
			if not held[i] and slice.share * free < least * weight then
				held[i], again = true, true
				free, weight = free - least, weight - slice.share
			end
		end
	end
	local at = from
	for i, slice in ipairs(slices) do
		slice.from = at
		at = i == n and from + turn or at + (held[i] and least or slice.share / weight * free)
		slice.to = at
	end
	return slices
end
