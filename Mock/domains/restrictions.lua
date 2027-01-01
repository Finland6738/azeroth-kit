-- Domain "restrictions": what the client keeps from addons for a time, and says of it. Facts Z21 to Z23 of
-- docs/client-facts.md.
--
-- Gives the tests:
--   Mock.Restriction(name, on)       a restriction of Enum.AddOnRestrictionType begins or ends: "Combat", "Encounter",
--                                    "ChallengeMode", "PvPMatch", "Map", "Chat". ADDON_RESTRICTION_STATE_CHANGED says it.
--                                    None is on without it, not in a fight either
--   Mock.CombatLogRestricted(on)     what C_CombatLog.IsCombatLogRestricted answers: nothing is said without it
-- It makes no value secret by itself: that is said to each domain that gives the value.
local Mock, G, H = ...
local lua = H.lua
local type, error = lua.type, lua.error

-- Z21
local TYPES = { Combat = 0, Encounter = 1, ChallengeMode = 2, PvPMatch = 3, Map = 4, Chat = 5 }
local INACTIVE, ACTIVE = 0, 2

Mock.Into("Enum", { AddOnRestrictionType = Mock.Namespace("Enum.AddOnRestrictionType",
	{ Combat = 0, Encounter = 1, ChallengeMode = 2, PvPMatch = 3, Map = 4, Chat = 5 }) })

local states, firing = {}, false
for _, value in lua.pairs(TYPES) do states[value] = INACTIVE end

function Mock.Restriction(name, on)
	local value = TYPES[name]
	if not value then error("Mock.Restriction: a name of Enum.AddOnRestrictionType", 2) end
	local state = on ~= false and ACTIVE or INACTIVE
	if states[value] == state then return end
	states[value] = state
	firing = true
	Mock.Fire("ADDON_RESTRICTION_STATE_CHANGED", value, state)
	firing = false
end

local function stateOf(value, asked)
	if type(value) ~= "number" or not states[value] then error("Usage: C_RestrictedActions." .. asked .. "(type)", 3) end
	return states[value]
end

Mock.Into("C_RestrictedActions", {
	GetAddOnRestrictionState = function(value) return stateOf(value, "GetAddOnRestrictionState") end,
	-- Z22: no while the event of the change is heard.
	IsAddOnRestrictionActive = function(value)
		local state = stateOf(value, "IsAddOnRestrictionActive")
		return not firing and state == ACTIVE
	end,
})

-- Z23
Mock.Into("C_Secrets", { HasSecretRestrictions = function() return true end })

local combatLog
function Mock.CombatLogRestricted(on) combatLog = on ~= false end
Mock.Into("C_CombatLog", {
	IsCombatLogRestricted = function()
		if combatLog == nil then
			error("C_CombatLog.IsCombatLogRestricted: the test did not say it (Mock.CombatLogRestricted)", 2)
		end
		return combatLog
	end,
})
