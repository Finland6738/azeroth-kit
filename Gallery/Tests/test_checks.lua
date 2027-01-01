-- The gallery on the mock client, loaded as the game loads it: its command, every automatic check, the ones that need the owner with
-- clicks in place of them, and the report. It says which checks the mock client cannot answer.

Mock.Use("addons", "chat", "guild", "items", "player", "screens", "spells")   -- lines 60 to 62, 66 to 69, and 51

local ADDON = "AzerothKitGallery"
local ns

-- What the mock client does not give, set by the test. The player's name, realm and guild are there to see that no report holds them.
local function game()
	_G.SlashCmdList = {}
	_G.GetLocale = function() return "enUS" end
	_G.GetBuildInfo = function() return "1.60.1", "71619", "Dec 1 2026", 16001 end
	_G.UnitName = function() return "Zzzname", "Qqqsurname" end   -- V12
	_G.GetRealmName = function() return "Wwwrealm Vvv" end
	_G.GetGuildInfo = function() return "Uuuguild" end
	Mock.Guild({ name = "Uuuguild", ranks = { "Leader" } })   -- after the names: you are in the roster with them
	Mock.Item(19019, { name = "Aaaa" })
	Mock.MissingFile("Interface\\Icons\\KitNoSuchIcon")   -- line 59
	Mock.MayAsk("AzerothKitGalleryDB")
	Mock.AddOn(ADDON, { memory = 2809 })   -- lines 66 and 67
end

