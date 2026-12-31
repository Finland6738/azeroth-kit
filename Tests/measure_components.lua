-- For measure_components.py, not a test: what 1,000 of each component cost. Each line of the result is the reason of a skip.
local MANY = 1000
local WORDS = { text = "Ready", long = "The quick brown fox jumps over the lazy dog" }

local function load()
	local saved = {}
	local ns = { KitSettings = { name = "Example Addon", prefix = "ExampleMeasure", path = "Interface\\AddOns\\ExampleAddon\\",
		get = function(key) return saved[key] end, set = function(key, value) saved[key] = value end, watch = function() end, text = function() end } }
	Mock.LoadList("Kit.xml", "ExampleAddon", ns)
	for _, path in ipairs(Mock.List("UI")) do
		local folder, name = path:match("^UI/([^/]+)/([^/]+)%.xml$")
		if folder and folder == name then Mock.LoadFamily(path, "ExampleAddon", ns) end
	end
	Mock.Load("Gallery/AzerothKitGallery/Cases.lua", "ExampleAddon", ns)
	return ns
end

-- The milliseconds, and the KB that stay, of doing `fn` MANY times, or `count` times and said as for MANY.
local function cost(fn, count)
	count = count or MANY
	collectgarbage()
	collectgarbage()
	local start, before = clock()
	for i = 1, count do fn(i) end
	local stop = clock()
	collectgarbage()
	collectgarbage()
	local _, after = clock()
	return (stop - start) * 1000 * MANY / count, (after - before) * MANY / count
end

