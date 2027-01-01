-- Domain "player": where you are and what is around you: the zone and its map, rest, stealth, who is near, the queue of a
-- battlefield, and the form of a name in a link. Facts Z14 to Z18 of docs/client-facts.md.
--
-- Gives the tests:
--   Mock.Player{ zone=, instances = {[number] = name}, resting=, stealthed=, near = {target = {[3] = true}},
--               queue = { {status, name of the battleground}, ... } }   what it did not say of a yes or no is no
--   Mock.Map(id, {name=, mapType=, parentMapID=, flags=})   a map; Mock.Map(id, false) takes it away
-- The events are fired by the test.
local Mock, G, H = ...
local lua = H.lua
local type, error, pairs, ipairs, tostring = lua.type, lua.error, lua.pairs, lua.ipairs, lua.tostring
local find = lua.string.find

local you, maps = {}, {}
local FIELDS = { zone = true, instances = true, resting = true, stealthed = true, near = true, queue = true }
local MAP = { name = true, mapType = true, parentMapID = true, flags = true }

function Mock.Player(fields)
	for field, value in pairs(fields) do
		if not FIELDS[field] then error("Mock.Player: no field '" .. tostring(field) .. "'", 2) end
		you[field] = value
	end
end

function Mock.Map(id, fields)
	if type(id) ~= "number" then error("Mock.Map: the number of a map", 2) end
	if fields == false then
		maps[id] = nil
		return
	end
	for field in pairs(fields) do
		if not MAP[field] then error("Mock.Map: no field '" .. tostring(field) .. "'", 2) end
	end
	if not fields.name then error("Mock.Map: a map has a name", 2) end
	maps[id] = { mapID = id, name = fields.name, mapType = fields.mapType or 3, parentMapID = fields.parentMapID or 0,
		flags = fields.flags or 0 }
end

-- Z14: the zone, or the name of an instance by its number.
function G.GetRealZoneText(id)
	local name
	if id == nil then name = you.zone else name = (you.instances or {})[id] end
	if not name then error("GetRealZoneText: the test did not give it (Mock.Player)", 2) end
	return name
end

-- Z15: a copy, and nothing for a map that is not there.
Mock.Into("C_Map", {
	GetMapInfo = function(id)
		if type(id) ~= "number" then error("Usage: C_Map.GetMapInfo(uiMapID)", 2) end
		local one = maps[id]
		if not one then return nil end
		local copy = {}
		for key, value in pairs(one) do copy[key] = value end
		return copy
	end,
})

function G.IsResting() return you.resting == true end
function G.IsStealthed() return you.stealthed == true end

-- Z16
function G.CheckInteractDistance(unit, index)
	if type(unit) ~= "string" or type(index) ~= "number" then error("Usage: CheckInteractDistance(unit, distIndex)", 2) end
	if G.InCombatLockdown() then
		error("CheckInteractDistance: nobody knows what the client does with it in a fight (docs/client-facts.md, Z16)", 2)
	end
	return ((you.near or {})[unit] or {})[index] == true
end

-- Z17
function G.GetBattlefieldStatus(index)
	if type(index) ~= "number" then error("Usage: GetBattlefieldStatus(index)", 2) end
	local one = (you.queue or {})[index]
	if not one then return "none" end
	return one[1], one[2]
end

-- Z18: a name without a surname has nothing to replace.
Mock.Into("C_NameUtil", {
	ReplaceSurnameSeparatorWithLinkSeparator = function(name)
		if type(name) ~= "string" then error("Usage: C_NameUtil.ReplaceSurnameSeparatorWithLinkSeparator(fullName)", 2) end
		if find(name, " ", 1, true) then
			error("C_NameUtil.ReplaceSurnameSeparatorWithLinkSeparator: nobody knows what the client writes between a name " ..
				"and a surname in a link (docs/client-facts.md, Z18)", 2)
		end
		return name
	end,
})
