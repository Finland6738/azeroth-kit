-- The six steps of a level beside the player's own (docs/look.md, "The bars of who is on the screen"): which colour the number of the level has and
-- which one lies under it in its square. Plain numbers, nothing on the screen. Lua 5.1. GPL-3.0. Written for the kit; how a level that is not known
-- is treated comes from LevelColour.lua of Threatwarden, its limits do not. The limits and the tokens are ThemeData.levelScale. After Client.lua.
--
--   local number, ground = Kit.LevelScale.Tokens(Kit.LevelScale.Difference(UnitLevel(unit), UnitLevel("player")), isPlayer, isBoss)
--
-- The player's own number is always yellow, by the owner's rule: say `isPlayer` for the player alone. It is no step, so it needs no level.
--
-- A boss is always violet, the last step, whatever its level (the owner, 2027-01-02): also a boss of a dungeon with a number, and also when a level
-- cannot be read. Say `isBoss` with a plain true (Kit.Units.IsBoss gives one); a hidden answer or none says nothing, and the level decides.
--
-- It reads nothing of the game: whoever draws gives both levels and says who is a boss, and draws again when the player's own changes (PLAYER_LEVEL_CHANGED, whose
-- second value is the new level: UnitLevel may still say the old one).
local _, ns = ...
local Kit = ns.Kit
local Client, rule = Kit.Client, Kit.ThemeData.levelScale

local Scale = {}
Kit.LevelScale = Scale
Scale.UNKNOWN = -1   -- what the game says of a level it does not tell ("??"); Kit.Units.Level gives it for a `worldboss` too

local function isLevel(level) return not Client.IsSecret(level) and type(level) == "number" and level > 0 and level < math.huge end

-- How many levels `level` is over `own`: over every limit for one the game says is unknown, whatever `own` is; nothing when either is hidden or
-- is no level.
function Scale.Difference(level, own)
	if not Client.IsSecret(level) and level == Scale.UNKNOWN then return math.huge end
	if isLevel(level) and isLevel(own) then return level - own end
end

-- The step of a difference, from 1 to 6, and the last one for a boss; nothing without a difference and without a boss.
function Scale.Step(difference, isBoss)
	-- a hidden answer is never looked at
	if not Client.IsSecret(isBoss) and isBoss == true then return #rule.upTo + 1 end
	if difference == nil then return end
	for step, limit in ipairs(rule.upTo) do
		if difference <= limit then return step end
	end
	return #rule.upTo + 1
end

-- (the token of the number, the token of the ground in its square) for a difference, or those of a level nobody can judge; with `isPlayer`, those
-- of the player's own, whatever else is said.
function Scale.Tokens(difference, isPlayer, isBoss)
	local of = isPlayer and rule.own or rule.steps[Scale.Step(difference, isBoss)] or rule.hidden
	return of[1], of[2]
end
