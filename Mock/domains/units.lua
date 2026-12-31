-- Domain "units": what a test says of a unit, and what the client answers about it. Facts D2 to D5 of docs/client-facts.md,
-- with V3 to V5, V14, V15, V17 to V21, V27 and V28. The names alone are in the core (../units.lua).
--
-- Gives the tests:
--   Mock.Unit(token, fields)   the unit at a token ("player", "target", "nameplate1"); gives the fields back, to be changed.
--                              Mock.Unit(token, false) takes it away. A field is what the client's function gives, a list
--                              for several results:
--                                name, surname   a new unit needs a name; with a surname it is a player
--                                guid, level, classification, health, healthMax, reaction, threat, trivialRange
--                                absorb: what a shield on it can still take; false is a client that answers nil without one
--                                incoming: the heals on their way; without it the client answers nil. connected = false for one offline;
--                                grouped = true for one of your party or raid whose token does not say it
--                                range = {near, looked}: the two answers of UnitInRange; distance, in yards; visible = false for one out of sight
--                                class = {localized, file, id}, race = {localized, file, id}, faction = {tag, localized}
--                                creatureType = {name, id}, position = {x, y, z, map}
--                              and true or false, false when not given: dead, ghost, combat, tapDenied, afk, onTaxi, boss,
--                              attackable, controlled (a player is, if not given), identitySecret
--   Mock.ClassColor(file, r, g, b)   the colour of a class. There is none until a test gives it
-- A value that was not given is an error when the code asks for it: the mock does not make one up.
local Mock, G, H = ...
local lua = H.lua
local type, error, ipairs, pairs, select, unpack = lua.type, lua.error, lua.ipairs, lua.pairs, lua.select, lua.unpack
local gmatch, format = lua.string.gmatch, lua.string.format

local nameOf = G.UnitName
local units = {}

local FIELDS = {}
for field in gmatch([[name surname guid level classification health healthMax absorb incoming range distance visible connected grouped reaction threat trivialRange class race faction
	creatureType position dead ghost combat tapDenied afk onTaxi boss attackable controlled identitySecret]], "%S+") do
	FIELDS[field] = true
end

function Mock.Unit(token, fields)
	if type(token) ~= "string" then error("Mock.Unit: the token of a unit", 2) end
	if fields == false then
		units[token] = nil
		Mock.Name(token)
		return
	end
	if type(fields) ~= "table" then error("Mock.Unit: a table of fields, or false", 2) end
	for field in pairs(fields) do
		if not FIELDS[field] then error("Mock.Unit: no field '" .. lua.tostring(field) .. "'", 2) end
	end
	if fields.name then
		Mock.Name(token, fields.name, fields.surname)
	elseif not nameOf(token) then
		error("Mock.Unit: a new unit needs a name", 2)
	end
	units[token] = fields
	return fields
end

local function there(token) return nameOf(token) ~= nil end

local function of(token, field)
	local one = units[token]
	return one and one[field]
end

-- What the test gave; an error where the client would have had an answer and the test gave none.
local function given(token, field, asked)
	if not there(token) then
		error(asked .. ": the mock client has no answer for a unit that is not there ('" .. lua.tostring(token) .. "')", 3)
	end
	local value = of(token, field)
	if value == nil then error(asked .. ": the " .. field .. " of '" .. token .. "' was not given (Mock.Unit)", 3) end
	return value
end

-- D4: the identity of a unit that a test hides: every answer that tells who it is comes as a secret.
local function hide(token, ...)
	if not of(token, "identitySecret") then return ... end
	local out, n = {}, select("#", ...)
	for i = 1, n do
		local value = select(i, ...)
		if value ~= nil then out[i] = Mock.Secret(value) end
	end
	return unpack(out, 1, n)
end

for _, name in ipairs({ "UnitName", "UnitFullName", "UnitNameUnmodified" }) do
	local plain = G[name]
	G[name] = function(token) return hide(token, plain(token)) end
end

function G.UnitExists(token) return there(token) end

