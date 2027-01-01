-- The two folders of the addon on the mock client: the first is loaded at the start, the second when the reports are asked, with the tables and
-- the charts of the kit. It runs in the root of the addon, after `python tools/kit.py fetch`: python -X utf8 tools/kit.py test
Mock.Use("addons")

local core, module

local function start(saved)
	ExampleAddonDB = saved
	core, module = {}, {}
	Mock.AddOn("ExampleAddon_Reports", { loadOnDemand = true, load = function()
		Mock.LoadList("ExampleAddon_Reports/ExampleAddon_Reports.toc", "ExampleAddon_Reports", module)
	end })
	Mock.LoadList("ExampleAddon/ExampleAddon.toc", "ExampleAddon", core)
	Mock.Fire("PLAYER_LOGIN")
	return core.Kit
end

local function loaded() return (C_AddOns.IsAddOnLoaded("ExampleAddon_Reports")) end

local function open()
	local window, chart, fights = core.OpenReports()
	deepEq(Mock.errors, {}, "the folder loads and draws with no error")
	return window, chart, fights
end

local function choose(theme, textSize, scale, font)
	local Settings = core.Kit.Settings
	Settings.Set("theme", theme)
	Settings.Set("textSize", textSize)
	Settings.Set("scale", scale)
	Settings.Set("font", font)
end

-- Takes the region by the mouse and lets it go so far away.
local function pull(region, dx, dy)
	local x, y = region:GetCenter()
	local scale = region:GetEffectiveScale()
	Mock.MoveMouse(x * scale, y * scale)
	Mock.MouseDown(region)
	Mock.MoveMouse((x + dx) * scale, (y + dy) * scale)
	Mock.NextFrame()
	Mock.MouseUp(region)
end

local function row(fights, index) return fights.kit.rows:Of(index) end

-- The column of the numbers, as it is shown.
local function damage(fights)
	local out = {}
	for i = 1, 3 do out[i] = row(fights, i).kit.cells[2]:GetText() end
	return out
end

-- The first line of the chart has the colour of the theme in use, and the words of the table have the size and the font of the player.
local function wears(window, chart, fights, theme, scale, points, font)
	local Theme = core.Kit.Theme
	eq(core.Kit.Settings.Get("theme"), theme)
	local r, g, b = Theme.Colour("series-1")
	local have = Mock.Look(chart.kit.lines[1]).vertexColor
	near(have[1], r, 1e-6)
	near(have[2], g, 1e-6)
	near(have[3], b, 1e-6)
	r, g, b = Theme.Colour("text-1")
	have = Mock.Look(row(fights, 1).kit.cells[1]).textColor
	near(have[1], r, 1e-6)
	near(have[2], g, 1e-6)
	near(have[3], b, 1e-6)
	near(window:GetScale(), scale, 1e-6)
	local file, size = row(fights, 1).kit.cells[1]:GetFont()
	matches(file, font)
	near(size, points, 1e-6)
end

-- The points of a cell of the table at a size of the text, in the core alone: what the second folder has to show.
local function cellPoints(textSize)
	local Kit = core.Kit
	local chosen = Kit.Settings.Get("textSize")
	Kit.Settings.Set("textSize", textSize)
	local text = UIParent:CreateFontString()
	Kit.Theme.Font(text, "body-medium")
	local points = select(2, text:GetFont())
	Kit.Settings.Set("textSize", chosen)
	return points
end

