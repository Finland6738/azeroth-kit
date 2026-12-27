-- Part 3: errors. Adapted from Azeroth Accord (Tests/mock/00_core.lua), same owner, GPL-3.0.
--
-- Imitates: geterrorhandler, seterrorhandler, CallErrorHandler, securecall, securecallfunction, hooksecurefunc, debugstack.
-- Facts R1 to R6 of docs/client-facts.md. An error in something the client calls (a timer, later a script of a frame) goes to
-- the error handler and the game goes on.
--
-- Gives the tests:
--   Mock.errors          every error that reached the handler: { message, stack }. A test that leaves one here fails
--   Mock.ClearErrors()   for a test that wanted them
-- And the other parts:
--   Mock.Run(fn, ...)    calls fn as the client calls a function of an addon: true and its results, or false
--   Mock.Record(message) writes down something a test must fail for, as if it had been an error
local Mock, G, H = ...
local lua = H.lua
local type, error, pcall, select, unpack, tostring, rawget, rawset = lua.type, lua.error, lua.pcall, lua.select, lua.unpack,
	lua.tostring, lua.rawget, lua.rawset
local gsub, gmatch, concat, traceback = lua.string.gsub, lua.string.gmatch, lua.table.concat, lua.debug.traceback

Mock.errors = {}
function Mock.ClearErrors()
	for i = #Mock.errors, 1, -1 do Mock.errors[i] = nil end
end

local recording = false
local function record(message, stack)
	if recording then return end   -- the addon's own handler calls the one that was there before: one error, not two
	Mock.errors[#Mock.errors + 1] = { message = tostring(message), stack = stack or traceback("", 3) }
end

-- What the client would not call an error but a test must fail for (combat.lua).
function Mock.Record(message) record(message) end

local function default(message) record(message) end
local handler = default

function G.geterrorhandler() return handler end
function G.seterrorhandler(fn)
	if type(fn) ~= "function" then error("Usage: seterrorhandler(errfunc)", 2) end
	handler = fn
end

-- The error is written down first, so that a handler which hides it does not hide it from the tests.
local function report(...)
	if handler == default then record((...)) return end
	record((...))
	local before = recording
	recording = true
	local n, back = select("#", ...), nil
	local args = { ... }
	local ok, err = pcall(function() back = handler(unpack(args, 1, n)) end)
	recording = before
	if not ok then record("the error handler raised: " .. tostring(err)) end
	return back
end
function G.CallErrorHandler(...) return report(...) end

local function pack(...) return select("#", ...), { ... } end

function Mock.Run(fn, ...)
	local n, args = select("#", ...), { ... }
	local count, results = pack(lua.xpcall(function() return fn(unpack(args, 1, n)) end, function(err) report(err) end))
	if not results[1] then return false end
	return unpack(results, 1, count)
end

-- R2: an error goes to the handler and the caller gets nothing.
local function secure(fn, ...)
	local count, results = pack(Mock.Run(fn, ...))
	if results[1] then return unpack(results, 2, count) end
end
function G.securecallfunction(fn, ...)
	if type(fn) ~= "function" then error("Usage: securecallfunction(func, ...)", 2) end
	return secure(fn, ...)
end
function G.securecall(fn, ...)
	if type(fn) == "string" then fn = rawget(G, fn) end
	if type(fn) ~= "function" then error("Usage: securecall(func or name, ...)", 2) end
	return secure(fn, ...)
end

-- R3: the hook runs after the original, with the same arguments; the caller gets every result of the original. An error in the
-- hook goes to the handler.
function G.hooksecurefunc(holder, name, hook)
	if type(holder) ~= "table" then holder, name, hook = G, holder, name end
	local original = holder[name]
	if type(original) ~= "function" then error("hooksecurefunc(): " .. tostring(name) .. " is not a function", 2) end
	if type(hook) ~= "function" then error("hooksecurefunc(): the hook is not a function", 2) end
	rawset(holder, name, function(...)
		local count, results = pack(original(...))
		Mock.Run(hook, ...)
		return unpack(results, 1, count)
	end)
end

-- R5: "[Interface/AddOns/Addon/File.lua]:12: in function <Interface/AddOns/Addon/File.lua:10>", one line for each call.
function G.debugstack(level, top, bottom)
	level, top, bottom = level or 1, top or 12, bottom or 10
	local lines = {}
	for line in gmatch(traceback("", level + 1), "[^\n]+") do
		if line ~= "stack traceback:" then
			lines[#lines + 1] = (gsub(gsub(line, "^%s+", ""), "^([^%[%]%s]+%.lua):(%d+):", "[%1]:%2:"))
		end
	end
	local out = {}
	for i, line in lua.ipairs(lines) do
		if i <= top or i > #lines - bottom then out[#out + 1] = line .. "\n" end
	end
	return concat(out)
end
