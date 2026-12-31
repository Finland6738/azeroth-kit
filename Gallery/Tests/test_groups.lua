-- The frames of the units on the screen (/kitg groups), on the mock client: Kit.UnitSet in place of the frames of the game, its window, and the made-up
-- party and raid. Who comes and goes in a fight is in Tests/test_unit_set.lua; how it looks, and what a real group does, is for the game.
local ADDON = "AzerothKitGallery"
local ns, Kit, target, health, saved

local function game()
	_G.SlashCmdList = {}
	_G.GetLocale = function() return "enUS" end
	_G.GetBuildInfo = function() return "1.60.1", "71619", "Dec 1 2026", 16001 end
	_G.GetRealmName = function() return "Wwwrealm Vvv" end
	_G.GetGuildInfo = function() return "Uuuguild" end
	Mock.Use("units", "group", "spells", "secure")
	Mock.KnowEvent("UNIT_POWER_UPDATE", "UNIT_MAXHEALTH", "UNIT_MAXPOWER", "UNIT_DISPLAYPOWER", "PLAYER_LEVEL_CHANGED", "PLAYER_TARGET_CHANGED")
	target, health = nil, 3000
	local function me()
		Mock.Unit("player", { name = "Zzzname", surname = "Qqqsurname", guid = "Player-1", level = 60, classification = "normal", health = health,
			healthMax = 4000, absorb = 200, class = { "Mage", "MAGE", 8 } })
	end
	me()
	_G.UnitIsUnit = function(a, b) return a == b or a == "target" and b == target end
	_G.UnitPower, _G.UnitPowerMax = function() return Mock.Secret(30) end, function() return 100 end
	_G.UnitPowerType = function() return 0, "MANA" end
	_G.UnitIsPVP, _G.UnitIsPVPFreeForAll = function() return false end, function() return false end
	_G.AbbreviateNumbers = function(amount) return issecretvalue(amount) and Mock.Secret(tostring(Mock.Reveal(amount))) or tostring(amount) end
	Mock.MayAsk("AzerothKitGalleryDB")
	_G.AzerothKitGalleryDB = saved
	Mock.GameFrames()
	return me
end

local me
local function load()
	me = game()
	ns = {}
	Mock.LoadList(ADDON .. "/" .. ADDON .. ".toc", ADDON, ns)
	Mock.Fire("PLAYER_LOGIN")
	Mock.Advance(1)
	Kit = ns.Kit
end

local function command(text) SlashCmdList.AZEROTHKITGALLERY(text) end
local function said() return table.concat(Mock.output, "\n") end
local function plain(value) return issecretvalue(value) and Mock.Reveal(value) or value end

