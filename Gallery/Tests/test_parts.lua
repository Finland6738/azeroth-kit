-- The walk through the components (K3.10), on the mock client: each stop of each part, a walk broken off, started twice and cut by a
-- /reload, a fight and the report. What is seen is for the game: here is what opens, what comes back and what is written. The window of the
-- components is in test_components_window.lua, the measures are in test_measures.lua.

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
	Mock.Use("secure")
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

-- What must be there at a stop, beside its window.
local THERE = {
	["windows move"] = function() eq(#onScreen("Window"), 1) eq(#onScreen("Nav"), 1) end,
	["windows two"] = function() eq(#onScreen("Window"), 2) end,
	["windows half"] = function() near(onScreen("Window")[1]:GetScale(), 0.5) end,
	["windows double"] = function() near(onScreen("Window")[1]:GetScale(), 2) end,
	["over menu"] = function() eq(#onScreen("Select"), 2) eq(#onScreen("Menu"), 1) end,
	["over dialog"] = function() eq(#onScreen("Dialog"), 1) end,
	["over question"] = function() eq(#onScreen("Dialog"), 1) end,
	["over side"] = function() eq(#onScreen("Drawer"), 1) end,
	["over toasts"] = function() truthy(#onScreen("Toast") >= 3) end,
	["over tips"] = function() eq(#onScreen("IconButton") >= 2, true) end,
	["fight protected"] = function() eq(#onScreen("Form"), 1) end,
	["typing boxes"] = function() eq(#onScreen("TextBox") >= 4, true) end,
	["typing area"] = function()
		eq(#onScreen("TextArea"), 1)
		falsy(onScreen("ScrollArea")[1].kit.pane.bar:IsShown(), "both boxes are seen whole")
	end,
	["typing copy"] = function()
		eq(#onScreen("CopyBox"), 2)
		falsy(onScreen("ScrollArea")[1].kit.pane.bar:IsShown(), "all is seen")
	end,
	["typing table"] = function()
		local rows = onScreen("Table")[1]
		eq(#rows:Get("rows"), 1000)
	end,
	["typing chartsmall"] = function() eq(#onScreen("LineChart"), 1) end,
	["typing chartnames"] = function()
		eq(#onScreen("LineChart"), 1)
		truthy(onScreen("LineChart")[1].kit.ground.leftName[1]:IsShown())
	end,
	["typing chartcolumns"] = function()
		eq(#onScreen("BarChart"), 1)
		truthy(onScreen("BarChart")[1].kit.bars.count > 0, "no column is drawn")
	end,
	["typing chartlines"] = function() eq(#onScreen("LineChart"), 5) end,   -- the three lines, and one small in each of four rows
	["typing chartareas"] = function() eq(#onScreen("LineChart"), 2) end,
	["typing chartround"] = function() eq(#onScreen("DonutChart"), 2) end,
	["typing chartpoints"] = function() eq(#onScreen("ScatterPlot"), 1) eq(#onScreen("Heatmap"), 1) end,
	["things shapes"] = function() eq(#onScreen("Button") >= 1, true) end,
	["things bars"] = function() eq(#onScreen("StatusBar"), 11) end,
	["things icons"] = function() eq(#onScreen("IconSlot"), 9) end,
	["things appearance"] = function() eq(#onScreen("AppearanceForm"), 1) end,
	["things form"] = function() eq(#onScreen("Form"), 1) end,
	["things onteal"] = function() eq(#onScreen("Switch"), 1) eq(#onScreen("Tabs"), 1) eq(#onScreen("Spinner"), 1) end,
	["things ontheme"] = function() eq(#onScreen("Switch"), 1) eq(#onScreen("Tabs"), 1) eq(#onScreen("Spinner"), 1) end,
	["themes nebula"] = function() eq(#onScreen("LineChart"), 1) eq(#onScreen("Table"), 1) end,
	["frames unit"] = function() truthy(AzerothKitGalleryUnit:IsVisible()) end,
	["frames boss"] = function() eq(#onScreen("StatusBar"), 11) end,
	["frames bars"] = function() eq(#onScreen("StatusBar"), 20) end,   -- health and resource of five, health of ten
	["units members"] = function() eq(#onScreen("UnitFrame"), 49) end,   -- the made-up ones, that of a cast and your own
	["units moved"] = function() truthy(select(2, Kit.UnitSet.Get("player")).button:IsVisible()) end,
	["units yours"] = function() truthy(AzerothKitGalleryOwn:IsVisible()) end,
	["themes browse"] = function() truthy(ns.Components.window:IsShown()) end,
}

describe("the walk through the components", function()
	before_boot(function() load() end)

	it("goes from the first to the last stop of each part, in the look of each stop, and gives the settings back", function()
		Kit.Settings.Set("theme", "comet")
		Kit.Settings.Set("textSize", 115)
		Kit.Settings.Set("scale", 90)
		Kit.Settings.Set("font", "game")
		Kit.Settings.Set("activeColour", "theme")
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
				eq(setting("activeColour"), stop.activeColour or "teal", id)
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
			eq(setting("activeColour"), "theme", part.id)
			eq(AzerothKitGalleryDB.kept, nil, part.id)
			eq(ns.Tour.Done(part), #part.stops, part.id)
		end
		truthy(seen > 30)
		-- nothing of a stop stays on the screen but the report
		eq(#onScreen("Window"), 1, "windows")
		eq(#onScreen("Dialog"), 0, "dialogs")
		eq(#onScreen("Table"), 0, "tables")
		local text = ns.Panel.Shown()
		contains(text, "part 1, windows: 8 as it should, 0 not, 0 skipped, 0 not seen")
		contains(text, "1.1 move: as it should be (")
		truthy(#text <= 30000)
		noNames(text)
		clean()
	end)

	it("writes what the client said of each see-through ground at four moments, also when the step is shown again", function()
		goTo("things", "shapes")
		press("again")
		Mock.Advance(1)
		local button = onScreen("Button")[1]
		Mock.Hover(button)
		Mock.Unhover(button)
		press("yes")
		local lines = ns.Tour.Result(ns.Stops[5], ns.Stops[5].stops[1]).got
		contains(lines[#lines - 5], "a point is ")
		for i, name in ipairs({ "D", "E", "F", "G", "H" }) do
			local line = lines[#lines - 5 + i]
			contains(line, "ground " .. name .. ", ")
			for _, moment in ipairs({ "made", "a frame later", "entry ended" }) do
				contains(line, moment .. ": colour 0.953 0.933 0.969 0.120, alpha 0.120, around ")
			end
			contains(line, name == "H" and "pointer: colour" or "the pointer never came")
			contains(line, "around 1.000")
		end
		press("stop")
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
		contains(said(), "Windows: 0 of 8 steps done")
		command("part 9")
		contains(said(), "no part of this number (1 to 8)")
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
		local function toPaste()
			for _, one in ipairs(onScreen("TextArea")) do
				if not one.kit.flags.readonly then return one.kit.edit end
			end
		end
		press("skip")
		contains(report(), "seen: " .. ns.L["TOUR_NOT_PASTED"])
		goTo("typing", "copy")
		Mock.Click(toPaste())
		toPaste():SetCursorPosition(0)
		falsy(heard("TOUR_NOT_PASTED"))
		Mock.Type("KIT-COPY-1234")
		truthy(heard("TOUR_PASTED_BESIDE"))
		for _ = 1, 13 do Mock.Key("BACKSPACE") end
		toPaste():SetCursorPosition(#toPaste():GetText())
		while toPaste():GetText() ~= "" do Mock.Key("BACKSPACE") end
		Mock.Type("KIT-COPY-1234")
		truthy(heard("TOUR_PASTED"))
		Mock.Click(onScreen("Window")[1].kit.cross)   -- closed before the answer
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

	it("writes in the report what the pointer did in each box, pane and bar, and nothing of what was written", function()
		Mock.CursorAgain(true)
		_G.GetMouseFoci = function() return { Mock.Under(select(1, GetCursorPosition()), select(2, GetCursorPosition()), "mouse") } end
		goTo("typing", "area")
		local area = onScreen("TextArea")[1]
		local edit, pane = area.kit.edit, area.kit.pane
		Mock.Hover(edit)
		Mock.NextFrame()
		Mock.Click(edit)
		Mock.NextFrame()
		Mock.Select(edit, 3, 40)
		Mock.Type("Secretword")
		Mock.NextFrame()
		Mock.Wheel(pane.content, -1)
		Mock.NextFrame()
		Mock.NextFrame()
		local went = pane:Offset()
		truthy(went > 0)
		press("no")
		goTo("typing", "wheel")
		-- the bar of the list, pressed where it is on the screen, and a row
		local list = onScreen("List")[1]
		local bar = list.kit.pane.bar
		local scale = bar:GetEffectiveScale()
		local x, y = (bar:GetLeft() + 7) * scale, (bar:GetTop() - 5) * scale
		eq(Mock.PressAt(x, y), bar)
		Mock.NextFrame()
		Mock.MoveMouse(x, y - 40 * scale)
		Mock.NextFrame()
		Mock.MouseUp(bar)
		Mock.NextFrame()
		Mock.NextFrame()
		local at = list.kit.pane:Offset()
		truthy(at > 0)
		Mock.MouseUp(Mock.PressAt((list:GetLeft() + 30) * scale, (list:GetTop() - 40) * scale))
		press("yes")
		command("stop")
		-- what is done after the stop is not counted, and raises nothing
		goTo("typing", "boxes")
		Mock.Click(onScreen("TextBox")[1].kit.edit)
		command("stop")
		local text = report()
		contains(text, "seen: box TextArea: pointer came 3, presses 2 (")
		contains(text, "releases 2; keyboard taken 1, lost 0, there now yes; written 10; cursor told ")
		contains(text, "within a frame of a wheel 2; held: cursor went 37 bytes at most, 37 at the end")
		contains(text, ("wheel 1 (moved 1, undone 0, at its end 0, still 0; last at "))
		contains(text, "seen: bar List: pointer came 0, presses 1 (1 made over it, last at 7,5 of ")
		contains(text, ("thumb taken 1, grab 5, hand 40 (up 0, down 40), offset 0 > %.0f (between 0 and %.0f), a frame later %.0f"):format(at,
			at, at))
		contains(text, "seen: pane ScrollArea: ")
		contains(text:match("4%.4 wheel.*"), " 336 seen", "the page is as high as its window, also when it is used again")
		truthy(text:find("pane List: [^\n]* presses on what it holds 1\n"))
		contains(text, "GetMouseFoci at a press: Button of List 2; a frame later, held: Button of List 1")
		falsy(text:match("4%.4 wheel.*"):find("TextArea", 1, true), "what an earlier stop left is not counted")
		falsy(text:find("Secretword", 1, true))
		noNames(text)
		clean()
	end)

	it("counts apart what comes before and after the first letter, in the box of the kit and in the plain one of the game", function()
		goTo("typing", "area")
		local edit = onScreen("TextArea")[1].kit.edit
		local plain
		local function look(frame)
			for _, child in ipairs({ frame:GetChildren() }) do
				if child.galleryName then plain = child end
				look(child)
			end
		end
		look(onScreen("Window")[1])
		eq(plain:GetText(), edit:GetText(), "the same words")
		for _, box in ipairs({ edit, plain }) do
			Mock.Click(box)
			for _ = 1, 10 do Mock.NextFrame() end
			ne(Mock.Select(box, 3, 40), "")
			Mock.Type("Secretword")
			for _ = 1, 5 do Mock.NextFrame() end
			ne(Mock.Select(box, 50, 40), "")
		end
		-- somebody writes on the box while the button is held
		Mock.MouseDown(plain)
		plain:SetHeight(300)
		Mock.NextFrame()
		Mock.MouseUp(plain)
		press("no")
		-- and at another stop nothing is counted
		plain:SetHeight(200)
		command("stop")
		local text = report()
		local kit = text:match("seen: box TextArea: .-\n(.-)seen: box GameBox")
		local game = text:match("seen: box GameBox: .-\n(.-)seen: pane")
		contains(kit, "before the first letter: keyboard for 1.")
		contains(kit, "cursor told 1")
		contains(kit, "presses 2, held: cursor went 37 bytes at most, hand 0 at most; written on it: ")
		contains(kit, "after the first letter: keyboard for ")
		contains(kit, "presses 1, held: cursor went 10 bytes at most")
		eq(select(2, kit:gsub("while the button was held: nothing", "")), 2, kit)
		contains(game, "written on it: nothing; of that while the button was held: nothing")
		contains(game, "presses 2, held: cursor went 10 bytes at most, hand 0 at most; written on it: SetHeight 1; of that while the button was "
			.. "held: SetHeight 1")
		contains(game, "OnSizeChanged 1")
		falsy(text:find("Secretword", 1, true))
		clean()
		-- the plain box is one, and waits out of the way
		falsy(plain:IsVisible())
		goTo("typing", "area")
		truthy(plain:IsVisible())
		contains(report(), "seen: box GameBox: ")
		command("stop")
		clean()
	end)

	it("says when the wheel is undone, when it reaches the window alone, and when the client does not say what is under the pointer", function()
		goTo("typing", "area")
		local pane = onScreen("TextArea")[1].kit.pane
		Mock.Wheel(pane.content, -1)
		pane:To(0)
		Mock.NextFrame()
		Mock.NextFrame()
		Mock.Wheel(onScreen("Window")[1], 1)
		Mock.Click(onScreen("TextArea")[1].kit.edit)
		press("skip")
		goTo("typing", "copy")
		Mock.Click(panel().note)
		Mock.Type("KIT-COPY-1234")
		press("yes")
		local text = report()
		contains(text, "moved 1, undone 1, at its end 0")
		contains(text, "wheel that nothing took but the window: 1")
		contains(text, "GetMouseFoci at a press: the client does not say 1")
		contains(text, "seen: box TextBox, read only: ")
		contains(text, "seen: box TextArea: ")
		contains(text, "seen: box TextArea 2, read only: ")
		contains(text, "box the note of the panel: ")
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
		local field = onScreen("Field")[1]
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