local function same(a, b)
	if not (there(a) and there(b)) then return false end
	if a == b then return true end
	local guid = of(a, "guid")
	return guid ~= nil and guid == of(b, "guid")
end
G.UnitIsUnit = same

function G.UnitGUID(token)
	if not there(token) then return nil end
	return hide(token, given(token, "guid", "UnitGUID"))
end
function G.UnitLevel(token) return given(token, "level", "UnitLevel") end
function G.UnitClassification(token) return given(token, "classification", "UnitClassification") end
function G.UnitQuestTrivialLevelRange(token) return given(token, "trivialRange", "UnitQuestTrivialLevelRange") end

-- D2: these give nothing for a unit that is not there.
for name, field in pairs({ UnitClass = "class", UnitRace = "race", UnitCreatureType = "creatureType" }) do
	G[name] = function(token)
		if not there(token) then return end
		return hide(token, unpack(given(token, field, name), 1, 3))
	end
end
function G.UnitFactionGroup(token) return unpack(given(token, "faction", "UnitFactionGroup")) end
function G.UnitPosition(token)
	local position = there(token) and of(token, "position")
	if position then return unpack(position, 1, 4) end
end

local function flag(token, field)
	if not there(token) then return false end
	local value = of(token, field)
	if value == nil then return false end
	return value
end
for name, field in pairs({ UnitIsDead = "dead", UnitIsGhost = "ghost", UnitIsTapDenied = "tapDenied", UnitIsAFK = "afk",
	UnitOnTaxi = "onTaxi", UnitIsBossMob = "boss" }) do
	G[name] = function(token) return flag(token, field) end
end
function G.UnitIsDeadOrGhost(token) return flag(token, "dead") or flag(token, "ghost") end
function G.UnitAffectingCombat(token)
	return flag(token, "combat") or (same(token, "player") and G.InCombatLockdown()) or false
end
function G.UnitPlayerControlled(token)
	local value = there(token) and of(token, "controlled")
	if value ~= nil then return value end
	return G.UnitIsPlayer(token)
end

-- D5: what stands between two units is said on the one that is not you.
local function other(a, b, asked)
	if same(a, "player") then return b end
	if same(b, "player") then return a end
	error(asked .. ": the mock client knows it only between you and another unit", 3)
end
function G.UnitCanAttack(a, b)
	if not (there(a) and there(b)) then return false end
	return flag(other(a, b, "UnitCanAttack"), "attackable")
end
function G.UnitReaction(a, b)
	if not (there(a) and there(b)) then return nil end
	return of(other(a, b, "UnitReaction"), "reaction")
end
-- V5: nothing when you are not on its list.
function G.UnitThreatSituation(unit, mob)
	if mob == nil then error("UnitThreatSituation: the mock client wants the unit and the creature", 2) end
	if not (there(unit) and there(mob)) then return nil end
	if not same(unit, "player") then error("UnitThreatSituation: the mock client knows only yours", 2) end
	return of(mob, "threat")
end

-- V3: health is always secret; the greatest health can be read for you and your pet alone. Nobody asked for your group: the
-- stricter answer.
local function secret(value)
	if lua.type(value) == "userdata" then return value end   -- a secret already, as the test gave it
	return Mock.Secret(value)
end
function G.UnitHealth(token) return secret(given(token, "health", "UnitHealth")) end
function G.UnitHealthMax(token)
	local value = given(token, "healthMax", "UnitHealthMax")
	if token == "pet" or same(token, "player") then return value end
	return secret(value)
end
-- V15: always secret, yours too, and a number: 0 with no shield. That it is never nil is read and not seen, so a test may say it is.
function G.UnitGetTotalAbsorbs(token)
	local value = given(token, "absorb", "UnitGetTotalAbsorbs")
	if value == false then return nil end
	return secret(value)
end

-- V27: always secret when there is an answer, and there may be none.
function G.UnitGetIncomingHeals(token)
	local value = there(token) and of(token, "incoming")
	if value then return secret(value) end
end

-- V28: who is there answers, unless the test says no; whom you can help is whom you cannot attack.
function G.UnitIsConnected(token)
	if not there(token) or of(token, "connected") == nil then return there(token) end
	return of(token, "connected")
