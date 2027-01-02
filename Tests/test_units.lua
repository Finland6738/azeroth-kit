-- UI/Game/Units.lua and WoundScale.lua: what the game is asked of a unit, and what a UnitFrame is told, hidden or not.
local ns, Kit, Units, prefixes = nil, nil, nil, 0

local function load()
	Mock.Use("units", "group")
	prefixes = prefixes + 1
	ns = { KitSettings = { name = "Example Addon", prefix = "ExampleUnits" .. prefixes, path = "Interface\\AddOns\\ExampleAddon\\",
		get = function() end, set = function() end, watch = function() end, text = function() end } }
	Mock.LoadList("Kit.xml", "ExampleAddon", ns)
	Mock.LoadFamily("UI/Game/Game.xml", "ExampleAddon", ns)
	Kit = ns.Kit
	Units = Kit.Units
	_G.UnitPower, _G.UnitPowerMax = function() return Mock.Secret(30) end, function() return 100 end
	_G.UnitPowerType = function() return 1, "RAGE" end
	_G.UnitIsPVP, _G.UnitIsPVPFreeForAll = function() return false end, function() return false end
	Mock.KnowEvent("PLAYER_LEVEL_CHANGED")
	Mock.Unit("player", { guid = "Player-1", level = 60, classification = "normal", health = 90, healthMax = 100, absorb = 0,
		class = { "Mage", "MAGE", 8 } })
end

local function plain(value)
	if issecretvalue(value) then return Mock.Reveal(value) end
	return value
end

local function wolf(fields)
	local one = { name = "Wolf", guid = "Creature-1", level = 61, classification = "normal", health = 40, healthMax = 200, absorb = 0, reaction = 4 }
	for key, value in pairs(fields or {}) do one[key] = value end
	return Mock.Unit("target", one)
end

describe("who a unit is", function()
	before_boot(load)

	it("is asked in the order of the decision", function()
		eq(Units.Tone("player"), "self")
		wolf()
		eq(Units.Tone("target"), "neutral")
		wolf({ reaction = 2 })
		eq(Units.Tone("target"), "hostile")
		wolf({ reaction = 5 })
		eq(Units.Tone("target"), "ally")
		wolf({ threat = 1 })
		eq(Units.Tone("target"), "hostile", "a neutral one that has you on its list")
		wolf({ tapDenied = true, reaction = 2 })
		eq(Units.Tone("target"), "tapped")
		wolf({ reaction = Mock.Secret(2) })
		eq(Units.Tone("target"), "unknown")
		Mock.Unit("target", { name = "Aaaa", guid = "Player-1", level = 60 })
		eq(Units.Tone("target"), "self", "your target is you")
	end)

	it("takes a hidden threat for one only when both are in a fight", function()
		wolf({ threat = Mock.Secret(1) })
		eq(Units.Tone("target"), "neutral")
		wolf({ threat = Mock.Secret(1), combat = true })
		Mock.EnterCombat()
		eq(Units.Tone("target"), "hostile")
	end)

	it("is a boss that can be fought, or what it is to you", function()
		for _, one in ipairs({ { { reaction = 2 }, "boss" }, { { reaction = 4 }, "boss" }, { { reaction = 6 }, "ally" },
			{ { reaction = 2, tapDenied = true }, "tapped" } }) do
			one[1].boss = true
			wolf(one[1])
			truthy(Units.IsBoss("target"))
			eq(Units.Power("target"), one[2])
			eq(Units.Who("target"), "boss")
		end
		wolf({ classification = "worldboss", reaction = 2 })
		eq(Units.Power("target"), "boss")
		wolf({ boss = Mock.Secret(true), reaction = 2 })
		falsy(Units.IsBoss("target"), "a hidden answer is not known")
		_G.UnitIsBossMob = nil
		falsy(Units.IsBoss("target"), "nor is one of a client without the function")
	end)

	it("has a sign for a player, a rare, an elite and a boss, and none for a normal creature", function()
		wolf()
		isNil(Units.Who("target"))
		for class, who in pairs({ rare = "rare", rareelite = "rare", elite = "elite" }) do
			wolf({ classification = class })
			eq(Units.Who("target"), who)
		end
		deepEq({ Units.Who("player") }, { "player" })
		_G.UnitIsPVP = function() return true end
		eq(Units.Who("player"), "pvp")
		_G.UnitIsPVP = function() return Mock.Secret(true) end
		local who, flag = Units.Who("player")
		eq(who, "player")
		truthy(issecretvalue(flag))
		_G.UnitIsPVPFreeForAll = function() return true end
		eq(Units.Who("player"), "pvp")
	end)

	it("has a class only as a player, and a role when somebody gave it one", function()
		eq(Units.Class("player"), "mage")
		wolf({ class = { "Warrior", "WARRIOR", 1 } })
		isNil(Units.Class("target"))
		Mock.Unit("player", { class = { "Monk", "MONK", 10 } })
		isNil(Units.Class("player"), "a class the game of now does not have")
		isNil(Units.Role("player"))
		for word, role in pairs({ TANK = "tank", HEALER = "healer", DAMAGER = "damage" }) do
			_G.UnitGroupRolesAssigned = function() return word end
			eq(Units.Role("player"), role)
		end
	end)

	it("has a resource when there is some, also when its greatest is hidden", function()
		eq(Units.Resource("player"), "rage")
		_G.UnitPowerMax = function() return 0 end
		isNil(Units.Resource("player"))
		_G.UnitPowerMax = function() return Mock.Secret(0) end
		eq(Units.Resource("player"), "rage", "the present one is hidden: it has that power")
		_G.UnitPower = function() return 0 end
		isNil(Units.Resource("player"))
	end)
end)

