-- The tests written in Lua: assertions, registration, and one run. Adapted from Azeroth Accord (Tests/lib/assert.lua and harness.lua),
-- same owner, GPL-3.0. tools/run_tests.py runs this chunk with H (client.lua) and one test file; each test gets a new client.
--
-- A test file sees as globals `Mock`, the client under test (Mock.Use takes its domains, at the top of the file), and:
--   describe(name, fn)        groups tests; may nest
--   it(name, fn)              one test
--   before_boot(fn)           inside a describe: fn(Mock) runs before every test of the group, on its new client
--   eq(actual, expected)      ne(a, b)           truthy(v), falsy(v), isNil(v), notNil(v)
--   deepEq(actual, expected)  tables compared by content
--   near(a, b, epsilon)       numbers within epsilon (1e-9)
--   contains(whole, part)     a piece of a text, or an element of a list
--   matches(text, pattern)    raises(fn, pattern): fn must raise; gives the message
--   fail(message)
--   skip(reason)              stops the test at once: it is counted as skipped, not as passed, and the reason is printed. Only inside
--                             a test or before_boot; the reason is required. An error that reached the game is still a failure
-- A name that is neither one of these nor in the client is an error, as in the code under test. The file itself runs on a client of
-- its own: keep nothing of it in a local at the top, `Mock` and `_G` apart.
local H = ...
local lua = H.lua
local type, error, pcall, xpcall, select, pairs, ipairs, tostring, unpack = lua.type, lua.error, lua.pcall, lua.xpcall, lua.select,
	lua.pairs, lua.ipairs, lua.tostring, lua.unpack
local find, match, gmatch, sub = lua.string.find, lua.string.match, lua.string.gmatch, lua.string.sub
local concat, sort, traceback = lua.table.concat, lua.table.sort, lua.debug.traceback

-- Assertions ------------------------------------------------------------------------------------------------------------

local function byName(a, b)
	local x, y = type(a), type(b)
	if x ~= y then return x < y end
	if x == "number" or x == "string" then return a < b end
	return tostring(a) < tostring(b)
end

