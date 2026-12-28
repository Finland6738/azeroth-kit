-- The window of the components and the walk through them (K3.10), on the mock client: every component in every theme, one that raises,
-- each stop of each part, a walk broken off, started twice and cut by a /reload, a fight and the report. What is seen is for the game:
-- here is what opens, what comes back and what is written. The measures are in test_measures.lua.

local ADDON = "AzerothKitGallery"
local ns, Kit

-- What a test keeps for the next one, as the saved variable is kept by the game. Plain data only.
local across

local function game(saved)
	_G.SlashCmdList = {}
	_G.GetLocale = function() return "enUS" end
	_G.GetBuildInfo = function() return "1.60.1", "71619", "Dec 1 2026", 16001 end
	_G.UnitName = function() return "Zzzname Qqqsurname" end
	_G.GetRealmName = function() return "Wwwrealm Vvv" end
	_G.GetGuildInfo = function() return "Uuuguild" end
	Mock.MayAsk("AzerothKitGalleryDB")
	_G.AzerothKitGalleryDB = saved
end

local function load(saved)
	game(saved)
	ns = {}
	Mock.LoadList(ADDON .. "/" .. ADDON .. ".toc", ADDON, ns)
	Mock.Fire("PLAYER_LOGIN")
	Kit = ns.Kit
end

local function copy(value)
	if type(value) ~= "table" then return value end
	local out = {}
	for key, one in pairs(value) do out[key] = copy(one) end
	return out
end

local function command(text) SlashCmdList.AZEROTHKITGALLERY(text) end
local function panel() return AzerothKitGalleryWalk end
local function press(name) Mock.Click(panel()[name]) end
local function setting(key) return Kit.Settings.Get(key) end

local function said() return table.concat(Mock.output, "\n") end

local function report()
	command("report")
	local text = ns.Panel.Shown()
	ns.Panel.Close()
	return text
end

local function noNames(text)
	for _, name in ipairs({ "Zzzname", "Qqqsurname", "Wwwrealm", "Vvv", "Uuuguild" }) do
		falsy(text:find(name, 1, true), name .. " is in the report")
	end
end

