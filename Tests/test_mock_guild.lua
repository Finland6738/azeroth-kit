-- The domain "guild": Mock/domains/guild.lua. "M1" and the others are the facts of docs/client-facts.md.
Mock.Use("guild")

local function guild(more)
	local fields = { name = "Aaaa Guild", ranks = { "Leader", "Officer", "Member" }, rank = 1, members = {
		{ name = "Bbbb", surname = "Cccc", rank = 0, level = 60, class = { "Mage", "MAGE" }, zone = "Somewhere", note = "n",
			officerNote = "o", guid = "Player-1-0000000B" },
		{ name = "Dddd", surname = "Eeee", online = false },
	} }
	for key, value in pairs(more or {}) do fields[key] = value end
	Mock.Guild(fields)
end

local function events()
	local out = {}
	local frame = CreateFrame("Frame")
	frame:RegisterEvent("GUILD_ROSTER_UPDATE")
	frame:RegisterEvent("PLAYER_GUILD_UPDATE")
	frame:SetScript("OnEvent", function(_, event) out[#out + 1] = event end)
	return out
end

it("M1 after a login you are in a guild that is not there yet", function()
	local got = events()
	guild({ loading = true })
	truthy(IsInGuild())
	eq(select("#", GetGuildInfo("player")), 0)
	eq(GetNumGuildMembers(), 0)
	isNil(C_Club.GetGuildClubId())
	deepEq(got, { "PLAYER_GUILD_UPDATE" })
	guild()
	deepEq(got, { "PLAYER_GUILD_UPDATE", "PLAYER_GUILD_UPDATE", "GUILD_ROSTER_UPDATE" })
	eq((GetGuildInfo("player")), "Aaaa Guild")
	Mock.Guild()
	falsy(IsInGuild())
	eq(select("#", GetGuildInfo("player")), 0)
end)

it("M2 gives the guild of a unit: its name, the name and the number of the rank, and no realm", function()
	guild()
	deepEq({ GetGuildInfo("player") }, { "Aaaa Guild", "Officer", 1 })
	eq(select("#", GetGuildInfo("player")), 4)
	Mock.Name("target", "Bbbb", "Cccc")
	deepEq({ GetGuildInfo("target") }, { "Aaaa Guild", "Leader", 0 })
	Mock.Name("target", "Ffff", "Gggg")
	eq(select("#", GetGuildInfo("target")), 0)
	truthy(UnitIsInMyGuild("player"))
	falsy(UnitIsInMyGuild("target"))
	Mock.Name("target", "Dddd", "Eeee")
	truthy(UnitIsInMyGuild("target"))
	truthy(UnitIsInMyGuild("Dddd Eeee"))
	Mock.Guild({ name = "x", ranks = { "y" }, members = { { you = true, rank = 0 }, { name = "Hhhh" } } })
	Mock.Name("target", "Hhhh", "")   -- an empty surname is none
	truthy(UnitIsInMyGuild("target"))
end)

it("M3 gives the roster, ranks counted from 0 and their names from 1; you are in it", function()
	guild()
	deepEq({ GetNumGuildMembers() }, { 3, 2, 2 })
	eq((GetGuildRosterInfo(1)), "Tester Example")
	deepEq({ GetGuildRosterInfo(2) }, { "Bbbb Cccc", "Leader", 0, 60, "Mage", "Somewhere", "n", "o", true, 0, "MAGE", 0, 0,
		false, false, 0, "Player-1-0000000B" })
	local name, rankName, rank = GetGuildRosterInfo(3)
	eq(rankName, "Member")
	eq(rank, 2)
	eq(select("#", GetGuildRosterInfo(4)), 0)
	eq(GuildControlGetNumRanks(), 3)
	eq(GuildControlGetRankName(1), "Leader")
end)

it("M4 a name of the roster is the name and the surname", function()
	guild()
	eq((GetGuildRosterInfo(2)), "Bbbb Cccc")
end)

it("M5 the club of the guild has its name, and its id is nothing without a guild", function()
	isNil(C_Club.GetGuildClubId())
	guild()
	local id = C_Club.GetGuildClubId()
	eq(C_Club.GetClubInfo(id).name, "Aaaa Guild")
	eq(C_Club.GetClubInfo(id).clubId, id)
	isNil(C_Club.GetClubInfo("other"))
end)

it("M6 the roster comes after it was asked for", function()
	guild()
	local got = events()
	C_GuildInfo.GuildRoster()
	eq(#got, 0)
	Mock.NextFrame()
	deepEq(got, { "GUILD_ROSTER_UPDATE" })
end)

it("M7 what you may do is what the test says, or what the leader may", function()
	falsy(IsGuildLeader() or C_GuildInfo.IsGuildOfficer())
	guild()
	falsy(IsGuildLeader() or C_GuildInfo.IsGuildOfficer() or C_GuildInfo.CanEditOfficerNote())
	guild({ officer = true, officerNote = true, flags = { [2] = { true, false } } })
	truthy(C_GuildInfo.IsGuildOfficer() and C_GuildInfo.CanEditOfficerNote())
	deepEq(C_GuildInfo.GuildControlGetRankFlags(2), { true, false })
	raises(function() C_GuildInfo.GuildControlGetRankFlags(1) end, "were not given")
	guild({ rank = 0 })
	truthy(IsGuildLeader() and C_GuildInfo.IsGuildOfficer() and C_GuildInfo.CanEditOfficerNote())
	raises(function() Mock.Guild({ name = "x" }) end, "the names of the ranks")
	raises(function() guild({ nmae = 1 }) end, "no field 'nmae'")
	raises(function() Mock.Guild({ name = "x", ranks = { "y" }, members = { { nmae = 1 } } }) end, "no field 'nmae'")
	raises(function() Mock.Guild({ name = "x", ranks = { "y" }, members = { { surname = "z" } } }) end, "a member has a name")
end)
