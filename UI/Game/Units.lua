-- Who a unit is, what a UnitFrame is told of it, and a UnitFrame that follows it: the questions to the game in one place, for every addon (ADR 0004,
-- points 15, 26 and 43). Nothing on the screen. Lua 5.1. GPL-3.0. From Live.lua of the gallery of the kit, where the owner saw it over the real units. After LevelScale.lua.
--
--   Units.Tone(unit)        "self", "ally", "neutral", "hostile", "tapped" or "unknown": what it is to the player
--   Units.IsBoss(unit)      whether it is a boss, a friendly one too
--   Units.Power(unit)       the two together, the `power` of a health: "boss" for a boss that can be fought
--   Units.Who(unit)         "player", "pvp", "rare", "elite" or "boss", nothing for a normal creature; and, where the game hides whether a player
--                           is flagged for PvP, that hidden answer
--   Units.Class(unit)       "warrior" to "druid", for a player
--   Units.Role(unit)        "tank", "healer" or "damage"
--   Units.Resource(unit)    "mana", "rage" or "energy"; nothing for who has none
--   Units.OwnLevel()        the level of the player; Units.OwnLevelChanged:Listen(owner, fn) hears of another one
--   Units.InRange(unit)     whether it is near enough for the spells of the player, maybe hidden; nothing when the game does not look
--   Units.Away(unit)        whether it is farther than 100 yards; nothing when nobody can say
--   Units.Read(unit, what)  the options of a UnitFrame, in a table. `what`: "health", "resource", "range" or "tone" (what it is to the player, and
--                           with it who it is), what moves; without it, all
--   Units.Give(frame, unit, what)   gives them to a UnitFrame. What the game does not say is taken away from it: a nil in a table would not be seen
--   Units.Follow(frame, unit, how)  gives them now, and again at everything that happens to `unit`, until Units.Leave(frame), another Follow, or the
--                           frame is released. Of "target", "focus" and who is in the group it also hears when they are another one
--     how.chosen            whether it is said that it is the target
--     how.owner             whose pet it is: it has the class of its owner, and that of the player the colour of the player
--     how.without           options that are not wanted, such as { "role", "text" }
--
-- What may be hidden (health, resource, shield, heals, range, the flag for PvP) is handed on as it is and never looked at. Of the rest, a function that
-- is not there, fails or answers with something hidden is "not known". `max` makes the marks be placed again (StatusBar), so it is only in all.
local _, ns = ...
local Kit = ns.Kit
local Client, LevelScale, Registry = Kit.Client, Kit.LevelScale, Kit.Registry
local ask = Client.Ask

local Units = {}
Kit.Units = Units

local function about(name, ...) return Client.Plain((ask(name, ...))) end

-- --- who it is -----------------------------------------------------------------------------------------------------------------

-- In the order of ADR 0004, point 15.
function Units.Tone(unit)
	if unit == "player" or about("UnitIsUnit", unit, "player") then return "self" end
	if about("UnitIsTapDenied", unit) and not about("UnitIsPlayer", unit) then return "tapped" end
	local reaction = about("UnitReaction", unit, "player")
	if reaction and reaction > 4 then return "ally" end
	local threat = ask("UnitThreatSituation", "player", unit)
	if Client.IsSecret(threat) then
		if about("UnitAffectingCombat", unit) and about("UnitAffectingCombat", "player") then return "hostile" end
	elseif threat ~= nil then
		return "hostile"
	end
	local pet = ask("UnitThreatSituation", "pet", unit)
	if not Client.IsSecret(pet) and pet ~= nil then return "hostile" end
	if not reaction then return "unknown" end
	return reaction < 4 and "hostile" or "neutral"
end

-- Of the world by its classification, else what UnitIsBossMob says (V14, read and not seen). Without that function, or when it fails or is
-- hidden, it is not known, and the classification alone decides.
function Units.IsBoss(unit)
	return about("UnitClassification", unit) == "worldboss" or about("UnitIsBossMob", unit) == true
