-- The names of the units, as WoW Forever gives them: for a player the second result of the three calls is the surname of the
-- character and not a realm (fact V12 of docs/client-facts.md). Only the names are here, and whether a unit is a player: the rest
-- of what is known of a unit is not (roadmap K1.9).
--
-- Gives the tests:
--   Mock.Name(unit, name, surname)   a player with a surname; with no surname, a creature
local Mock, G = ...

local units = { player = { "Tester", "Example" } }

function Mock.Name(unit, name, surname) units[unit] = name and { name, surname } or nil end

local function full(unit)
	local one = units[unit]
	if one then return one[1], one[2] end
end

G.UnitName, G.UnitFullName, G.UnitNameUnmodified = full, full, full
function G.UnitIsPlayer(unit) return units[unit] ~= nil and units[unit][2] ~= nil end
function G.GetRealmName() return "" end   -- V12: the client has no realm
function G.GetNormalizedRealmName() return "" end
