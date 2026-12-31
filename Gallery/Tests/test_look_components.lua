-- The page of the components in the window of the look, on the mock client: every component in every case and look. It is slow, so it has a
-- process of its own beside test_look.lua, and the runner divides it: each `describe` is in one of its parts.
-- run_tests: parts 3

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
	Mock.LoadList(ADDON .. "/" .. ADDON .. ".toc", ADDON, ns)
	Mock.Fire("PLAYER_LOGIN")
	Kit = ns.Kit
end

local function command(text) SlashCmdList.AZEROTHKITGALLERY(text) end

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

before_boot(function() load() end)

-- The two that go through every component are slow: each is in a group, and so in a part, of its own.
describe("the page of the components in every look", function()
	it("shows every component that is registered, in every case of its description, and in every look", function()
		command("look components")
		local page, names = ns.ComponentsPage, Kit.Registry.Names()
		truthy(names[1], "no family is loaded")
		for _, name in ipairs(names) do
			page.Show(name)
			ns.Look.Refresh()
			local shown = texts(ns.Look.pages.components.content)
			truthy(shown[name], name)
			local cases = 0
			for _, variant in ipairs(Kit.Registry.Get(name).variants) do
				for _, case in ipairs(page.cases) do
					if case.options.variant == variant.id then
						cases = cases + 1
						truthy(shown[case.label], name .. ": " .. case.label)
					end
				end
			end
			truthy(cases > 0, name)
			truthy(page.cells:GetHeight() > 0, name)
			-- the cells stay inside the page
			for _, item in ipairs(page.cells:Get("children")) do
				local _, _, _, x = item[1]:GetPoint(1)
				truthy(x + item[1]:GetWidth() <= ns.Look.WIDTH + 0.5, name .. ": a cell leaves the page")
			end
			looks(function() end)
		end
		deepEq(Mock.errors, {})
	end)
end)

describe("the page of the components shown again", function()
	it("uses again the things of the component it showed before", function()
		command("look components")
		local page, names = ns.ComponentsPage, Kit.Registry.Names()
		local make, made = CreateFrame, 0
		for _ = 1, 2 do for _, name in ipairs(names) do page.Show(name) end end
		CreateFrame = function(...)
			made = made + 1
			return make(...)
		end
		for _, name in ipairs(names) do page.Show(name) end
		CreateFrame = make
		eq(made, 0)
	end)
end)

