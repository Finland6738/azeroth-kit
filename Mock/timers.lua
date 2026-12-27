-- Part 6: C_Timer. Adapted from Azeroth Accord (Tests/mock/30_timers.lua), with the handle of Azeroth Prestige, same owner, GPL-3.0.
--
-- Imitates: C_Timer.After, C_Timer.NewTimer, C_Timer.NewTicker. Facts T1 to T12 of docs/client-facts.md.
-- A timer runs at the first frame after its time, never inside the call; a ticker runs at most once in a frame.
-- Those of one moment run the last made first.
--
-- Gives the tests: Mock.PendingTimers()   how many timers wait
local Mock, G, H = ...
local lua = H.lua
local type, error, ipairs, sort, floor = lua.type, lua.error, lua.ipairs, lua.table.sort, lua.math.floor

local waiting, made = {}, 0   -- timers in the order they were made; one that ran its last pass is `done`, not cancelled (T11)

-- `call` is the function the addon called, `named` the one the client's message names (T4).
local function add(call, named, seconds, callback, iterations)
	if type(seconds) ~= "number" then
		error(call .. "(): bad argument #1 (number expected, got " .. type(seconds) .. ")", 3)
	end
	if type(callback) ~= "function" then
		error(call .. "(): bad argument #2 (function expected, got " .. type(callback) .. ")", 3)
	end
	if not (seconds >= 0) then error(call .. "(): C_Timer." .. named .. " requires a non-negative duration", 3) end
	made = made + 1
	local interval = Mock.Micro(seconds, "C_Timer." .. call)
	local timer = { order = made, interval = interval, due = Mock.Now() + interval, callback = callback, left = iterations,
		cancelled = false, fields = {} }
	waiting[#waiting + 1] = timer
	return timer
end

-- The handle: a userdata (T1) with Cancel and IsCancelled. A field an addon writes in it is seen from every handle of the timer.
local timerOf = lua.setmetatable({}, { __mode = "k" })
local methods = {
	Cancel = function(self)
		if not timerOf[self] then error("Cancel: call it with a colon, handle:Cancel()", 2) end
		timerOf[self].cancelled = true
	end,
	IsCancelled = function(self)
		if not timerOf[self] then error("IsCancelled: call it with a colon, handle:IsCancelled()", 2) end
		return timerOf[self].cancelled
	end,
	Invoke = function() error("the client has 'Invoke' in the handle of a timer, the mock client does not: add it with its source", 2) end,
}
local prototype = lua.newproxy(true)
local meta = lua.getmetatable(prototype)
meta.__index = function(self, key)
	if methods[key] then return methods[key] end
	return timerOf[self].fields[key]
end
meta.__newindex = function(self, key, value) timerOf[self].fields[key] = value end
meta.__tostring = function() return "LuaFunctionContainer: mock" end
meta.__metatable = false

-- One handle for each timer: what the constructor gives back and what the callback gets are the same value (T2).
local function handle(timer)
	if not timer.proxy then
		timer.proxy = lua.newproxy(prototype)
		timerOf[timer.proxy] = timer
	end
	return timer.proxy
end

G.C_Timer = Mock.Namespace("C_Timer", {
	After = function(seconds, callback) add("After", "After", seconds, callback, 1).bare = true end,
	NewTimer = function(seconds, callback) return handle(add("NewTimer", "NewTicker", seconds, callback, 1)) end,
	NewTicker = function(seconds, callback, iterations)
		if iterations == 0 then iterations = nil end   -- T7: it runs until it is cancelled
		if iterations ~= nil and (type(iterations) ~= "number" or iterations < 1 or iterations ~= floor(iterations)) then
			error("NewTicker(): nobody knows what the client does with this number of iterations (docs/client-facts.md, T7)", 2)
		end
		return handle(add("NewTicker", "NewTicker", seconds, callback, iterations))
	end,
})

local function clean()
	local kept = {}
	for _, timer in ipairs(waiting) do if not (timer.cancelled or timer.done) then kept[#kept + 1] = timer end end
	waiting = kept
end

function Mock.PendingTimers()
	clean()
	return #waiting
end

-- Those whose time has come, the earliest first; of the same moment, the last made first (T9). A timer made by a callback is not among them: it waits for the next frame.
Mock.OnFrame(function()
	local now, due = Mock.Now(), {}
	for _, timer in ipairs(waiting) do
		if not timer.cancelled and timer.due <= now then due[#due + 1] = timer end
	end
	sort(due, function(a, b)
		if a.due ~= b.due then return a.due < b.due end
		return a.order > b.order
	end)
	for _, timer in ipairs(due) do
		if not timer.cancelled then   -- by a callback of this same frame
			if timer.left then timer.left = timer.left - 1 end
			if timer.left == 0 then
				timer.done = true
			else   -- T6: the passes that were lost are not made up for
				timer.due = timer.due + timer.interval
				if timer.due <= now then timer.due = now + timer.interval end
			end
			if timer.bare then Mock.Run(timer.callback) else Mock.Run(timer.callback, handle(timer)) end   -- T2
		end
	end
	clean()
end)
