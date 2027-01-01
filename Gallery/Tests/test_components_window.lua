-- The window of the components (K3.10), on the mock client: every component in every theme, one that raises, and a fight. It is slow, so it
-- has a process of its own beside test_parts.lua.

local ADDON = "AzerothKitGallery"
local ns, Kit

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

local function command(text) SlashCmdList.AZEROTHKITGALLERY(text) end
local function said() return table.concat(Mock.output, "\n") end

local function report()
	command("report")
	local text = ns.Panel.Shown()
	ns.Panel.Close()
	return text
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

	-- nine of the ground (K3.24), nine of the legend, the tooltip and the wait (K3.25), twelve of more lines (K3.27) and six of
	-- areas (K3.28); the ten of the columns and bars (K3.26); the seven of the round ones (K3.29); the five of points, bubbles and the
	-- heatmap (K3.30)
	for component, count in pairs({ LineChart = 36, BarChart = 10, DonutChart = 4, RadarChart = 2, ProgressRing = 1,
		ScatterPlot = 4, Heatmap = 1 }) do
		it("shows the cases of a " .. component .. ", each drawn or waiting, in every theme", function()
			command("components " .. component)
			ns.Components.Finish()
			eq(#ns.Showcase.more[component], count)
			local page = ns.Components.page
			for _, theme in ipairs(Kit.ThemeData.themes) do
				Kit.Settings.Set("theme", theme.id)
				local cases = 0
				for i, entry in ipairs(page.plan) do
					if entry == ns.Showcase.more[component][cases + 1] then
						cases = cases + 1
						local chart = found(page.made[i], component, nil, true)[1] or page.made[i]
						-- the case of the small lines is a table of them: the first of its rows
						if chart.kit.options.loading then
							truthy(chart.kit.wait.bar or chart.kit.wait.skeleton, entry[1] .. " in " .. theme.id)
						else
							truthy(chart.kit.geometry or chart.kit.slices, entry[1] .. " in " .. theme.id)
						end
					end
				end
				eq(cases, count, theme.id)
			end
			clean()
		end)
	end

	it("draws every case of the points: they have a place on both axes", function()
		command("components ScatterPlot")
		ns.Components.Finish()
		local page, drawn = ns.Components.page, 0
		for i, case in ipairs(page.cases) do
			local chart = found(page.made[i], "ScatterPlot", nil, true)[1] or page.made[i]
			local options = chart.kit.options
			if not (options.loading or options.series[1] == nil) then
				truthy(chart.kit.geometry, case.label)
				drawn = drawn + 1
			end
		end
		truthy(drawn > 30, drawn)
		clean()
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
