-- The domain "units": Mock/domains/units.lua. "D2" and the others are the facts of docs/client-facts.md.
Mock.Use("units")

local function target(fields)
	fields = fields or {}
	fields.name = fields.name or "Aaaa"
	return Mock.Unit("target", fields)
end

it("D2 a unit that is not there is nobody: no to every question, no identity", function()
	falsy(UnitExists("target"))
	isNil(UnitGUID("target"))
	for _, fn in ipairs({ UnitClass, UnitRace, UnitCreatureType }) do eq(select("#", fn("target")), 0) end
	for _, fn in ipairs({ UnitIsDead, UnitIsGhost, UnitIsDeadOrGhost, UnitIsTapDenied, UnitIsAFK, UnitOnTaxi,
		UnitAffectingCombat, UnitPlayerControlled }) do eq(fn("target"), false) end
	eq(UnitCanAttack("player", "target"), false)
	eq(UnitIsUnit("target", "target"), false)
	isNil(UnitReaction("target", "player"))
	isNil(UnitThreatSituation("player", "target"))
	eq(select("#", UnitPosition("target")), 0)
end)

it("D2 what a unit answers is what the test gave", function()
	target({ name = "Aaaa", surname = "Bbbb", guid = "Player-1-0000000A", level = 60, class = { "Warrior", "WARRIOR", 1 },
		race = { "Orc", "Orc", 2 }, faction = { "Horde", "Horde" }, classification = "normal", position = { 1, 2, 3, 4 } })
	truthy(UnitExists("target"))
	truthy(UnitIsPlayer("target"))
	eq(UnitGUID("target"), "Player-1-0000000A")
	eq(UnitLevel("target"), 60)
	deepEq({ UnitClass("target") }, { "Warrior", "WARRIOR", 1 })
	deepEq({ UnitRace("target") }, { "Orc", "Orc", 2 })
	deepEq({ UnitFactionGroup("target") }, { "Horde", "Horde" })
	eq(UnitClassification("target"), "normal")
	deepEq({ UnitPosition("target") }, { 1, 2, 3, 4 })
	truthy(UnitPlayerControlled("target"))
	Mock.Unit("target", false)
	falsy(UnitExists("target"))
	target({ dead = true })
	Mock.Name("target")   -- the name is gone: nobody is there, whatever was said of them
	eq(UnitIsDead("target"), false)
end)

it("D3 what the test did not give is an error, a yes or a no is no", function()
	local one = target()
	raises(function() UnitLevel("target") end, "level of 'target' was not given")
	raises(function() UnitHealth("target") end, "health of 'target'")
	raises(function() UnitLevel("focus") end, "not there")
	raises(function() UnitClass("target") end, "class of 'target'")
	for _, fn in ipairs({ UnitIsDead, UnitIsGhost, UnitIsTapDenied, UnitIsAFK, UnitOnTaxi, UnitAffectingCombat }) do
		eq(fn("target"), false)
	end
	one.dead, one.ghost = true, false
	truthy(UnitIsDead("target"))
	truthy(UnitIsDeadOrGhost("target"))
	falsy(UnitIsGhost("target"))
	raises(function() Mock.Unit("target", { nmae = "x" }) end, "no field 'nmae'")
	raises(function() Mock.Unit(1, {}) end, "the token of a unit")
	raises(function() Mock.Unit("target", "x") end, "a table of fields")
	raises(function() Mock.Unit("focus", { level = 1 }) end, "needs a name")
	Mock.Unit("player", { level = 12 })
	eq(UnitLevel("player"), 12)
end)

it("D3 combat follows the combat of the client for you", function()
	falsy(UnitAffectingCombat("player"))
	Mock.EnterCombat()
	truthy(UnitAffectingCombat("player"))
	Mock.LeaveCombat()
	target({ combat = true })
	truthy(UnitAffectingCombat("target"))
end)

