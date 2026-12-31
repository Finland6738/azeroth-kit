-- The effects on a unit, for a UnitFrame that follows it: the questions to the game in one place, for every addon, as Units.lua and Casts.lua. Nothing on
-- the screen. Lua 5.1. GPL-3.0. Written for the kit.
--
--   Effects.Follow(frame, unit, how)   until Effects.Leave(frame), another Follow, or the frame is released
--     how.heals     the numbers of the spells of the player's heals that last: those the player cast are shown at the right
--     how.lacking   what the player can give and this unit should have, the first that lacks is shown: { { spells = { ... }, texture = file }, ... }.
--                   Any of `spells` will do: the ranks of a spell, and those that take its place
--   Effects.Leave(frame)
--   Effects.Lacking(unit, list)        the first of such a list that surely lacks, or nothing
--
-- The kit has no list of spells: both come from the addon. What harms and what helps is drawn by the client (EffectStrips.lua), also where it hides them.
--
-- An effect that lacks is said only when it is sure, and never by mistake: in a fight the game hides the effects, so nothing is said; nor of who is
-- dead, offline, out of sight, too far, or cannot be helped; nor before a second look half a second later, because what a unit has comes a moment after
-- the unit, and an effect that is given again goes away and comes back.
local _, ns = ...
local Kit = ns.Kit
local Client, Units = Kit.Client, Kit.Units

local Effects = {}
Kit.Effects = Effects

local SURE = .5   -- seconds between the first look and the one that counts

local function about(name, ...) return Client.Plain((Client.Ask(name, ...))) end

-- Whether it can be said of `unit` that something lacks: alive, here and near. What the game does not say is a no.
local function here(unit)
	if about("UnitExists", unit) ~= true or about("UnitIsConnected", unit) ~= true or about("UnitIsVisible", unit) ~= true then return false end
	if about("UnitIsDeadOrGhost", unit) ~= false or about("UnitCanAssist", "player", unit) ~= true or Units.Away(unit) then return false end
	return Client.Plain(Units.InRange(unit)) ~= false   -- hidden: the frame shows it only if it is true
end

function Effects.Lacking(unit, list)
	if not list or #list == 0 or Client.InCombat() or not here(unit) then return end
	local auras = Client.Auras(unit, "HELPFUL")
	if not auras then return end
	local has = {}
	for _, aura in ipairs(auras) do
		local spell = aura.spellId
		if Client.IsSecret(spell) or spell == nil then return end   -- it may be the one
		has[spell] = true
	end
	for _, one in ipairs(list) do
		local there = false
		for _, spell in ipairs(one.spells) do there = there or has[spell] == true end
		if not there then return one end
	end
end

-- --- a frame that follows a unit -----------------------------------------------------------------------------------------------------

local EVENTS = { "UNIT_AURA", "UNIT_CONNECTION", "UNIT_FLAGS", "UNIT_PHASE", "UNIT_IN_RANGE_UPDATE", "UNIT_DISTANCE_CHECK_UPDATE" }
local OTHER = { "PLAYER_ENTERING_WORLD", "GROUP_ROSTER_UPDATE" }   -- who the unit is may be another one
local ANOTHER = { target = "PLAYER_TARGET_CHANGED", focus = "PLAYER_FOCUS_CHANGED" }

local follows = {}   -- frame -> { frame, unit, life, how }: `life` is the use of the frame it was asked for

-- Whether `one` still counts, as in Casts.lua.
local function counts(one)
	local kit = one.frame.kit
	if follows[one.frame] == one and not kit.released and kit.options == one.life then return true end
	if follows[one.frame] == one then follows[one.frame] = nil end
	Client.LeaveUnit(one.unit, one)
	return false
end

local function tell(one, found)
	if one.told == found then return end
	one.told = found
	one.frame:Set("lacking", found and found.texture)
end

local function look(one, again)
	local found = not one.fight and Effects.Lacking(one.unit, one.how.lacking) or nil
	if found == nil or found == one.told or again and found == one.doubt then
		one.doubt = nil
		tell(one, found)
	else
		tell(one, nil)
	end
	if one.frame.kit.effects.waits then one.frame.kit.effects:Settle() end
	if found == one.told or one.doubt == found then return end
	one.doubt = found
	Client.After(SURE, function()
		if counts(one) and one.doubt == found then look(one, true) end
	end)
end

-- Several events of one frame are one look, at the next.
local function soon(one)
	if one.asked or not counts(one) then return end
	one.asked = true
	Client.NextFrame(function()
		one.asked = nil
		if counts(one) then look(one) end
	end)
end

-- What was said is of the one before.
local function another(one)
	if not counts(one) then return end
	one.frame.kit.effects:Again()
	one.doubt = nil
	tell(one, nil)
	soon(one)
end

-- In the event that begins a fight the client does not say yet that there is one, and in the one that ends it may still hide the effects.
local function fight(on)
	return function(one)
		if not counts(one) then return end
		one.fight = on
		look(one)
		soon(one)
	end
end

function Effects.Leave(frame)
	local one = follows[frame]
	if not one then return end
	follows[frame] = nil
	Client.LeaveUnit(one.unit, one)
	if frame.kit.released or frame.kit.options ~= one.life then return end
	frame.kit.effects:Leave()
	frame:Set("lacking", nil)
end

function Effects.Follow(frame, unit, how)
	how = how or {}
	Effects.Leave(frame)
	local one = { frame = frame, unit = unit, life = frame.kit.options, how = how }
	follows[frame] = one
	for _, event in ipairs(EVENTS) do Client.ListenUnit(event, unit, one, soon) end
	-- who dies and who comes back: of the health nothing else is asked here
	Client.ListenUnit("UNIT_HEALTH", unit, one, function()
		local dead = about("UnitIsDeadOrGhost", unit)
		if dead ~= one.dead then
			one.dead = dead
			soon(one)
		end
	end)
	for _, event in ipairs({ ANOTHER[unit], unpack(OTHER) }) do pcall(Client.Listen, event, one, another) end
	pcall(Client.Listen, "PLAYER_REGEN_DISABLED", one, fight(true))
	pcall(Client.Listen, "PLAYER_REGEN_ENABLED", one, fight(false))
	pcall(Client.Listen, "ADDON_RESTRICTION_STATE_CHANGED", one, soon)
	frame:Set("lacking", nil)
	frame.kit.effects:Follow(unit, how.heals)
	look(one)
end
