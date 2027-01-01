-- Part 1: the Lua of the client. Adapted from Azeroth Accord and Azeroth Prestige (Tests/mock/00_core.lua), same owner, GPL-3.0.
--
-- Imitates: the globals and the tables string, table, math and coroutine as WoW Forever has them; the helpers strsplit, strjoin,
-- strtrim, strlenutf8, wipe, tContains, CopyTable, Mixin, CreateFromMixins; print. Facts E1 to E13 of docs/client-facts.md.
--
-- Gives the tests:
--   Mock.Load(path, ...)     runs a file of the repository as the client does; `...` is what the file receives (name, namespace)
--   Mock.Read(path)          the text of a file of the repository: for a test that loads what a .toc or an XML names
--   Mock.LoadList(path, ...) runs every file that a .toc or an XML names, in its order, with those of the XML files it includes
--   Mock.LoadFamily(path, ...)   the same for the list of a family of the kit, after those it says it needs, but for what is loaded already
-- A file, a list or a .toc that one addon (one namespace) loads a second time is an error, as the client says it to the player: E15.
--   Mock.List(folder)        the files of a folder of the repository and of those inside it, as paths, in order
--   Mock.MayAsk(name, ...)   reading this missing name answers nil and is no error: a saved variable at the first start, another
--                            addon, "math.randomseed" for a file that asks first and does without
--   Mock.Remove(path)        takes something out of the client ("C_Timer.NewTicker"): "this client does not have it"
--   Mock.output, Mock.ClearOutput()   the lines of print
-- And the other parts:
--   Mock.Namespace(name, members)   a table of the client in which a missing member is an error
--   Mock.Into(name, members)        the same, when a second domain adds to it
local Mock, G, H = ...
local lua = H.lua
local type, error, pcall, select, pairs, ipairs, rawget, rawset = lua.type, lua.error, lua.pcall, lua.select, lua.pairs,
	lua.ipairs, lua.rawget, lua.rawset
local setmetatable, getfenv, setfenv, tostring, unpack = lua.setmetatable, lua.getfenv, lua.setfenv, lua.tostring, lua.unpack
local find, gsub, sub, gmatch, plainFormat = lua.string.find, lua.string.gsub, lua.string.sub, lua.string.gmatch, lua.string.format
local concat = lua.table.concat

local function set(words)
	local out = {}
	for word in gmatch(words, "%S+") do out[word] = true end
	return out
end

-- Missing names -------------------------------------------------------------------------------------------------------

-- The client does not have these: docs/client-facts.md, E1 to E3, E10, B1.
local ABSENT = set([[
	load loadfile dofile module os io debug package tCount
	CanEditOfficerNote GetItemInfo GetItemInfoInstant GetSpellInfo GetSpellTexture UseContainerItem
	math.randomseed math.mod string.dump
	bit.ror bit.rol bit.tobit bit.tohex bit.bswap
	secretunwrap C_RestrictedActions.InCombatLockdown
]])
-- The client has these, and nobody needed them here yet: the core only, not the thousands of functions of the game.
local NOT_YET = set([[
	require securecallmethod secureexecuterange pcallwithenv assertsafe assertf issecure issecurevariable forceinsecure
	debuglocals setprinthandler getprinthandler tostringall strsplittable strconcat getglobal setglobal nop
	fastrandom tInvert tDeleteItem Enum C_Secrets C_RestrictedActions
	C_FunctionContainers dropsecretaccess C_Timer.NewTimedSignalMap SOUNDKIT Settings C_Texture C_UI SetCursor GetBindingKey HideUIPanel InterfaceOptions_AddCategory WorldFrame
	string.concat string.contains string.endswith string.ltrim string.rtrim string.rtgsub
	table.contains table.count table.create table.freeze table.isfrozen table.getcountinfo table.indexof table.isempty table.keys
	table.values table.removemulti table.removeunordered table.removevalue
	math.clamp math.isfinite math.isinf math.isnan math.lerp math.normalize math.remap math.round math.saturate math.sign math.wrap
]])