describe("the player's own level", function()
	before_boot(load)

	it("is read once, and tells of another one, also while the game still says the old one", function()
		local heard = {}
		eq(Units.OwnLevel(), 60)
		Units.OwnLevelChanged:Listen(heard, function(_, level) heard[#heard + 1] = level end)
		Mock.Fire("PLAYER_LEVEL_CHANGED", 60, 61)
		eq(Units.OwnLevel(), 61)
		Mock.Fire("PLAYER_LEVEL_CHANGED", 61, 61)
		eq(#heard, 1)
		eq(heard[1], 61)
	end)

	it("is asked again when it could not be read", function()
		Mock.Unit("player", { level = Mock.Secret(60) })
		isNil(Units.OwnLevel())
		Mock.Unit("player", { level = 12 })
		eq(Units.OwnLevel(), 12)
	end)
end)

describe("what a frame is told", function()
	before_boot(load)

	it("is all of it, with nothing read of what is hidden", function()
		wolf({ reaction = 2, classification = "elite", absorb = 7 })
		local said = Units.Read("target")
		eq(said.text, "Wolf")
		eq(said.power, "hostile")
		eq(said.who, "elite")
		deepEq({ said.level, said.ownLevel, said.large, said.dead }, { 61, 60, true, false })
		for name, amount in pairs({ value = 40, max = 200, missing = 160, absorb = 7 }) do
			truthy(issecretvalue(said[name]), name)
			eq(plain(said[name]), amount)
		end
		isNil(said.inRange)
		eq(Units.Read("player").text, "Tester Example")
	end)

	it("is unknown for the level of a boss of the world and for one the game does not tell, and nothing for a hidden one", function()
		wolf({ classification = "worldboss", level = 63 })
		eq(Units.Read("target").level, -1)
		wolf({ level = -1 })
		eq(Units.Read("target").level, -1)
		wolf({ level = Mock.Secret(61) })
		isNil(Units.Read("target").level)
	end)

	it("asks who is near of the others of the group alone, as the answer is hidden and a no would fade you and your target", function()
		local function oak(token, fields)
			fields.name, fields.guid, fields.level, fields.classification, fields.health, fields.healthMax, fields.absorb = "Oak", "g", 60, "normal", 1, 2, 0
			Mock.Unit(token, fields)
			return Units.Read(token).inRange
		end
		for _, near in ipairs({ true, false }) do
			local said = oak("party1", { range = { near, true } })
			truthy(issecretvalue(said))
			eq(plain(said), near)
			eq(plain(oak("raid7", { range = { near, true } })), near)
			eq(plain(oak("target", { range = { near, true }, grouped = true })), near)
		end
		isNil(oak("target", {}), "nobody of the group")
		isNil(Units.Read("player").inRange)
		Mock.Unit("raid3", { name = "Tester", guid = "Player-1", level = 60, classification = "normal", health = 1, healthMax = 2, absorb = 0 })
		isNil(Units.Read("raid3").inRange, "you, by another name")
	end)

	it("takes an answer that is not hidden too", function()
		for _, one in ipairs({ { false, false }, { true, true, true }, { false, true, false } }) do
			_G.UnitInRange = function() return one[1], one[2] end
			Mock.Unit("party1", { name = "Oak", guid = "g", level = 60, classification = "normal", health = 1, healthMax = 2, absorb = 0 })
			eq(Units.Read("party1").inRange, one[3])
		end
	end)

	it("says who is farther than 100 yards, measured by the game or no longer seen by it", function()
		local function is(fields, away, what)
			fields.name, fields.guid, fields.level, fields.classification, fields.health, fields.healthMax, fields.absorb = "Oak", "g", 60, "normal", 1, 2, 0
			Mock.Unit("party1", fields)
			eq(Units.Away("party1"), away, what)
			eq(Units.Read("party1", "range").away, away, what)
		end
		is({ distance = 100 }, false, "at 100")
		is({ distance = 100.5 }, true, "over it")
		is({ distance = 30, visible = false }, false, "the distance wins")
		is({}, false, "not measured, and seen")
		is({ visible = false }, true, "not measured, and out of sight")
		is({ distance = Mock.Secret(300) }, false, "a hidden distance: whether it is seen")
		_G.UnitIsVisible = nil
		Mock.MayAsk("UnitIsVisible")
		is({}, nil, "nobody can say")
	end)

	it("goes to a frame, and what the game does not say any more is taken away", function()
		local frame = Kit.Widgets.UnitFrame(UIParent, { variant = "main" })
		wolf({ reaction = 2, classification = "elite", absorb = 7 })
		Units.Give(frame, "target")
		eq(frame:Get("who"), "elite")
		eq(frame:Get("power"), "hostile")
		wolf({ health = 10, absorb = false })
		Units.Give(frame, "target", "health")
		eq(plain(frame:Get("value")), 10)
		isNil(frame:Get("absorb"))
		eq(frame:Get("who"), "elite", "only what moves was asked")
		Units.Give(frame, "target")
		isNil(frame:Get("who"))
		eq(frame:Get("power"), "neutral")
		_G.UnitPower = function() return Mock.Secret(77) end
		Units.Give(frame, "target", "resource")
		eq(plain(frame:Get("resourceValue")), 77)
		deepEq(Mock.errors, {})
	end)

	it("has the level of every boss violet on a frame that follows it, and changes it with who it is", function()
		local function colour(frame)
			local r, g, b = frame.kit.square.level:GetTextColor()
			for _, token in ipairs({ "plate-level-2", "plate-level-3", "plate-level-6", "health-worth", "health-self" }) do
				local want = { Kit.Theme.Colour(token) }
				if math.abs(r - want[1]) < 1e-6 and math.abs(g - want[2]) < 1e-6 and math.abs(b - want[3]) < 1e-6 then return token end
			end
		end
		-- of a dungeon: `elite` for the game, with a number that stays shown
		local one = wolf({ classification = "elite", boss = true, level = 55, reaction = 2 })
		local frame = Kit.Widgets.UnitFrame(UIParent, { variant = "main" })
		Units.Follow(frame, "target")
		local function is(power, who, token, what)
			eq(frame:Get("power"), power, what)
			eq(frame:Get("who"), who, what)
			eq(colour(frame), token, what)
			eq(frame.kit.square.level:GetText(), "55", what)
		end
		is("boss", "boss", "plate-level-6", "a boss of a dungeon")
		one.reaction = 6
		Mock.Fire("UNIT_FLAGS", "target")
		is("ally", "boss", "plate-level-6", "friendly")
		one.reaction, one.tapDenied = 2, true
		Mock.Fire("UNIT_FLAGS", "target")
		is("tapped", "boss", "plate-level-6", "taken by others")
		-- a kind of change that asks what it is to the player asks who it is too
		one.tapDenied, one.boss = false, false
		Mock.Fire("UNIT_THREAT_LIST_UPDATE", "target")
		is("hostile", "elite", "plate-level-2", "no boss any more")
		one.boss = true
		Mock.Fire("UNIT_THREAT_SITUATION_UPDATE", "target")
		is("boss", "boss", "plate-level-6", "a boss again")
		one.boss = Mock.Secret(true)
		Mock.Fire("UNIT_CLASSIFICATION_CHANGED", "target")
		Mock.NextFrame()
		is("hostile", "elite", "plate-level-2", "a hidden answer: the level decides")
		Units.Leave(frame)
		deepEq(Mock.errors, {})
	end)

	it("keeps away what is not wanted, also when only what it is to you changes", function()
		local one = wolf({ classification = "elite", reaction = 2 })
		local frame = Kit.Widgets.UnitFrame(UIParent, { variant = "main" })
		Units.Follow(frame, "target", { without = { "who" } })
		isNil(frame:Get("who"))
		one.reaction = 4
		Mock.Fire("UNIT_FLAGS", "target")
		eq(frame:Get("power"), "neutral")
		isNil(frame:Get("who"))
		Units.Leave(frame)
		deepEq(Mock.errors, {})
	end)

	it("colours a health nobody can read by how much of it is left", function()
		local frame = Kit.Widgets.UnitFrame(UIParent, { variant = "main", colours = "wounds" })
		for now, token in pairs({ [100] = "wound-none", [40] = "wound-serious", [5] = "wound-grave" }) do
			Mock.Unit("player", { guid = "Player-1", level = 60, classification = "normal", health = now, healthMax = 100, absorb = 0,
				class = { "Mage", "MAGE", 8 } })
			Units.Give(frame, "player")
			local r, g, b = frame.kit.health.kit.bar:GetStatusBarTexture():GetVertexColor()
			truthy(issecretvalue(r))
			local want = { Kit.Theme.Colour(token) }
			for i, one in ipairs({ r, g, b }) do near(Mock.Reveal(one), want[i], .001, token) end
		end
		_G.UnitHealthPercent = nil
		Units.Give(frame, "player", "health")
		near((frame.kit.health.kit.bar:GetStatusBarTexture():GetVertexColor()), (Kit.Theme.Colour("health-self")), .001)
		deepEq(Mock.errors, {})
	end)

	it("is not an error on a client that lacks the functions", function()
		for _, name in ipairs({ "UnitHealthPercent", "UnitHealthMissing", "UnitInRange", "UnitGetTotalAbsorbs", "UnitGroupRolesAssigned",
			"UnitPower", "UnitPowerMax", "UnitPowerType", "UnitIsBossMob", "C_CurveUtil" }) do _G[name] = nil end
		Mock.MayAsk("UnitHealthPercent", "UnitHealthMissing", "UnitInRange", "UnitGetTotalAbsorbs", "UnitGroupRolesAssigned", "UnitPower",
			"UnitPowerMax", "UnitPowerType", "UnitIsBossMob", "C_CurveUtil")
		local frame = Kit.Widgets.UnitFrame(UIParent, { variant = "main", colours = "wounds" })
		Units.Give(frame, "player")
		isNil(frame:Get("resource"))
		eq(frame:Get("text"), "Tester Example")
		deepEq(Mock.errors, {})
	end)
end)
