-- Part 4: secret values, which an addon may keep and hand on but not read. Adapted from Azeroth Prestige (Tests/mock/90_secrets.lua)
-- and Azeroth Threatwarden (Tests/mock/05_secrets.lua), same owner, GPL-3.0; what is allowed is from the checks of azeroth-lib in the game.
--
-- Imitates: type, tostring and format of a secret; issecretvalue, issecrettable, canaccessvalue, canaccesstable, canaccessallvalues,
-- canaccesssecrets, hasanysecretvalues, scrubsecretvalues, scrub, secretwrap. Facts S1 to S11 of docs/client-facts.md.
--
-- WHAT THE MOCK CANNOT DO. Plain Lua asks nobody in these three cases, so nothing is raised here and the client raises:
--   secret == "text"        answers false (S5)
--   if secretBoolean then   goes in, as for any value (S6)
--   t[secret] = x           is kept (S7)
-- The first one was a defect seen in the game. Ask issecretvalue before a value of the client is compared, tested or used as a key.
--
-- Gives the tests:
--   Mock.Secret(value)    a new secret that hides a number, a text, a boolean or a table
--   Mock.Reveal(secret)   what it hides
local Mock, G, H = ...
local lua = H.lua
local type, error, select, unpack, tostring, tonumber, rawequal = lua.type, lua.error, lua.select, lua.unpack, lua.tostring,
	lua.tonumber, lua.rawequal

local hidden = lua.setmetatable({}, { __mode = "k" })   -- secret -> { the value it hides }

local function isSecret(value) return type(value) == "userdata" and hidden[value] ~= nil end
local function kind(value) return isSecret(value) and type(hidden[value][1]) or type(value) end

local prototype = lua.newproxy(true)
local meta = lua.getmetatable(prototype)

local function refuse(what)
	return function(a, b)
		error("attempt to " .. what .. " a secret " .. kind(isSecret(a) and a or b) .. " value", 2)
	end
end
for name in lua.pairs({ __add = 1, __sub = 1, __mul = 1, __div = 1, __mod = 1, __pow = 1, __unm = 1 }) do
	meta[name] = refuse("perform arithmetic on")
end
meta.__eq, meta.__lt, meta.__le = refuse("compare"), refuse("compare"), refuse("compare")
meta.__index, meta.__newindex = refuse("index"), refuse("assign a field of")
meta.__call, meta.__len = refuse("call"), refuse("get the length of")
meta.__tostring = function() return "<secret>" end   -- for the messages of the tests: the client's tostring is below
meta.__metatable = false

local HIDES = { number = true, string = true, boolean = true, table = true }
function Mock.Secret(value)
	if not HIDES[type(value)] then error("Mock.Secret: a number, a text, a boolean or a table, not " .. type(value), 2) end
	local secret = lua.newproxy(prototype)
	hidden[secret] = { value }
	return secret
end
function Mock.Reveal(secret)
	if not isSecret(secret) then error("Mock.Reveal: not a secret", 2) end
	return hidden[secret][1]
end

-- A secret number or text can become part of a text, which is then secret too (S3).
local function asText(value)
	local real = isSecret(value) and hidden[value][1] or value
	if type(real) == "string" or type(real) == "number" then return tostring(real) end
end
meta.__concat = function(a, b)
	local left, right = asText(a), asText(b)
	if not left or not right then
		local wrong = left and b or a
		error("attempt to concatenate a " .. (isSecret(wrong) and "secret " or "") .. kind(wrong) .. " value", 2)
	end
	return Mock.Secret(left .. right)
end

local function anySecret(...)
	for i = 1, select("#", ...) do if isSecret((select(i, ...))) then return true end end
	return false
end

-- The functions of Lua that take a secret -------------------------------------------------------------------------------

function G.type(...)   -- S1: the type of what it hides
	if select("#", ...) == 0 then error("bad argument #1 to 'type' (value expected)", 2) end
	return (kind((...)))
end
function G.tostring(...)
	if select("#", ...) == 0 then error("bad argument #1 to 'tostring' (value expected)", 2) end
	if isSecret((...)) then return Mock.Secret(tostring(hidden[(...)][1])) end
	return (tostring((...)))
end

local function takesSecrets(plain, name)
	return function(...)
		local n, args = select("#", ...), { ... }
		if not anySecret(...) then
			local ok, out = lua.pcall(plain, ...)
			if not ok then error(out, 2) end
			return out
		end
		for i = 1, n do
			if isSecret(args[i]) then
				args[i] = hidden[args[i]][1]
				if type(args[i]) ~= "string" and type(args[i]) ~= "number" then
					error("bad argument #" .. i .. " to '" .. name .. "' (a secret " .. type(args[i]) .. " value)", 2)
				end
			end
		end
		local ok, out = lua.pcall(plain, unpack(args, 1, n))
		if not ok then error(out, 2) end
		return Mock.Secret(out)
	end
end
G.string.format = takesSecrets(G.string.format, "format")
G.string.join = takesSecrets(G.string.join, "strjoin")
G.format, G.strjoin = G.string.format, G.string.join

-- S9: the number of a secret is secret too; two secrets cannot be compared, not even by rawequal. What a secret text that is no
-- number gives was not asked.
function G.tonumber(...)
	if anySecret(...) then
		local value = ...
		local out = isSecret(value) and tonumber(hidden[value][1]) or nil
		if out == nil then error("tonumber: nobody knows what the client does with this secret (docs/client-facts.md, S9)", 2) end
		return (Mock.Secret(out))
	end
	local ok, out = lua.pcall(tonumber, ...)
	if not ok then error((lua.string.gsub(out, "'%?'", "'tonumber'")), 2) end
	return out
end
function G.rawequal(a, b)
	if anySecret(a, b) then error("attempt to compare a secret " .. kind(isSecret(a) and a or b) .. " value", 2) end
	return rawequal(a, b)
end

-- The functions for secrets -------------------------------------------------------------------------------------------------

function G.issecretvalue(value) return isSecret(value) end
function G.canaccessvalue(value) return not isSecret(value) end
function G.hasanysecretvalues(...) return anySecret(...) end
function G.canaccessallvalues(...) return not anySecret(...) end
function G.canaccesssecrets() return false end   -- the code of an addon never can
-- S8: they speak of the table, not of the secrets a plain table holds. A table marked by the client is not imitated.
function G.issecrettable(value) return isSecret(value) and kind(value) == "table" end
function G.canaccesstable(value) return not isSecret(value) end

local function without(refused)
	return function(...)
		local n, values = select("#", ...), { ... }
		for i = 1, n do if refused(values[i]) then values[i] = nil end end
		return unpack(values, 1, n)
	end
end
local PLAIN = { number = true, string = true, boolean = true }
G.scrubsecretvalues = without(isSecret)
G.scrub = without(function(value) return not PLAIN[type(value)] end)

function G.secretwrap(...)
	local n, values = select("#", ...), { ... }
	for i = 1, n do
		if values[i] == nil then   -- S9: nothing made secret is a secret all the same
			local secret = lua.newproxy(prototype)
			hidden[secret] = {}
			values[i] = secret
		elseif not isSecret(values[i]) then
			if not HIDES[type(values[i])] then
				error("secretwrap: nobody knows what the client does with a " .. type(values[i]) .. " (docs/client-facts.md, S9)", 2)
			end
			values[i] = Mock.Secret(values[i])
		end
	end
	return unpack(values, 1, n)
end
