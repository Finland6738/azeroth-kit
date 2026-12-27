-- The look in the gallery (K2.7), on the mock client: the window and its pages in every theme and palette, shown, hidden and used in a
-- fight, what each page shows against the data of the kit, Escape and the keyboard, and the walk with its report.

local ADDON = "AzerothKitGallery"
local ns, Kit

local function game()
	_G.SlashCmdList = {}
	_G.GetLocale = function() return "enUS" end
	_G.GetBuildInfo = function() return "1.60.1", "71619", "Dec 1 2026", 16001 end
	_G.UnitName = function() return "Zzzname Qqqsurname" end
	_G.GetRealmName = function() return "Wwwrealm Vvv" end
	_G.GetGuildInfo = function() return "Uuuguild" end
	Mock.MayAsk("AzerothKitGalleryDB")
end

local function load()
	game()
	ns = {}
	for line in Mock.Read(ADDON .. "/" .. ADDON .. ".toc"):gmatch("[^\r\n]+") do
		line = line:gsub("\\", "/")
		if line:find("%.lua$") then
			Mock.Load(ADDON .. "/" .. line, ADDON, ns)
		elseif line:find("%.xml$") then
			local folder = ADDON .. "/" .. line:match("^(.*/)")
			for file in Mock.Read(ADDON .. "/" .. line):gmatch('<Script file="([^"]+)"') do
				Mock.Load(folder .. file:gsub("\\", "/"), ADDON, ns)
			end
		end
	end
	Mock.Fire("PLAYER_LOGIN")
	Kit = ns.Kit
end

local function command(text) SlashCmdList.AZEROTHKITGALLERY(text) end
local function window() return AzerothKitGalleryLook end
local function walkPanel() return AzerothKitGalleryWalk end

-- Every theme with every palette.
local function looks(fn)
	for _, theme in ipairs(Kit.ThemeData.themes) do
		for _, palette in ipairs(Kit.ThemeData.palettes) do
			Kit.Settings.Set("theme", theme.id)
			Kit.Settings.Set("palette", palette)
			fn(theme.id, palette)
		end
	end
end

-- Every text of a frame and of what is in it.
local function texts(frame, out)
	out = out or {}
	for _, region in ipairs({ frame:GetRegions() }) do
		if region.GetText and region:GetText() then out[region:GetText()] = true end
	end
	for _, child in ipairs({ frame:GetChildren() }) do texts(child, out) end
	return out
end

local function painted(texture, token)
	local r, g, b = Kit.Theme.Colour(token)
	local have = Mock.Look(texture).vertexColor
	near(have[1], r, 0.001, token)
	near(have[2], g, 0.001, token)
	near(have[3], b, 0.001, token)
end