-- `broken`: an error of the game while the addon loads, raised before PLAYER_LOGIN.
local function load(broken)
	game()
	ns = {}
	Mock.LoadList(ADDON .. "/" .. ADDON .. ".toc", ADDON, ns)
	if type(broken) == "string" then CallErrorHandler(broken) end
	Mock.Fire("PLAYER_LOGIN")
	-- the measures that "auto" takes after its lines have tests of their own (test_parts.lua), and take long here
	ns.Measures.Run = function(done) done() end
	-- the font proof asks again for some seconds (FontTries.lua): its last copy now, and time for all, so no timer of its own is left
	ns.FontTries.Ask(#ns.FontTries.MOMENTS)
	Mock.Advance(20)
end

local function command(text) SlashCmdList.AZEROTHKITGALLERY(text) end

-- The lines the mock client cannot answer, why, and what is seen instead: they are asked to the game.
local CANNOT = {
	[10] = { "DIFFERENT", "time does not pass inside a frame of the mock client: C3 and C2 stay 0" },
}
-- The facts nobody knows: what the mock client does with them is to refuse.
local REFUSED = { [8] = "E12", [68] = "Z18" }

local function result(n) return ns.Runner.results[n] end
local function mark(n) return ns.Runner.Mark(result(n)) end

local function runAll()
	command("auto")
	Mock.Advance(60)
	Mock.ClearErrors()      -- the lines 2 and 6 raise on purpose
end

describe("the gallery", function()
	before_boot(function() load() end)

	it("loads the kit whole, hears no error and writes nothing in the report of the kit", function()
		notNil(ns.Kit.Theme)
		notNil(ns.Kit.Keys)
		notNil(ns.Kit.Motion)
		eq(#ns.Errors.loading, 0)
		eq(#ns.Kit.Report, 0)
		truthy(ns.Errors.heard)
	end)

	it("lists what it can do", function()
		command("")
		contains(table.concat(Mock.output, "\n"), "/kitg auto")
		contains(table.concat(Mock.output, "\n"), "/kitg stop")
	end)

	it("has each line of the document once, with a text for who has to do something", function()
		eq(#ns.Checks, 69)
		for n, check in ipairs(ns.Checks) do
			eq(check.n, n)
			if check.mode == "eye" then
				notNil(rawget(ns.L, "DO_" .. n), "DO_" .. n)
				notNil(rawget(ns.L, "LOOK_" .. n), "LOOK_" .. n)
			end
		end
	end)

	it("runs every automatic check, and says which ones the mock client cannot answer", function()
		runAll()
		for _, check in ipairs(ns.Checks) do
			if check.mode == "auto" then
				notNil(result(check.n), "line " .. check.n .. " did not run")
				local is, cannot = mark(check.n), CANNOT[check.n]
				local said = "line " .. check.n .. " (" .. table.concat(result(check.n).lines, " / ") .. ")"
				if cannot then
					eq(is, cannot[1], said .. ": " .. cannot[2])
				else
					ne(is, "DIFFERENT", said)
					ne(is, "FAILED", said)
				end
			end
		end
		for n, id in pairs(REFUSED) do
			local found = false
			for _, line in ipairs(result(n).lines) do
				if line:find("^" .. id .. " ") and line:find("false") then found = true end
			end
			truthy(found, "line " .. n .. ": the mock client refuses " .. id)
		end
	end)

	it("leaves nothing shown, waiting or ticking", function()
		-- what the kit makes once for its windows stays: it is made by the first
		command("report")
		ns.Panel.Close()
		local before = select("#", UIParent:GetChildren())
		runAll()
		eq(Mock.PendingTimers(), 0)
		local shown = {}
		for i, frame in ipairs({ UIParent:GetChildren() }) do
			local _, box = ns.Panel.Shown()
			if i > before and frame:IsShown() and frame ~= box then shown[#shown + 1] = frame:GetName() or "?" end
		end
		deepEq(shown, {})
	end)

	it("runs the automatic checks a second time with the same answers", function()
		runAll()
		local first = {}
		for n in pairs(ns.Runner.results) do first[n] = mark(n) end
		runAll()
		for n, is in pairs(first) do eq(mark(n), is, "line " .. n) end
	end)

	it("goes on when a check raises or a callback of it does", function()
		ns.Checks[1].code = "/run error('the first line is broken')"
		ns.Checks[2].code = "/run C_Timer.After(.1,function() local x=nil x.y=1 end)"
		runAll()
		eq(mark(1), "FAILED")
		eq(mark(2), "DIFFERENT")
		contains(result(2).lines[1], "error: ")
		eq(mark(15), "ok")
	end)

	it("shows the report in a box to copy, with the client, the errors and the answers, and no name", function()
		ns.Checks[15].code = [[/run print("W3",true,"W16",UnitName("player"),GetRealmName(),GetGuildInfo("player"))]]
		runAll()
		local text, box = ns.Panel.Shown()
		truthy(box:IsShown())
		contains(text, "WoW 1.60.1, build 71619, interface 16001, enUS")
		contains(text, "errors while loading: none")
		contains(text, "what the kit wrote in its report: none")
		contains(text, "fonts of the kit: all 11 are there; widths through a font object: ")
		contains(text, "1. T9 -- ok")
		contains(text, "expected: `T9 321`")
		contains(text, "got: T9 321")
		contains(text, "7. E1 E10 -- a line for the chat, which /kitg paste gives alone: from /run to the end of the next line\n"
			.. ns.Checks[7].code .. "\n   expected: ")
		for _, name in ipairs({ "Zzzname", "Qqqsurname", "Wwwrealm", "Vvv", "Uuuguild" }) do
			falsy(text:find(name, 1, true), name .. " is in the report")
		end
		contains(text, "got: W3 true W16 <name>")
		eq(AzerothKitGalleryDB.report, text)
	end)

	it("gives to copy the line to paste and nothing else", function()
		command("paste")
		local text = ns.Panel.Shown()
		eq(text, ns.Checks[7].code)
		falsy(text:find("\n", 1, true))
		truthy(text:find("^/run "))
		notNil(loadstring((text:gsub("^/run ", ""))))
	end)
end)

local function guide() return AzerothKitGalleryGuide end
local function press(name) Mock.Click(guide()[name]) end

describe("the checks that need the owner", function()
	before_boot(function() load() end)

	it("start with the bars: 45 to 53, 64 and 65, one after the other, and end with the report", function()
		command("bars")
		truthy(guide():IsShown())
		local seen = {}
		while ns.Runner.Current() do
			local check = ns.Runner.Current()
			seen[#seen + 1] = check.n
			if check.mode == "auto" then
				Mock.Advance(check.wait + 0.5)
			else
				truthy(guide().go:IsShown(), "line " .. check.n)
				falsy(guide().yes:IsShown(), "line " .. check.n)
				press("go")
				truthy(guide().yes:IsShown(), "line " .. check.n)
				Mock.Advance(10)
				press(check.n == 52 and "skip" or "yes")
			end
		end
		Mock.ClearErrors()
		deepEq(seen, { 45, 46, 47, 48, 49, 50, 51, 52, 53, 64, 65 })
		falsy(guide():IsShown())
		eq(mark(45), "ok")
		eq(mark(46), "ok")
		eq(mark(47), "ok")
		eq(mark(52), "skipped")
		local text = ns.Panel.Shown()
		contains(text, "45. V1 -- ok, owner: yes")
		contains(text, "52. V7 -- skipped, owner: skip")
		Mock.NextFrame()   -- the kit puts a see-through colour again at the next frame,
		Mock.NextFrame()   -- and once more for one that was painted in that frame
		eq(Mock.PendingTimers(), 0)
	end)

	it("go on from one to the next, also when a line cannot run here", function()
		command("eye")
		local n, latest = 0, nil
		while ns.Runner.Current() do
			local check = ns.Runner.Current()
			n, latest = n + 1, check.n
			if check.mode == "auto" then
				Mock.Advance(check.wait + 0.5)
			else
				press("go")
				Mock.Advance(1)
				press("yes")
			end
			truthy(n <= 30, "it does not end")
		end
		Mock.ClearErrors()
		eq(n, 11 + 13)
		eq(latest, 40, "the line that asks a /reload is the last one")
		falsy(guide():IsShown())
	end)

	it("run one line alone, and stop when asked", function()
		command("line 16")
		eq(ns.Runner.Current().n, 16)
		press("go")
		Mock.Fire("MODIFIER_STATE_CHANGED", "LSHIFT", 1)
		Mock.Advance(6)
		eq(guide().heard:GetText(), "The line printed:\nW9 21")
		press("yes")
		eq(mark(16), "ok")
		command("line 41")
		press("go")
		command("stop")
		falsy(guide():IsShown())
		eq(mark(41), "skipped")
		Mock.NextFrame()
		eq(Mock.PendingTimers(), 0)
		command("line 7")
		contains(table.concat(Mock.output, "\n"), "no line of this number")
	end)

	it("hear the mouse and the keys the lines ask", function()
		command("line 26")
		press("go")
		local square = select("#", UIParent:GetChildren())
		Mock.Advance(1)
		press("yes")
		eq(mark(26), "ok")
		truthy(square > 0)
		command("line 28")
		press("go")
		Mock.Key("B")
		Mock.Advance(9)
		press("yes")
		eq(mark(28), "ok")
	end)

	it("do not let a timer of a line that is over run later", function()
		command("line 45")
		press("go")
		press("skip")
		Mock.Advance(30)
		eq(Mock.PendingTimers(), 0)
		eq(#Mock.errors, 0)
	end)
end)

describe("what goes wrong", function()
	it("an error while loading is at the start of the report, one of another addon is only counted", function()
		load("Interface/AddOns/AzerothKitGallery/Libs/AzerothKit/UI/Theme.lua:1: broken")
		CallErrorHandler("Interface/AddOns/Other/Core.lua:1: not ours")
		Mock.ClearErrors()
		command("report")
		local text = ns.Panel.Shown()
		contains(text, "errors while loading: 1\n  Interface/AddOns/AzerothKitGallery/Libs/AzerothKit/UI/Theme.lua:1: broken")
		contains(text, "errors of other addons: 1")
		truthy(text:find("errors while loading", 1, true) < text:find("result: ", 1, true))
	end)

	it("a call the game blocks while a line runs is in that line", function()
		load()
		command("line 30")
		press("go")
		Mock.Fire("ADDON_ACTION_BLOCKED", "AzerothKitGallery", "CreateFrame()")
		Mock.Fire("ADDON_ACTION_BLOCKED", "Other", "Show()")
		press("yes")
		eq(result(30).lines[1], "error: AzerothKitGallery: blocked CreateFrame() (ADDON_ACTION_BLOCKED)")
		eq(#result(30).lines, 1)
		eq(mark(30), "DIFFERENT")
	end)
end)

describe("line 51 and the errors of what runs later", function()
	local function armour()
		_G.UnitArmor = function() return secretwrap(1) end   -- V6: in a fight, also your own
		_G.UnitResistance = function() return 0 end
	end
	local function run(n)
		command("line " .. n)
		press("go")
		Mock.Advance(10)
		press("yes")
		return result(n).lines
	end

	it("line 51 prints one line and raises nothing when the auras are refused", function()
		load()
		armour()
		Mock.AurasSecret(true)
		deepEq(run(51), { "V6 true false true false false" })
		eq(mark(51), "ok")
		eq(#Mock.errors, 0)
	end)

	it("line 51 says that the auras could be read, where they can", function()
		load()
		armour()
		Mock.AurasSecret(false)
		deepEq(run(51), { "V6 true false true true nil" })
	end)

	it("an error with no place in its message stays in its line, and the client shows nothing", function()
		load()
		ns.Checks[51].code = "/run C_Timer.After(1,function()error('Auras cannot be accessed',0)end)"
		deepEq(run(51), { "error: Auras cannot be accessed" })
		eq(mark(51), "DIFFERENT")
		eq(#Mock.errors, 0)
	end)

	it("line 52 with no control keeps its error in its line", function()
		load()
		_G.C_LossOfControl = { GetActiveLossOfControlDataByUnit = function() end }
		local lines = run(52)
		eq(#lines, 1)
		contains(lines[1], "error: ")
		eq(#Mock.errors, 0)
	end)

	it("takes the error of a script whose place is written between brackets", function()
		load()
		command("line 30")
		press("go")
		CallErrorHandler("[=check30]:1: broken")
		CallErrorHandler('[string "=check30"]:1: broken too')
		Mock.ClearErrors()
		press("yes")
		deepEq(result(30).lines, { "error: broken", "error: broken too" })
	end)
end)

describe("what a line says late", function()
	it("goes to its own line, not to the one that runs", function()
		load()
		-- the frame of line 1 is made past the gallery, so that nothing stops its animation when the line is over
		ns.Checks = {
			{ n = 1, mode = "auto", ids = {}, wait = 0.1, expected = "",
				code = [[/run local g=_G.CreateFrame("Frame"):CreateAnimationGroup()g:CreateAnimation("Alpha"):SetDuration(1)g:SetScript("OnFinished",function()print("late")end)g:Play()]] },
			{ n = 2, mode = "auto", ids = {}, wait = 3, expected = "", code = [[/run KitShared=1 print("second",KitShared)]] },
		}
		command("auto")
		Mock.Advance(5)
		Mock.ClearErrors()
		eq(result(1).lines[1], "late")
		eq(#result(2).lines, 1)
		eq(result(2).lines[1], "second 1")
		eq(rawget(_G, "KitShared"), nil)
	end)
end)