local ns = load()
describe("cost", function()
	it("bare", function()
		local ns, all = load(), {}
		local class = ns.Kit.Class.New("Nothing", { Set = function() end, Get = function() end, Release = function() end })
		local frame, kb = cost(function(i) all[i] = CreateFrame("Frame", nil, UIParent) end)
		local put, more = cost(function(i) ns.Kit.Class.Put(all[i], class) end)
		skip(("%.1f %.1f 0 0 %.1f %.1f"):format(frame, kb, put, more))
	end)
	-- a row of chips costs by its choices: one of 20, made a tenth as often
	it("ChipGroup, 20 choices", function()
		local ns, all, choices = load(), {}, {}
		for i = 1, 20 do choices[i] = { id = i, text = WORDS.text .. " " .. i } end
		local function make(i) all[i] = ns.Kit.Widgets.ChipGroup(UIParent, { choices = choices, value = 1, width = 300 }) end
		local some = MANY / 10
		local first, kb = cost(make, some)
		local theme = cost(function(i) if i == 1 then ns.Kit.Settings.Set("theme", "aurora") end end, some)
		local release = cost(function(i) all[i]:Release() end, some)
		local again, more = cost(make, some)
		skip(("%.1f %.1f %.1f %.1f %.1f %.1f"):format(first, kb, again, more, release, theme))
	end)
	-- the marks along the health of one StatusBar, as a mean of MARKED bars
	for _, way in ipairs({ { "can be read" }, { "is hidden", true }, { "is hidden, large", true, true } }) do
		it("marks: " .. way[1], function()
			local MARKED = 20
			local ns, all = load(), {}
			local function greatest(value) return way[2] and Mock.Secret(value) or value end
			local function each(fn) return (cost(function(i)
				fn(i)
				-- the frame that makes and fills this one, alone
				if all[i].kit.marks and all[i].kit.marks.job then Mock.NextFrame() end
			end, MARKED)) / MANY end
			for i = 1, MARKED do all[i] = ns.Kit.Widgets.StatusBar(UIParent, { max = greatest(9096), width = 200, large = way[3] }) end
			local value = each(function(i) all[i]:Set("value", i) end)
			collectgarbage()
			collectgarbage()
			local _, before = clock()
			local made = each(function(i) all[i]:Set("marks", true) end)
			local _, after = clock()
			local again = each(function(i)
				all[i]:Release()
				all[i] = ns.Kit.Widgets.StatusBar(UIParent, { max = greatest(9096), width = 200, large = way[3], marks = true })
			end)
			local most = each(function(i) all[i]:Set("max", greatest(4200)) end)
			local alone = each(function(i) all[i]:Set("value", 100 + i) end)
			local bars, frames, textures = 0, 0, 0
			local function count(frame)
				if frame:GetObjectType() == "StatusBar" then bars = bars + 1 else frames = frames + 1 end
				for _, region in ipairs({ frame:GetRegions() }) do
					-- not the fill of each StatusBar
					if region:GetObjectType() == "Texture" and frame:GetObjectType() ~= "StatusBar" then textures = textures + 1 end
				end
				for _, child in ipairs({ frame:GetChildren() }) do count(child) end
			end
			count(all[1].kit.marks.frame)
			skip(("%d %d %d %.3f %.1f %.3f %.3f %.3f %.3f"):format(bars, frames, textures, made, (after - before) / MARKED, again, most, alone, value))
		end)
	end
	-- what a shield covers of a health, everything hidden, on SHIELDED bars together
	it("absorb: is hidden", function()
		local SHIELDED = 40
		local ns, all, hide = load(), {}, Mock.Secret
		local function each(fn) return (cost(fn, SHIELDED)) * SHIELDED / MANY end
		for i = 1, SHIELDED do all[i] = ns.Kit.Widgets.StatusBar(UIParent, { value = hide(3000), max = hide(4500), width = 200 }) end
		local alone = each(function(i) all[i]:Set("value", hide(2000 + i)) end)
		collectgarbage()
		collectgarbage()
		local _, before = clock()
		local made = each(function(i) all[i]:Set("absorb", hide(500)) end)
		local _, after = clock()
		local another = each(function(i) all[i]:Set("absorb", hide(600 + i)) end)
		local value = each(function(i) all[i]:Set("value", hide(1000 + i)) end)
		skip(("%d %.3f %.1f %.3f %.3f %.3f"):format(SHIELDED, made, after - before, another, value, alone))
	end)
	-- a group on the screen: made one place for each frame of the game, then what its changes cost
	for _, people in ipairs({ 5, 40 }) do
		it("group: " .. people, function()
			Mock.Use("units", "group", "spells", "secure")
			local ns, members = load(), { raid = people > 5 or nil }
			local token = people > 5 and "raid" or "party"
			local function timed(fn)
				local start = clock()
				fn()
				return (clock() - start) * 1000
			end
			local function person(unit, i)
				Mock.Unit(unit, { name = "Fern" .. i, surname = "Oak", guid = "Player-" .. i, level = 60, classification = "normal", health = 60,
					healthMax = 100, absorb = 5, reaction = 6, class = { "Mage", "MAGE", 8 }, range = { true, true } })
				Mock.Auras(unit, { { name = "x", spellId = 1, icon = 1, isHarmful = true, dispelName = "Magic" },
					{ name = "x", spellId = 11, icon = 11, sourceUnit = "player", duration = 10 } })
			end
			person("player", 1)
			for i = 1, people do
				members[i] = { name = "Fern" .. i, surname = "Oak", you = i == 1 or nil }
				if people > 5 or i > 1 then person(token .. (people > 5 and i or i - 1), i) end
			end
			Mock.Group(members)
			Mock.NextFrame()
			collectgarbage()
			collectgarbage()
			local _, before = clock()
			local bare = timed(function() ns.Kit.UnitSet.Set("group", { on = true, heals = { 11 } }) end)
			local all, longest, frames = 0, 0, 0
			while ns.Kit.UnitSet.Waits() do
				local one = timed(Mock.NextFrame)
				all, longest, frames = all + one, math.max(longest, one), frames + 1
			end
			collectgarbage()
			collectgarbage()
			local _, after = clock()
			local made = 0
			local function count(frame)
				made = made + 1
				-- what is in a button of the client's effects is asked only out of a fight, as here
				for _, child in ipairs({ frame:GetChildren() }) do count(child) end
			end
			local _, item = ns.Kit.UnitSet.Get("group")
			count(item.place.holder)
			local roster = timed(function()
				Mock.Fire("GROUP_ROSTER_UPDATE")
				Mock.NextFrame()
			end)
			local TIMES = 100
			-- without what the mock client takes to look for who hears an event
			local nobody = timed(function() for _ = 1, TIMES do Mock.Fire("UNIT_HEALTH", "nobody") end end) / TIMES
			local health = timed(function() for _ = 1, TIMES do Mock.Fire("UNIT_HEALTH", token .. 2) end end) / TIMES - nobody
			local target = timed(function() Mock.Fire("PLAYER_TARGET_CHANGED") end)
			skip(("%d %d %.1f %.1f %.1f %d %.0f %.1f %.2f %.2f"):format(#item.group.seats, made, bare, all, longest, frames, after - before, roster, health,
				target))
		end)
	end
	for _, name in ipairs(ns.Kit.Registry.Names()) do
		it(name, function()
			local ns, all = load(), {}
			local case = ns.Cases.Of(ns.Kit.Registry.Get(name), WORDS)[1]
			local function make(i)
				all[i] = ns.Cases.Make(ns.Kit.Registry.Get(name), case, UIParent, WORDS)
			end
			local first, kb = cost(make)
			local theme = cost(function(i) if i == 1 then ns.Kit.Settings.Set("theme", "aurora") end end)
			-- a short message that had to wait for room, or has gone by itself, is released already
			local release = cost(function(i) if not all[i].kit.released then all[i]:Release() end end)
			local again, more = cost(make)
			skip(("%.1f %.1f %.1f %.1f %.1f %.1f"):format(first, kb, again, more, release, theme))
		end)
	end
end)
