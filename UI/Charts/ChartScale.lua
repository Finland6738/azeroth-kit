-- The scales of a chart: from where to where, what is written along it, and where a value is. Plain numbers, nothing on the screen.
-- Lua 5.1. GPL-3.0. From LineChart.lua. After ChartData.lua and ChartTime.lua.
--
-- A scale is { low, high, ticks, Over(length) }:
--   ticks               what is written along it, in order: { x = the value, text = the words }
--   scale.Over(length)  a function that gives where a value is on `length` points, from its beginning. What is out is on the edge
-- It does not know whether it goes up or across: ChartGround.lua puts it at the left or at the bottom. Another kind of scale (the places of
-- columns, the rows of a heatmap) is another table with `ticks` and `Over`.
--
--   Kit.ChartScale.Values(options, range, length, apart)   that of the values. `options`: min, max, atLeast, atMost, step, scale, format;
--                                                          `range`: ChartData.Range; `apart`: the least points between two words
--   Kit.ChartScale.Along(columns)                          that of the x of ChartData.Series, from the first to the last
--   Kit.ChartScale.Time(columns, length, apart)            the same, where x is a moment
--   Kit.ChartScale.Goals(options, name)                    the option `lines` of the component `name`: { value, text, name, said } for each
--   Kit.ChartScale.Words(options, value)                   how a value is written, on the axis and elsewhere
local _, ns = ...
local Kit = ns.Kit
local Data, Time = Kit.ChartData, Kit.ChartTime
local number = Data.Number

local Scale = {}
Kit.ChartScale = Scale

local TICKS = 4            -- about how many steps when nobody says one
local FAR = 1e300          -- beyond it a difference is not a number any more
local TINY = 1e-280        -- nearer than this two values are one, their steps would be under the smallest numbers
local FINE = 1e-12         -- under this part of its values a range has no steps a number can tell apart
local POWERS = 300         -- the farthest power of ten
local FEW = 3              -- with fewer powers than this, 2 and 5 times each are written too

local function log10(value) return math.log(value) / math.log(10) end

-- A step of 1, 2 or 5 times a power of ten, at least `raw`.
local function round(raw)
	local power = 10 ^ math.floor(math.log(raw) / math.log(10))
	for _, times in ipairs({ 1, 2, 5 }) do
		if power * times >= raw * (1 - 1e-9) then return power * times end
	end
	return power * 10
end

function Scale.Words(options, value)
	if value == 0 then value = 0 end   -- never "-0"
	if options.format then
		local said = options.format(value)
		if Data.Shown(said) then return said end
	end
	return ("%.10g"):format(value)
end

-- What is written when both ends are held and nothing round is between them, as 6 and 9 with a step of 10: an axis with no number says nothing.
local function bothEnds(options, low, high)
	return { { x = low, text = Scale.Words(options, low) }, { x = high, text = Scale.Words(options, high) } }
end

-- How many steps have room.
local function room(length, apart) return math.max(math.floor(length / apart), 2) end

-- --- the values, one step after the other -----------------------------------------------------------------------------------

-- `step` as it is when its lines have room between `bottom` and `top`, else 2, 5, 10... times it: a line stays at a multiple of what was asked.
local function thinned(step, bottom, top, most)
	step = math.max(step, (top - bottom) * 1e-9)   -- so many that no number could count them
	while true do
		local steps = math.ceil(top / step) - math.floor(bottom / step)
		if steps <= most then return step end
		step = step * round(math.max(steps / most, 2))
	end
end

