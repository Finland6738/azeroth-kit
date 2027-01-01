-- The effects on the player's own character, a part of /kitg units (UnitFrames.lua): drawn by the game on their own frame, through Kit.Effects.
--
-- The kit has no list of spells and neither has the gallery: the first effect the player puts on themself while the frame is there is the one that is
-- watched. When it is gone the frame says that it lacks, and it goes when the effect comes back. One that lasts a minute or less is also a heal, at the
-- right with its time. What only the game can say is noted, for the report (V25 to V28 of docs/client-facts.md).
--
--   OwnEffects.Put(frame)    the frame of the player
--   OwnEffects.Show(on)      follows the player or not, in a fight too
--   OwnEffects.Edge(on)      whether what lacks has a gold line around the frame too
--   OwnEffects.Lines()       what was seen: in English, with no name of anybody nor of a spell
local _, ns = ...
local Kit = ns.Kit
local Client, Effects = Kit.Client, Kit.Effects

local OwnEffects = {}
ns.OwnEffects = OwnEffects

local MINE = "player"
local SHORT = 60   -- seconds: a longer one is not a heal

local frame, shown
local saw = { lacked = 0, back = 0, coming = {}, touched = {} }
local before, watched, how   -- the numbers of the spells that were there; the one that is watched; what the frame is told

local function kind(value)
	if Client.IsSecret(value) then return "hidden" end
	return value == nil and "nothing" or "readable"
end

local function count(of, key) of[key] = (of[key] or 0) + 1 end

-- The player's own effects now, by the number of the spell; nothing when the game does not let them be read.
local function own()
	local list = Client.Auras(MINE, "HELPFUL")
	if not list then return end
	local out = {}
	for _, aura in ipairs(list) do
		if Client.Plain(aura.sourceUnit) == MINE and Client.Plain(aura.spellId) then out[aura.spellId] = aura end
	end
	return out
end

local function follow()
	if shown then Effects.Follow(frame, MINE, how) end
end

-- The first one that was not there before is watched from now on.
local function learn()
	local now = not watched and own()
	if not now then return end
	if not before then
		before = now
		return
	end
	for spell, aura in pairs(now) do
		if not before[spell] then
			local long = Client.Plain(aura.duration) or 0
			watched = { short = long > 0 and long <= SHORT }
			how = { heals = watched.short and { spell } or nil, lacking = { { spells = { spell }, texture = aura.icon } } }
			return follow()
		end
	end
end

-- Whether an addon can ask something of a button of the client now.
local function touch()
	local live = frame.kit.effects.live.helpful
	local button = live and live.row.buttons[1]
	if not button then return end
	local ok, width = pcall(button.GetWidth, button)
	count(saw.touched, (Client.InCombat() and "in a fight " or "out of a fight ") .. (ok and kind(width) or "refused"))
end

local function look()
	if not shown then return end
	learn()
	touch()
	local lacks = frame:Get("lacking") ~= nil
	if lacks ~= (saw.lacks == true) then
		saw.lacks = lacks
		if lacks then saw.lacked = saw.lacked + 1 else saw.back = saw.back + 1 end
	end
end

function OwnEffects.Put(own_)
	frame = own_
	-- after the frame has heard of it, and once more when it has taken its second look
	Client.ListenUnit("UNIT_AURA", MINE, saw, function()
		if not shown then return end
		learn()
		Client.After(.1, look)
		Client.After(1, look)
	end)
	Client.ListenUnit("UNIT_HEAL_PREDICTION", MINE, saw, function()
		if shown then count(saw.coming, kind((Client.Ask("UnitGetIncomingHeals", MINE)))) end
	end)
end

function OwnEffects.Edge(on)
	if frame then frame:Set("lackingEdge", on) end
end

function OwnEffects.Show(on)
	if not frame or on == shown then return end
	shown = on
	if on then
		learn()
		follow()
	else
		Effects.Leave(frame)
	end
end

local function counted(of)
	local out = {}
	for key, times in pairs(of) do out[#out + 1] = key .. " " .. times end
	table.sort(out)
	return #out > 0 and table.concat(out, ", ") or "none"
end

function OwnEffects.Lines()
	if not frame then return {} end
	local rows, buttons, refused, uncounted = frame.kit.effects:Made()
	return {
		"rows of effects: " .. (refused and "REFUSED by this client" or ("%d made, with %d buttons"):format(rows, buttons)) .. "; effects are "
			.. (Client.AurasHidden() and "hidden" or "readable") .. " now",
		"the number of times an effect is there: " .. (uncounted and "REFUSED by this client" or "taken by every button"),
		"a button of a row, asked by the addon: " .. counted(saw.touched),
		"the effect that is watched: " .. (not watched and "none seen yet" or (watched.short and "short, at the right" or "at the left") .. "; lacked "
			.. saw.lacked .. ", came back " .. saw.back .. (saw.lacks and ", lacks now" or "")),
		"heals on their way, of yourself: " .. kind((Client.Ask("UnitGetIncomingHeals", MINE))) .. " now; at each change: " .. counted(saw.coming),
	}
end
