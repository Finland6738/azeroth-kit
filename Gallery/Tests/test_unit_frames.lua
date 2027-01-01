-- The frames of units in the gallery (/kitg units), on the mock client: your own on its protected button, and the made-up ones. How they look,
-- and what the game answers of what it hides, is for the game.
local ADDON = "AzerothKitGallery"
local ns, Kit, target, health

local function game()
	_G.SlashCmdList = {}
	_G.GetLocale = function() return "enUS" end
	_G.GetBuildInfo = function() return "1.60.1", "71619", "Dec 1 2026", 16001 end
	_G.GetRealmName = function() return "Wwwrealm Vvv" end
	_G.GetGuildInfo = function() return "Uuuguild" end
	Mock.Use("units", "group", "spells")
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

local function mine() return each("UnitFrame", AzerothKitGalleryOwn)[1] end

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

describe("the frames of units", function()
	before_boot(load)

	it("are off at the start, and there with the command, yours protected and filled by the game", function()
		isNil(rawget(_G, "AzerothKitGalleryOwn"))
		eq(#each("UnitFrame"), 0)
		command("units")
		truthy(AzerothKitGalleryOwn:IsVisible())
		truthy(AzerothKitGalleryOwn:IsProtected())
		local own = mine()
		deepEq({ own:GetSize() }, { AzerothKitGalleryOwn:GetSize() })
		eq(own:Get("text"), "Zzzname Qqqsurname")
		eq(plain(own:Get("value")), 3000)
		eq(own:Get("level"), 60)
		eq(own.kit.number:GetText() and plain(own.kit.number:GetText()), "3000 / 4000")
		local r, g, b = own.kit.square.level:GetTextColor()
		deepEq({ r, g, b }, { (Kit.Theme.Colour("health-self")), select(2, Kit.Theme.Colour("health-self")), (select(3, Kit.Theme.Colour("health-self"))) })
		command("units off")
		falsy(AzerothKitGalleryOwn:IsShown())
		eq(#each("UnitFrame"), 0)
		contains(said(), ns.L["UNITS_OFF"])
		clean()
	end)

	it("stay inside the window, with the buttons over them", function()
		command("units")
		Mock.NextFrame()   -- the buttons go to a new line when their words were measured
		local window = each("Window")[1]
		local left, right = window:GetLeft(), window:GetRight()
		local seen = 0
		for _, name in ipairs({ "UnitFrame", "Button" }) do
			for _, one in ipairs(each(name, window)) do
				seen = seen + 1
				truthy(one:GetLeft() >= left and one:GetRight() <= right, name .. " " .. tostring(one:Get("text")))
			end
		end
		truthy(seen > 40, seen)
		clean()
	end)

	it("follow the game: health, and who is the target after a click in a fight", function()
		command("units")
		health = 1200
		me()
		Mock.Fire("UNIT_HEALTH", "player")
		eq(plain(mine():Get("value")), 1200)
		Mock.EnterCombat()
		target = "player"
		Mock.Click(AzerothKitGalleryOwn)
		Mock.Advance(.1)
		truthy(mine():Get("chosen"))
		contains(table.concat(ns.UnitFrames.Lines(), "\n"), "in a fight, chosen 1")
		target = nil
		Mock.Fire("PLAYER_TARGET_CHANGED")
		falsy(mine():Get("chosen"))
		clean()
	end)

	it("change with the buttons, in a fight too", function()
		command("units")
		Mock.EnterCombat()
		press("Your health: as on the bars")
		eq(mine():Get("colours"), "class")
		press("Your health: your class")
		eq(mine():Get("colours"), "wounds")
		press("Number: now and in all")
		eq(plain(mine().kit.number:GetText()), "-1000")
		press("Theme: Nebula")
		eq(Kit.Settings.Get("theme"), "aurora")
		press("Colours: Standard")
		press("High contrast: no")
		eq(Kit.Settings.Get("highContrast"), true)
		clean()
	end)

	it("have a bar for what you cast and one for what your target casts, which can be turned off in a fight", function()
		command("units")
		local own, other = unpack(each("CastBar", AzerothKitGalleryOwn))
		near(own:GetWidth(), mine():GetWidth(), .01)
		if own:GetTop() < other:GetTop() then own, other = other, own end
		truthy(own:GetTop() < mine():GetBottom())
		local start = GetTime() * 1000
		local function cast(unit, fields)
			fields.name, fields.icon, fields.start, fields.finish = "Xxxspell", 135812, start, start + 10000
			Mock.Cast(unit, fields)
			Mock.Fire(fields.channel and "UNIT_SPELLCAST_CHANNEL_START" or "UNIT_SPELLCAST_START", unit)
			Mock.Advance(.1)
		end
		cast("player", {})
		eq(own:Get("text"), "Xxxspell")
		eq(own:Get("sign"), false)
		isNil(other:Get("casting"))
		Mock.Unit("target", { name = "Wolf", level = 60, classification = "normal", attackable = true, health = 1, healthMax = 1, absorb = 0 })
		cast("target", { channel = true, secret = true, notInterruptible = true })
		eq(plain(other:Get("text")), "Xxxspell")
		eq(plain(other.kit.lock:GetAlpha()), 1)
		Mock.Fire("UNIT_SPELLCAST_FAILED", "player")
		Mock.EnterCombat()
		press("Bar of the cast: yes")
		falsy(own:IsVisible() or other:IsVisible())
		press("Bar of the cast: no")
		eq(own:Get("text"), "Xxxspell")
		Mock.Cast("player")
		Mock.Fire("UNIT_SPELLCAST_INTERRUPTED", "player")
		Mock.Fire("UNIT_SPELLCAST_STOP", "player")
		isNil(own:Get("casting"))
		command("report")
		local text = ns.Panel.Shown()
		contains(text, "the calls that write a time are there")
		contains(text, "your cast, cast: name readable, picture readable, cannot be interrupted readable, duration readable, its time readable, "
			.. "the bar takes it, the time is written, readable")
		contains(text, "the cast of your target, channel: name hidden, picture hidden, cannot be interrupted hidden, duration readable, its time hidden, "
			.. "the bar takes it, the time is written, hidden, a colour and a sign by it")
		contains(text, "your cast, the last events (+ something is still cast): START+ FAILED+ INTERRUPTED- STOP-")
		falsy(text:find("Xxxspell", 1, true))
		clean()
	end)

	it("show the effects the game draws on you, and say that the one you put lacks when it is gone", function()
		local function auras(...)
			Mock.Auras("player", { ... })
			Mock.Fire("UNIT_AURA", "player")
			Mock.Advance(1.2)
		end
		local old = { name = "Xxxold", spellId = 1, icon = 101, sourceUnit = "player", duration = 1800 }
		local new = { name = "Xxxnew", spellId = 2, icon = 102, sourceUnit = "player", duration = 1800 }
		local own
		local function row(name)
			local live, out = own.kit.effects.live[name], {}
			for _, one in ipairs(live and Mock.AuraButtons(live.row.frame) or {}) do out[#out + 1] = one.aura.icon end
			return table.concat(out, " ")
		end
		auras(old)
		command("units")
		own = mine()
		eq(row("helpful"), "101")
		auras(old, new)
		isNil(mine():Get("lacking"))
		eq(row("helpful"), "101 102", "a long one is not a heal")
		auras()
		eq(mine():Get("lacking"), 102, "the one that was there before is not watched")
		truthy(mine().kit.effects.alert.around:IsVisible())
		press("What lacks: icon and gold line")
		falsy(mine().kit.effects.alert.around:IsVisible())
		Mock.EnterCombat()
		isNil(mine():Get("lacking"))
		auras(old)
		eq(row("helpful"), "101")
		Mock.LeaveCombat()
		auras(new)
		isNil(mine():Get("lacking"))
		command("report")
		local text = ns.Panel.Shown()
		contains(text, "rows of effects: 2 made, with 20 buttons; effects are readable now")
		contains(text, "in a fight refused 2, out of a fight readable")
		contains(text, "the effect that is watched: at the left; lacked 1, came back 1")
		contains(text, "heals on their way, of yourself: nothing now; at each change: none")
		falsy(text:find("Xxxnew", 1, true))
		command("units off")
		eq(row("helpful"), "")
		clean()
	end)

	it("put a short effect of yours at the right, as a heal", function()
		command("units")
		Mock.Auras("player", { { name = "Xxx", spellId = 3, icon = 103, sourceUnit = "player", duration = 12 } })
		Mock.Fire("UNIT_AURA", "player")
		Mock.Advance(1.2)
		local live = mine().kit.effects.live
		eq(#Mock.AuraButtons(live.helpful.row.frame), 0)
		eq(#Mock.AuraButtons(live.heals.row.frame), 1)
		clean()
	end)

	it("show the heals on their way to you", function()
		command("units")
		me()
		local you = Mock.Unit("player", { name = "Zzzname", surname = "Qqqsurname", guid = "Player-1", level = 60, classification = "normal", health = 3000,
			healthMax = 4000, absorb = 200, incoming = 700, class = { "Mage", "MAGE", 8 } })
		Mock.Fire("UNIT_HEAL_PREDICTION", "player")
		eq(plain(mine():Get("incoming")), 700)
		you.incoming = nil
		Mock.Fire("UNIT_HEAL_PREDICTION", "player")
		isNil(mine():Get("incoming"))
		contains(table.concat(ns.UnitFrames.Lines(), "\n"), "at each change: hidden 1, nothing 1")
		clean()
	end)

	it("wait for the end of the fight with what is protected", function()
		Mock.EnterCombat()
		command("units")
		isNil(rawget(_G, "AzerothKitGalleryOwn"))
		contains(said(), ns.L["FRAMES_WAIT"])
		Mock.LeaveCombat()
		truthy(AzerothKitGalleryOwn:IsVisible())
		Mock.EnterCombat()
		command("units off")
		truthy(AzerothKitGalleryOwn:IsVisible())
		contains(said(), ns.L["FRAMES_OFF_FIGHT"])
		-- in sight until then, so it goes on following the game
		health = 900
		me()
		Mock.Fire("UNIT_HEALTH", "player")
		eq(plain(mine():Get("value")), 900)
		contains(table.concat(ns.UnitFrames.Lines(), "\n"), "changes of your health or resource heard: 1")
		Mock.LeaveCombat()
		falsy(AzerothKitGalleryOwn:IsShown())
		clean()
	end)

	it("say in the report what the game answered, and name nobody", function()
		command("report")
		contains(ns.Panel.Shown(), "frames of units: not opened (/kitg units)")
		command("units wrong")
		contains(said(), ns.L["UNITS_HOW"])
		command("units")
		command("report")
		local text = ns.Panel.Shown()
		contains(text, "health on a curve: the colour is hidden, a texture takes it")
		contains(text, "missing health: hidden, written hidden, the calls that know a zero are there")
		contains(text, "in range, of yourself: hidden, looked at: hidden")
		contains(text, "actions the game blocked: 0")
		falsy(text:find("Zzzname", 1, true))
		command("stop")
		falsy(ns.UnitFrames.on)
		clean()
	end)
end)