local function even(options, range, length, apart)
	local low, high = number(options.min), number(options.max)
	local least, most = number(options.atLeast), number(options.atMost)
	local names = options.scale == "names"
	-- a scale of names has no zero to begin from
	local bottom = low or math.min(least or names and range.least or 0, range.least)
	local top = high or math.max(most or names and range.most or 0, range.most)
	bottom, top = math.min(math.max(bottom, -FAR), FAR), math.max(math.min(top, FAR), -FAR)
	if names and not (low or high) and top <= bottom then bottom, top = bottom - 1, top + 1 end   -- one name alone: in the middle
	local far = math.max(math.abs(bottom), math.abs(top))
	if top - bottom <= math.max(far * FINE, TINY) then
		local one = math.max(1, far * FINE * 10)
		if high == nil or low ~= nil then top = bottom + one else bottom = top - one end
	end
	local fit = room(length, apart)
	local asked = number(options.step)
	if asked and asked <= 0 then asked = nil end
	if names then
		asked = math.max(math.floor(asked or 1), 1)
	elseif asked then
		asked = math.min(asked, (top - bottom) * 1e6)   -- longer than that, the values are lost in what a rounding forgives
	end
	local step = asked and thinned(asked, bottom, top, fit) or round((top - bottom) / TICKS)
	local whole = names and 1 or step   -- what a free end is rounded to
	if low == nil then bottom = math.floor(bottom / whole + 1e-9) * whole end
	if high == nil then top = math.ceil(top / whole - 1e-9) * whole end
	if top <= bottom then top = bottom + whole end   -- a hair over a whole number is that number
	local ticks, first = {}, math.ceil(bottom / step - 1e-9)
	local named = names and options.format   -- a whole number that is no name has no line
	for i = 0, math.max(2 * TICKS, fit) + 2 do
		local value = (first + i) * step
		if value > top + step * 1e-6 then break end
		if not named or Data.Shown(options.format(value)) then
			ticks[#ticks + 1] = { x = value, text = Scale.Words(options, value) }
		end
	end
	if not ticks[1] and not named then ticks = bothEnds(options, bottom, top) end
	return { low = bottom, high = top, ticks = ticks,
		Over = function(points)
			return function(value) return math.min(math.max((value - bottom) / (top - bottom), 0), 1) * points end
		end }
end

-- --- the values, by powers of ten -------------------------------------------------------------------------------------------

local function positive(value)
	value = number(value)
	return value and value > 0 and value or nil
end

-- Zero and less have no place on it: they are on the lower edge, as what is out of any scale, and never decide where it begins.
local function powers(options, range, length, apart)
	local low, high = positive(options.min), positive(options.max)
	local least, most = positive(options.atLeast), positive(options.atMost)
	local above = range.above or least or 1
	local from = log10(low or math.min(least or above, above))
	local to = log10(high or math.max(most or above, range.most, above))
	if low == nil then from = math.floor(from + 1e-9) end
	if high == nil then to = math.ceil(to - 1e-9) end
	from, to = math.min(math.max(from, -POWERS), POWERS), math.max(math.min(to, POWERS), -POWERS)
	if to <= from then
		if high == nil or low ~= nil then to = from + 1 else from = to - 1 end
	end
	local fit, ticks = room(length, apart), {}
	local between = to - from < FEW and FEW * (to - from) <= fit and { 1, 2, 5 } or { 1 }
	for power = math.floor(from), math.floor(to + 1e-9), math.max(math.ceil((to - from) / fit), 1) do
		for _, times in ipairs(between) do
			local at = power + log10(times)
			if at >= from - 1e-9 and at <= to + 1e-9 then
				local value = times * 10 ^ power
				ticks[#ticks + 1] = { x = value, text = Scale.Words(options, value) }
			end
		end
	end
	if not ticks[1] then ticks = bothEnds(options, 10 ^ from, 10 ^ to) end
	local function place(value) return value > 0 and (log10(value) - from) / (to - from) or -1 end
	return { low = 10 ^ from, high = 10 ^ to, ticks = ticks,
		Over = function(points)
			return function(value) return math.min(math.max(place(value), 0), 1) * points end
		end }
end

function Scale.Values(options, range, length, apart)
	return (options.scale == "log" and powers or even)(options, range, length, apart)
end

-- The goals that have a place. One out of an end that is held, or with no place among the powers of ten, is left out: on the edge its line would
-- say another number. `name` is what is written beside its line, `said` what is written where its number has room.
function Scale.Goals(options, name)
	local out, held = {}, options.scale == "log" and positive or number
	local low, high = held(options.min), held(options.max)
	for _, goal in ipairs(Data.Goals(options.lines, name)) do
		local value = held(goal.value)
		if value and value >= (low or value) and value <= (high or value) then
			local said, named = Scale.Words(options, value), Data.Shown(goal.text)
			goal.name = named and goal.text or said
			goal.said = named and goal.text .. ": " .. said or said
			out[#out + 1] = goal
		end
	end
	return out
end

-- --- along the chart --------------------------------------------------------------------------------------------------------

-- One x alone is in the middle.
local function between(first, last, ticks)
	return { low = first, high = last, ticks = ticks,
		Over = function(points)
			if last <= first then return function() return points / 2 end end
			return function(x) return (x - first) / (last - first) * points end
		end }
end

function Scale.Along(columns) return between(columns[1].x, columns[#columns].x, columns) end

function Scale.Time(columns, length, apart)
	local first, last = columns[1].x, columns[#columns].x
	local ticks, say = Time.Ticks(first, last, math.max(math.floor(length / apart), 1))
	local scale = between(first, last, ticks)
	scale.Say = say   -- say(x): the words of any moment on it
	return scale
end
