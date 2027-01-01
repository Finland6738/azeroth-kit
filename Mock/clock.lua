-- Part 5: the clock and the frames. Adapted from Azeroth Accord (Tests/mock/10_clock.lua, 30_timers.lua), same owner, GPL-3.0.
--
-- Imitates: GetTime, GetServerTime, GetTimePreciseSec, debugprofilestart, debugprofilestop, time, date, difftime.
-- Facts C1 to C4 of docs/client-facts.md. Nothing reads the clock of the computer: time stands still until a test moves it.
--
-- Gives the tests:
--   Mock.Advance(seconds, step)   lets time pass, a frame every `step` seconds (Mock.frameStep, 0.1: few frames, fast tests)
--   Mock.NextFrame(step)          one frame
--   Mock.Work(ms)                 work inside the frame of now: debugprofilestop sees it, GetTime does not, and the next frame comes
--                                 as late as the work was long
--   Mock.SetServerTime(epoch)     moves the date, not GetTime
--   Mock.StepClock(seconds)       moves GetTime and the date, and no frame goes by: no timer runs, no OnUpdate, no animation moves.
--                                 The timers whose time came run at the next frame. The game has no such jump: it is for a test of
--                                 what reads the time by itself. From Azeroth Accord (Tests/mock/10_clock.lua), same owner, GPL-3.0.
-- And the other parts:
--   Mock.OnFrame(fn)              fn(elapsed) runs at every frame, in the order they were given: the timers, then OnUpdate (K1.4)
--
-- Two things are simpler than in the client: time() and GetServerTime() are one clock (there the computer's and the realm's), and a
-- date is always UTC (there of the computer's zone). So a test gives the same result on every computer.
local Mock, G, H = ...
local lua = H.lua
local type, error, ipairs, floor, max, min = lua.type, lua.error, lua.ipairs, lua.math.floor, lua.math.max, lua.math.min

local MICRO = 1000000      -- whole microseconds, so that ten steps of 0.1 are one second and not a little less
local now = 1000 * MICRO   -- GetTime: when this frame began
local worked = 0           -- work done inside this frame
local profile = 0          -- when debugprofilestart was called
local epoch = 1767225600 - 1000   -- 2026-01-01 00:00:00 UTC at GetTime() == 1000

local function micro(seconds, name)
	if type(seconds) ~= "number" or not (seconds >= 0 and seconds < 1e9) then
		error(name .. ": a number of seconds, 0 or more", 3)
	end
	return floor(seconds * MICRO + 0.5)
end
Mock.Micro = micro
function Mock.Now() return now end   -- in microseconds, for the timers

function G.GetTime() return now / MICRO end
function G.GetServerTime() return floor(epoch + now / MICRO) end
function G.GetTimePreciseSec() return (now + worked) / MICRO end
function G.debugprofilestart() profile = now + worked end
function G.debugprofilestop() return (now + worked - profile) / 1000 end

function Mock.SetServerTime(to)
	if type(to) ~= "number" then error("Mock.SetServerTime: seconds since 1970", 2) end
	epoch = to - now / MICRO
end
function Mock.Work(ms) worked = worked + micro(ms / 1000, "Mock.Work") end
function Mock.StepClock(seconds) now = now + micro(seconds, "Mock.StepClock") end

-- Frames ----------------------------------------------------------------------------------------------------------------

Mock.frameStep = 0.1
local onFrame = {}
function Mock.OnFrame(fn) onFrame[#onFrame + 1] = fn end

local function frame(step)
	step = max(step, worked)
	now, worked = now + step, 0
	for _, fn in ipairs(onFrame) do fn(step / MICRO) end
end
local function stepOf(step, name)
	step = micro(step or Mock.frameStep, name)
	if step == 0 then error(name .. ": a frame longer than 0", 3) end
	return step
end
function Mock.NextFrame(step) frame(stepOf(step, "Mock.NextFrame")) end
function Mock.Advance(seconds, step)
	local target = now + micro(seconds, "Mock.Advance")
	step = stepOf(step, "Mock.Advance")
	while now < target do frame(min(step, target - now)) end
end

-- Dates -----------------------------------------------------------------------------------------------------------------

-- Seconds since 1970 of a date in UTC. The year begins in March, so that the day of February that comes and goes is the last.
local function seconds(t)
	for _, name in ipairs({ "year", "month", "day" }) do
		if type(t[name]) ~= "number" then error("field '" .. name .. "' missing in date table", 3) end
	end
	local month = t.month - 3
	local year = t.year + floor(month / 12)
	month = month % 12
	local days = year * 365 + floor(year / 4) - floor(year / 100) + floor(year / 400) + floor((153 * month + 2) / 5) + t.day - 719469
	return days * 86400 + (t.hour or 12) * 3600 + (t.min or 0) * 60 + (t.sec or 0)
end
-- `time` and `date` read the clock, and not `GetServerTime`: a test may take that one away.
local function server() return floor(epoch + now / MICRO) end
function G.time(t)
	if t == nil then return server() end
	if type(t) ~= "table" then error("bad argument #1 to 'time' (table expected, got " .. type(t) .. ")", 2) end
	return seconds(t)
end

-- The letters of standard C: with another one the C library of the computer may end the whole process.
function G.date(format, at)
	format = format or "%c"
	if type(format) ~= "string" then error("bad argument #1 to 'date' (string expected, got " .. type(format) .. ")", 2) end
	if at ~= nil and type(at) ~= "number" then error("bad argument #2 to 'date' (number expected, got " .. type(at) .. ")", 2) end
	for letter in lua.string.gmatch(lua.string.gsub(format, "%*t", ""), "%%(.?)") do
		if not lua.string.find(letter, "^[aAbBcdHIjmMpSUwWxXyYZ%%]$") then
			error("date: '%" .. letter .. "' is not a conversion of standard C", 2)
		end
	end
	return lua.os.date("!" .. lua.string.gsub(format, "^!", ""), at or server())
end
function G.difftime(a, b) return a - (b or 0) end
