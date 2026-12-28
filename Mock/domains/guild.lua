-- Domain "guild": your guild and its roster, also seen through C_Club. Facts M1 to M7 of docs/client-facts.md.
--
-- Gives the tests:
--   Mock.Guild{ name=, ranks = {"Guild Master", ...}, rank = 0 (yours; 0 is the leader), members = {...}, officer=,
--               officerNote=, flags = {[rankOrder] = {...}}, clubId=, loading = true }   Mock.Guild() leaves it. A member:
--               name, surname, rank, level, class = {localized, file}, zone, note, officerNote, online, guid, you.
--               You are the first of the roster when no member says `you = true`.
--   loading     IsInGuild is true and the guild is not there yet, as after a login
-- A change fires PLAYER_GUILD_UPDATE and, when the guild is there, GUILD_ROSTER_UPDATE.
local Mock, G, H = ...
local lua = H.lua
local type, error, ipairs, pairs = lua.type, lua.error, lua.ipairs, lua.pairs

local guild, roster

local FIELDS = { name = true, ranks = true, rank = true, members = true, officer = true, officerNote = true, flags = true,
	clubId = true, loading = true }
local MEMBER = { name = true, surname = true, rank = true, level = true, class = true, zone = true, note = true,
	officerNote = true, online = true, guid = true, you = true }

local function full(name, surname) return surname and surname ~= "" and name .. " " .. surname or name end

function Mock.Guild(fields)
	if fields == nil then
		guild, roster = nil, nil
		Mock.Fire("PLAYER_GUILD_UPDATE", "player")
		return
	end
	for field in pairs(fields) do
		if not FIELDS[field] then error("Mock.Guild: no field '" .. lua.tostring(field) .. "'", 2) end
	end
	if not (fields.name and fields.ranks) then error("Mock.Guild: a name and the names of the ranks", 2) end
	guild, roster = fields, {}
	local you
	for _, member in ipairs(fields.members or {}) do
		for field in pairs(member) do
			if not MEMBER[field] then error("Mock.Guild: no field '" .. lua.tostring(field) .. "' of a member", 2) end
		end
		if member.you then you = member elseif not member.name then error("Mock.Guild: a member has a name", 2) end
		roster[#roster + 1] = member
	end
	if not you then
		you = { you = true }
		lua.table.insert(roster, 1, you)
	end
	if not you.name then you.name, you.surname = G.UnitName("player") end
	you.rank = you.rank or fields.rank or 0
	Mock.Fire("PLAYER_GUILD_UPDATE", "player")
	if not guild.loading then Mock.Fire("GUILD_ROSTER_UPDATE", false) end
end

local function here() return guild ~= nil and not guild.loading end
local function yourRank() return guild and (guild.rank or 0) end

function G.IsInGuild() return guild ~= nil end
function G.IsGuildLeader() return yourRank() == 0 end

-- M2: the name, the name of the rank, the rank (0 is the leader), and no realm.
function G.GetGuildInfo(unit)
	if not here() then return end
	local name = full(G.UnitName(unit))
	for _, member in ipairs(roster) do
		if (unit == "player" and member.you) or (name and name == full(member.name, member.surname)) then
			local rank = member.rank or #guild.ranks - 1
			return guild.name, guild.ranks[rank + 1], rank, nil
		end
	end
end

function G.GetNumGuildMembers()
	if not here() then return 0, 0, 0 end
	local online = 0
	for _, member in ipairs(roster) do
		if member.online ~= false then online = online + 1 end
	end
	return #roster, online, online
end

-- M3: name, rank, rank index, level, class, zone, note, officer's note, online, status, file of the class, achievement points
-- and rank, mobile, two more the mock does not have, guid.
function G.GetGuildRosterInfo(index)
	local member = here() and roster[index]
	if not member then return end
	local rank, class = member.rank or #guild.ranks - 1, member.class or {}
	return full(member.name, member.surname), guild.ranks[rank + 1], rank, member.level, class[1], member.zone,
		member.note or "", member.officerNote or "", member.online ~= false, 0, class[2], 0, 0, false, false, 0, member.guid
end

function G.GuildControlGetNumRanks() return here() and #guild.ranks or 0 end
function G.GuildControlGetRankName(index) if here() then return guild.ranks[index] end end

function G.UnitIsInMyGuild(unit)
	if not here() then return false end
	if unit == "player" then return true end
	local name = full(G.UnitName(unit)) or unit
	for _, member in ipairs(roster) do
		if name == full(member.name, member.surname) then return true end
	end
	return false
end

-- M4: what an officer may do is not said by the rank: a test gives it, and the leader may.
local function may(field)
	if not guild then return false end
	if guild[field] ~= nil then return guild[field] end
	return yourRank() == 0
end
Mock.Into("C_GuildInfo", {
	IsGuildOfficer = function() return may("officer") end,
	CanEditOfficerNote = function() return may("officerNote") end,
	GuildControlGetRankFlags = function(order)
		local flags = guild and guild.flags and guild.flags[order]
		if not flags then error("C_GuildInfo.GuildControlGetRankFlags: the flags of this rank were not given (Mock.Guild)", 2) end
		return flags
	end,
	-- M5: the roster is asked to the server; it says so later.
	GuildRoster = function()
		if here() then G.C_Timer.After(0, function() Mock.Fire("GUILD_ROSTER_UPDATE", false) end) end
	end,
})

local function clubId() if here() then return guild.clubId or "1" end end
Mock.Into("C_Club", {
	GetGuildClubId = clubId,
	GetClubInfo = function(id)
		if id ~= nil and id == clubId() then return { clubId = id, name = guild.name } end
		return nil
	end,
})