end
function G.UnitCanAssist(a, b)
	if not (there(a) and there(b)) then return false end
	return not flag(other(a, b, "UnitCanAssist"), "attackable")
end
function G.UnitPlayerOrPetInParty(token) return there(token) and (of(token, "grouped") or lua.string.find(token, "^party") ~= nil) or false end
function G.UnitPlayerOrPetInRaid(token) return there(token) and lua.string.find(token, "^raid") ~= nil end

-- V19: both always secret; nothing was looked at when the test says nothing.
function G.UnitInRange(token)
	local range = there(token) and of(token, "range") or { false, false }
	return secret(range[1]), secret(range[2])
end

-- V21: squared, and whether it was measured; who is there is seen, unless the test says no.
function G.UnitDistanceSquared(token)
	local yards = there(token) and of(token, "distance")
	if not yards then return 0, false end
	if G.issecretvalue(yards) then return Mock.Secret(Mock.Reveal(yards) ^ 2), true end
	return yards ^ 2, true
end
function G.UnitIsVisible(token) return there(token) and of(token, "visible") ~= false or false end

-- V20: what is missing, as secret as the health; and two calls that write an amount nobody can read.
local function reveal(value)
	if G.issecretvalue(value) then return Mock.Reveal(value) end
	return value
end
local function health(token, asked) return reveal(given(token, "health", asked)), reveal(given(token, "healthMax", asked)) end
function G.UnitHealthMissing(token)
	local now, most = health(token, "UnitHealthMissing")
	return Mock.Secret(most - now)
end
local function likeIt(value, words) return G.issecretvalue(value) and Mock.Secret(words) or words end
Mock.Into("C_StringUtil", {
	TruncateWhenZero = function(number)
		local whole = lua.math.floor(reveal(number))
		return likeIt(number, whole == 0 and "" or lua.tostring(whole))
	end,
	WrapString = function(infix, prefix, suffix)
		local words = reveal(infix)
		return likeIt(infix, words == "" and "" or (prefix or "") .. words .. (suffix or ""))
	end,
})

-- V17: a curve from a number to a colour, straight between two of its points, and the part of a health that is left, as it is or on a curve.
Mock.Into("C_CurveUtil", { CreateColorCurve = function()
	local points = {}
	local curve = {}
	function curve.AddPoint(_, x, colour) points[#points + 1] = { x, colour.r, colour.g, colour.b } end
	function curve.At(x)   -- of the mock alone
		local before
		for _, point in ipairs(points) do
			if x <= point[1] then
				if not before then return point[2], point[3], point[4] end
				local at, out = (x - before[1]) / (point[1] - before[1]), {}
				for i = 2, 4 do out[i - 1] = before[i] + (point[i] - before[i]) * at end
				return unpack(out)
			end
			before = point
		end
		return before[2], before[3], before[4]
	end
	return curve
end })
function G.UnitHealthPercent(token, _, curve)
	local now, most = health(token, "UnitHealthPercent")
	local part = most > 0 and now / most or 0
	if not curve then return Mock.Secret(part) end
	local red, green, blue = curve.At(part)
	red, green, blue = Mock.Secret(red), Mock.Secret(green), Mock.Secret(blue)
	return { r = red, g = green, b = blue, GetRGB = function() return red, green, blue end }
end

G.RAID_CLASS_COLORS = {}
function Mock.ClassColor(file, red, green, blue)
	G.RAID_CLASS_COLORS[file] = { r = red, g = green, b = blue,
		colorStr = format("ff%02x%02x%02x", lua.math.floor(red * 255 + 0.5), lua.math.floor(green * 255 + 0.5),
			lua.math.floor(blue * 255 + 0.5)) }
end
Mock.Into("C_ClassColor", { GetClassColor = function(file) return G.RAID_CLASS_COLORS[file] end })
Mock.Into("C_Secrets", { ShouldUnitIdentityBeSecret = function(token) return of(token, "identitySecret") == true end })
