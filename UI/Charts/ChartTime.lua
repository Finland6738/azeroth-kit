-- The moments along a chart whose x is a time: seconds since 1970, as time() and GetServerTime() give them. Which are written, and how.
-- Plain numbers, nothing on the screen. Lua 5.1. GPL-3.0. Written for the kit. After Client.lua and Settings.lua.
--
--   Kit.ChartTime.Ticks(from, to, most)   the moments to write, at most `most` steps: { x, text } for each, and a function that writes any x
--
-- A point stays where its seconds are, so a day that is missing leaves its room, and two moments are as far as they really are. What is written
-- is round in the zone of the player: the full hour, the midnight, the first of the month. Days are counted on the calendar and not by 86,400
-- seconds: over a change to or from summer time one day is an hour shorter or longer, as it was, and each word is still at its midnight.
local _, ns = ...
local Kit = ns.Kit
local Client, Settings = Kit.Client, Kit.Settings

local Time = {}
Kit.ChartTime = Time

local MINUTE, HOUR, DAY = 60, 3600, 86400
local LAST = 4102444800   -- the year 2100: a number over it is no moment

-- How a moment is written: the addon says it in the language of the player (docs/look.md, "The texts the kit asks"), else as ISO 8601 does,
-- which no country reads the other way round.
local WORDS = { hour = { "KIT_TIME_HOUR", "%H:%M" }, day = { "KIT_TIME_DAY", "%m-%d" }, month = { "KIT_TIME_MONTH", "%Y-%m" } }
local PLAIN = { second = "%H:%M:%S", year = "%Y" }

local function write(kind, at)
	local ask = WORDS[kind]
	return Client.Date(ask and (Settings.Text(ask[1]) or ask[2]) or PLAIN[kind], at)
end

-- The steps: `count` of a `unit`, the least seconds each lasts, and how its moments are written.
local STEPS = {}
local function steps(unit, words, seconds, counts)
	for _, count in ipairs(counts) do STEPS[#STEPS + 1] = { unit = unit, words = words, count = count, least = seconds(count) } end
end
steps("second", "second", function(count) return count end, { 1, 5, 15, 30 })
steps("second", "hour", function(count) return count end, { MINUTE, 5 * MINUTE, 15 * MINUTE, 30 * MINUTE, HOUR })
steps("hour", "hour", function(count) return (count - 1) * HOUR end, { 3, 6, 12 })
steps("day", "day", function(count) return count * DAY - HOUR end, { 1, 2, 5, 7, 14 })
steps("month", "month", function(count) return (count * 30 - 2) * DAY end, { 1, 3, 6 })
steps("year", "year", function(count) return count * 365 * DAY end, { 1, 2, 5, 10, 20, 50 })

-- An hour of a day of the calendar. Where that hour does not exist the client may answer one of the day before.
local function moment(date, hour)
	local at = Client.Moment(date.year, date.month, date.day, hour)
	local there = at and Client.Date("*t", at)
	if there and there.day ~= date.day then return at + HOUR end
	return at
end

-- Each gives the first moment of its unit at `from` or before, and the one after another.
local WALK = {
	second = { function(from, count, date)
		local full = math.floor(from) - date.min * MINUTE - date.sec
		return full + math.floor((from - full) / count) * count
	end, function(at, count) return at + count end },
	-- the hours of a day are counted from its midnight, so that after a change of the hour they are 6 and 12 again, not 7 and 13
	hour = { function(_, _, date) return moment(date, 0) end, function(at, count)
		local date = Client.Date("*t", at)
		if date.hour + count < 24 then return moment(date, date.hour - date.hour % count + count) end
		return moment(Client.Date("*t", at + count * HOUR + HOUR), 0)
	end },
	-- the middle of the day after `count` days is on that day, whatever the clocks did
	day = { function(_, _, date) return moment(date, 0) end, function(at, count)
		return moment(Client.Date("*t", at + count * DAY + DAY / 2), 0)
	end },
	month = { function(_, count, date)
		return moment({ year = date.year, month = date.month - (date.month - 1) % count, day = 1 }, 0)
	end, function(at, count)
		local date = Client.Date("*t", at)
		local month = date.month + count
		return moment({ year = date.year + math.floor((month - 1) / 12), month = (month - 1) % 12 + 1, day = 1 }, 0)
	end },
	year = { function(_, count, date) return moment({ year = date.year - date.year % count, month = 1, day = 1 }, 0) end, function(at, count)
		return moment({ year = Client.Date("*t", at).year + count, month = 1, day = 1 }, 0)
	end },
}

function Time.Ticks(from, to, most)
	local out = {}
	if from < 0 or to > LAST then return out, function() end end
	local step = STEPS[#STEPS]
	for _, one in ipairs(STEPS) do
		if (to - from) / one.least <= most then step = one break end
	end
	local fine = step.words == "second" or step.words == "hour"
	-- a moment as a title says it: the day, and the hour where the days are not whole
	local function say(x)
		local day = write("day", x)
		if not fine then return day end
		return (day or "") .. " " .. (write(step.words, x) or "")
	end
	if to <= from then
		out[1] = { x = from, text = write("day", from) }
		return out, say
	end
	local date = Client.Date("*t", from)
	local first, after = WALK[step.unit][1], WALK[step.unit][2]
	local at, before = date and first(from, step.count, date), nil
	while at and at <= to and (before == nil or at > before) do
		if at >= from then
			-- at midnight the day says more than "00:00"
			local there = step.words == "hour" and Client.Date("*t", at)
			local midnight = there and there.hour == 0 and there.min == 0
			out[#out + 1] = { x = at, text = write(midnight and "day" or step.words, at) }
		end
		at, before = after(at, step.count), at
	end
	return out, say
end