describe("the window of the look", function()
	before_boot(function() load() end)

	it("has a page for each part, and each is built, drawn in every theme and palette, hidden and shown again", function()
		deepEq(ns.Look.order, { "colours", "texts", "icons", "shapes", "bars", "motion", "keys" })
		for _, id in ipairs(ns.Look.order) do
			command("look " .. id)
			truthy(window():IsShown(), id)
			eq(ns.Look.current, id)
			looks(function()
				painted(window().back, "surface-1")
				truthy(ns.Look.pages[id].content:GetHeight() > 0, id)
			end)
			window():Hide()
			command("look " .. id)
			truthy(window():IsShown(), id)
			truthy(ns.Look.pages[id].scroll:IsVisible(), id)
		end
		eq(#Mock.errors, 0)
		eq(#Kit.Report, 0)
	end)

	it("changes theme, palette, contrast, size of the text and animations with its own buttons", function()
		command("look")
		local by = {}
		for _, chip in ipairs(window().chips) do by[chip.key .. " " .. tostring(chip.value)] = chip.button end
		Mock.Click(by["theme aurora"])
		Mock.Click(by["palette red-green"])
		Mock.Click(by["textSize 130"])
		for _, toggle in ipairs(window().toggles) do Mock.Click(toggle.button) end
		eq(Kit.Theme.Now("theme"), "aurora")
		eq(Kit.Theme.Now("palette"), "red-green")
		eq(Kit.Theme.Now("textSize"), 130)
		eq(Kit.Theme.Now("highContrast"), true)
		eq(Kit.Theme.Now("animations"), false)
		painted(window().back, "surface-1")
		eq(AzerothKitGalleryDB.look.theme, "aurora")
	end)

	it("is used in a fight without an error or a blocked call", function()
		Mock.EnterCombat()
		for _, id in ipairs(ns.Look.order) do
			command("look " .. id)
			looks(function() end)
		end
		command("look motion")
		for _, sample in ipairs(ns.MotionSamples) do Mock.Click(sample.button) end
		Mock.Advance(2)
		command("look keys")
		ns.KeysSample.Open()
		Mock.Key("ESCAPE")
		Mock.NextFrame()
		window():Hide()
		Mock.LeaveCombat()
		command("look bars")
		eq(#Mock.errors, 0)
		eq(#Mock.blocked, 0)
	end)

	it("says it when there is no such page, and closes when a check runs", function()
		command("look nothing")
		contains(table.concat(Mock.output, "\n"), "no page of this name")
		command("look")
		command("line 41")
		falsy(window():IsShown())
	end)
end)

describe("what the pages show", function()
	before_boot(function() load() end)

	it("every token of every group, with its ground", function()
		command("look colours")
		local seen = texts(ns.Look.pages.colours.content)
		for _, group in ipairs(Kit.ThemeData.groups) do
			truthy(seen[group.id], group.id)
			for _, token in ipairs(group.tokens) do truthy(seen[token], token) end
		end
		notNil(ns.Contrast, "the rules were read before the engine let them go")
		truthy(#ns.Grounds("text-1") >= 5)
		eq(ns.Grounds("on-accent")[1][1], "accent")
	end)

	it("every style of text and every alphabet", function()
		local listed = {}
		for _, kind in ipairs(ns.TextKinds) do
			notNil(Kit.ThemeData.type[kind], kind)
			listed[kind] = true
		end
		for kind in pairs(Kit.ThemeData.type) do truthy(listed[kind], kind .. " is not on the page") end
		for script in pairs(Kit.MediaData.alphabets) do contains(ns.Alphabets, script) end
		command("look texts")
		local seen = texts(ns.Look.pages.texts.content)
		for _, script in ipairs(ns.Alphabets) do truthy(seen[ns.L["SCRIPT_" .. script]], script) end
	end)

	it("every icon of the atlas", function()
		command("look icons")
		local n = 0
		for _ in pairs(Kit.IconData.places) do n = n + 1 end
		eq(select("#", ns.Look.pages.icons.content:GetChildren()), n)
	end)

	it("every relation, sign and control on the bars", function()
		local signs = Kit.ThemeData.healthSigns
		local seen = { tone = {}, who = {}, above = {}, shape = {}, loss = {}, mark = {} }
		for _, one in ipairs(ns.BarCases()) do
			local case = one[2]
			notNil(rawget(ns.L, one[1]), one[1])
			seen.tone[case.tone] = true
			for _, key in ipairs({ "who", "above", "shape", "loss" }) do
				if case[key] then seen[key][case[key]] = true end
			end
			for _, mark in ipairs(case.marks or {}) do seen.mark[mark[1] .. " " .. mark[2]] = true end
		end
		for _, tone in ipairs({ "self", "ally", "hostile", "neutral", "tapped", "unknown" }) do truthy(seen.tone[tone], tone) end
		for _, key in ipairs({ "who", "above", "shape", "loss" }) do
			for name in pairs(signs[key]) do truthy(seen[key][name], key .. " " .. name) end
		end
		for kind, ways in pairs(signs.mark) do
			for way in pairs(ways) do truthy(seen.mark[kind .. " " .. way], kind .. " " .. way) end
		end
	end)

	it("the scale of the marks and what a long one is worth, as the rules say", function()
		for _, one in ipairs({ { 3000, 200, 1000 }, { 10000, 200, 1000 }, { 10001, 2000, 10000 }, { 100000, 2000, 10000 },
			{ 450000, 20000, 100000 }, { 4000000, 200000, 1000000 } }) do
			local short, long = ns.Bar.Scale(one[1])
			eq(short, one[2], one[1])
			eq(long, one[3], one[1])
		end
		eq(ns.Bar.Worth(10000), "10k")
		eq(ns.Bar.Worth(100000), "100k")
		eq(ns.Bar.Worth(1000000), "1M")
	end)

	it("a bar with two more points of thickness in high contrast", function()
		command("look bars")
		local parent = CreateFrame("Frame", nil, UIParent)
		local bar = ns.Bar.New(parent)
		local case = { tone = "hostile", level = "60", health = 0.5, greatest = 3000 }
		-- the third rectangle is the health, after the edge and the trough
		local function health()
			ns.Bar.Draw(bar, case, "md")
			return bar.pools.rect[3]:GetHeight()
		end
		eq(health(), 16)
		Kit.Settings.Set("highContrast", true)
		eq(health(), 18)
	end)
end)

local function press(key)
	local who = Mock.Key(key)
	Mock.NextFrame()
	return who
end

describe("Escape and the keyboard", function()
	before_boot(function() load() end)

	it("closes the dialog, the menu, the test window and the gallery, one for each press", function()
		command("look keys")
		ns.KeysSample.Open()
		local first = ns.KeysSample.Frames()
		Mock.Click(first.menu)
		local _, menu = ns.KeysSample.Frames()
		Mock.Click(menu.item)
		local _, _, dialog = ns.KeysSample.Frames()
		truthy(first:IsShown() and menu:IsShown() and dialog:IsShown())
		local one, two = dialog.boxes[1], dialog.boxes[2]
		truthy(one:HasFocus())
		press("TAB")
		truthy(two:HasFocus())
		press("ENTER")
		eq(ns.KeysSample.confirmed, 1)
		eq(press("ESCAPE"), "edit")
		falsy(two:HasFocus())
		press("ESCAPE")
		falsy(dialog:IsShown())
		truthy(menu:IsShown())
		press("ESCAPE")
		falsy(menu:IsShown())
		press("ESCAPE")
		falsy(first:IsShown())
		truthy(window():IsShown())
		press("ESCAPE")
		falsy(window():IsShown())
		deepEq(ns.KeysSample.closed, { "dialog", "menu", "window" })
		eq(press("ESCAPE"), "game")
	end)
end)

local ANSWERS = { "yes", "no", "skip" }

describe("the walk", function()
	before_boot(function() load() end)

	it("shows every theme with every palette, then the scale, Escape and a fight, and restores the look of before", function()
		Kit.Settings.Set("theme", "comet")
		Kit.Settings.Set("textSize", 115)
		command("walk")
		local stops = ns.Walk.Stops
		local looked, last = {}, {}
		for i, stop in ipairs(stops) do
			eq(ns.Walk.at, i)
			eq(Kit.Theme.Now("theme"), stop[2], "stop " .. i)
			eq(Kit.Theme.Now("palette"), stop[3], "stop " .. i)
			eq(Kit.Theme.Now("highContrast"), stop.contrast or false, "stop " .. i)
			eq(Kit.Theme.Now("textSize"), stop.text or 100, "stop " .. i)
			eq(ns.Look.current, stop[1], "stop " .. i)
			truthy(window():IsShown(), "stop " .. i)
			truthy(walkPanel():IsShown(), "stop " .. i)
			notNil(rawget(ns.L, "WALK_" .. stop.say), stop.say)
			looked[stop[2] .. " " .. stop[3]] = true
			last[stop.say] = i
			if stop.say == "SCALE" then
				Mock.SetScreen(1920, 1080, 0.9)
				contains(walkPanel().heard:GetText(), "the scale changed, now 0.90")
			elseif stop.say == "FIGHT" then
				Mock.EnterCombat()
				contains(walkPanel().heard:GetText(), "you are in a fight")
			end
			walkPanel().note:SetText(i == 2 and "Zzzname says so" or "")
			Mock.Click(walkPanel()[ANSWERS[(i - 1) % 3 + 1]])
		end
		Mock.LeaveCombat()
		for _, theme in ipairs(Kit.ThemeData.themes) do
			for _, palette in ipairs(Kit.ThemeData.palettes) do truthy(looked[theme.id .. " " .. palette], theme.id .. " " .. palette) end
		end
		truthy(last.SCALE < last.ESCAPE and last.ESCAPE < last.FIGHT)
		eq(last.FIGHT, #stops)
		eq(Kit.Theme.Now("theme"), "comet")
		eq(Kit.Theme.Now("textSize"), 115)
		falsy(walkPanel():IsShown())
		falsy(window():IsShown())

		local report = AzerothKitGalleryReport.edit:GetText()
		contains(report, "1. colours, nebula, standard: as on the page")
		contains(report, "2. texts, nebula, standard: not as on the page\n     note: <name> says so")
		contains(report, "3. icons, nebula, standard: skipped")
		contains(report, "16. texts, nebula, standard, high contrast, text 130: ")
		contains(report, "a change of the scale of the interface: heard, now 0.90")
		contains(report, "a fight during the walk: yes")
		for _, name in ipairs({ "Zzzname", "Qqqsurname", "Wwwrealm", "Vvv", "Uuuguild" }) do
			falsy(report:find(name, 1, true), name .. " is in the report")
		end
		eq(AzerothKitGalleryDB.report, report)
		eq(#Mock.errors, 0)
		eq(#Mock.blocked, 0)
	end)

	it("can go back, stop and begin at a stop", function()
		command("walk 18")
		eq(ns.Walk.at, 18)
		Mock.Click(walkPanel().back)
		eq(ns.Walk.at, 17)
		window():Hide()
		Mock.Click(walkPanel().again)
		truthy(window():IsShown())
		Mock.Click(walkPanel().stop)
		falsy(walkPanel():IsShown())
		eq(Kit.Theme.Now("theme"), "nebula")
		command("report")
		contains(AzerothKitGalleryReport.edit:GetText(), "18. keys, nebula, standard: not seen")
		command("walk 40")
		contains(table.concat(Mock.output, "\n"), "no stop of this number")
		command("walk")
		command("stop")
		falsy(walkPanel():IsShown())
	end)

	it("says in the report that nobody walked", function()
		command("report")
		contains(AzerothKitGalleryReport.edit:GetText(), "the look: not walked (/kitg walk)")
	end)
end)

-- --- the bars over the real units --------------------------------------------------------------------------------------------------

-- The units and the nameplates of a made-up game. Health and resource are secret, as the client keeps them (V3 of client-facts.md):
-- the greatest health of a creature too, the one of a player not.
local units, plates

local function unitsOfTheGame()
	Mock.KnowEvent("NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED", "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_POWER_UPDATE",
		"UNIT_MAXPOWER", "UNIT_DISPLAYPOWER", "UNIT_FACTION", "UNIT_FLAGS", "UNIT_CLASSIFICATION_CHANGED", "UNIT_LEVEL",
		"UNIT_NAME_UPDATE", "PLAYER_FLAGS_CHANGED")
	units = {
		player = { name = "Zzzname", level = 60, class = "normal", player = true, reaction = 8, greatest = 3400, resource = "MANA" },
		nameplate1 = { name = "Wolf", level = 12, class = "normal", reaction = 4, greatest = Mock.Secret(300) },
		nameplate2 = { name = "Brute", level = 14, class = "elite", reaction = 2, threat = 3, greatest = Mock.Secret(90000),
			resource = "RAGE" },
	}
	plates = {}
	local function of(key)
		return function(unit) if units[unit] then return units[unit][key] end end
	end
	_G.UnitExists = function(unit) return units[unit] ~= nil end
	_G.UnitLevel, _G.UnitClassification, _G.UnitName = of("level"), of("class"), of("name")
	_G.UnitIsPlayer = function(unit) return units[unit] and units[unit].player or false end
	_G.UnitReaction, _G.UnitIsTapDenied = of("reaction"), of("tapped")
	_G.UnitIsUnit = function(a, b) return a == b end
	_G.UnitAffectingCombat = of("fighting")
	_G.UnitThreatSituation = function(who, unit) if who == "player" and units[unit] then return units[unit].threat end end
	_G.UnitHealthMax = of("greatest")
	_G.UnitHealth = function() return Mock.Secret(123) end
	_G.UnitPowerMax = function(unit) return units[unit] and (units[unit].resource and Mock.Secret(100) or 0) end
	_G.UnitPower = function() return Mock.Secret(40) end
	_G.UnitPowerType = function(unit) return 0, units[unit].resource end
	_G.UnitIsPVP, _G.UnitIsPVPFreeForAll = of("pvp"), of("ffa")
	_G.C_NamePlate = { GetNamePlateForUnit = function(unit) return plates[unit] end }
end

-- The nameplate of the game for a unit, with its own frame inside, and the event that says it is there.
local function plateFor(unit)
	local plate = CreateFrame("Frame", nil, UIParent)
	plate:SetSize(110, 45)
	plate:SetPoint("CENTER")
	plate.UnitFrame = CreateFrame("Frame", nil, plate)
	plates[unit] = plate
	Mock.Fire("NAME_PLATE_UNIT_ADDED", unit)
	return plate
end

-- The bar of the gallery on a plate.
local function barOn(plate)
	for _, child in ipairs({ plate:GetChildren() }) do
		if child.health then return child end
	end
end

describe("the bars over the real units", function()
	before_boot(function()
		load()
		unitsOfTheGame()   -- after load: its names take the place of those of game()
	end)

	it("opens the page of the bars with its own command, with you and no target", function()
		command("plates")
		eq(ns.Look.current, "bars")
		truthy(texts(window())["Your target: none now"])
		truthy(texts(window())["You"])
		truthy(texts(window())["Zzzname"])
		deepEq(Mock.errors, {})
	end)

	it("is off at the start, hangs a bar on each plate and puts the game's bar back whole", function()
		local first = plateFor("nameplate1")
		isNil(barOn(first))
		eq(first.UnitFrame:GetAlpha(), 1)

		command("plates on")
		local second = plateFor("nameplate2")
		eq(ns.Plates.Count(), 2)
		for _, plate in ipairs({ first, second }) do
			truthy(barOn(plate):IsShown())
			eq(plate.UnitFrame:GetAlpha(), 0)
			truthy(plate:IsShown())
		end
		-- what the game hides reaches the bar as it is
		truthy(issecretvalue(barOn(first).health:GetValue()))
		truthy(issecretvalue(barOn(second).power:GetValue()))
		truthy(barOn(second).power:IsShown())
		falsy(barOn(first).power:IsShown())

		-- the game writes its alpha and shows its frame again: still not seen
		first.UnitFrame:SetAlpha(0.6)
		eq(first.UnitFrame:GetAlpha(), 0)
		first.UnitFrame:Hide()
		first.UnitFrame:Show()
		eq(first.UnitFrame:GetAlpha(), 0)

		command("plates off")
		near(first.UnitFrame:GetAlpha(), 0.6)
		eq(second.UnitFrame:GetAlpha(), 1)
		falsy(barOn(first):IsShown())
		first.UnitFrame:SetAlpha(0.4)
		near(first.UnitFrame:GetAlpha(), 0.4)
		deepEq(Mock.errors, {})
	end)

	it("says who it is from what the game tells, with no marks where the greatest health is hidden", function()
		eq(ns.Live.Tone("player"), "self")
		eq(ns.Live.Tone("nameplate1"), "neutral")
		eq(ns.Live.Tone("nameplate2"), "hostile")
		units.nameplate1.reaction = 6
		eq(ns.Live.Tone("nameplate1"), "ally")
		units.nameplate1.tapped = true
		eq(ns.Live.Tone("nameplate1"), "tapped")
		units.nameplate1.tapped, units.nameplate1.reaction = false, 4
		units.nameplate1.threat = Mock.Secret(1)
		eq(ns.Live.Tone("nameplate1"), "neutral")
		units.nameplate1.fighting, units.player.fighting = true, true
		eq(ns.Live.Tone("nameplate1"), "hostile")
		units.nameplate1.reaction = nil
		units.nameplate1.threat = nil
		eq(ns.Live.Tone("nameplate1"), "unknown")

		local elite = ns.Live.Case("nameplate2")
		eq(elite.who, "elite")
		eq(elite.level, "14")
		eq(elite.threat, "danger")
		eq(elite.greatest, 0)
		eq(elite.resource[1], "vital-rage")
		eq(ns.Live.Case("player").greatest, 3400)
		units.nameplate2.class = "worldboss"
		eq(ns.Live.Case("nameplate2").level, "??")
		eq(ns.Live.Case("nameplate2").who, "boss")

		local bar = ns.Live.New(UIParent)
		local function marks()
			local n = 0
			for _, texture in ipairs(bar.pools.mark) do
				if texture:IsShown() then n = n + 1 end
			end
			return n
		end
		ns.Live.Draw(bar, "player", "md")
		truthy(marks() > 0)
		ns.Live.Draw(bar, "nameplate2", "md")
		eq(marks(), 0)
		deepEq(Mock.errors, {})
	end)

	it("follows the units in a fight, and lets a plate go and come back", function()
		command("plates on small")
		Mock.EnterCombat()
		local first = plateFor("nameplate1")
		Mock.Fire("UNIT_HEALTH", "nameplate1")
		Mock.Fire("UNIT_POWER_UPDATE", "nameplate1")
		units.nameplate1.reaction, units.nameplate1.threat = 2, 1
		Mock.Fire("UNIT_FACTION", "nameplate1")
		Mock.Fire("UNIT_THREAT_LIST_UPDATE", "target")
		eq(barOn(first).case.tone, "hostile")
		eq(barOn(first).case.threat, "warning")
		Mock.Fire("NAME_PLATE_UNIT_REMOVED", "nameplate1")
		eq(first.UnitFrame:GetAlpha(), 1)
		falsy(barOn(first):IsShown())
		Mock.Fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
		truthy(barOn(first):IsShown())
		eq(first.UnitFrame:GetAlpha(), 0)
		Mock.LeaveCombat()
		Kit.Settings.Set("theme", "aurora")
		truthy(barOn(first):IsShown())
		command("stop")
		eq(first.UnitFrame:GetAlpha(), 1)
		deepEq(Mock.errors, {})
		deepEq(Mock.blocked, {})
	end)

	it("gives a player flagged for PvP a sign of its own, also when the game hides it", function()
		local bar = ns.Live.New(UIParent)
		local function signs()
			local shown = {}
			for _, texture in ipairs(bar.pools.sign) do
				if texture:IsShown() then shown[#shown + 1] = texture end
			end
			return shown
		end
		eq(ns.Live.Case("player").who, "player")
		units.player.pvp = true
		eq(ns.Live.Case("player").who, "pvp")
		units.player.pvp, units.player.ffa = false, true
		eq(ns.Live.Case("player").who, "pvp")
		units.player.ffa = false

		ns.Live.Draw(bar, "player", "sm")
		eq(#signs(), 1)
		-- hidden: both lie there and the game shows one; nothing of it is read
		units.player.pvp = Mock.Secret(true)
		ns.Live.Draw(bar, "player", "sm")
		eq(#signs(), 2)
		eq(Mock.Reveal(signs()[1]:GetAlpha()), 0)
		eq(Mock.Reveal(signs()[2]:GetAlpha()), 1)
		-- a redraw takes the textures again, seen whole
		units.player.pvp = false
		ns.Live.Draw(bar, "player", "sm")
		eq(#signs(), 1)
		eq(signs()[1]:GetAlpha(), 1)
		units.player.pvp = true
		Mock.Fire("PLAYER_FLAGS_CHANGED", "player")
		deepEq(Mock.errors, {})
	end)

	it("leaves the game's bar in sight when the game blocks something", function()
		command("plates on")
		local first = plateFor("nameplate1")
		Mock.Fire("ADDON_ACTION_BLOCKED", "SomeOtherAddon", "Frame:Hide()")
		eq(first.UnitFrame:GetAlpha(), 0)
		Mock.ClearOutput()
		Mock.Fire("ADDON_ACTION_BLOCKED", ADDON, "Frame:SetAlpha()")
		eq(first.UnitFrame:GetAlpha(), 1)
		truthy(barOn(first):IsShown())
		contains(table.concat(Mock.output, "\n"), "blocked something")
		local second = plateFor("nameplate2")
		eq(second.UnitFrame:GetAlpha(), 1)
		truthy(barOn(second):IsShown())
	end)
end)