local function each(name, frame, out)
	out = out or {}
	-- in a fight nobody asks a button of the client what is in it
	local ok, list = pcall(function() return { (frame or UIParent):GetChildren() } end)
	for _, child in ipairs(ok and list or {}) do
		local component = child.kit and child.kit.component
		if component and component.name == name and child:IsVisible() then out[#out + 1] = child end
		each(name, child, out)
	end
	return out
end

local function item(id) return (select(2, Kit.UnitSet.Get(id))) end
local function shown(id)
	local out = {}
	for _, frame in ipairs(each("UnitFrame", item(id).place.holder)) do out[#out + 1] = frame:Get("text") or "?" end
	return table.concat(out, ", ")
end
local function report()
	command("report")
	local text = ns.Panel.Shown()
	ns.Panel.Close()
	return text
end

local function press(words)
	for _, button in ipairs(each("Button")) do
		if button:Get("text") == words then return Mock.Click(button) end
	end
	fail("no button " .. words)
end

local function clean()
	deepEq(Mock.errors, {})
	deepEq(Mock.blocked, {})
	deepEq(ns.Showcase.failed, {})
	eq(#Kit.Report, 0, table.concat(Kit.Report, "\n"))
end

describe("the frames on the screen", function()
	before_boot(function()
		saved = nil
		load()
	end)

	it("are off at the start, and there with the command, in place of those of the game", function()
		isNil(item("player"))
		truthy(PlayerFrame:IsVisible())
		command("groups")
		Mock.Advance(1)
		eq(shown("player"), "Zzzname Qqqsurname")
		eq(shown("group"), "Zzzname Qqqsurname", "who is alone sees themselves")
		falsy(PlayerFrame:IsVisible())
		falsy(CompactRaidFrameContainer:IsVisible())
		command("groups off")
		Mock.Advance(1)
		eq(shown("player"), "")
		truthy(PlayerFrame:IsVisible())
		truthy(PartyFrame:IsVisible())
		contains(said(), ns.L["GROUPS_OFF"])
		command("groups")
		Mock.Key("ESCAPE")
		truthy(PlayerFrame:IsVisible(), "closing the window takes them away too")
		clean()
	end)

	it("have a made-up party, and a raid of forty with its pets, in rows and in columns, inside the window", function()
		command("groups")
		Mock.Advance(1)
		local window = each("Window")[1]
		eq(#each("UnitFrame", window), 0)
		press(ns.L["GROUPS_made_none"])
		Mock.Advance(1)
		eq(#each("UnitFrame", window), 8)
		press(ns.L["GROUPS_made_party"])
		local all = each("UnitFrame", window)
		eq(#all, 49)
		for _, layout in ipairs({ "false", "true" }) do
			local right, down = 0, 0
			for i, frame in ipairs(all) do
				right, down = math.max(right, frame:GetRight() - window:GetLeft()), math.max(down, all[1]:GetTop() - frame:GetBottom())
				local pet = frame:Get("variant") == "pet"
				eq(frame:GetWidth() .. "x" .. frame:GetHeight(), pet and "82x18" or "82x50")
				for k = 1, i - 1 do
					local other = all[k]
					falsy(frame:GetLeft() < other:GetRight() and other:GetLeft() < frame:GetRight() and frame:GetBottom() < other:GetTop()
						and other:GetBottom() < frame:GetTop(), "two in the same place: " .. k .. " and " .. i)
				end
			end
			truthy(right <= window:GetWidth(), layout .. ": " .. right)
			truthy(down <= 540, layout .. ": " .. down)
			press(ns.L["GROUPS_columns_" .. layout])
		end
		press(ns.L["GROUPS_made_raid"])
		eq(#each("UnitFrame", window), 0)
		clean()
	end)

	it("in their usual places are not under the window", function()
		command("groups")
		Mock.Advance(1)
		local window = each("Window")[1]
		for _, id in ipairs({ "player", "target", "focus", "group", "pets" }) do
			local holder = item(id).place.holder
			truthy(holder:GetRight() <= window:GetLeft() or holder:GetLeft() >= window:GetRight() or holder:GetTop() <= window:GetBottom(), id)
		end
	end)

	it("change with the buttons, also in a fight", function()
		command("groups")
		Mock.Advance(1)
		Mock.EnterCombat()
		press(ns.L["GROUPS_name_true"])
		eq(shown("group"), "?")
		press(ns.L["GROUPS_number_none"])
		eq(each("UnitFrame", item("group").place.holder)[1]:Get("number"), "missing")
		press(ns.L["KIT_PLACE_TARGET"] .. ": " .. ns.L["ON"])
		press(ns.L["GROUPS_UNLOCK"])
		contains(said(), ns.L["GROUPS_FIGHT"])
		Mock.LeaveCombat()
		Mock.Advance(1)
		falsy((Kit.UnitSet.Get("target")))
		clean()
	end)

	it("are unlocked, moved, locked, there again the next time, and put back", function()
		command("groups")
		Mock.Advance(1)
		press(ns.L["GROUPS_UNLOCK"])
		local handle = item("player").place.handle
		truthy(handle:IsVisible())
		eq(item("focus").place.handle.label.words:GetText(), "Focus")
		Mock.Click(handle)
		Mock.NextFrame()
		Mock.Key("UP")
		deepEq(AzerothKitGalleryDB.look["frame.player"], { x = -60, y = -135 })
		press(ns.L["GROUPS_LOCK"])
		falsy(handle:IsVisible())
		press(ns.L["GROUPS_HOME"])
		near(item("player").place.at.y, -140, .1)
		isNil(AzerothKitGalleryDB.look["frame.player"])
		clean()
	end)

	it("say in the report what was made and what the game showed, with no name of anybody", function()
		contains(report(), "not opened (/kitg groups)")
		command("groups")
		Mock.Advance(1)
		Mock.EnterCombat()
		Mock.LeaveCombat()
		local text = report()
		contains(text, "player: protected, seen, in its usual place")
		contains(text, "group: 1 lines, 5 places made, 1 with somebody, 10 rows of effects, 0 still wait")
		contains(text, "frames of the game before: PlayerFrame seen")
		contains(text, "ours on: PlayerFrame not seen")
		contains(text, "told 2 times; fights meanwhile: 1; locked; actions the game blocked: 0")
		command("groups off")
		Mock.Advance(1)
		text = report()
		contains(text, "after ours were off: PlayerFrame seen, PetFrame seen, TargetFrame seen")
		for _, name in ipairs({ "Zzzname", "Qqqsurname", "Wwwrealm", "Uuuguild" }) do falsy(text:find(name, 1, true), name) end
		clean()
	end)

	it("have every word in both languages", function()
		local en, other = ns.L, { L = {} }
		_G.GetLocale = function() return "itIT" end
		Mock.Load(ADDON .. "/Locales/itIT.lua", ADDON, other)
		for key in pairs(en) do
			if key:find("^GROUPS_") or key:find("^KIT_PLACE_") then notNil(other.L[key], key .. " is not in Italian") end
		end
	end)
end)

describe("the frames on the screen, another time", function()
	before_boot(function()
		saved = { look = { ["frame.player"] = { x = 40, y = -100 } } }
		load()
	end)

	it("are not turned on by what was kept, are where they were left, and /kitg stop takes them away", function()
		isNil(item("player"))
		truthy(PlayerFrame:IsVisible())
		command("groups")
		near(item("player").place.at.x, 40, .1)
		near(item("player").place.at.y, -100, .1)
		command("stop")
		eq(shown("player"), "")
		clean()
	end)
end)