describe("the page of the components", function()
	it("opens over the window what would cover the page, only at a click, and takes it away again", function()
		command("look components")
		local page = ns.ComponentsPage
		for _, name in ipairs(Kit.Registry.Names()) do
			local component = Kit.Registry.Get(name)
			if component.options.backdrop then
				page.Show(name)
				eq(page.opened, nil, name .. ": nothing is open before the click")
				local buttons = {}
				for _, item in ipairs(page.cells:Get("children")) do
					for _, inner in ipairs(item[1]:Get("children")) do
						if inner[1].kit.component.name == "Button" then buttons[#buttons + 1] = inner[1] end
					end
				end
				truthy(#buttons >= #component.variants, name)
				for _, button in ipairs(buttons) do
					if button:Get("variant") == "primary" and button:Get("text") == ns.L["SHOW_OVER"] then
						Mock.Click(button)
						local widget = page.opened
						truthy(widget and widget:Get("open"), name .. ": open")
						Mock.Advance(1)
						Mock.Key("ESCAPE")
						if widget:Get("variant") == "question-with-text" then Mock.Key("ESCAPE") end   -- the first one leaves the field
						eq(page.opened, nil, name .. ": gone at Escape")
						truthy(widget.kit.released, name)
					end
				end
				Mock.Click(buttons[1])
				page.Show("Button")
				eq(page.opened, nil, name .. ": gone with the page of another")
			end
		end
		deepEq(Mock.errors, {})
	end)

	it("shows a real window at a click, with its pages and what opens on it, and takes it all away again", function()
		command("look components")
		local page = ns.ComponentsPage
		page.Show("Window")
		eq(page.window, nil, "nothing is open before the click")
		local function button(list, text)
			for _, item in ipairs(list) do
				local one = item[1] or item
				if one.kit.component.name == "Button" and one:Get("text") == text then return one end
				local found = one.kit.component.options.children and button(one:Get("children") or {}, text)
				if found then return found end
			end
		end
		for i = 1, 2 do
			Mock.Click(button({ page.cells:Get("children")[i][1] }, ns.L["SHOW_OVER"]))
			local window = page.window
			Mock.Advance(1)
			truthy(window:IsShown())
			eq(window:GetParent(), UIParent)
			-- over all the gallery, which is in the same strata
			local function under(frame)
				if frame:GetFrameStrata() == window:GetFrameStrata() then truthy(frame:GetFrameLevel() < window:GetFrameLevel()) end
				for _, child in ipairs({ frame:GetChildren() }) do under(child) end
			end
			local seen = 0
			for _, frame in ipairs({ UIParent:GetChildren() }) do
				if frame:IsShown() and (frame:GetName() or ""):find("^AzerothKitGallery") then
					seen = seen + 1
					under(frame)
				end
			end
			truthy(seen > 0)
			local pages, area = page.things[1], page.things[2]
			Mock.Click(pages.kit.rows[4])
			eq(pages:Get("value"), 4)
			for _, name in ipairs({ "Dialog", "Drawer" }) do
				Mock.Click(button(area:Get("children"), name))
				Mock.Advance(1)
				truthy(page.opened:Get("open"), name)
				eq(page.opened:GetParent(), window)
				Mock.Key("ESCAPE")
				Mock.NextFrame()
				eq(page.opened, nil, name)
				truthy(window:IsShown())
			end
			if i == 1 then Mock.Click(button(area:Get("children"), "Drawer")) end
			Mock.Click(window.kit.cross)
			eq(page.window, nil)
			eq(page.opened, nil)
			truthy(window.kit.released and pages.kit.released and area.kit.released)
		end
		Mock.Click(button({ page.cells:Get("children")[1][1] }, ns.L["SHOW_OVER"]))
		page.Show("Button")
		eq(page.window, nil, "gone with the page of another")
		deepEq(Mock.errors, {})
	end)

	it("shows the page of the look, which acts on the gallery, and the same in a window of the kit", function()
		command("look components")
		local page = ns.ComponentsPage
		page.Show("AppearanceForm")
		local function find(list, name)
			for _, item in ipairs(list) do
				local one = item[1] or item
				if one.kit.component.name == name then return one end
				local found = one.kit.component.options.children and find(one:Get("children") or {}, name)
				if found then return found end
			end
		end
		local form = find({ page.cells:Get("children")[1][1] }, "AppearanceForm")
		Mock.Click(form.kit.rows[1].control.kit.segments[2])
		eq(Kit.Settings.Get("theme"), "aurora")
		Mock.Click(find({ page.cells:Get("children")[1][1] }, "Button"))
		local window = page.window
		Mock.Advance(1)
		truthy(window:IsShown())
		local inside = window:Get("children")[1]
		inside = inside[1] or inside
		eq(inside.kit.component.name, "AppearanceForm")
		Kit.Settings.Set("scale", 120)
		near(window:GetScale(), 1.2, 1e-6)
		Kit.Settings.Set("scale", 100)
		Mock.Click(window.kit.cross)
		eq(page.window, nil)
		truthy(window.kit.released and inside.kit.released)
		Kit.Settings.Set("theme", "nebula")
		deepEq(Mock.errors, {})
	end)

	it("opens in a fight, and changes component there", function()
		Mock.EnterCombat()
		command("look components")
		for _, name in ipairs(Kit.Registry.Names()) do ns.ComponentsPage.Show(name) end
		Mock.Advance(1)
		Mock.LeaveCombat()
		deepEq(Mock.errors, {})
		deepEq(Mock.blocked, {})
	end)
end)