local function show(value, depth)
	depth = depth or 0
	if type(value) == "string" then return lua.string.format("%q", value) end
	if type(value) ~= "table" then return tostring(value) end
	if depth >= 3 then return "{...}" end
	local keys, parts = {}, {}
	for key in pairs(value) do keys[#keys + 1] = key end
	sort(keys, byName)
	for i, key in ipairs(keys) do
		if i > 12 then parts[i] = "..." break end
		local name = type(key) == "string" and match(key, "^[%a_][%w_]*$") or "[" .. show(key, depth + 1) .. "]"
		parts[i] = name .. "=" .. show(value[key], depth + 1)
	end
	return "{" .. concat(parts, ", ") .. "}"
end

local function same(a, b, seen)
	if a == b then return true end
	if type(a) ~= "table" or type(b) ~= "table" then return false end
	if seen[a] == b then return true end
	seen[a] = b
	for key, value in pairs(a) do if not same(value, b[key], seen) then return false end end
	for key in pairs(b) do if a[key] == nil then return false end end
	return true
end

-- `ok`, or the test fails at the line that called the assertion.
local function hold(ok, message, note)
	if not ok then error((note and note .. ": " or "") .. message, 3) end
end

local T = {}
function T.fail(message) error(message or "failed", 2) end
function T.eq(actual, expected, note) hold(actual == expected, "expected " .. show(expected) .. ", got " .. show(actual), note) end
function T.ne(actual, other, note) hold(actual ~= other, "expected a value different from " .. show(other), note) end
function T.truthy(value, note) hold(value, "expected a true value, got " .. show(value), note) end
function T.falsy(value, note) hold(not value, "expected a false value, got " .. show(value), note) end
function T.isNil(value, note) hold(value == nil, "expected nil, got " .. show(value), note) end
function T.notNil(value, note) hold(value ~= nil, "expected a value, got nil", note) end
function T.deepEq(actual, expected, note)
	hold(same(actual, expected, {}), "expected " .. show(expected) .. ", got " .. show(actual), note)
end
function T.near(actual, expected, epsilon, note)
	epsilon = epsilon or 1e-9
	hold(type(actual) == "number" and lua.math.abs(actual - expected) <= epsilon,
		"expected " .. show(expected) .. " (+/- " .. epsilon .. "), got " .. show(actual), note)
end
function T.contains(whole, part, note)
	local found = false
	if type(whole) == "string" then found = find(whole, part, 1, true) ~= nil
	elseif type(whole) == "table" then for _, value in ipairs(whole) do found = found or value == part end end
	hold(found, "expected " .. show(whole) .. " to contain " .. show(part), note)
end
function T.matches(text, pattern, note)
	hold(type(text) == "string" and find(text, pattern), "expected " .. show(text) .. " to match " .. show(pattern), note)
end
function T.raises(fn, pattern, note)
	local ok, err = pcall(fn)
	hold(not ok, "expected an error, but the call returned", note)
	err = tostring(err)
	hold(not pattern or find(err, pattern), "expected an error matching " .. show(pattern) .. ", got " .. show(err), note)
	return err
end

-- A skip is raised as this value, known by identity: no error with words can pass for one. `reason` is also kept apart, so a
-- pcall that catches the value does not turn the test into a passed one.
local SKIP = {}
local running, reason = false, nil

function T.skip(why)
	if not running then error("skip: only inside a test or before_boot", 2) end
	if type(why) ~= "string" or not find(why, "%S") then error("skip: a reason is required", 2) end
	reason = why
	error(SKIP)
end

-- Registration ------------------------------------------------------------------------------------------------------------

local tests, setups, path, uses = {}, {}, {}, {}   -- `setups`, `path` and `uses` are those of the group that is being read
local groups = 0   -- how many groups in no other were read: they go to the parts of a file in turn (tools/run_tests.py)

-- clock(): the seconds of the computer, and the KB of Lua. Only in what Tests/measure_components.py runs: a test never sees them.
if H.clock then function T.clock() return H.clock(), lua.collectgarbage("count") end end
function T.describe(name, fn)
	local outer, used = #setups, #uses
	if not path[1] then groups = groups + 1 end
	path[#path + 1] = name
	fn()
	path[#path] = nil
	for i = #setups, outer + 1, -1 do setups[i] = nil end
	for i = #uses, used + 1, -1 do uses[i] = nil end
end
function T.it(name, fn)
	if type(fn) ~= "function" then error("it(" .. tostring(name) .. "): a function is required", 2) end
	local full = concat(path, " > ")
	tests[#tests + 1] = { name = (full ~= "" and full .. " > " or "") .. name, fn = fn, setups = { unpack(setups) },
		uses = { unpack(uses) }, group = path[1] and groups or 0 }   -- a test in no group is with the first
end
function T.before_boot(fn) setups[#setups + 1] = fn end

-- One run -----------------------------------------------------------------------------------------------------------------

local build = lua.assert(lua.loadstring(H.readMock("client.lua"), "@Mock/client.lua"))(H)
local Mock, G = {}, {}

local testEnv = lua.setmetatable({}, {
	__index = function(_, name)
		if name == "Mock" then return Mock end
		if T[name] then return T[name] end
		local value = G[name]
		if value ~= nil then return value end
		local ok, found = pcall(function() return Mock.env[name] end)
		if not ok then error((lua.string.gsub(found, "^Mock/tests%.lua:%d+: ", "")), 2) end
		return found
	end,
	__newindex = function(_, name, value) G[name] = value end,
})

-- "Interface/AddOns/Addon/File.lua:12: words" -> "Addon/File.lua", 12, "words". Lua shortens a long name from its start with "...".
local function place(text)
	local name, line, rest = match(text, "^([^\n:]+%.lua):(%d+): ?(.*)$")
	if not name then return nil, nil, text end
	local ending = match(name, "^%.%.%.(.+)$")
	if ending then
		for full in pairs(Mock.files or {}) do if sub(full, -#ending) == ending then name = full end end
		if sub(H.testFile, -#ending) == ending then name = H.testFile end
	end
	return Mock.files and Mock.files[name] or name, lua.tonumber(line), rest
end

-- What the runner shows of an error: where it was raised, and the line of the test when that is another file.
local function describe(err, stack)
	local file, line, words = place(tostring(err))
	local inTest
	for text in gmatch(stack, "[^\n]+") do
		local at, number = place((match(text, "^%s*(.-:%d+:)") or ""))
		if at == H.testFile and not inTest then inTest = number end
	end
	if not file then file, line = H.testFile, inTest end
	if file ~= H.testFile and inTest then words = words .. "\n(from " .. H.testFile .. ":" .. inTest .. ")" end
	return file, line, words
end

local function attempt(fn)
	local failure
	local ok = xpcall(fn, function(err) failure = { err, traceback("", 2) } end)
	if ok then return nil end
	failure = failure or { "an error in the handling of the error", "" }   -- the stack or the memory was full
	return failure[1], failure[2]
end

-- report(name, ok, file, line, words, stack); skipped(name, reason)
return function(report, skipped)
	build(Mock, G)
	-- A domain taken while the file is read (not inside a test) is for every test written after it, in its group.
	H.taken = function(...)
		for i = 1, select("#", ...) do uses[#uses + 1] = (select(i, ...)) end
	end
	local err, stack = attempt(function()
		local chunk, wrong = lua.loadstring(H.read(H.testFile), "@" .. H.testFile)
		if not chunk then error(wrong, 0) end
		lua.setfenv(chunk, testEnv)()
	end)
	H.taken = nil
	if stack then
		report("(the file does not load)", false, describe(err, stack))
		return
	end
	local mine = 0
	for _, test in ipairs(tests) do
		local here = lua.math.max(test.group - 1, 0) % H.parts == H.part - 1
		if here then mine = mine + 1 end
		if here and H.wanted(test.name) then
			build(Mock, G)
			running, reason = true, nil
			err, stack = attempt(function()
				if test.uses[1] then Mock.Use(unpack(test.uses)) end
				for _, setup in ipairs(test.setups) do setup(Mock) end
				test.fn()
			end)
			running = false
			if stack and err ~= SKIP then
				local file, line, words = describe(err, stack)
				report(test.name, false, file, line, words, stack)
			elseif Mock.errors[1] then
				local first = Mock.errors[1]
				local file, line, words = describe(first.message, first.stack)
				local more = #Mock.errors > 1 and " (and " .. #Mock.errors - 1 .. " more)" or ""
				report(test.name, false, file, line, "an error reached the game" .. more .. ": " .. words, first.stack)
			elseif reason then
				skipped(test.name, reason)
			else
				report(test.name, true)
			end
		end
	end
	return #tests, mine
end
