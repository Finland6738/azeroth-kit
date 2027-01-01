-- Taking a domain: Mock/client.lua, domains.lua and tests.lua. "D1" is the fact of docs/client-facts.md.
local domains = {}
for name in pairs(Mock.domains) do domains[#domains + 1] = name end
table.sort(domains)

-- Every name of the client, also those in its C_ tables and in Enum, as full paths.
local function paths()
	local out = {}
	for name, value in pairs(_G) do
		if type(value) == "table" and (name:find("^C_") or name == "Enum") then
			for member in pairs(value) do out[name .. "." .. member] = true end
		else
			out[name] = true
		end
	end
	return out
end

local function listed(name)
	local out = {}
	for path in Mock.domains[name].names:gmatch("%S+") do out[#out + 1] = path end
	table.sort(out)
	return out
end

describe("taking a domain", function()
	for _, name in ipairs(domains) do
		it("D1 " .. name .. " comes alone, with the names of its list and no other", function()
			local before = paths()
			Mock.Use(name)
			local added = {}
			for path in pairs(paths()) do
				if not before[path] then added[#added + 1] = path end
			end
			table.sort(added)
			deepEq(added, listed(name))
			for event in (Mock.domains[name].events or ""):gmatch("%S+") do CreateFrame("Frame"):RegisterEvent(event) end
		end)
	end

	it("D1 a name of a domain that was not taken says which to take", function()
		for _, name in ipairs(domains) do
			for _, path in ipairs(listed(name)) do
				local holder = path:match("^([^%.]+)")
				if rawget(_G, holder) == nil then
					local err = raises(function() return Mock.env[holder] end, 'Mock%.Use%("')
					contains(err, '"' .. name .. '"')
				elseif holder ~= path then
					local member = path:match("%.(.+)$")
					contains(raises(function() return Mock.env[holder][member] end, 'Mock%.Use%("'), '"' .. name .. '"')
				end
			end
		end
	end)

	it("D1 a table that two domains fill names the one that was not taken", function()
		Mock.Use("units")
		notNil(C_Secrets.ShouldUnitIdentityBeSecret)
		contains(raises(function() return C_Secrets.ShouldAurasBeSecret end), 'Mock.Use("spells")')
		Mock.Use("spells")
		falsy(C_Secrets.ShouldAurasBeSecret())
		notNil(C_Secrets.ShouldUnitIdentityBeSecret)
	end)

	it("D1 Enum is there without a domain, and says what it has only a part of", function()
		eq(Enum.UITextureSliceMode.Stretched, 0)
		contains(raises(function() return Enum.FontAlphabet end), "only a part of it")
		Mock.Use("chat")
		eq(Enum.UITextureSliceMode.Tiled, 1)
		contains(raises(function() return C_Secrets end), 'Mock.Use("restrictions" or "spells" or "units")')
	end)

	it("D1 a domain is taken once for a client, and keeps what was done with it", function()
		Mock.Use("chat", "chat")
		Mock.said[1] = "kept"
		Mock.Use("chat")
		eq(Mock.said[1], "kept")
		raises(function() Mock.Use("chats") end, "no domain 'chats'")
	end)
end)

describe("a domain taken by a group of tests", function()
	Mock.Use("guild")
	before_boot(function() eq(IsInGuild(), false) end)   -- a domain is there before any before_boot
	it("D1 is there for each of its tests, each on a new client", function()
		Mock.Guild({ name = "Aaaa", ranks = { "Leader" } })
		truthy(IsInGuild())
	end)
	it("D1 gives each its data empty", function() falsy(IsInGuild()) end)
	describe("and the groups inside it", function()
		Mock.Use("group")
		it("D1 has both", function() falsy(IsInGroup() or IsInGuild()) end)
	end)
	it("D1 has not what a group inside took", function() raises(function() return IsInGroup end, 'Mock%.Use%("group"%)') end)
end)

it("D1 has not what a group before took", function() raises(function() return IsInGuild end, 'Mock%.Use%("guild"%)') end)

Mock.Use("items")
it("D1 is for every test written after it", function() eq(GetNumLootItems(), 0) end)
