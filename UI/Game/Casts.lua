-- What a unit is casting, and a CastBar that follows it: the questions to the game in one place, for every addon, as Units.lua for a UnitFrame. Nothing
-- on the screen. Lua 5.1. GPL-3.0. The questions and what may be hidden are from Core/Compat.lua of Azeroth Threatwarden, same owner, GPL-3.0.
--
--   Casts.Kind(unit)            "cast" or "channel": what it is doing now; nothing when it casts nothing
--   Casts.Read(unit)            the options of a CastBar, in a table
--   Casts.Give(bar, unit)       gives them to a CastBar. What the game does not say is taken away from it
--   Casts.Follow(bar, unit)     gives them now, and again at everything that happens to a cast of `unit`, until Casts.Leave(bar), another Follow, or the
--                               bar is released. Of "target" and "focus" it also hears when they are another one
--
-- An event only says that something may be new, never what: at each one the game is asked again. So a spell that fails because another one is being
-- cast ends nothing, the order of "interrupted" and "stopped" does not matter, and the next target has no cast of the one before. A cast is asked
-- again at the next frame, when the game may still have answered of the old one, and, while a bar shows one, each half a second: who goes out of
-- sight may tell nothing.
--
-- The name, the picture, the time and whether it can be interrupted may be hidden, and are handed on as they are. Whether the player's own
-- interrupt is ready is not asked: it is the option `cooling`, of the addon.
local _, ns = ...
local Kit = ns.Kit
local Client, Registry = Kit.Client, Kit.Registry

local Casts = {}
Kit.Casts = Casts

-- What to ask for each kind, and the number of the answer that says whether it cannot be interrupted (Q3 of docs/client-facts.md).
local KINDS = {
	{ id = "cast", info = "UnitCastingInfo", duration = "UnitCastingDuration", locked = 8 },
	{ id = "channel", info = "UnitChannelInfo", duration = "UnitChannelDuration", locked = 7 },
}
local GIVEN = { "casting", "text", "texture", "duration", "notInterruptible", "sign" }

local function some(value) return Client.IsSecret(value) or value ~= nil end

local function now(unit)
	for _, kind in ipairs(KINDS) do
		local said = Client.Answers(kind.info, unit)
		if some(said[1]) then return kind, said end
	end
end

function Casts.Kind(unit)
	local kind = now(unit)
	return kind and kind.id
end

-- Whether to say if it can be interrupted: only of who can be attacked. Of who is not known it is said.
local function attackable(unit)
	return unit ~= "player" and Client.Plain((Client.Ask("UnitCanAttack", "player", unit))) ~= false
end

function Casts.Read(unit)
	local kind, said = now(unit)
	if not kind then return {} end
	-- the second name is the one to show; not every client gives it
	return { casting = kind.id, text = some(said[2]) and said[2] or said[1], texture = said[3], duration = (Client.Ask(kind.duration, unit)),
		notInterruptible = said[kind.locked], sign = attackable(unit) }
end

function Casts.Give(bar, unit) Registry.Pass(Casts.Read(unit), bar, unpack(GIVEN)) end

-- --- a bar that follows a unit -------------------------------------------------------------------------------------------------------

local EVENTS = { "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_DELAYED",
	"UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_CHANNEL_UPDATE", "UNIT_SPELLCAST_CHANNEL_STOP", "UNIT_SPELLCAST_INTERRUPTIBLE",
	"UNIT_SPELLCAST_NOT_INTERRUPTIBLE" }
local OTHER = { target = "PLAYER_TARGET_CHANGED", focus = "PLAYER_FOCUS_CHANGED" }   -- the unit is another one
local EVERY = .5   -- seconds between two looks at a bar that shows a cast

local follows = {}   -- bar -> { bar, unit, life }: `life` is the use of the bar it was asked for

-- Whether `one` still counts: not after another Follow, and not for who has the bar after it was released.
local function counts(one)
	local kit = one.bar.kit
	if follows[one.bar] == one and not kit.released and kit.options == one.life then return true end
	if follows[one.bar] == one then follows[one.bar] = nil end
	Client.LeaveUnit(one.unit, one)
	return false
end

-- Whether the bar shows what the unit does now, a cast, a channel or nothing: if not, it is told.
local function look(one)
	if Casts.Kind(one.unit) ~= one.bar:Get("casting") then Casts.Give(one.bar, one.unit) end
end

local function watch(one)
	if one.watched or not one.bar:Get("casting") then return end
	one.watched = true
	Client.After(EVERY, function()
		one.watched = nil
		if not counts(one) then return end
		look(one)
		watch(one)
	end)
end

local function changed(one)
	if not counts(one) then return end
	Casts.Give(one.bar, one.unit)
	watch(one)
	if one.asked then return end
	one.asked = true
	Client.NextFrame(function()
		one.asked = nil
		if not counts(one) then return end
		look(one)
		watch(one)
	end)
end

function Casts.Leave(bar)
	local one = follows[bar]
	if not one then return end
	follows[bar] = nil
	Client.LeaveUnit(one.unit, one)
	if not bar.kit.released and bar.kit.options == one.life then Registry.Pass({}, bar, unpack(GIVEN)) end
end

function Casts.Follow(bar, unit)
	Casts.Leave(bar)
	local one = { bar = bar, unit = unit, life = bar.kit.options }
	follows[bar] = one
	for _, event in ipairs(EVENTS) do Client.ListenUnit(event, unit, one, changed) end
	for _, event in ipairs({ OTHER[unit], "PLAYER_ENTERING_WORLD" }) do pcall(Client.Listen, event, one, changed) end
	changed(one)
end
