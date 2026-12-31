-- Domain "group": the party or the raid, and the instance. Facts J1 to J4 of docs/client-facts.md.
--
-- Gives the tests:
--   Mock.Group{ raid = true, instance = false, {name=, surname=, you = true}, {...} }   the group, in the order of the raid;
--                              one member is you (its name is yours if not given). Mock.Group() leaves it. A member may have:
--                              rank (2 leader, 1 assistant, 0), role (TANK, HEALER, DAMAGER, NONE), subgroup, level,
--                              class = {localized, file}, zone, online, dead, raidRole, masterLooter
--   Mock.Instance{ name=, type = "raid", difficultyID=, difficultyName=, maxPlayers=, instanceID= }   Mock.Instance() goes out
-- The members answer at party1, raid2, "player" (UnitName and the others). A change fires GROUP_ROSTER_UPDATE.
local Mock, G, H = ...
local lua = H.lua
local type, error, ipairs, pairs, ceil = lua.type, lua.error, lua.ipairs, lua.pairs, lua.math.ceil

local group, instance
local byToken = {}   -- "raid2" -> the member

local FIELDS = { name = true, surname = true, you = true, rank = true, role = true, subgroup = true, level = true,
	class = true, zone = true, online = true, dead = true, raidRole = true, masterLooter = true }

local function yours()
	local name, surname = G.UnitName("player")
	return name, surname
end

function Mock.Group(members)
	if members ~= nil and type(members) ~= "table" then error("Mock.Group: a table of members, or nothing", 2) end
	local you
	for _, member in ipairs(members or {}) do
		for field in pairs(member) do
			if not FIELDS[field] then error("Mock.Group: no field '" .. lua.tostring(field) .. "' of a member", 2) end
		end
		if member.you then
			if you then error("Mock.Group: you are in it once", 2) end
			you = member
		elseif not (member.name and member.surname) then
			error("Mock.Group: a member is a player, with a name and a surname", 2)
		end
	end
	if members and not you then error("Mock.Group: one member is you (you = true)", 2) end

	for token in pairs(byToken) do
		if token ~= "player" then Mock.Name(token) end
		byToken[token] = nil
	end
	group = members
	local others = 0
	for i, member in ipairs(members or {}) do
		local name, surname = member.name, member.surname
		if member.you and not name then name, surname = yours() end
		member.name, member.surname = name, surname
		local token
		if members.raid then
			token = "raid" .. i
		elseif member.you then
			token = "player"
		else
			others = others + 1
			token = "party" .. others
		end
		byToken[token] = member
		if member.you then byToken.player = member end
		if token ~= "player" then Mock.Name(token, name, surname) end
	end
	Mock.Fire("GROUP_ROSTER_UPDATE")
end

local function inGroup(category)
	if category == nil or category == 1 then return group ~= nil end   -- J1: 1 is the group of your own, 2 of an instance
	if category == 2 then return group ~= nil and group.instance == true end
	error("IsInGroup: the category is 1 or 2", 3)
end
function G.IsInGroup(category) return inGroup(category) end
function G.IsInRaid(category) return inGroup(category) and group.raid == true end
function G.GetNumGroupMembers(category) return inGroup(category) and #group or 0 end

-- J1: the others of your own five.
function G.GetNumSubgroupMembers()
	if not group then return 0 end
	if not group.raid then return #group - 1 end
	local mine, others = nil, 0
	for i, member in ipairs(group) do
		if member.you then mine = member.subgroup or ceil(i / 5) end
	end
	for i, member in ipairs(group) do
		if not member.you and (member.subgroup or ceil(i / 5)) == mine then others = others + 1 end
	end
	return others
end

function G.UnitInRaid(token)
	if not (group and group.raid) then return nil end
	for i, member in ipairs(group) do
		if member == byToken[token] then return i end
	end
	return nil
end
function G.UnitIsGroupLeader(token)
	local member = byToken[token]
	return member ~= nil and member.rank == 2
end
function G.UnitIsGroupAssistant(token)
	local member = byToken[token]
	return member ~= nil and member.rank == 1
end
function G.UnitGroupRolesAssigned(token)
	local member = byToken[token]
	return member and member.role or "NONE"
end

-- J2: name, rank, subgroup, level, class, file of the class, zone, online, dead, role, master looter, role in a fight.
function G.GetRaidRosterInfo(index)
	local member = group and group[index]
	if not member then return end
	local class = member.class or {}
	return member.surname ~= "" and member.name .. " " .. member.surname or member.name, member.rank or 0, member.subgroup or ceil(index / 5), member.level, class[1],
		class[2], member.zone, member.online ~= false, member.dead == true, member.raidRole, member.masterLooter == true,
		member.role or "NONE"
end

-- J3: the instance.
local INSTANCE = { name = true, type = true, difficultyID = true, difficultyName = true, maxPlayers = true, instanceID = true }
function Mock.Instance(fields)
	if fields ~= nil then
		for field in pairs(fields) do
			if not INSTANCE[field] then error("Mock.Instance: no field '" .. lua.tostring(field) .. "'", 2) end
		end
		if not (fields.name and fields.type) then error("Mock.Instance: a name and a type (party, raid, pvp, arena)", 2) end
	end
	instance = fields
end
function G.IsInInstance()
	if instance then return true, instance.type end
	return false, "none"
end
function G.GetInstanceInfo()
	if not instance then return "Mock World", "none", 0, "", 0, 0, false, 0, 0 end   -- J4: outside, a world of the mock
	return instance.name, instance.type, instance.difficultyID or 0, instance.difficultyName or "", instance.maxPlayers or 0,
		0, false, instance.instanceID or 0, group and #group or 1
end