describe("the folder of the reports", function()
	it("takes nothing before it is opened: no chart and no table is there", function()
		local Kit = start()
		falsy(loaded())
		raises(function() return Kit.Widgets.LineChart end, "is its family loaded")
		raises(function() return Kit.Widgets.Table end, "is its family loaded")
		isNil(rawget(Kit, "ChartData"))
		truthy(rawget(Kit, "Widgets").Window, "the windows are the core's")
	end)

	it("is loaded when it is asked, and uses the Kit of the first folder: no second copy", function()
		local Kit = start()
		local window, chart, fights = open()
		truthy(loaded())
		eq(module.Kit, Kit)
		isNil(module.KitSettings, "its media and settings are the core's")
		for _, name in ipairs({ "LineChart", "BarChart", "DonutChart", "RadarChart", "ScatterPlot", "Heatmap", "Table", "Progress" }) do
			truthy(Kit.Widgets[name], name)
		end
		truthy(window:IsOpen())
		truthy(chart:IsShown())
		truthy(fights:IsShown())
		eq(window:Content(), chart:GetParent())
		local _, loadedTwice = core.OpenReports()
		eq(loadedTwice, chart, "asked again, it is there")
		deepEq(Mock.errors, {})
	end)

	it("follows the theme, the size, the scale and the font chosen before it was loaded, and those chosen after", function()
		start()
		local small, large = cellPoints(100), cellPoints(130)
		truthy(large > small)
		choose("aurora", 130, 120, "readable")
		local window, chart, fights = open()
		wears(window, chart, fights, "aurora", 1.2, large, "AtkinsonHyperlegible")
		choose("comet", 100, 80, "kit")
		wears(window, chart, fights, "comet", 0.8, small, "Outfit")
		choose("nebula", 115, 100, "readable")
		wears(window, chart, fights, "nebula", 1, cellPoints(115), "AtkinsonHyperlegible")
		eq(fights:Get("size"), "md")
		deepEq(Mock.errors, {})
	end)

	it("keeps the place of its window and the order of its table, also after it gave everything back", function()
		start()
		local window, _, fights = open()
		pull(window:TitleBar(), -120, 60)
		local place = ExampleAddonDB["window.reports"]
		truthy(place, "the place is kept")
		Mock.Click(fights.kit.heads[2])
		deepEq(ExampleAddonDB["table.fights"], { column = "damage", descending = false })
		deepEq(damage(fights), { "280", "320", "410" })
		local saved = ExampleAddonDB
		core.CloseReports()
		local again, _, sorted = open()
		near(ExampleAddonDB["window.reports"].x, place.x, 0.1)
		deepEq(damage(sorted), { "280", "320", "410" })
		eq(again:GetScale(), 1)
		eq(ExampleAddonDB, saved)
	end)

	it("finds the place and the order kept the day before, when it is loaded", function()
		start({ ["window.reports"] = { x = -120, y = 60, width = 500, height = 420 }, ["table.fights"] = { column = "damage", descending = true } })
		local window, _, fights = open()
		eq(window:GetWidth(), 500)
		eq(window:GetHeight(), 420)
		local x = window:GetCenter()
		near(x, UIParent:GetWidth() / 2 - 120, 0.5)
		deepEq(damage(fights), { "410", "320", "280" })
	end)

	it("closes with Escape as the windows of the first folder do, the newer first", function()
		start()
		local first = core.ShowMain()
		local window = open()
		truthy(first:IsOpen() and window:IsOpen())
		Mock.Key("ESCAPE")
		falsy(window:IsOpen())
		truthy(first:IsOpen())
		Mock.Key("ESCAPE")
		falsy(first:IsOpen())
		core.OpenReports()
		truthy(window:IsOpen(), "the same window comes back")
		deepEq(Mock.errors, {})
	end)

	it("gives back what it holds: the next report is made of the same frames, and nothing listens for the old", function()
		local Kit = start()
		local window, chart, fights = open()
		Mock.Click(fights.kit.heads[2])
		core.CloseReports()
		falsy(window:IsShown())
		falsy(chart:IsShown())
		falsy(fights:IsShown())
		Kit.Settings.Set("table.fights", { column = "fight", descending = true })
		choose("comet", 130, 150, "readable")
		deepEq(Mock.errors, {})
		local frames = { [window] = true, [chart] = true, [fights] = true }
		local again, drawn, sorted = open()
		truthy(frames[again])
		truthy(frames[drawn])
		truthy(frames[sorted])
		deepEq(damage(sorted), { "280", "410", "320" }, "the order kept while it was away: by fight, the last first")
		wears(again, drawn, sorted, "comet", 1.5, cellPoints(130), "AtkinsonHyperlegible")
	end)

	-- Whether the game lets an addon load another in a fight is not known (docs/not-seen-in-the-game.md). This asks only that the files and
	-- what they make call nothing that the client refuses in a fight.
	it("calls nothing protected when it is loaded and drawn in a fight", function()
		start()
		Mock.EnterCombat()
		local window = open()
		truthy(window:IsOpen())
		choose("aurora", 130, 120, "readable")
		Mock.Key("ESCAPE")
		falsy(window:IsOpen())
		core.CloseReports()
		Mock.LeaveCombat()
		deepEq(Mock.blocked, {})
		deepEq(Mock.errors, {})
	end)
end)

-- What the kit says when the second folder did not do its part. In the game each file is an error of its own; here the first stops the list.
describe("a folder that cannot take the kit", function()
	local function lists(ns) Mock.LoadList("ExampleAddon_Reports/Libs/AzerothKitCharts/LineChart.xml", "ExampleAddon_Reports", ns) end

	it("says that it has no core, and no nil", function()
		start()
		raises(function() lists({}) end, "this family is of .+ and this folder has no core in ns%.Kit")
	end)

	it("says every time that the core is of another version, and what to do", function()
		local Kit = start()
		Kit.version = "0.9.0"
		local ns = { Kit = Kit }
		raises(function() lists(ns) end, "and this folder has the core of 0%.9%.0 in ns%.Kit%. Set ns%.Kit to the Kit of the core")
		raises(function() return ns.Kit.ChartData end, "the core of 0%.9%.0")
		raises(function() ns.Kit.ChartData = {} end, "one tag")
		isNil(rawget(Kit, "ChartData"), "the core is not touched")
		Kit.version = nil
		raises(function() lists({ Kit = Kit }) end, "the core of an older kit")
	end)

	it("says that a list is in two folders", function()
		start()
		open()
		raises(function()
			Mock.LoadList("ExampleAddon_Reports/Libs/AzerothKitData/Data.xml", "ExampleAddon_Third", { Kit = core.Kit })
		end, "the list Data is loaded by two folders")
	end)
end)
