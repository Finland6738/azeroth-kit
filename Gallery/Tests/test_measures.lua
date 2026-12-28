-- The measures of the gallery (K3.10), on the mock client: taken with nothing asked, the theme given back, written in the report, and
-- broken off. The numbers themselves are for the game. Apart from test_parts.lua because they make every page twice and take long.

local ADDON = "AzerothKitGallery"
local ns, Kit

before_boot(function()
	_G.SlashCmdList = {}
	_G.GetLocale = function() return "enUS" end
	_G.GetBuildInfo = function() return "1.60.1", "71619", "Dec 1 2026", 16001 end
	Mock.MayAsk("AzerothKitGalleryDB")
	ns = {}
	Mock.LoadList(ADDON .. "/" .. ADDON .. ".toc", ADDON, ns)
	Mock.Fire("PLAYER_LOGIN")
	Kit = ns.Kit
end)

local function command(text) SlashCmdList.AZEROTHKITGALLERY(text) end
local function setting(key) return Kit.Settings.Get(key) end

local function clean()
	deepEq(Mock.errors, {})
	deepEq(Mock.blocked, {})
	deepEq(ns.Showcase.failed, {})
	eq(#Kit.Report, 0, table.concat(Kit.Report, "\n"))
end

describe("the measures", function()
	it("are taken with nothing asked, give the theme back, and are in the report", function()
		local kilobytes = 100
		_G.UpdateAddOnMemoryUsage = function() kilobytes = kilobytes + 1 end
		_G.GetAddOnMemoryUsage = function(name)
			eq(name, ADDON)
			return kilobytes
		end
		Kit.Settings.Set("theme", "comet")
		command("measure")
		truthy(ns.Measures.Running())
		Mock.Advance(40)
		falsy(ns.Measures.Running())
		eq(setting("theme"), "comet")
		falsy(ns.Components.window:IsShown())
		local text = ns.Panel.Shown()
		contains(text, "the largest page of components (Button, ")
		contains(text, "frames, textures and texts): made in ")
		contains(text, "a change of theme with that page open: ")
		contains(text, "a table of 1000 rows: made in ")
		contains(text, "memory of the gallery in KB: 101 before, 102 after every page was opened and closed once, 103 after twice")
		clean()
	end)

	it("are broken off by stop, with the theme of before and nothing kept", function()
		Kit.Settings.Set("theme", "comet")
		command("measure")
		Mock.NextFrame()
		command("stop")
		falsy(ns.Measures.Running())
		eq(setting("theme"), "comet")
		Mock.Advance(5)
		eq(AzerothKitGalleryDB.measures, nil)
		clean()
	end)
end)