end

-- A boss that can be fought has a colour of its own; a friendly one, or one taken by others, that of what it is to the player (ADR 0004, point 26).
local BOSS = { hostile = "boss", neutral = "boss" }

function Units.Power(unit)
	local tone = Units.Tone(unit)
	return Units.IsBoss(unit) and BOSS[tone] or tone
end

function Units.Who(unit)
	if Units.IsBoss(unit) then return "boss" end
	if about("UnitIsPlayer", unit) then
		-- flagged for PvP, or in a fight of everybody against everybody (proposed: the same flag)
		if about("UnitIsPVPFreeForAll", unit) then return "pvp" end
		local flag = ask("UnitIsPVP", unit)
		if Client.IsSecret(flag) then return "player", flag end
		return flag and "pvp" or "player"
	end
	local class = about("UnitClassification", unit)
	if class == "rare" or class == "rareelite" then return "rare" end
	if class == "elite" then return "elite" end
end

-- The game gives a class to creatures too: only that of a player says something.
local CLASSES = { WARRIOR = "warrior", PALADIN = "paladin", HUNTER = "hunter", ROGUE = "rogue", PRIEST = "priest", SHAMAN = "shaman",
	MAGE = "mage", WARLOCK = "warlock", DRUID = "druid" }

function Units.Class(unit)
	if not about("UnitIsPlayer", unit) then return end
	local _, class = ask("UnitClass", unit)
	return CLASSES[Client.Plain(class) or ""]
end

local ROLES = { TANK = "tank", HEALER = "healer", DAMAGER = "damage" }

function Units.Role(unit) return ROLES[about("UnitGroupRolesAssigned", unit) or ""] end

local RESOURCES = { RAGE = "rage", ENERGY = "energy", FOCUS = "energy" }

-- The greatest is hidden on creatures, but the present one is hidden only for who has that kind of power (V10): a zero that can be read is a
-- unit with none, and it has no empty bar.
function Units.Resource(unit)
	local most = ask("UnitPowerMax", unit)
	if Client.IsSecret(most) then most = ask("UnitPower", unit) end
	if not Client.IsSecret(most) and (most or 0) <= 0 then return end
	local _, word = ask("UnitPowerType", unit)
	return RESOURCES[Client.Plain(word) or ""] or "mana"
end

-- --- the player's own level -------------------------------------------------------------------------------------------------------

Units.OwnLevelChanged = Kit.Signal.New()

local own, heard

-- `given`: the new level the event brought, because UnitLevel may still say the old one. Read once for each change, never for each frame.
local function readOwn(given)
	local before = own
	own = Client.Plain(given)
	if type(own) ~= "number" or own < 1 then own = about("UnitLevel", "player") end
	return own ~= before
end

local function ownMayChange(given)
	if readOwn(given) then Units.OwnLevelChanged:Fire(own) end
end

local function hear()
	if heard then return end
	heard = true
	pcall(Client.Listen, "PLAYER_LEVEL_CHANGED", Units, function(_, _, new) ownMayChange(new) end)
	pcall(Client.Listen, "PLAYER_ENTERING_WORLD", Units, function() ownMayChange() end)
end

-- When it cannot be read it is asked again the next time.
function Units.OwnLevel()
	hear()
	if own == nil then readOwn() end
	return own
end

-- The level of `unit`, or LevelScale.UNKNOWN for one the game does not tell and for a boss of the world, "??" also where the game gives a number.
function Units.Level(unit, tone)
	if tone == "self" then return Units.OwnLevel() end
	if about("UnitClassification", unit) == "worldboss" then return LevelScale.UNKNOWN end
	local level = about("UnitLevel", unit)
	return level and (level > 0 and level or LevelScale.UNKNOWN) or nil
end

-- --- a UnitFrame --------------------------------------------------------------------------------------------------------------------