local asked = {}   -- names that may be missing: Mock.MayAsk, Mock.Remove

-- The domains that have a name, or something under it: who to take (Mock.Use).
local function domainsOf(path)
	local out = {}
	for domain, has in pairs(Mock.domains) do
		for full in gmatch(has.names, "%S+") do
			if full == path or sub(full, 1, #path + 1) == path .. "." then
				out[#out + 1] = domain
				break
			end
		end
	end
	lua.table.sort(out)
	return out
end

local function missing(name)
	local domains = domainsOf(name)
	if domains[1] then
		return "the client has '" .. name .. "', and the mock client gives it to who takes it: Mock.Use(\"" ..
			concat(domains, "\" or \"") .. "\")"
	end
	if ABSENT[name] then return "the client has no '" .. name .. "' (docs/client-facts.md)" end
	local head = lua.string.match(name, "^([^%.]+)%.")
	if head and NOT_YET[head] then
		return "the client has '" .. head .. "', the mock client only a part of it: add '" .. name .. "' to Mock/ with its source"
	end
	if NOT_YET[name] then return "the client has '" .. name .. "', the mock client does not: add it to Mock/ with its source" end
	return "nobody set '" .. name .. "': a wrong name, or something the mock client does not have. `_G` or `rawget` asks without an error"
end

function Mock.MayAsk(...)
	for i = 1, select("#", ...) do
		local name = select(i, ...)
		if type(name) ~= "string" then error("Mock.MayAsk: names, as texts", 2) end
		asked[name] = true
	end
end

-- For the parts that have types of their own: may this name be read although it is not there?
function Mock.IsAsked(path) return asked[path] == true end

local env = setmetatable({}, {
	__index = function(_, name)
		local value = rawget(G, name)
		if value == nil and not asked[name] then error(missing(tostring(name)), 2) end
		return value
	end,
	__newindex = function(_, name, value) rawset(G, name, value) end,
})
Mock.env = env

function Mock.Namespace(name, members)
	return setmetatable(members, { __index = function(_, key)
		local path = name .. "." .. tostring(key)
		if not asked[path] then error(missing(path), 2) end
	end })
end

-- For the domains: members of a table of the client that two of them fill (Enum, C_Secrets).
function Mock.Into(name, members)
	local into = rawget(G, name)
	if not into then
		into = Mock.Namespace(name, {})
		G[name] = into
	end
	for key, value in pairs(members) do rawset(into, key, value) end
	return into
end

function Mock.Remove(path)
	local holder, key = G, nil
	for part in gmatch(path, "[^%.]+") do
		if key then holder = rawget(holder, key) end
		if type(holder) ~= "table" then error("Mock.Remove: nothing at " .. path, 2) end
		key = part
	end
	if not key or rawget(holder, key) == nil then error("Mock.Remove: nothing at " .. path, 2) end
	rawset(holder, key, nil)
	asked[path] = true
end

-- The globals of Lua --------------------------------------------------------------------------------------------------

for name in pairs(set([[assert error ipairs pairs next pcall select tonumber tostring type unpack rawget rawset rawequal
	setmetatable getmetatable collectgarbage gcinfo newproxy _VERSION]])) do
	G[name] = lua[name]
end
G._G = G
G.KIT_TESTS = true   -- the only name that is not of the client: UI/Client.lua makes a wrong use of the kit an error (Client.Wrong)

-- The environment of the tests must not be reached from the client: level 0 is `_G`, and so is the one of a C function.
function G.getfenv(what)
	if what == 0 then return G end
	if what == nil then what = 1 end
	if type(what) == "number" then what = what + 1 end
	local ok, found = pcall(getfenv, type(what) == "number" and what + 1 or what)   -- pcall is one level more
	if not ok then error(found, 2) end
	return found == lua._G and G or found
end
function G.setfenv(what, to)
	if what == 0 then error("setfenv(0) is not in the mock client", 2) end
	if type(what) == "number" then what = what + 1 end
	local ok, back = pcall(setfenv, type(what) == "number" and what + 1 or what, to)
	if not ok then error(back, 2) end
	return back
end
function G.loadstring(text, name)
	local chunk, err = lua.loadstring(text, name)
	if chunk then setfenv(chunk, env) end
	return chunk, err
end

-- E4: the client gives the arguments to the function; plain Lua 5.1 drops them.
function G.xpcall(fn, handler, ...)
	local n, args = select("#", ...), { ... }
	return lua.xpcall(function() return fn(unpack(args, 1, n)) end, handler)
end

-- string, table, math, coroutine --------------------------------------------------------------------------------------

local function library(name, without, more)
	local members = {}
	for key, value in pairs(lua[name]) do members[key] = value end
	for key in pairs(set(without)) do members[key] = nil end
	for key, value in pairs(more or {}) do members[key] = value end
	G[name] = Mock.Namespace(name, members)
	return G[name]
end

local function needText(value, position, name)
	if type(value) == "number" then return tostring(value) end
	if type(value) ~= "string" then
		error("bad argument #" .. position .. " to '" .. name .. "' (string expected, got " .. type(value) .. ")", 3)
	end
	return value
end

-- A set of bytes as the class of a pattern.
local function class(bytes, negated) return "[" .. (negated and "^" or "") .. gsub(bytes, "%W", "%%%0") .. "]" end

local function strtrim(text, bytes)
	text = needText(text, 1, "strtrim")
	bytes = bytes == nil and " \t\r\n" or needText(bytes, 2, "strtrim")
	if bytes == "" then return text end
	local first = find(text, class(bytes, true))
	if not first then return "" end
	return (gsub(sub(text, first), class(bytes) .. "+$", ""))
end

-- Every byte of the first argument divides; `pieces` is the greatest number of parts, and the last one holds the rest.
local function strsplit(bytes, text, pieces)
	bytes, text = needText(bytes, 1, "strsplit"), needText(text, 2, "strsplit")
	local out, n, from = {}, 0, 1
	while bytes ~= "" and not (pieces and n >= pieces - 1) do
		local at = find(text, class(bytes), from)
		if not at then break end
		n = n + 1
		out[n] = sub(text, from, at - 1)
		from = at + 1
	end
	n = n + 1
	out[n] = sub(text, from)
	return unpack(out, 1, n)
end

local function strjoin(between, ...)
	between = needText(between, 1, "strjoin")
	local parts = { ... }
	for i = 1, select("#", ...) do parts[i] = needText(parts[i], i + 1, "strjoin") end
	return concat(parts, between)
end

-- E13: the client takes the place of a value in the text, `%2$s`, so that a translation may change the order of its words. Gives
-- the text without the places and the values in that order; nil when no place is written. A text that mixes the two is left to Lua.
local function placed(text, ...)
	if type(text) ~= "string" or not find(text, "%%%d+%$") then return end
	local values, order, n = { ... }, {}, 0
	local plain = gsub(text, "%%(%d+)%$", function(place)
		n = n + 1
		order[n] = values[lua.tonumber(place)]
		return "%"
	end)
	return plain, order, n
end

-- E5: %d holds 32 bits. A larger number raises in the client; plain Lua writes a wrong one.
local INT_MIN, INT_MAX = -2147483648, 2147483647
local function format(text, ...)
	local plain, order, n = placed(text, ...)
	if plain then return format(plain, unpack(order, 1, n)) end
	local arg, from = 0, 1
	while type(text) == "string" do
		local _, last, kind = find(text, "%%[-+ #0]*%d*%.?%d*(.)", from)
		if not last then break end
		from = last + 1
		if kind ~= "%" then
			arg = arg + 1
			local value = select(arg, ...)
			if (kind == "d" or kind == "i") and type(value) == "number" and (value > INT_MAX or value < INT_MIN) then
				error("bad argument #" .. (arg + 1) .. " to 'format' (integer overflow attempting to store " .. tostring(value) .. ")", 2)
			end
		end
	end
	local ok, out = pcall(plainFormat, text, ...)
	if not ok then error((gsub(out, "'%?'", "'format'")), 2) end   -- with the line of who called
	return out
end

local function wipe(t)
	for key in pairs(t) do t[key] = nil end
	return t
end

local function gfind() error("'string.gfind' was renamed to 'string.gmatch'", 2) end   -- E9; plain Lua already raises for table.setn

local str = library("string", "dump", { format = format, trim = strtrim, split = strsplit, join = strjoin, gfind = gfind })
local tab = library("table", "", { wipe = wipe })
local math = library("math", "randomseed mod")
library("coroutine", "")
lua.getmetatable("").__index = str   -- ("%d"):format is the client's too

-- The short names, as Blizzard's Compat.lua makes them. E6: the trigonometry of the short names is in degrees.
for short, name in pairs({ strbyte = "byte", strchar = "char", strfind = "find", format = "format", gmatch = "gmatch",
	gsub = "gsub", strlen = "len", strlower = "lower", strmatch = "match", strrep = "rep", strrev = "reverse", strsub = "sub",
	strupper = "upper", strtrim = "trim", strsplit = "split", strjoin = "join" }) do G[short] = str[name] end
for short, name in pairs({ foreach = "foreach", foreachi = "foreachi", getn = "getn", tinsert = "insert", tremove = "remove",
	sort = "sort", wipe = "wipe" }) do G[short] = tab[name] end
for name in pairs(set("abs ceil deg exp floor frexp ldexp log log10 max min rad random sqrt")) do G[name] = math[name] end
G.mod, G.PI = math.fmod, math.pi
for name in pairs(set("sin cos tan")) do
	local radians = math[name]
	G[name] = function(x) return radians(math.rad(x)) end
end
for name in pairs(set("asin acos atan atan2")) do
	local radians = math[name]
	G[name] = function(...) return math.deg(radians(...)) end
end

function G.strlenutf8(text)
	return select(2, gsub(needText(text, 1, "strlenutf8"), "[^\128-\191]", ""))
end

-- E14: two texts whatever their case, letters of UTF-8 taken whole. That an accented letter comes by its number, after its small
-- letter, is our guess. Not `lower`: by the language of the computer it may change a byte of a letter of two.
local function small(text)
	text = text:gsub("[A-Z]", function(one) return string.char(one:byte() + 32) end)
	return (text:gsub("\195([\128-\158])", function(second)
		if second ~= "\151" then return "\195" .. string.char(second:byte() + 32) end   -- \151 is the sign of multiplication
	end))
end
function G.strcmputf8i(a, b)
	local x, y = small(needText(a, 1, "strcmputf8i")), small(needText(b, 2, "strcmputf8i"))
	return x < y and -1 or x > y and 1 or 0
end

-- Tables --------------------------------------------------------------------------------------------------------------

function G.tContains(t, value)
	for _, v in ipairs(t) do if v == value then return true end end
	return false
end

-- E7: a new table without the metatable; `shallow` keeps the tables inside. A table that holds itself never ends.
local function copy(t, shallow)
	local out = {}
	for key, value in pairs(t) do
		out[key] = (type(value) == "table" and not shallow) and copy(value) or value
	end
	return out
end
G.CopyTable = copy

local function mixin(object, ...)
	for i = 1, select("#", ...) do
		for key, value in pairs((select(i, ...))) do object[key] = value end
	end
	return object
end
G.Mixin = mixin
function G.CreateFromMixins(...) return mixin({}, ...) end

-- print, and the files ------------------------------------------------------------------------------------------------

Mock.output = {}
function Mock.ClearOutput() wipe(Mock.output) end
function G.print(...)
	local parts = { ... }
	for i = 1, select("#", ...) do parts[i] = tostring(parts[i]) end
	Mock.output[#Mock.output + 1] = concat(parts, " ")
end

-- E8: in the client an error names the file from the folder of the game, with forward slashes. Mock.files brings that name back to
-- the path in the repository, for who reads the result of a test.
Mock.files = {}
Mock.loadedAs = {}
function Mock.Read(path) return H.read(path) end

-- For each namespace, the files it was given to, and who named each. A file without a namespace is of nobody, and is not counted.
local loadedBy = setmetatable({}, { __mode = "k" })

local function once(who, path, _, ns)
	if type(ns) ~= "table" then return end
	local files = loadedBy[ns] or {}
	loadedBy[ns] = files
	local key = lua.string.lower(path)
	if files[key] then
		error(path .. ": Duplicate File Load Detected: " .. files[key] .. " loads it, and then " .. who .. " (docs/client-facts.md, E15)", 0)
	end
	files[key] = who
end

local function load(who, path, ...)
	once(who, path, ...)
	local addon = ...
	if type(addon) == "string" then
		Mock.addonName = addon   -- the name a blocked call is blamed on
		Mock.loadedAs[addon] = true   -- the addons that are loaded, for the domain "addons"
	end
	local name = "Interface/AddOns/" .. H.prefix .. path
	Mock.files[name] = path
	local chunk, err = H.compile(H.read(path), "@" .. name)
	if not chunk then error(err, 0) end
	setfenv(chunk, env)
	return chunk(...)
end
function Mock.Load(path, ...) return load("the test", path, ...) end

function Mock.List(folder) return H.list(folder) end

-- "A/B/../C.lua" -> "A/C.lua"
local function plain(path)
	local out = {}
	for part in gmatch(gsub(path, "\\", "/"), "[^/]+") do
		if part == ".." then
			if not out[1] then error(path .. ": it leaves the repository", 0) end
			out[#out] = nil
		elseif part ~= "." then
			out[#out + 1] = part
		end
	end
	return concat(out, "/")
end

local function loadList(who, path, ...)
	path = plain(path)
	once(who, path, ...)
	local folder, text = lua.string.match(path, "^(.*/)") or "", H.read(path)
	local names = {}
	if find(path, "%.toc$") then
		for line in gmatch(text, "[^\r\n]+") do
			if not find(line, "^%s*#") and find(line, "%S") then names[#names + 1] = lua.string.match(line, "^%s*(.-)%s*$") end
		end
	else
		for tag, name in gmatch(gsub(text, "<!%-%-.-%-%->", ""), '<(%a+)%s+file="([^"]+)"') do
			if tag == "Script" or tag == "Include" then names[#names + 1] = name end
		end
	end
	for _, name in ipairs(names) do
		if find(name, "%.lua$") then load(path, plain(folder .. name), ...) else loadList(path, folder .. name, ...) end
	end
end
function Mock.LoadList(path, ...) loadList("the test", path, ...) end

-- UI/<Family>/<List>.xml of the kit, wherever its copy is. What it needs is in its line `needs:` (docs/adr/0003, point 14).
function Mock.LoadFamily(path, name, ns)
	path = plain(path)
	if type(ns) ~= "table" then error("Mock.LoadFamily: it takes the namespace of the addon", 2) end
	if loadedBy[ns] and loadedBy[ns][lua.string.lower(path)] then return end
	local top = lua.string.match(path, "^(.*/)[^/]+/[^/]+$") or ""
	for said in gmatch(H.read(path), "<!%-%-%s*needs:(.-)%-%->") do
		for one in gmatch(said, "[^,%s]+") do
			local family, part = lua.string.match(one, "^([^/]+)/?(.*)$")
			Mock.LoadFamily(top .. family .. "/" .. (part ~= "" and part or family) .. ".xml", name, ns)
		end
	end
	Mock.LoadList(path, name, ns)
end
