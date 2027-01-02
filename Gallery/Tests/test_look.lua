-- The look in the gallery (K2.7), on the mock client: the window and its pages in every theme and palette, shown, hidden and used in a
-- fight, what each page shows against the data of the kit, Escape and the keyboard, and the walk with its report. The page of the
-- components, which is slow, is in test_look_components.lua.

local ADDON = "AzerothKitGallery"
local ns, Kit

local function game()
	_G.SlashCmdList = {}
	_G.GetLocale = function() return "enUS" end
	_G.GetBuildInfo = function() return "1.60.1", "71619", "Dec 1 2026", 16001 end
	_G.UnitName = function() return "Zzzname Qqqsurname" end
	_G.GetRealmName = function() return "Wwwrealm Vvv" end
	_G.GetGuildInfo = function() return "Uuuguild" end
	Mock.KnowEvent("UNIT_ABSORB_AMOUNT_CHANGED")   -- listened to from the start, for the report
	Mock.MayAsk("AzerothKitGalleryDB")
end

local function load()
	game()
	ns = {}
	Mock.LoadList(ADDON .. "/" .. ADDON .. ".toc", ADDON, ns)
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
		deepEq(ns.Look.order, { "colours", "texts", "icons", "shapes", "bars", "motion", "keys", "components" })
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

	it("says of each movement whether it moves: with the animations off none does, and what jumps is said to jump", function()
		command("look motion")
		local said = {}
		for i, sample in ipairs(ns.MotionSamples) do
			Mock.Click(sample.button)
			said[i] = sample.answer:GetText()
		end
		local moves, still = ns.L["MOTION_MOVES"], ns.L["MOTION_AT_ONCE"]
		deepEq(said, { moves, moves, moves, moves, moves, moves })
		Mock.Advance(2)
		Kit.Settings.Set("animations", false)
		Mock.NextFrame()
		truthy(texts(window())[ns.L["ANIMATIONS"]:format(ns.L["OFF"]) .. "\n" .. ns.L["MOTION_OFF"]])
		for _ = 1, 2 do   -- there and back
			for i, sample in ipairs(ns.MotionSamples) do
				eq(_ == 2 or sample.answer:GetText() == "", true, "the answer of before is gone")
				local thing = sample.thing
				Mock.Click(sample.button)
				said[i] = sample.answer:GetText()
				truthy(thing:IsShown())
				local alpha, left = thing:GetAlpha(), thing:GetLeft()
				Mock.Advance(0.3)
				eq(thing:GetAlpha(), alpha)
				eq(thing:GetLeft(), left)
			end
			deepEq(said, { still, still, still, still, still, still })
		end
		eq(#Mock.errors, 0)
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
		for _, who in ipairs(ns.Named) do
			truthy(seen[ns.L["NAME_" .. who]], who)
			truthy(seen[ns.L["NAME_IN_WORDS"]:format(ns.L["NAME_" .. who])], who)
		end
	end)

	it("a name of a player in a font that has its letters", function()
		local font = { plain = "Outfit", latin = "Outfit", vietnamese = "NotoSans-", greek = "NotoSans-", cyrillic = "NotoSans-", hangul = "NotoSansKR",
			hans = "NotoSansSC", hant = "NotoSansTC", japanese = "NotoSansJP", kanji = "NotoSansJP" }
		command("look texts")
		local found = 0
		for _, region in ipairs({ ns.Look.pages.texts.content:GetRegions() }) do
			for who, name in pairs(font) do
				if region:GetObjectType() == "FontString" and region:GetText() == ns.L["NAME_" .. who] and select(2, region:GetFont()) == 13 then
					contains((region:GetFont()), name, who)
					found = found + 1
				end
			end
		end
		eq(found, #ns.Named)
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
			if case.tone == "boss" then eq(case.who, "boss", one[1]) end
			if case.absorb then seen[case.absorb > case.health and "larger" or "part"] = true end
			for _, key in ipairs({ "who", "above", "shape", "loss" }) do
				if case[key] then seen[key][case[key]] = true end
			end
			for _, mark in ipairs(case.marks or {}) do seen.mark[mark[1] .. " " .. mark[2]] = true end
		end
		for _, tone in ipairs({ "self", "ally", "hostile", "boss", "neutral", "tapped", "unknown" }) do truthy(seen.tone[tone], tone) end
		truthy(seen.larger and seen.part, "a shield")
		for _, key in ipairs({ "who", "above", "shape", "loss" }) do
			for name in pairs(signs[key]) do truthy(seen[key][name], key .. " " .. name) end
		end
		for kind, ways in pairs(signs.mark) do
			for way in pairs(ways) do truthy(seen.mark[kind .. " " .. way], kind .. " " .. way) end
		end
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

	it("a protection that leaves the health in the colour of who it is, for an example and for a unit", function()
		command("look bars")
		local parent, signs = CreateFrame("Frame", nil, UIParent), Kit.ThemeData.healthSigns.shape
		local tones = { self = "health-self", ally = "health-ally", hostile = "plate-hostile", boss = "plate-boss", neutral = "plate-neutral",
			tapped = "plate-tapped", unknown = "plate-unknown" }
		local function has(texture, token, what)
			local look, want = Mock.Look(texture), { Kit.Theme.Colour(token) }
			for i = 1, 3 do near((look.color or look.vertexColor)[i], want[i], 1e-6, what) end
		end
		local bar = ns.Bar.New(parent)
		for _, palette in ipairs(Kit.ThemeData.palettes) do
			Kit.Settings.Set("palette", palette)
			for shape, sign in pairs(signs) do
				for tone, token in pairs(tones) do
					local what = palette .. " " .. shape .. " " .. tone
					ns.Bar.Draw(bar, { tone = tone, level = "60", health = .5, greatest = 3000, shape = shape, absorb = .2 }, "md")
					has(bar.pools.rect[1], sign[2], what .. ": the edge")
					has(bar.pools.rect[3], token, what .. ": the health")
					has(bar.pools.rect[4], "health-absorb", what .. ": an amount is still said")
					-- what a bar of a unit gives its StatusBar
					ns.Bar.Draw(bar, { live = true, tone = tone, level = "60", greatest = 3000, shape = shape }, "md")
					eq(bar.box.tone, token, what)
				end
			end
		end
		local shown = {}
		for _, one in ipairs(ns.BarCases()) do
			if one[2].shape == "full" then shown[one[2].tone] = true end
		end
		deepEq(shown, { self = true, ally = true, hostile = true })
		deepEq(Mock.errors, {})
	end)

	it("the number of the level and the inside of its square by the level, and the rest by who it is", function()
		command("look bars")
		local bar, signs = ns.Bar.New(CreateFrame("Frame", nil, UIParent)), Kit.ThemeData.healthSigns.shape
		local tones = { self = { "health-self", "health-self-back" }, ally = { "health-ally", "health-ally-back" },
			hostile = { "plate-hostile", "plate-hostile-back" }, boss = { "plate-boss", "plate-boss-back" },
			neutral = { "plate-neutral", "plate-neutral-back" }, tapped = { "plate-tapped", "plate-other-back" },
			unknown = { "plate-unknown", "plate-other-back" } }
		local steps = { { -7, 1 }, { -6, 2 }, { -3, 2 }, { -2, 3 }, { 0, 3 }, { 2, 3 }, { 3, 4 }, { 4, 4 }, { 5, 5 }, { 6, 5 }, { 7, 6 }, { math.huge, 6 }, {} }
		local function has(found, token, what)
			local want = { Kit.Theme.Colour(token) }
			for i = 1, 3 do near(found[i], want[i], 1e-6, what .. ": " .. token) end
		end
		local function colour(texture)
			local look = Mock.Look(texture)
			return look.color or look.vertexColor
		end
		for _, palette in ipairs(Kit.ThemeData.palettes) do
			Kit.Settings.Set("palette", palette)
			for _, shape in ipairs({ false, "magic", "full" }) do
				for tone, of in pairs(tones) do
					for _, one in ipairs(steps) do
						local what = ("%s %s %s %s"):format(palette, tostring(shape), tone, tostring(one[1]))
						local number = tone == "self" and "health-self" or tone == "boss" and "plate-level-6" or one[2] and "plate-level-" .. one[2]
							or "plate-unknown"
						ns.Bar.Draw(bar, { tone = tone, level = "60", difference = one[1], health = .5, greatest = 3000, shape = shape or nil,
							who = "elite", above = "returns" }, "md")
						has({ bar.pools.text[1]:GetTextColor() }, number, what .. ", the number")
						local ground = number ~= "plate-unknown" and number .. "-back" or "plate-other-back"
						if shape then
							has(colour(bar.pools.sign[1]), ground, what .. ", the ground")
							has(colour(bar.pools.sign[2]), signs[shape][2], what .. ", the edge")
						else
							has(colour(bar.pools.rect[5]), ground, what .. ", the ground")
						end
						has(colour(bar.pools.rect[3]), of[1], what .. ", the health")
						has(colour(bar.pools.sign[shape and 3 or 1]), of[1], what .. ", the sign")
						has(colour(bar.pools.disc[1]), of[2], what .. ", its disc")
					end
				end
			end
		end
		deepEq(Mock.errors, {})
	end)

	it("an example on both sides of each limit of the level, with its step in words", function()
		command("look bars")
		local seen, shown = {}, texts(window())
		for _, one in ipairs(ns.BarCases()) do
			if one[1]:find("^BAR_LEVEL") then
				seen[#seen + 1] = one[2].difference or "hidden"
				if one[1] == "BAR_LEVEL_BOSS" then eq(one[2].who, "boss") end
				truthy(shown[one[3] and ns.L[one[1]]:format(unpack(one[3])) or ns.L[one[1]]], one[1])
			end
		end
		deepEq(seen, { -7, -6, -3, -2, 0, 2, 3, 4, 5, 6, 7, math.huge, "hidden", -7 })
		truthy(shown["Level -7 beside yours: step 1 of 6"])
		truthy(shown["Level +7 beside yours: step 6 of 6"])
	end)

	it("the pill of a tank that holds it, with the fifth fill and its word", function()
		command("look bars")
		local case
		for _, one in ipairs(ns.BarCases()) do
			if one[1] == "BAR_WARD" then case = one[2] end
		end
		local bar = ns.Bar.New(CreateFrame("Frame", nil, UIParent))
		ns.Bar.Draw(bar, case, "md")
		local want, found = { Kit.Theme.Colour("state-ward") }, false
		for _, one in ipairs(bar.pools.rect) do
			local look = Mock.Look(one)
			local have = look.vertexColor or look.color
			if one:IsShown() and have and math.abs(have[1] - want[1]) < 1e-6 and math.abs(have[3] - want[3]) < 1e-6 then found = true end
		end
		truthy(found, "the fill of the pill")
		local said = false
		for _, one in ipairs(bar.pools.text) do
			if one:IsShown() and one:GetText() == ns.L["THREAT_ward"] then said = true end
		end
		truthy(said, "its word")
		eq(#Kit.Report, 0)
	end)

	it("a shield at the end of the health of an example, and never out of it", function()
		command("look bars")
		local bar = ns.Bar.New(CreateFrame("Frame", nil, UIParent))
		-- where the white starts and how long it is, in hundredths of the bar, and how far before it the line starts
		local function white(health, absorb)
			ns.Bar.Draw(bar, { tone = "self", level = "60", health = health, greatest = 3000, absorb = absorb }, "md")
			local found, dark
			local want, line = { Kit.Theme.Colour("health-absorb") }, { Kit.Theme.Colour("vital-back") }
			for i, one in ipairs(bar.pools.rect) do
				local look = Mock.Look(one)
				local have = look.color or look.vertexColor
				if one:IsShown() and look.sublevel == 3 then
					if math.abs(have[1] - want[1]) < 1e-6 then found = one elseif math.abs(have[1] - line[1]) < 1e-6 then dark = one end
				end
			end
			if not found then return nil, dark end
			local _, _, _, x = found:GetPoint(1)
			local at = dark and select(4, dark:GetPoint(1))
			return ("%.0f %.0f"):format((x - bar.box.x) / bar.box.length * 100, found:GetWidth() / bar.box.length * 100), at and x - at
		end
		deepEq({ white(.6, .2) }, { "40 20", 1 })
		deepEq({ white(.35, .6) }, { "0 35" })
		deepEq({ white(.5, .5) }, { "0 50" })
		deepEq({ white(.5, 0) }, {})
		deepEq({ white(.5) }, {})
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

		local report = ns.Panel.Shown()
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
		contains(ns.Panel.Shown(), "18. keys, nebula, standard: not seen")
		command("walk 40")
		contains(table.concat(Mock.output, "\n"), "no stop of this number")
		command("walk")
		command("stop")
		falsy(walkPanel():IsShown())
	end)

	it("says in the report that nobody walked", function()
		command("report")
		contains(ns.Panel.Shown(), "the look: not walked (/kitg walk)")
	end)
end)

-- --- the marks and the control of a unit of the game ----------------------------------------------------------------------------------

-- The marks of a bar are those of the kit, whose own tests are in Tests/test_marks.lua: here, that the gallery gives it the right things.
-- The textures of those of a health that can be read.
local function marksOf(bar)
	local shown, known = {}, bar.marks.known
	if not known or not bar.marks.frame:IsShown() or not known.frame:IsShown() then return shown end
	for _, texture in ipairs(known.marks) do
		if texture:IsShown() then shown[#shown + 1] = texture end
	end
	return shown
end

-- The worth written with them.
local function worthOf(bar) return marksOf(bar)[1] and bar.marks.known.worth.text:GetText() or nil end

-- What would be seen of a hidden one, if the client cuts as the fills say: the mock client works out no fill and cuts nothing. The health of
-- each mark seen, and the worth written with them.
local function seen(bar)
	local marks, worth, state = {}, nil, bar.marks
	if not state.frame:IsShown() then return marks end
	local gates, rulers = {}, {}
	for _, gate in ipairs(state.gates) do gates[gate.fill] = gate.bar end
	for amount, ruler in pairs(state.rulers) do rulers[ruler.fill] = { amount = amount, bar = ruler.bar } end
	for _, part in ipairs(state.parts) do
		if part.above:IsShown() then
			-- the two bars the frames hang on: full over a limit
			local _, from = part.above:GetPoint(1)
			local _, to = part.below:GetPoint(1)
			local over, upTo = gates[from], gates[to]
			local greatest = Mock.Reveal(over:GetValue())
			if greatest > Mock.Look(over).limits[1] and greatest <= Mock.Look(upTo).limits[1] then
				worth = part.worth.text:GetText()
				for _, mark in ipairs(part.marks) do
					if mark:IsShown() then
						local _, fill = mark:GetPoint(1)
						local ruler = rulers[fill]
						local at = bar.box.length * math.min(1, ruler.amount / Mock.Reveal(Mock.Look(ruler.bar).limits[2]))
						if at - Mock.Reveal(mark:GetWidth()) / 2 < part.ends:GetWidth() then marks[#marks + 1] = ruler.amount end
					end
				end
			end
		end
	end
	return marks, worth
end

-- The marks and the bars of the game are made and filled a few at each frame.
local function settle() Mock.Advance(1) end

local function every(unit, to)
	local out = {}
	for i = 1, to do out[i] = unit * i end
	return out
end

local function report()
	command("report")
	return ns.Panel.Shown()
end

-- (the tables of the units are made again by before_boot of each group)
-- --- the bars over the real units --------------------------------------------------------------------------------------------------

-- The units and the nameplates of a made-up game. Health and resource are secret, as the client keeps them (V3 of client-facts.md):
-- in the game the greatest health of every other unit too (a test gives a number where it needs one that can be read).
local units, plates, auras

local function unitsOfTheGame()
	Mock.KnowEvent("NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED", "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_POWER_UPDATE",
		"UNIT_MAXPOWER", "UNIT_DISPLAYPOWER", "UNIT_FACTION", "UNIT_FLAGS", "UNIT_CLASSIFICATION_CHANGED", "UNIT_LEVEL",
		"UNIT_NAME_UPDATE", "PLAYER_FLAGS_CHANGED", "UNIT_AURA", "UNIT_ABSORB_AMOUNT_CHANGED", "PLAYER_LEVEL_CHANGED")
	units = {
		player = { name = "Zzzname", level = 60, class = "normal", player = true, reaction = 8, greatest = 3400, resource = "MANA" },
		nameplate1 = { name = "Wolf", level = 12, class = "normal", reaction = 4, greatest = Mock.Secret(300) },
		nameplate2 = { name = "Brute", level = 14, class = "elite", reaction = 2, threat = 3, greatest = Mock.Secret(90000),
			resource = "RAGE" },
	}
	plates = {}
	Mock.Name("player", "Zzzname", "Qqqsurname")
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
	_G.UnitGetTotalAbsorbs, _G.UnitIsBossMob = of("absorb"), function(unit) return units[unit] and units[unit].boss or false end
	-- the greatest power of a creature is always hidden; the present one only for who has that kind of power
	_G.UnitPowerMax = function(unit) return units[unit] and Mock.Secret(100) end
	_G.UnitPower = function(unit) if units[unit] then return units[unit].resource and Mock.Secret(40) or 0 end end
	_G.UnitPlayerControlled = of("controlled")
	_G.UnitInParty, _G.UnitInRaid = of("grouped"), of("raided")
	auras = {}
	_G.C_UnitAuras = {
		GetAuraDataByIndex = function(unit, i, filter)
			if filter == "HARMFUL|CROWD_CONTROL" then return auras[unit] and auras[unit][i] end
		end,
		GetUnitAuras = function(unit) return auras[unit] or {} end,
		GetAuraDuration = function() return {} end,
	}
	_G.C_LossOfControl = { GetActiveLossOfControlDataByUnit = function() return nil end }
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
		truthy(texts(window())["Zzzname Qqqsurname"])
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
		eq(ns.Kit.Units.Tone("player"), "self")
		eq(ns.Kit.Units.Tone("nameplate1"), "neutral")
		eq(ns.Kit.Units.Tone("nameplate2"), "hostile")
		units.nameplate1.reaction = 6
		eq(ns.Kit.Units.Tone("nameplate1"), "ally")
		units.nameplate1.tapped = true
		eq(ns.Kit.Units.Tone("nameplate1"), "tapped")
		units.nameplate1.tapped, units.nameplate1.reaction = false, 4
		units.nameplate1.threat = Mock.Secret(1)
		eq(ns.Kit.Units.Tone("nameplate1"), "neutral")
		units.nameplate1.fighting, units.player.fighting = true, true
		eq(ns.Kit.Units.Tone("nameplate1"), "hostile")
		units.nameplate1.reaction = nil
		units.nameplate1.threat = nil
		eq(ns.Kit.Units.Tone("nameplate1"), "unknown")

		local elite = ns.Live.Case("nameplate2")
		eq(elite.who, "elite")
		eq(elite.level, "14")
		eq(elite.threat, "danger")
		truthy(issecretvalue(elite.greatest))
		eq(elite.resource[1], "vital-rage")
		eq(ns.Live.Case("player").greatest, 3400)
		units.nameplate2.class = "worldboss"
		eq(ns.Live.Case("nameplate2").level, "??")
		eq(ns.Live.Case("nameplate2").who, "boss")

		local bar = ns.Live.New(UIParent)
		ns.Live.Draw(bar, "player", "md")
		truthy(#marksOf(bar) > 0)
		ns.Live.Draw(bar, "nameplate2", "md")
		eq(#marksOf(bar), 0)   -- none that the kit places: the game does
		deepEq(Mock.errors, {})
	end)

	it("says the level beside yours, of anybody, and what is not known is not guessed", function()
		local bar = ns.Live.New(UIParent)
		local function is(unit, level, number, ground, what)
			ns.Live.Draw(bar, unit, "md")
			eq(bar.case.level, level, what)
			deepEq({ Kit.LevelScale.Tokens(bar.case.difference, unit == "player", bar.case.who == "boss") }, { number, ground }, what)
			local have, want = { bar.pools.text[1]:GetTextColor() }, { Kit.Theme.Colour(number) }
			for i = 1, 3 do near(have[i], want[i], 1e-6, what) end
		end
		local unit = units.nameplate2
		is("player", "60", "health-self", "health-self-back", "yourself, always yellow")
		is("nameplate2", "14", "plate-level-1", "plate-level-1-back", "far under")
		for reaction, over in pairs({ [2] = 5, [4] = 3, [6] = -2 }) do   -- an enemy, a neutral one, a friend
			unit.reaction, unit.threat, unit.level = reaction, nil, 60 + over
			local step = "plate-level-" .. ({ [5] = 5, [3] = 4, [-2] = 3 })[over]
			is("nameplate2", tostring(60 + over), step, step .. "-back", "reaction " .. reaction)
		end
		unit.boss, unit.level = true, 62
		is("nameplate2", "62", "plate-level-6", "plate-level-6-back", "a boss of a dungeon, with its number")
		unit.level = -1
		is("nameplate2", "??", "plate-level-6", "plate-level-6-back", "unknown to the game")
		unit.level = Mock.Secret(62)
		is("nameplate2", "??", "plate-level-6", "plate-level-6-back", "a boss, its level hidden")
		unit.boss = false
		is("nameplate2", "??", "plate-unknown", "plate-other-back", "hidden")
		unit.class = "worldboss"
		is("nameplate2", "??", "plate-level-6", "plate-level-6-back", "a boss of the world, its level hidden")
		unit.level = 63
		is("nameplate2", "??", "plate-level-6", "plate-level-6-back", "a boss of the world with a number")
		deepEq(Mock.errors, {})
	end)

	it("guesses nothing while your own level is hidden, and takes it when it can be read", function()
		units.player.level = Mock.Secret(60)
		local bar = ns.Live.New(UIParent)
		ns.Live.Draw(bar, "nameplate2", "md")
		isNil(bar.case.difference)
		eq(bar.case.level, "14")
		ns.Live.Draw(bar, "player", "md")
		isNil(bar.case.difference)
		eq(bar.case.level, "??")
		units.nameplate2.level = -1
		ns.Live.Draw(bar, "nameplate2", "md")
		eq(bar.case.difference, math.huge)
		units.player.level, units.nameplate2.level = 60, 14
		ns.Live.Draw(bar, "nameplate2", "md")
		eq(bar.case.difference, -46)
		deepEq(Mock.errors, {})
	end)

	it("draws every bar again when you gain a level, with your level read once for each change", function()
		local reads, ask = 0, _G.UnitLevel
		_G.UnitLevel = function(unit)
			if unit == "player" then reads = reads + 1 end
			return ask(unit)
		end
		units.nameplate1.level, units.nameplate2.level = 61, 54
		command("plates on")
		local one, two = barOn(plateFor("nameplate1")), barOn(plateFor("nameplate2"))
		local function steps() return Kit.LevelScale.Step(one.case.difference) .. " " .. Kit.LevelScale.Step(two.case.difference) end
		eq(steps(), "3 2", "+1 and -6")
		local before = reads
		for _ = 1, 5 do Mock.Fire("UNIT_FACTION", "nameplate1") end
		eq(reads, before, "no bar asks it")
		-- the function still says the old level: the event brings the new one
		Mock.Fire("PLAYER_LEVEL_CHANGED", 60, 61, true)
		eq(reads, before)
		eq(steps(), "3 1", "0 and -7")
		local want, have = { Kit.Theme.Colour("plate-level-1") }, { two.pools.text[1]:GetTextColor() }
		for i = 1, 3 do near(have[i], want[i], 1e-6) end
		-- a value that cannot be used: the function is asked
		units.player.level = 58
		Mock.Fire("PLAYER_LEVEL_CHANGED", 61, Mock.Secret(58), true)
		eq(reads, before + 1)
		eq(steps(), "4 2")
		units.player.level = 60
		Mock.Fire("PLAYER_ENTERING_WORLD", false, true)
		eq(reads, before + 2)
		eq(steps(), "3 2")
		deepEq(Mock.errors, {})
	end)

	it("gives a boss that can be fought its violet with the skull, and a friendly one or one of others what they are to you", function()
		local bar, unit = ns.Live.New(UIParent), units.nameplate2
		local function is(tone, who, what)
			ns.Live.Draw(bar, "nameplate2", "md")
			eq(bar.case.tone, tone, what)
			eq(bar.case.who, who, what)
			local want = { Kit.Theme.Colour(bar.box.tone) }
			local have = Mock.Look(bar.health:GetStatusBarTexture())
			for i = 1, 3 do near((have.color or have.vertexColor)[i], want[i], 1e-6, what) end
		end
		is("hostile", "elite", "an elite")
		-- a boss of a dungeon: the client says so, and its classification is elite
		unit.boss = true
		is("boss", "boss", "hostile")
		eq(bar.box.tone, "plate-boss")
		eq(bar.case.threat, "danger", "its threat stays")
		eq(bar.case.level, "14", "and its level")
		truthy(bar.case.large)
		truthy(bar.percent:IsShown() or not _G.UnitHealthPercent)
		unit.threat, unit.reaction = nil, 4
		is("boss", "boss", "neutral, before the fight")
		unit.reaction = 6
		is("ally", "boss", "friendly")
		unit.reaction, unit.tapped = 2, true
		is("tapped", "boss", "taken by others")
		unit.reaction, unit.tapped = nil, false
		is("unknown", "boss", "not known")
		-- not known whether it is one: the classification decides
		unit.reaction, unit.boss = 2, Mock.Secret(true)
		is("hostile", "elite", "a hidden answer")
		unit.class = "worldboss"
		is("boss", "boss", "a hidden answer, on a boss of the world")
		eq(bar.case.level, "??")
		_G.UnitIsBossMob = function() error("not on this client") end
		is("boss", "boss", "it raises, on a boss of the world")
		unit.class = "elite"
		is("hostile", "elite", "it raises")
		_G.UnitIsBossMob = nil
		is("hostile", "elite", "it is not there")
		unit.class = "worldboss"
		is("boss", "boss", "it is not there, on a boss of the world")
		deepEq(Mock.errors, {})
	end)

	it("shows what a shield absorbs, hidden with the health and never read, and keeps none for the next unit", function()
		command("plates on")
		local plate = plateFor("nameplate2")
		local bar = barOn(plate)
		local absorb = bar.absorb
		isNil(absorb.frame, "a client that answers nil: nothing is made")
		units.nameplate2.absorb, units.nameplate2.boss = Mock.Secret(500), true
		Mock.Fire("UNIT_ABSORB_AMOUNT_CHANGED", "nameplate2")
		truthy(absorb.frame:IsVisible())
		eq(Mock.Reveal(absorb.white:GetValue()), 500)
		eq(Mock.Reveal(Mock.Look(absorb.white).limits[2]), 90000)
		eq(Mock.Reveal(absorb.white:GetWidth()), bar.box.length)
		eq(select(2, absorb.white:GetPoint(1)), bar.health:GetStatusBarTexture())
		eq(absorb.white:GetFrameLevel(), bar.health:GetFrameLevel())
		truthy(bar.marks.frame:GetFrameLevel() > absorb.white:GetFrameLevel(), "under the marks")
		Mock.Fire("UNIT_FACTION", "nameplate2")
		eq(bar.case.tone, "boss")
		-- the same bar for another unit
		Mock.Fire("NAME_PLATE_UNIT_REMOVED", "nameplate2")
		units.nameplate2 = { name = "Wolf", level = 12, class = "normal", reaction = 2, greatest = Mock.Secret(300) }
		Mock.Fire("NAME_PLATE_UNIT_ADDED", "nameplate2")
		eq(barOn(plate), bar)
		eq(bar.case.tone, "hostile")
		isNil(bar.case.who)
		falsy(absorb.frame:IsVisible())
		command("report")
		local text = ns.Panel.Shown()
		contains(text, "UnitGetTotalAbsorbs, another creature: nil 2 times, secret 1 times")
		contains(text, "UnitIsBossMob, another creature (elite): false 1 times, true 1 times")
		contains(text, "a shield that absorbs changed (UNIT_ABSORB_AMOUNT_CHANGED): heard 1 times")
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

describe("the marks of a unit of the game", function()
	before_boot(function()
		load()
		unitsOfTheGame()
	end)

	it("draws the marks of a greatest health of 4,000 that can be read, over the fill, wherever the game puts the levels", function()
		units.player.greatest = 4000
		local bar = ns.Live.New(UIParent)
		ns.Live.Draw(bar, "player", "md")
		local marks = marksOf(bar)
		eq(#marks, 19)   -- every 200, and the longer ones at 1,000, 2,000 and 3,000
		local fill = bar.health:GetStatusBarTexture()
		local function over()
			for _, mark in ipairs(marks) do
				truthy(mark:IsVisible())
				truthy(mark:GetParent():GetFrameLevel() > bar.health:GetFrameLevel(), "the level of the marks")
				local its, under = Mock.Look(mark), Mock.Look(fill)
				eq(its.layer, under.layer)
				truthy(its.sublevel > under.sublevel, "the draw layer of the marks")
			end
			truthy(bar.over:GetFrameLevel() > bar.marks.frame:GetFrameLevel())
		end
		over()
		-- the game changes the level of a nameplate, and could leave a bar above its marks
		bar:SetFrameLevel(40)
		bar.health:SetFrameLevel(90)
		ns.Live.Draw(bar, "player", "md")
		marks = marksOf(bar)
		eq(bar.health:GetFrameLevel(), 41)
		over()
		-- the grounds are under the fill also in one layer
		for _, ground in ipairs(bar.pools.rect) do eq(Mock.Look(ground).layer, "BORDER") end
		deepEq(Mock.errors, {})
	end)

	-- greatest health; what lies between two marks and how many there are, large; the same, small
	local TABLE = { { 61, 20, 3, 20, 3 }, { 99, 20, 4, 20, 4 }, { 156, nil, 0, nil, 0 }, { 200, nil, 0, nil, 0 }, { 201, 200, 1, 200, 1 },
		{ 450, 200, 2, 200, 2 },
		{ 999, 200, 4, 200, 4 }, { 4200, 200, 20, 1000, 4 }, { 9096, 200, 45, 1000, 9 }, { 10000, 200, 49, 1000, 9 },
		{ 10001, 2000, 5, 10000, 1 }, { 45000, 2000, 22, 10000, 4 } }

	it("has the marks and the worth of the table for a greatest health it can read", function()
		local bar = ns.Bar.New(UIParent)
		for _, one in ipairs(TABLE) do
			for _, size in ipairs({ { "md", 2 }, { "sm", 4 } }) do
				local step, count = one[size[2]], one[size[2] + 1]
				ns.Bar.Draw(bar, { live = true, tone = "self", level = "60", greatest = one[1] }, size[1])
				local what = one[1] .. " " .. size[1]
				eq(#marksOf(bar), count, what)
				eq(worthOf(bar), step and Kit.MarkScale.Worth(step) or nil, what)
			end
		end
		deepEq(Mock.errors, {})
	end)

	it("has the same marks and worth, placed by the game, for a hidden one", function()
		local bar = ns.Live.New(UIParent)
		for _, one in ipairs(TABLE) do
			for _, size in ipairs({ { "md", 2 }, { "sm", 4 } }) do
				local step, count = one[size[2]], one[size[2] + 1]
				truthy(ns.Live.Sample(bar, one[1], size[1]))
				settle()
				local marks, worth = seen(bar)
				local what = one[1] .. " " .. size[1]
				deepEq(marks, step and every(step, count) or {}, what)
				eq(worth, step and Kit.MarkScale.Worth(step) or nil, what)
				eq(#marksOf(bar), 0, what)
			end
		end
		deepEq(Mock.errors, {})
	end)

	it("gives another player with 9,096 of hidden health nine long marks and the short ones, placed and cut by the game", function()
		units.nameplate3 = { name = "Friend", level = 60, class = "normal", player = true, reaction = 6, greatest = Mock.Secret(9096) }
		local bar = ns.Live.New(UIParent)
		ns.Live.Draw(bar, "nameplate3", "md")
		deepEq(seen(bar), {})   -- not before the frame that makes them
		settle()
		local marks, worth = seen(bar)
		deepEq(marks, every(200, 45))
		eq(worth, "200")
		local long = 0
		for _, amount in ipairs(marks) do long = long + (amount % 1000 == 0 and 1 or 0) end
		eq(long, 9)
		for amount, ruler in pairs(bar.marks.rulers) do
			eq(ruler.bar:GetAlpha(), 0)
			eq(ruler.bar:GetValue(), amount)
			truthy(issecretvalue(Mock.Look(ruler.bar).limits[2]))
		end
		local part = bar.marks.parts[2]
		truthy(part.hold:GetFrameLevel() > bar.health:GetFrameLevel())
		truthy(Mock.Look(part.ends).clipsChildren)
		near(part.ends:GetWidth(), bar.box.length - 1)
		for _, ground in ipairs(bar.pools.rect) do eq(Mock.Look(ground).layer, "BORDER") end
		-- a mark at the greatest health is cut whole
		units.nameplate3.greatest = Mock.Secret(5000)
		ns.Live.Changed("nameplate3")
		ns.Live.Draw(bar, "nameplate3", "md")
		settle()
		deepEq(seen(bar), every(200, 24))
		-- and gone when it can be read
		units.nameplate3.greatest = 5000
		ns.Live.Draw(bar, "nameplate3", "md")
		deepEq(seen(bar), {})
		eq(#marksOf(bar), 24)
		deepEq(Mock.errors, {})
	end)

	it("lets the game pick the scale, because a secret cannot be compared", function()
		local bar = ns.Live.New(UIParent)
		ns.Live.Draw(bar, "nameplate2", "md")   -- an elite with 90,000
		settle()
		local marks, worth = seen(bar)
		deepEq(marks, every(2000, 44))
		eq(worth, "2k")
		eq(#bar.marks.parts, 4)
		-- a normal unit has one group less on the same bar, which is put away
		ns.Live.Draw(bar, "nameplate1", "md")
		settle()
		falsy(bar.marks.parts[4].above:IsShown())
		deepEq(seen(bar), { 200 })   -- 300 of health
		deepEq(Mock.errors, {})
	end)

	it("shows samples with a health made here on the page of the bars", function()
		command("plates")
		settle()
		truthy(texts(window())[ns.L["MADE"]])
		truthy(texts(window())[ns.L["MADE_SHIELD"]])
		local shields = {}
		for _, one in ipairs({ ns.Look.pages.bars.content:GetChildren() }) do
			if one.absorb and one.absorb.frame and one.absorb.frame:IsVisible() then
				shields[#shields + 1] = { Mock.Reveal(one.health:GetValue()), Mock.Reveal(one.absorb.white:GetValue()) }
			end
		end
		deepEq(shields, { { 2100, 900 }, { 1050, 1800 }, { 3000, 3000 }, { 2100, 0 } })
		deepEq(Mock.errors, {})
	end)

	it("makes the StatusBars once for each plate, a few plates at each frame, fills them when the greatest health may have changed, "
		.. "and says the times", function()
		units.nameplate3 = { name = "Friend", level = 60, class = "normal", player = true, reaction = 6, greatest = Mock.Secret(9096) }
		command("plates on")
		local plate = plateFor("nameplate3")
		settle()
		local bar = barOn(plate)
		local function greatest() return Mock.Reveal(Mock.Look(bar.marks.rulers[200].bar).limits[2]) end
		local function frames() return #{ bar.marks.frame:GetChildren() } end
		local made = frames()
		eq(greatest(), 9096)
		units.nameplate3.greatest = Mock.Secret(5000)
		Mock.Fire("UNIT_THREAT_LIST_UPDATE", "target")
		settle()
		eq(greatest(), 9096)   -- a redraw of everything fills nothing
		Mock.Fire("UNIT_MAXHEALTH", "nameplate3")
		settle()
		eq(greatest(), 5000)
		units.nameplate3.greatest = Mock.Secret(4000)
		Mock.Fire("NAME_PLATE_UNIT_REMOVED", "nameplate3")
		Mock.Fire("NAME_PLATE_UNIT_ADDED", "nameplate3")
		settle()
		eq(greatest(), 4000)
		eq(frames(), made)
		for i = 1, 5 do ns.Live.Sample(ns.Live.New(UIParent), 9096, "md") end
		settle()
		local said = report()
		contains(said, "marks of the game: ")
		contains(said, "StatusBars made on ")
		contains(said, "; filled ")
		contains(said, "taken; the width of one: ")
		contains(said, "the marks of one bar, as a mean: 1")
		contains(said, " to fill them again")
		contains(said, "up to 5 bars waited")
		command("plates off")
		deepEq(Mock.errors, {})
	end)

	it("draws no empty strip under who has no resource", function()
		local bar = ns.Live.New(UIParent)
		ns.Live.Draw(bar, "nameplate1", "md")
		falsy(bar.power:IsShown())
		eq(bar.box.resource, 0)
		ns.Live.Draw(bar, "nameplate2", "md")
		truthy(bar.power:IsShown())
	end)
end)

describe("the line of numbers", function()
	local refuse

	before_boot(function()
		load()
		unitsOfTheGame()
		local function short(value) return ("%.1fK"):format(value / 1000) end
		_G.AbbreviateNumbers = function(value)
			if refuse then error("not for a secret", 2) end
			if issecretvalue(value) then return Mock.Secret(short(Mock.Reveal(value))) end
			return short(value)
		end
		_G.UnitHealth = function() return Mock.Secret(5912) end
	end)

	local function target(unit)
		plates.target = plates[unit]
		Mock.Fire("PLAYER_TARGET_CHANGED")
	end

	it("is under your bar and your target's alone, taken by the game from what is hidden, and leaves the old target at once", function()
		units.nameplate2.greatest = Mock.Secret(9100)
		command("plates on")
		local first, second = plateFor("nameplate1"), plateFor("nameplate2")
		falsy(barOn(first).now:IsShown())
		target("nameplate2")
		local bar = barOn(second)
		truthy(bar.now:IsShown())
		eq(Mock.Reveal(bar.now:GetText()), "5.9K / 9.1K")
		truthy(bar.left:IsShown())
		local r, g, b = Kit.Theme.Colour("vital-rage-text")
		local have = { bar.left:GetTextColor() }
		near(have[1], r, 0.01)
		near(have[2], g, 0.01)
		near(have[3], b, 0.01)
		falsy(barOn(first).now:IsShown())
		truthy(bar:GetHeight() >= bar.box.line + 11)
		target("nameplate1")
		falsy(bar.now:IsShown())
		falsy(bar.left:IsShown())
		truthy(barOn(first).now:IsShown())
		falsy(barOn(first).left:IsShown())   -- it has no resource
		local own = ns.Live.New(UIParent)
		ns.Live.Draw(own, "player", "sm")
		truthy(own.now:IsShown())
		contains(report(), "the health as a text: taken ")
		deepEq(Mock.errors, {})
	end)

	it("has no number when the game refuses, and says why", function()
		refuse = true
		local bar = ns.Live.New(UIParent)
		ns.Live.Draw(bar, "player", "md")
		falsy(bar.now:IsShown())
		falsy(bar.left:IsShown())
		contains(report(), "refused ")
		refuse = false
		deepEq(Mock.errors, {})
	end)

	it("keeps the worth of a mark off the line, on a boss that is your target, large and small, with long numbers", function()
		units.nameplate2.class = "worldboss"
		units.nameplate2.greatest = 4000000
		plates.target = nil
		local plate = plateFor("nameplate2")
		plates.target = plate
		local bar = ns.Live.New(plate)
		for _, size in ipairs({ "md", "sm" }) do
			ns.Live.Draw(bar, "nameplate2", size)
			truthy(bar.now:IsShown())
			local number = bar.marks.known.worth.text
			eq(number:GetText(), size == "md" and "200k" or "1m")
			local _, _, _, x = number:GetPoint(1)
			truthy(x + number:GetStringWidth() <= bar.box.x, size .. ": the worth ends before the line begins")
		end
		deepEq(Mock.errors, {})
	end)
end)

describe("the marks the game places, frame by frame", function()
	before_boot(function() load() end)

	it("are made by time and not by number: bar after bar until about 2 ms have gone, always at least one", function()
		Mock.Advance(20)
		local hung, cost = ns.Trace.Hung, 0
		ns.Trace.Hung = function(...)
			Mock.Work(cost)
			return hung(...)
		end
		local function done(amounts)
			local widgets = {}
			for i, amount in ipairs(amounts) do
				widgets[i] = ns.Live.New(UIParent)
				ns.Live.Sample(widgets[i], amount, "md")
			end
			Mock.NextFrame()
			local n = 0
			for _, widget in ipairs(widgets) do
				if not widget.marks.queued then n = n + 1 end
			end
			Mock.Advance(2)
			return n
		end
		cost = 3
		eq(done({ 61, 999, 9096 }), 1)
		cost = 1.5
		eq(done({ 61, 999, 9096 }), 2)
		cost = 0.1
		eq(done({ 61, 999, 9096 }), 3)
		ns.Trace.Hung = hung
		deepEq(Mock.errors, {})
	end)
end)

describe("the name over a unit of the game", function()
	before_boot(function()
		load()
		unitsOfTheGame()
	end)

	it("is name and surname for a player, only the name for a creature, hidden or not", function()
		units.nameplate3 = { name = "Aaaa", level = 60, class = "normal", player = true, reaction = 6 }
		Mock.Name("nameplate3", "Aaaa", "Bbbb")
		local bar = ns.Live.New(UIParent)
		ns.Live.Draw(bar, "nameplate3", "md")
		eq(bar.name:GetText(), "Aaaa Bbbb")
		ns.Live.Draw(bar, "nameplate1", "md")
		eq(bar.name:GetText(), "Wolf")
		_G.UnitFullName = function() return Mock.Secret("Aaaa"), Mock.Secret("Cccc") end
		ns.Live.Draw(bar, "nameplate3", "md")
		eq(Mock.Reveal(bar.name:GetText()), "Aaaa Cccc")
		deepEq(Mock.errors, {})
	end)

	it("is centred on the health bar, in a room of its own that the game cuts, since a hidden name cannot be measured", function()
		local bar = ns.Live.New(UIParent)
		for size, width in pairs({ md = 140, sm = 110 }) do
			ns.Live.Draw(bar, "nameplate1", size)
			eq(bar.name:GetWidth(), width)
			eq(Mock.Look(bar.name).wordWrap, false)
			local point, _, at, x, y = bar.name:GetPoint(1)
			eq(point, "BOTTOM")
			eq(at, "TOPLEFT")
			near(x, bar.box.x + bar.box.length / 2)
			near(y, -(bar.box.y - 2))
		end
	end)

	it("has over it what an addon would put there, each row centred, and a row with nothing takes no room", function()
		local box = { x = 28, y = 40, length = 148 }
		local all = ns.Bar.Rows(box, { name = true, advice = true, call = true })
		deepEq({ all.name.x, all.name.y }, { 102, 38 })
		deepEq({ all.advice.x, all.advice.y }, { 102, 25 })
		deepEq({ all.call.x, all.call.y }, { 102, 11 })
		local alone = ns.Bar.Rows(box, { name = true, call = true })
		isNil(alone.advice)
		eq(alone.call.y, 24)   -- in the place of the advice
		eq(ns.Bar.Rows(box, { call = true }).call.y, 38)
	end)

	it("draws the rows of the examples, and leaves no width or one line on a text used again", function()
		local bar = ns.Bar.New(UIParent)
		local case = { tone = "hostile", level = "22", health = .5, greatest = 4200, name = "SAMPLE_BANDIT",
			advice = { words = "SAMPLE_ADVICE", tool = "SAMPLE_TOOL", icon = "block", state = "state-warning" },
			call = { "medical_services", "call-leaf" } }
		local _, tall = ns.Bar.Draw(bar, case, "md")
		truthy(texts(bar)["Bandit leader"])
		truthy(texts(bar)["Interrupt"])
		truthy(texts(bar)["Kick"])
		case.advice, case.call, case.name = nil, nil, nil
		local _, short = ns.Bar.Draw(bar, case, "md")
		truthy(tall > short)
		for i = 1, bar.pools.text.used do
			local one = bar.pools.text[i]
			eq(Mock.Look(one).wordWrap, true, one:GetText())
		end
		deepEq(Mock.errors, {})
	end)

	it("says in the report what each call of a name gave, and never a name", function()
		units.nameplate3 = { name = "Aaaa", level = 60, class = "normal", player = true, reaction = 6 }
		Mock.Name("nameplate3", "Aaaa", "Bbbb")
		local bar = ns.Live.New(UIParent)
		ns.Live.Draw(bar, "nameplate3", "md")
		local said = report()
		contains(said, "results of the name of a friendly player: UnitName 1 (a text); UnitFullName 2 (a text, a text)")
		contains(said, "GetRealmName: a text")
		falsy(said:find("Aaaa", 1, true))
		falsy(said:find("Bbbb", 1, true))
		deepEq(Mock.errors, {})
	end)
end)

describe("the control of a unit of the game", function()
	before_boot(function()
		load()
		unitsOfTheGame()
	end)

	local function chain(bar)
		for _, texture in ipairs(bar.pools.sign) do
			local _, _, _, x = texture:GetPoint(1)
			if texture:IsShown() and x and x >= bar.box.right - 1 then return texture end
		end
	end

	it("draws the chain and the icon of the spell when an aura says so, takes them away, and writes what it heard", function()
		command("plates on")
		local plate = plateFor("nameplate1")
		local bar = barOn(plate)
		isNil(bar.case.loss)
		Mock.Fire("UNIT_AURA", "nameplate1")
		isNil(chain(bar))

		auras.nameplate1 = { { icon = Mock.Secret(135834), auraInstanceID = 7 } }
		Mock.Fire("UNIT_AURA", "nameplate1")
		eq(bar.case.loss, "unknown")
		eq(bar.spellTaken, true)
		truthy(chain(bar))
		truthy(bar.pools.spell[1]:IsShown())

		auras.nameplate1 = nil
		Mock.Fire("UNIT_AURA", "nameplate1")
		isNil(bar.case.loss)
		isNil(chain(bar))
		falsy(bar.pools.spell[1]:IsShown())

		local said = report()
		contains(said, "control on another creature, not in a fight: GetActiveLossOfControlDataByUnit nothing; GetAuraDataByIndex a table: "
			.. "icon secret number, auraInstanceID a number; GetUnitAuras a list of a number; GetAuraDuration a table; the icon was taken")
		contains(said, "by GetAuraDataByIndex")
		contains(said, "bars of nameplates drawn:")
		contains(said, "levels of the last bar: plate")
		deepEq(Mock.errors, {})
		command("plates off")
	end)

	it("keeps the chain in the middle when the client refuses the icon", function()
		auras.nameplate1 = { { icon = Mock.Secret("Interface\\Icons\\Spell"), auraInstanceID = 8 } }
		local bar = ns.Live.New(UIParent)
		ns.Live.Draw(bar, "nameplate1", "md")
		truthy(type(bar.spellTaken) == "string")
		truthy(chain(bar))
		falsy(bar.pools.spell[1]:IsShown())
		deepEq(Mock.errors, {})
	end)

	it("asks six copies of one font, each first at another moment, and later again, and says it in the report", function()
		Mock.Advance(20)
		local said = report()
		contains(said, "Outfit-File.ttf, first while the file runs: first: font string true, through a font object ")
		contains(said, "Outfit-Login.ttf, first at PLAYER_LOGIN: first: font string true")
		contains(said, "+10 s: font string true, through a font object ")
		contains(said, "Outfit-Report.ttf, first when the report is made: first: font string true")
		contains(said, "the game's font takes a width of ")
		falsy(said:find("Zzzname", 1, true))
		for i, moment in ipairs(ns.FontTries.MOMENTS) do
			if moment.heard then
				eq(moment.object:GetFont(), "Interface\\AddOns\\" .. ADDON .. "\\" .. moment.file, i)
			end
		end
		deepEq(Mock.errors, {})
	end)
end)

describe("the ground behind the gallery", function()
	before_boot(function() load() end)

	local function ground() return rawget(_G, "AzerothKitGalleryBackdrop") end
	local function up() return ground() ~= nil and ground():IsVisible() end

	-- The theme's `bg`, opaque, as large as the screen, under every window and deaf to the mouse.
	local function covers(what)
		truthy(up(), what .. ": no ground")
		painted(ground().ground, "bg")
		eq(ground().ground:GetAlpha(), 1, what)
		deepEq({ ground():GetRect() }, { UIParent:GetRect() }, what)
		deepEq({ ground().ground:GetRect() }, { UIParent:GetRect() }, what)
		eq(ground():GetFrameStrata(), "BACKGROUND", what)
		falsy(Mock.Look(ground()).mouse, what)
	end

	it("is under the window of the look and goes with it, in every theme", function()
		falsy(up())
		command("look colours")
		looks(function(theme) covers("look " .. theme) end)
		window():Hide()
		falsy(up(), "the window is closed")
	end)

	it("is under the window of the components, the walk and each stop of the parts but those that need the world", function()
		command("components")
		covers("components")
		ns.Components.Close()
		falsy(up())
		command("walk")
		covers("walk")
		ns.Walk.Go(#ns.Walk.Stops)
		falsy(up(), "the player has to see whom to fight")
		ns.Walk.Go(1)
		covers("walk, again")
		ns.Walk.Stop()
		ns.Look.Close()
		falsy(up())
		for p, part in ipairs(ns.Stops) do
			for n, stop in ipairs(part.stops) do
				command("part " .. p)
				ns.Tour.Go(p, n)
				if part.world then falsy(up(), part.id .. " " .. stop.id) else covers(part.id .. " " .. stop.id) end
			end
		end
		ns.Tour.Stop()
		falsy(up(), "after the parts")
	end)

	it("is under the box of the report, of the kit and plain", function()
		for _, one in ipairs({ "report", "report plain" }) do
			command(one)
			covers(one)
			ns.Panel.Close()
			falsy(up(), one)
		end
	end)

	it("is away in a fight and comes back after it", function()
		command("look colours")
		Mock.EnterCombat()
		falsy(up())
		Mock.LeaveCombat()
		covers("after the fight")
	end)

	it("is away while the bars are over the real units", function()
		command("look bars")
		ns.Plates.on = true
		ns.Backdrop.Refresh()
		falsy(up())
		ns.Plates.Off()
		covers("plates off")
	end)

	it("is under windows whose own ground is opaque", function()
		command("look colours")
		eq(window().back:GetAlpha(), 1)
		command("components")
		local own = ns.Components.window.kit.ground
		painted(own, "surface-1")
		eq(own:GetAlpha(), 1)
	end)

	it("lets no script of the game scroll a page or the box of the report", function()
		local make, templates = CreateFrame, {}
		CreateFrame = function(kind, name, parent, template, ...)
			if kind == "ScrollFrame" and template then templates[#templates + 1] = template end
			return make(kind, name, parent, template, ...)
		end
		for _, id in ipairs(ns.Look.order) do command("look " .. id) end
		command("report plain")
		CreateFrame = make
		deepEq(templates, {})
		local page = ns.Look.pages.colours
		command("look colours")
		truthy(page.content:GetHeight() > page.scroll:GetHeight(), "a page longer than its room")
		page.pane:By(100)
		eq(page.pane:Offset(), 100)
		command("look texts")
		command("look colours")
		eq(page.pane:Offset(), 0, "a page is opened at its top")
	end)
end)