local function clean()
	deepEq(Mock.errors, {})
	deepEq(Mock.blocked, {})
	deepEq(ns.Showcase.failed, {})
	eq(#Kit.Report, 0, table.concat(Kit.Report, "\n"))
end

-- Every component of the kit in the frames of `frame`, by its name.
local function found(frame, name, out, hidden)
	out = out or {}
	for _, child in ipairs({ frame:GetChildren() }) do
		local component = child.kit and child.kit.component
		if component and component.name == name and not child.kit.released and (hidden or child:IsVisible()) then
			out[#out + 1] = child
		end
		found(child, name, out, hidden)
	end
	return out
end

local function onScreen(name) return found(UIParent, name) end

-- The stop of this part and name.
local function goTo(part, id)
	for p, one in ipairs(ns.Stops) do
		if one.id == part then
			for n, stop in ipairs(one.stops) do
				if stop.id == id then
					truthy(ns.Tour.Start(p, false, n))
					Mock.Advance(1)
					return stop
				end
			end
		end
	end
	fail("no stop " .. part .. " " .. id)
end

local function heard(key) return panel().heard:GetText():find(ns.L[key], 1, true) ~= nil end

describe("the window of the components", function()
	before_boot(function() load() end)

	it("reaches every component of the registry, in every case, and in every theme, without an error", function()
		command("components")
		local window, page = ns.Components.window, ns.Components.page
		truthy(window:IsShown())
		eq(window.kit.component.name, "Window")
		for _, name in ipairs(Kit.Registry.Names()) do
			ns.Components.Show(name)
			ns.Components.Finish()
			eq(page.current, name)
			eq(ns.Components.list:Get("value"), name)
			contains(ns.Components.head:Get("text"), name)
			eq(#page.made, #page.plan, name)
			eq(#page.flow:Get("children"), #page.plan, name)
			local Component = Kit.Registry.Get(name)
			truthy(#page.cases >= #Component.variants, name)
			truthy(page.flow:GetHeight() > 0, name)
			for _, theme in ipairs(Kit.ThemeData.themes) do Kit.Settings.Set("theme", theme.id) end
			clean()
		end
	end)

	it("makes a large page a few cells at a frame", function()
		command("components Button")
		local page = ns.Components.page
		truthy(ns.Components.Busy())
		truthy(page.at <= 12, "more than twelve cells in the first frame: " .. page.at)
		local before = page.at
		Mock.NextFrame()
		truthy(page.at > before and page.at - before <= 12)
		Mock.Advance(3)
		falsy(ns.Components.Busy())
		eq(page.at, #page.plan)
		truthy(page.stats.frames >= math.ceil(#page.plan / 12))
		clean()
	end)

	it("makes fewer cells at a frame when they take long", function()
		local build = ns.Showcase.Build
		ns.Showcase.Build = function(...)
			Mock.Work(5)
			return build(...)
		end
		command("components Button")
		eq(ns.Components.page.at, 2)
		ns.Showcase.Build = build
		clean()
	end)

	it("shows a component that raises with its name, the others still work, and the report has the error", function()
		local real = rawget(Kit.Widgets, "Switch")
		rawset(Kit.Widgets, "Switch", function() error("boom in the switch") end)
		command("components switch")
		ns.Components.Finish()
		rawset(Kit.Widgets, "Switch", real)
		local words = {}
		for _, one in ipairs(found(ns.Components.window, "Text")) do words[#words + 1] = one:Get("text") or "" end
		contains(table.concat(words, "\n"), "Switch with-words sm: broken")
		truthy(#ns.Showcase.failed > 0)
		contains(ns.Showcase.failed[1], "boom in the switch")
		deepEq(Mock.errors, {})
		ns.Components.Show("Checkbox")
		ns.Components.Finish()
		truthy(#onScreen("Checkbox") > 3)
		local text = report()
		contains(text, "components that raised an error: ")
		contains(text, "boom in the switch")
	end)

	it("hides what a case that raises left half made", function()
		local make = ns.Cases.Make
		local half
		ns.Cases.Make = function(component, case, parent, words)
			if case.label ~= "with-words sm" then return make(component, case, parent, words) end
			half = CreateFrame("Frame", nil, parent)
			half:SetSize(10, 10)
			error("half way")
		end
		command("components Switch")
		ns.Components.Finish()
		ns.Cases.Make = make
		truthy(half)
		falsy(half:IsShown())
		contains(ns.Showcase.failed[1], "Switch with-words sm: ")
		deepEq(Mock.errors, {})
	end)

	it("does not open a menu or a list over the page: its button does", function()
		for _, name in ipairs({ "Menu", "Select" }) do
			command("components " .. name)
			ns.Components.Finish()
			local opened = 0
			for _, one in ipairs(found(ns.Components.window, name, {}, true)) do
				if one:Get("open") then opened = opened + 1 end
			end
			eq(opened, 0, name)
			local button
			for _, one in ipairs(found(ns.Components.window, "Button")) do
				if one:Get("text") == ns.L["SHOW_OVER"] and one:Get("variant") == "outline" then button = one end
			end
			truthy(button, name)
			-- what is scrolled out of sight does not open: the player has the button in sight when he presses it
			ns.Components.area:Reveal(button)
			Mock.Click(button)
			Mock.Advance(1)
			for _, one in ipairs(found(ns.Components.window, name, {}, true)) do
				if one:Get("open") then opened = opened + 1 end
			end
			eq(opened, 1, name)
			Mock.Key("ESCAPE")
		end
		clean()
	end)

	it("is changed from inside, is closed with Escape with what it opened, and opens again where it was", function()
		command("components Dialog")
		ns.Components.Finish()
		local window = ns.Components.window
		Mock.Click(ns.Components.lookButton)
		local look = ns.Components.page.look
		truthy(look:IsShown())
		eq(#found(look, "AppearanceForm"), 1)
		Kit.Settings.Set("scale", 120)
		near(window:GetScale(), 1.2, 1e-6)
		Kit.Settings.Set("scale", 100)
		Mock.Click(ns.Components.lookButton)
		eq(ns.Components.page.look, nil)
		Mock.Click(ns.Components.lookButton)
		Mock.Key("ESCAPE")
		eq(ns.Components.page.look, nil)
		truthy(window:IsShown())
		Mock.Click(ns.Components.lookButton)
		Mock.Click(window.kit.cross)
		falsy(window:IsShown())
		eq(ns.Components.page.look, nil)
		command("components")
		truthy(window:IsShown())
		eq(ns.Components.page.current, "Dialog")
		command("stop")
		falsy(window:IsShown())
		clean()
	end)

	it("opens in a fight and changes component there", function()
		Mock.EnterCombat()
		command("components")
		for _, name in ipairs(Kit.Registry.Names()) do
			ns.Components.Show(name)
			ns.Components.Finish()
		end
		Mock.LeaveCombat()
		clean()
	end)

	it("says it when there is no component of a name", function()
		command("components nothing")
		contains(said(), "no component of this name: nothing")
		eq(ns.Components.window, nil)
	end)
end)

-- What must be there at a stop, beside its window.
local THERE = {
	["windows move"] = function() eq(#onScreen("Window"), 1) eq(#onScreen("Navigation"), 1) end,
	["windows two"] = function() eq(#onScreen("Window"), 2) end,
	["over menu"] = function() eq(#onScreen("Select"), 2) eq(#onScreen("Menu"), 1) end,
	["over dialog"] = function() eq(#onScreen("Dialog"), 1) end,
	["over question"] = function() eq(#onScreen("Dialog"), 1) end,
	["over side"] = function() eq(#onScreen("SidePanel"), 1) end,
	["over toasts"] = function() truthy(#onScreen("Toast") >= 3) end,
	["over tips"] = function() eq(#onScreen("IconButton") >= 2, true) end,
	["fight protected"] = function() eq(#onScreen("Form"), 1) end,
	["typing boxes"] = function() eq(#onScreen("TextBox") >= 4, true) end,
	["typing copy"] = function() eq(#onScreen("CopyBox"), 2) end,
	["typing table"] = function()
		local rows = onScreen("Table")[1]
		eq(#rows:Get("rows"), 1000)
	end,
	["typing chartsmall"] = function() eq(#onScreen("LineChart"), 1) end,
	["things bars"] = function() eq(#onScreen("StatusBar"), 8) end,
	["things icons"] = function() eq(#onScreen("IconSlot"), 8) end,
	["things appearance"] = function() eq(#onScreen("AppearanceForm"), 1) end,
	["things form"] = function() eq(#onScreen("Form"), 1) end,
	["themes nebula"] = function() eq(#onScreen("LineChart"), 1) eq(#onScreen("Table"), 1) end,
	["themes browse"] = function() truthy(ns.Components.window:IsShown()) end,
}

describe("the walk through the components", function()
	before_boot(function() load() end)

	it("goes from the first to the last stop of each part, in the look of each stop, and gives the settings back", function()
		Kit.Settings.Set("theme", "comet")
		Kit.Settings.Set("textSize", 115)
		Kit.Settings.Set("scale", 90)
		Kit.Settings.Set("font", "game")
		local seen = 0
		for p, part in ipairs(ns.Stops) do
			truthy(part.minutes > 0 and part.minutes <= 8, part.id)
			command("part " .. p)
			for n, stop in ipairs(part.stops) do
				local id = part.id .. " " .. stop.id
				eq(ns.Tour.running.part, p, id)
				eq(ns.Tour.running.stop, n, id)
				Mock.Advance(1)
				truthy(panel():IsShown(), id)
				notNil(rawget(ns.L, "TOUR_" .. part.id .. "_" .. stop.id), id)
				eq(panel().look:GetText(), ns.L["TOUR_" .. part.id .. "_" .. stop.id])
				eq(setting("theme"), stop.theme or "nebula", id)
				eq(setting("palette"), stop.palette or "standard", id)
				eq(setting("scale"), stop.scale or 100, id)
				eq(setting("textSize"), stop.textSize or 100, id)
				eq(setting("highContrast"), stop.highContrast or false, id)
				eq(setting("font"), stop.font or "kit", id)
				eq(setting("animations"), stop.animations ~= false, id)
				eq(setting("effects"), stop.effects ~= false, id)
				truthy(#onScreen("Window") >= 1, id .. ": nothing to look at")
				if THERE[id] then THERE[id]() end
				clean()
				seen = seen + 1
				press("yes")
			end
			eq(ns.Tour.running, nil, part.id)
			falsy(panel():IsShown(), part.id)
			eq(setting("theme"), "comet", part.id)
			eq(setting("textSize"), 115, part.id)
			eq(setting("scale"), 90, part.id)
			eq(setting("font"), "game", part.id)
			eq(AzerothKitGalleryDB.kept, nil, part.id)
			eq(ns.Tour.Done(part), #part.stops, part.id)
		end
		truthy(seen > 30)
		-- nothing of a stop stays on the screen but the report
		eq(#onScreen("Window"), 1, "windows")
		eq(#onScreen("Dialog"), 0, "dialogs")
		eq(#onScreen("Table"), 0, "tables")
		local text = ns.Panel.Shown()
		contains(text, "part 1, windows: 6 as it should, 0 not, 0 skipped, 0 not seen")
		contains(text, "1.1 move: as it should be (")
		truthy(#text <= 30000)
		noNames(text)
		clean()
	end)

	it("has every word of the walk in both languages", function()
		local en, it = ns.L, {}
		for key, value in pairs(en) do it[key] = value end
		for _, part in ipairs(ns.Stops) do
			for _, stop in ipairs(part.stops) do notNil(rawget(en, "TOUR_" .. part.id .. "_" .. stop.id), stop.id) end
		end
		_G.GetLocale = function() return "itIT" end
		local other = { L = {} }
		for key, value in pairs(en) do other.L[key] = value end
		Mock.Load(ADDON .. "/Locales/itIT.lua", ADDON, other)
		local same = { TOUR_MENU = true }
		for key, value in pairs(en) do
			if not same[key] and (key:find("^TOUR_") or key:find("^PART_") or key:find("^HELP_1") or key:find("^COMPONENT")) then
				ne(other.L[key], value, key .. " is not in Italian")
			end
		end
	end)

	it("lists the parts, and says it when there is no part of a number", function()
		command("part")
		contains(said(), "Windows: 0 of 6 steps done")
		command("part 9")
		contains(said(), "no part of this number (1 to 6)")
		command("walk components 2")
		eq(ns.Tour.running.part, 2)
	end)

	it("is broken off and taken up again at the first stop with no answer, with the answers and notes of before", function()
		Kit.Settings.Set("theme", "aurora")
		command("part 1")
		panel().note:SetText("Zzzname says: the corner jumps")
		press("no")
		press("skip")
		press("stop")
		eq(ns.Tour.running, nil)
		falsy(panel():IsShown())
		eq(setting("theme"), "aurora")
		eq(#onScreen("Window"), 0)
		command("part 1")
		eq(ns.Tour.running.stop, 3)
		press("back")
		eq(ns.Tour.running.stop, 2)
		press("back")
		eq(panel().note:GetText(), "Zzzname says: the corner jumps")
		contains(panel().done:GetText(), "not as it should be")
		press("again")
		eq(#onScreen("Window"), 1)
		command("stop")
		eq(setting("theme"), "aurora")
		local text = report()
		contains(text, "1.1 move: NOT as it should be")
		contains(text, "note: <name> says: the corner jumps")
		contains(text, "1.2 large: skipped")
		contains(text, "not seen: 1.3 small, 1.4 reload, 1.5 gamescale, 1.6 two")
		noNames(text)
		clean()
	end)

	it("gives back what was there before the first part, when a part is started twice or another walk begins", function()
		Kit.Settings.Set("theme", "comet")
		goTo("themes", "aurora")
		eq(setting("theme"), "aurora")
		command("part 6")
		command("part 1")
		command("walk")
		eq(ns.Tour.running, nil)
		truthy(ns.Walk.running)
		eq(#onScreen("Window"), 0)
		command("part 1")
		falsy(ns.Walk.running)
		command("stop")
		eq(setting("theme"), "comet")
		eq(AzerothKitGalleryDB.kept, nil)
		clean()
	end)

	it("keeps Escape for its windows: the panel stays, and the walk goes on", function()
		goTo("over", "dialog")
		Mock.Key("ESCAPE")
		Mock.Key("ESCAPE")
		Mock.Advance(1)
		truthy(panel():IsShown())
		eq(ns.Tour.running.stop, 4)
		press("yes")
		eq(ns.Tour.running.stop, 5)
		clean()
	end)

	it("says what it sees by itself: Enter in the dialog, the pasted code, a scale that changes", function()
		goTo("over", "question")
		Mock.Advance(1)
		Mock.Key("ENTER")
		truthy(heard("TOUR_CONFIRMED"))
		goTo("typing", "copy")
		panel().note:SetText("KIT-COPY-1234")
		press("yes")
		goTo("windows", "gamescale")
		Mock.SetScreen(1920, 1080, 0.9)
		contains(panel().heard:GetText(), "the scale changed, now 0.90")
		press("yes")
		local text = report()
		contains(text, "seen: " .. ns.L["TOUR_PASTED"])
		contains(text, "seen: The game said the scale changed, now 0.90.")
		clean()
	end)

	it("goes on when a fight starts during a stop, and says it", function()
		goTo("over", "dialog")
		Mock.EnterCombat()
		contains(panel().heard:GetText(), "you are in a fight")
		press("yes")
		eq(ns.Tour.running.stop, 5)
		press("no")
		press("back")
		command("stop")
		eq(setting("theme"), "nebula")
		Mock.LeaveCombat()
		clean()
	end)

	it("places its button of the game only out of a fight, and leaves it there without a blocked call", function()
		Mock.EnterCombat()
		goTo("fight", "protected")
		contains(panel().heard:GetText(), ns.L["TOUR_WAIT_FIGHT"])
		eq(#onScreen("Form"), 0)
		Mock.LeaveCombat()
		Mock.Advance(1)
		eq(#onScreen("Form"), 1)
		local window = onScreen("Window")[1]
		truthy(window:IsProtected())
		Mock.EnterCombat()
		press("yes")
		eq(ns.Tour.running, nil)
		Mock.LeaveCombat()
		Mock.Advance(1)
		falsy(window:IsShown())
		clean()
		-- and another walk finds a window with nothing protected left in it
		goTo("windows", "move")
		falsy(onScreen("Window")[1]:IsProtected())
		command("stop")
		clean()
	end)

	it("goes through the boxes to write in with Tab", function()
		goTo("typing", "boxes")
		local boxes = onScreen("TextBox")
		eq(#boxes, 4)
		Mock.Click(boxes[1].kit.edit)
		for _, i in ipairs({ 2, 3, 4 }) do
			Mock.Key("TAB")
			truthy(boxes[i].kit.edit:HasFocus(), i)
		end
		command("stop")
		clean()
	end)

	it("leaves alone a thing a stop released by itself and another uses now", function()
		goTo("windows", "move")
		local stage = ns.Tour.Stage
		local first = stage.Make("Checkbox", UIParent, { text = "one" })
		first:Release()
		local again = Kit.Widgets.Checkbox(UIParent, { text = "two" })
		eq(again, first)
		command("stop")
		falsy(again.kit.released)
		again:Release()
		clean()
	end)

	it("goes on and says it when a scene raises", function()
		local real = rawget(Kit.Widgets, "Select")
		rawset(Kit.Widgets, "Select", function() error("no select today") end)
		goTo("over", "menu")
		rawset(Kit.Widgets, "Select", real)
		contains(panel().heard:GetText(), ns.L["TOUR_FAILED"])
		press("skip")
		eq(ns.Tour.running.stop, 2)
		command("stop")
		local text = report()
		contains(text, "the stop menu: ")
		contains(text, "no select today")
		deepEq(Mock.errors, {})
	end)

end)

describe("the box of the report", function()
	before_boot(function() load() end)

	it("is a window of the kit with a box that copies all", function()
		command("report")
		local text, window, box = ns.Panel.Shown()
		eq(window.kit.component.name, "Window")
		eq(box.kit.component.name, "CopyBox")
		eq(box:Get("value"), text)
		Mock.Click(box.kit.button)
		deepEq(Mock.Look(box.kit.field.kit.edit).highlight, { 0, -1 })
		Mock.Click(window.kit.cross)
		eq(ns.Panel.Shown(), nil)
		clean()
	end)

	it("is the plain box when the kit's fails, and when it is asked", function()
		local real = rawget(Kit.Widgets, "CopyBox")
		rawset(Kit.Widgets, "CopyBox", function() error("no copy box today") end)
		command("report")
		rawset(Kit.Widgets, "CopyBox", real)
		local text, box = ns.Panel.Shown()
		eq(box, AzerothKitGalleryReport)
		eq(box.edit:GetText(), text)
		eq(#onScreen("Window"), 0)
		contains(ns.Showcase.failed[1], "no copy box today")
		ns.Panel.Close()
		command("report plain")
		text, box = ns.Panel.Shown()
		eq(box, AzerothKitGalleryReport)
		contains(text, "Azeroth Kit gallery")
		deepEq(Mock.Look(box.edit).highlight, { 0, -1 })
		deepEq(Mock.errors, {})
	end)

	it("does not grow beyond what can be copied", function()
		for n = 1, 40 do
			local lines = {}
			for i = 1, 40 do lines[i] = string.rep("x", 60) end
			ns.Runner.results[n] = { check = ns.Checks[n], lines = lines }
		end
		local text = report()
		truthy(#text <= 30100, #text)
		contains(text, "shortened to be copied")
		contains(text, "(cut here: too long to be copied)")
		for n = 1, 40 do ns.Runner.results[n] = { check = ns.Checks[n], lines = { "T9 321" }, answer = "yes" } end
		ns.Runner.results[41] = { check = ns.Checks[41], lines = { string.rep("y", 31000) }, answer = "no" }
		text = report()
		truthy(#text <= 30100)
	end)

end)

-- Each of these has a client of its own, loaded once, with what the one before kept: as after a /reload.
describe("after a /reload", function()
	it("is cut by a /reload: what the player had chosen comes back at the entry", function()
		load()
		Kit.Settings.Set("theme", "comet")
		goTo("themes", "nebula")
		panel().note:SetText("half way")
		press("no")
		Mock.Fire("PLAYER_LOGOUT")
		across = copy(AzerothKitGalleryDB)
		eq(across.look.theme, "aurora")
	end)

	it("after it", function()
		load(copy(across))
		eq(setting("theme"), "comet")
		eq(ns.Tour.running, nil)
		eq(AzerothKitGalleryDB.kept, nil)
		contains(said(), "your settings are back")
		command("part 6")
		eq(ns.Tour.running.stop, 2)
		press("back")
		eq(panel().note:GetText(), "half way")
	end)

	it("asks a /reload at one stop, and goes on there after it", function()
		load()
		Kit.Settings.Set("theme", "aurora")
		goTo("windows", "reload")
		local window = onScreen("Window")[1]
		Kit.Settings.Set("window.gallery-reload", { x = 100, y = -50, width = 500, height = 360 })
		Mock.Advance(1)
		near(window:GetWidth(), 500)
		Mock.Fire("PLAYER_LOGOUT")
		across = copy(AzerothKitGalleryDB)
		notNil(across.tour.place)
	end)

	it("and finds the window where it was left", function()
		load(copy(across))
		Mock.Advance(3)
		truthy(ns.Tour.running)
		eq(ns.Tour.running.part, 1)
		eq(ns.Tour.running.stop, 4)
		truthy(panel():IsShown())
		near(onScreen("Window")[1]:GetWidth(), 500)
		contains(panel().heard:GetText(), ns.L["TOUR_PLACE_SAME"])
		press("yes")
		eq(ns.Tour.running.stop, 5)
		command("stop")
		eq(setting("theme"), "aurora")
		clean()
	end)

	it("says it when the window did not come back where it was", function()
		local saved = copy(across)
		saved.tour.place[1] = saved.tour.place[1] + 50
		load(saved)
		Mock.Advance(3)
		contains(panel().heard:GetText(), ns.L["TOUR_PLACE_MOVED"])
		command("stop")
	end)
	it("keeps the lines that ran and the walk through the look for after a /reload", function()
		load()
		command("walk")
		panel().note:SetText("said before")
		press("no")
		command("stop")
		ns.Runner.results[1] = { check = ns.Checks[1], lines = { "T9 321" } }
		Mock.Fire("PLAYER_LOGOUT")
		across = copy(AzerothKitGalleryDB)
	end)

	it("and has them after it", function()
		load(copy(across))
		local text = report()
		contains(text, "1. T9 -- ok")
		contains(text, "note: said before")
	end)
end)

describe("the stops that need a hand", function()
	before_boot(function() load() end)

	it("opens the menu of the square with the right button", function()
		goTo("over", "menu")
		local menu = found(ns.Components.window or UIParent, "Menu", {}, true)[1]
		truthy(menu)
		falsy(menu:Get("open"))
		Mock.Click(menu:GetParent(), "RightButton")
		Mock.Advance(1)
		truthy(menu:Get("open"))
		command("stop")
		falsy(menu:IsVisible())
		clean()
	end)

	it("keeps a form with a button of the game still in a fight, and lets it go after", function()
		goTo("fight", "protected")
		local window, form = onScreen("Window")[1], onScreen("Form")[1]
		truthy(window:IsProtected())
		truthy(form:IsProtected())
		local box = onScreen("Checkbox")[1]
		local field = onScreen("FormField")[1]
		Mock.EnterCombat()
		Mock.Click(box)
		truthy(field:IsShown())
		Mock.Click(window.kit.cross)
		truthy(window:IsShown())
		Mock.LeaveCombat()
		Mock.Advance(1)
		falsy(window:IsShown(), "window")
		window:Open()
		falsy(field:IsShown(), "field")
		command("stop")
		clean()
		goTo("fight", "protected")
		eq(#onScreen("Form"), 1)
		Mock.EnterCombat()
		command("stop")
		Mock.LeaveCombat()
		Mock.Advance(1)
		eq(#onScreen("Form"), 0)
		goTo("things", "form")
		falsy(onScreen("Window")[1]:IsProtected(), "protected still")
		command("stop")
		clean()
	end)
end)