it("D3 you are the same unit at two places only with the same guid", function()
	Mock.Unit("player", { guid = "Player-1-0000000A" })
	target({ guid = "Player-1-0000000A" })
	truthy(UnitIsUnit("player", "target"))
	truthy(UnitIsUnit("target", "target"))
	Mock.Unit("target", { name = "Aaaa" })
	falsy(UnitIsUnit("player", "target"))
end)

it("D4 a hidden identity comes as secrets, and the client says so", function()
	target({ surname = "Bbbb", guid = "Player-1-0000000A", level = 60, class = { "Warrior", "WARRIOR", 1 },
		identitySecret = true })
	truthy(C_Secrets.ShouldUnitIdentityBeSecret("target"))
	falsy(C_Secrets.ShouldUnitIdentityBeSecret("player"))
	for _, value in ipairs({ UnitName("target"), select(2, UnitFullName("target")), UnitNameUnmodified("target"),
		UnitGUID("target"), (UnitClass("target")), select(2, UnitClass("target")) }) do
		truthy(issecretvalue(value))
	end
	eq(UnitLevel("target"), 60)   -- V4: never secret
	eq(Mock.Reveal(UnitName("target")), "Aaaa")
	truthy(UnitExists("target"))
	falsy(issecretvalue(UnitName("player")))
end)

it("D5 what stands between two units is said on the one that is not you", function()
	target({ attackable = true, reaction = 2, threat = 3 })
	truthy(UnitCanAttack("player", "target"))
	truthy(UnitCanAttack("target", "player"))
	eq(UnitReaction("target", "player"), 2)
	eq(UnitReaction("player", "target"), 2)
	eq(UnitThreatSituation("player", "target"), 3)
	Mock.Unit("nameplate1", { name = "Wolf" })
	raises(function() UnitCanAttack("target", "nameplate1") end, "between you and another")
	raises(function() UnitReaction("target", "nameplate1") end, "between you and another")
	raises(function() UnitThreatSituation("target", "nameplate1") end, "only yours")
	raises(function() UnitThreatSituation("player") end, "wants the unit and the creature")
	falsy(UnitCanAttack("player", "nameplate1"))
end)

it("V3 health is secret, and the greatest health is too, but yours and your pet's", function()
	Mock.Unit("player", { health = 90, healthMax = 100 })
	Mock.Unit("pet", { name = "Wolf", health = 40, healthMax = 50 })
	target({ health = 5, healthMax = 10 })
	Mock.Unit("party1", { name = "Cccc", health = 5, healthMax = 10 })
	for _, unit in ipairs({ "player", "pet", "target", "party1" }) do truthy(issecretvalue(UnitHealth(unit))) end
	eq(UnitHealthMax("player"), 100)
	eq(UnitHealthMax("pet"), 50)
	truthy(issecretvalue(UnitHealthMax("target")))
	truthy(issecretvalue(UnitHealthMax("party1")))
	eq(Mock.Reveal(UnitHealth("target")), 5)
	local kept = Mock.Secret(7)
	Mock.Unit("target", { name = "Aaaa", health = kept })
	eq(Mock.Reveal(UnitHealth("target")), 7)
end)

it("V5 your threat on a creature that does not have you on its list is nothing", function()
	target()
	isNil(UnitThreatSituation("player", "target"))
end)

it("D2 a class has the colour a test gave it, and none else", function()
	isNil(C_ClassColor.GetClassColor("MAGE"))
	isNil(RAID_CLASS_COLORS.MAGE)
	Mock.ClassColor("MAGE", 0.25, 0.5, 1)
	eq(C_ClassColor.GetClassColor("MAGE").g, 0.5)
	eq(RAID_CLASS_COLORS.MAGE.colorStr, "ff4080ff")
end)

it("D3 the range under which a creature is grey is what the test gave", function()
	Mock.Unit("player", { trivialRange = 8 })
	eq(UnitQuestTrivialLevelRange("player"), 8)
	target({ creatureType = { "Beast", 1 } })
	deepEq({ UnitCreatureType("target") }, { "Beast", 1 })
end)