-- What each kind of change speaks of.
local MOVES = {
	health = { "value", "missing", "absorb", "incoming", "dead", "byCurve" },
	resource = { "resourceValue" },
	range = { "inRange", "away" },
	tone = { "power", "who", "flagged" },   -- together, so that the colour of a level and the sign are of one answer
}
local ALL = { "text", "power", "class", "role", "who", "flagged", "level", "ownLevel", "max", "large", "resource", "resourceMax" }
for _, kind in ipairs({ "health", "resource", "range" }) do
	for _, name in ipairs(MOVES[kind]) do ALL[#ALL + 1] = name end
end

-- The colour the game reads on a curve for the health of `unit`, as three numbers it hides. An error is for who asked.
local function curveOf(unit)
	return function(curve) return ask("UnitHealthPercent", unit, true, curve):GetRGB() end
end

local curves = {}   -- unit -> that function: the same one each time

local function health(unit, out)
	out.value, out.absorb = ask("UnitHealth", unit), (ask("UnitGetTotalAbsorbs", unit))
	out.incoming = (ask("UnitGetIncomingHeals", unit))
	out.missing = (ask("UnitHealthMissing", unit, true))
	out.dead = about("UnitIsDeadOrGhost", unit) == true
	curves[unit] = curves[unit] or curveOf(unit)
	out.byCurve = curves[unit]
end

-- The name, with the surname of a player: joined, not read.
local function name(unit)
	local first, second = Client.UnitName(unit)
	if first ~= nil and second ~= nil then return ("%s %s"):format(first, second) end
	return first
end

-- Whether it is near enough for the spells of the player; nothing when the game does not look: at yourself, at who is not in the group. Both answers
-- of the game may be hidden (V19): then nobody can see that it did not look, and its "no" would fade you and your target. So it is asked only of the
-- others of the group.
function Units.InRange(unit)
	if unit == "player" or about("UnitIsUnit", unit, "player") then return end
	if not (unit:find("^party") or unit:find("^raid") or about("UnitPlayerOrPetInParty", unit) or about("UnitPlayerOrPetInRaid", unit)) then return end
	local near, looked = ask("UnitInRange", unit)
	if not Client.IsSecret(looked) and not looked then return end
	return near
end

local AWAY = 100 * 100   -- the owner's distance, 2026-12-29, as the game measures it: squared

-- The distance when the game measured it and it can be read; else whether the game still sees it, which it does until about there (V21, read and not
-- seen).
function Units.Away(unit)
	local squared, looked = ask("UnitDistanceSquared", unit)
	if Client.Plain(looked) and Client.Plain(squared) then return squared > AWAY end
	local seen = about("UnitIsVisible", unit)
	if seen ~= nil then return not seen end
end

function Units.Read(unit, what)
	local out = {}
	if not what or what == "health" then health(unit, out) end
	if not what or what == "resource" then out.resourceValue = ask("UnitPower", unit) end
	if not what or what == "range" then out.inRange, out.away = Units.InRange(unit), Units.Away(unit) end
	if what == "tone" then
		out.power = Units.Power(unit)
		out.who, out.flagged = Units.Who(unit)
	end
	if what then return out end
	out.max, out.resourceMax = ask("UnitHealthMax", unit), (ask("UnitPowerMax", unit))
	out.text, out.power = name(unit), Units.Power(unit)
	out.class, out.role, out.resource = Units.Class(unit), Units.Role(unit), Units.Resource(unit)
	out.who, out.flagged = Units.Who(unit)
	out.level, out.ownLevel = Units.Level(unit, out.power), Units.OwnLevel()
	-- these can have more than 100,000 of health
	local class = about("UnitClassification", unit)
	out.large = class == "elite" or class == "rareelite" or out.who == "boss" or not (out.level and out.level > 0)
	return out
end

function Units.Give(frame, unit, what)
	Registry.Pass(Units.Read(unit, what), frame, unpack(MOVES[what] or ALL))
end

-- --- a frame that follows a unit ------------------------------------------------------------------------------------------------------

-- What each event of a unit asks again. Not every client has all of them.
local EVENTS = { UNIT_HEALTH = "health", UNIT_ABSORB_AMOUNT_CHANGED = "health", UNIT_HEAL_PREDICTION = "health", UNIT_POWER_UPDATE = "resource",
	UNIT_IN_RANGE_UPDATE = "range", UNIT_DISTANCE_CHECK_UPDATE = "range", UNIT_FLAGS = "tone", UNIT_THREAT_LIST_UPDATE = "tone",
	UNIT_THREAT_SITUATION_UPDATE = "tone", UNIT_MAXHEALTH = "all", UNIT_MAXPOWER = "all", UNIT_DISPLAYPOWER = "all", UNIT_LEVEL = "all",
	UNIT_NAME_UPDATE = "all", UNIT_FACTION = "all", UNIT_CLASSIFICATION_CHANGED = "all", UNIT_CONNECTION = "all", UNIT_PHASE = "all" }
local OTHER = { "PLAYER_ENTERING_WORLD", "GROUP_ROSTER_UPDATE", "PLAYER_ROLES_ASSIGNED" }   -- who the unit is may be another one
local ANOTHER = { target = "PLAYER_TARGET_CHANGED", focus = "PLAYER_FOCUS_CHANGED" }
local FOLLOWED = { "chosen", unpack(ALL) }

local follows = {}   -- frame -> { frame, unit, life, how }: `life` is the use of the frame it was asked for

-- Whether `one` still counts, as in Casts.lua.
local function counts(one)
	local kit = one.frame.kit
	if follows[one.frame] == one and not kit.released and kit.options == one.life then return true end
	if follows[one.frame] == one then follows[one.frame] = nil end
	Client.LeaveUnit(one.unit, one)
	return false
end

local function isTarget(unit) return about("UnitIsUnit", unit, "target") == true end

-- Of a unit that is not there nothing is asked: its frame is hidden, and keeps what it had.
local function tell(one, what)
	if about("UnitExists", one.unit) == false then return end
	local how, values = one.how, Units.Read(one.unit, what)
	if how.owner and values.power == "ally" and about("UnitIsUnit", how.owner, "player") then values.power = "self" end
	if not what then
		values.chosen = how.chosen and isTarget(one.unit)
		if how.owner then values.class = Units.Class(how.owner) end
	end
	for _, name in ipairs(how.without or {}) do values[name] = nil end
	Registry.Pass(values, one.frame, unpack(what and MOVES[what] or FOLLOWED))
end

-- Several events of one frame are one answer, at the next.
local function soon(one)
	if one.asked or not counts(one) then return end
	one.asked = true
	Client.NextFrame(function()
		one.asked = nil
		if counts(one) then tell(one) end
	end)
end

-- For each kind of change one function, the same for every frame.
local heardOf = { all = soon }
for _, what in ipairs({ "health", "resource", "range", "tone" }) do
	heardOf[what] = function(one)
		if counts(one) then tell(one, what) end
	end
end

local function another(one)
	if counts(one) then tell(one) end
end

local function targeted(one)
	if counts(one) then one.frame:Set("chosen", isTarget(one.unit)) end
end

function Units.Leave(frame)
	local one = follows[frame]
	if not one then return end
	follows[frame] = nil
	Client.LeaveUnit(one.unit, one)
end

function Units.Follow(frame, unit, how)
	Units.Leave(frame)
	local one = { frame = frame, unit = unit, life = frame.kit.options, how = how or {} }
	follows[frame] = one
	for event, what in pairs(EVENTS) do Client.ListenUnit(event, unit, one, heardOf[what]) end
	for _, event in ipairs(OTHER) do pcall(Client.Listen, event, one, soon) end
	if ANOTHER[unit] then pcall(Client.Listen, ANOTHER[unit], one, another) end
	if one.how.chosen then pcall(Client.Listen, "PLAYER_TARGET_CHANGED", one, targeted) end
	Units.OwnLevelChanged:Listen(one, soon)
	Units.OwnLevel()   -- it is heard from now
	tell(one)
end
