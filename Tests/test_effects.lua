-- The effects on a unit: UI/ClientAuras.lua, UI/Game/EffectStrips.lua, Effects.lua and Incoming.lua, in a UnitFrame. The rows of the client are those of
-- the mock client, which makes a test fail when one is made or changed in a fight, or while effects are hidden.
local ns, Kit, W, choose, prefixes = nil, nil, nil, nil, 0

local HEAL, MARK, MARK_OF_MANY, OTHER = 11, 21, 22, 99   -- numbers of spells: the kit knows none
local HOW = { heals = { HEAL }, lacking = { { spells = { MARK, MARK_OF_MANY }, texture = 500 } } }

local function load()
	Mock.Use("units", "group", "spells")
	prefixes = prefixes + 1
	local saved = {}
	ns = { KitSettings = { name = "Example Addon", prefix = "ExampleEffects" .. prefixes, path = "Interface\\AddOns\\ExampleAddon\\",
		get = function(key) return saved[key] end, set = function(key, value) saved[key] = value end, watch = function() end,
		text = function(key) return key end } }
	Mock.LoadList("Kit.xml", "ExampleAddon", ns)
	Mock.LoadFamily("UI/Game/Game.xml", "ExampleAddon", ns)
	Kit = ns.Kit
	W, choose = Kit.Widgets, function(key, value) Kit.Settings.Set(key, value) end
	choose("animations", false)
	Mock.Unit("player", { guid = "Player-1", level = 60, classification = "normal", health = 90, healthMax = 100, absorb = 0,
		class = { "Mage", "MAGE", 8 } })
	Mock.NextFrame()
end

local function make(options)
	local one = W.UnitFrame(UIParent, options or {})
	one:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 10, -10)
	return one
end
local function plain(value)
	if issecretvalue(value) then return Mock.Reveal(value) end
	return value
end
local function rgb(texture)
	local r, g, b = texture:GetVertexColor()
	return { plain(r), plain(g), plain(b) }
end
local function same(texture, token, note)
	local want, have = { Kit.Theme.Colour(token) }, rgb(texture)
	for i = 1, 3 do near(have[i], want[i], .001, (note or "") .. " " .. token) end
end

local function friend(token, fields)
	local one = { name = "Oak", guid = "Player-" .. token, level = 60, classification = "normal", health = 50, healthMax = 100, absorb = 0, reaction = 6,
		range = { true, true } }
	for key, value in pairs(fields or {}) do one[key] = value end
	return Mock.Unit(token, one)
end
local function clock(long)
	local duration = C_DurationUtil.CreateDuration()
	duration:SetTimeFromStart(GetTime(), long or 10)
	return duration
end
local function mine(spell) return { name = "x", spellId = spell, icon = spell, sourceUnit = "player", duration = 10 } end
local function theirs(spell) return { name = "x", spellId = spell, icon = spell, sourceUnit = "party2" } end
local function harm(kind) return { name = "x", spellId = 1, icon = 1, isHarmful = true, dispelName = kind } end
local function auras(unit, ...)
	Mock.Auras(unit, { ... })
	Mock.Fire("UNIT_AURA", unit)
end
local function wait(seconds)
	Mock.NextFrame()
	Mock.Advance(seconds or .6)
	Mock.NextFrame()
end

-- What the client shows in a row of a frame: the numbers of the pictures, or of the kinds, in order.
local function row(one, name)
	local live, out = one.kit.effects.live[name], {}
	for _, seen in ipairs(live and Mock.AuraButtons(live.row.frame) or {}) do out[#out + 1] = name == "harmful" and seen.aura.dispelName or seen.aura.icon end
	return table.concat(out, " ")
end
local function rows(one) return row(one, "harmful") .. " | " .. row(one, "helpful") .. " | " .. row(one, "heals") end
local function told(one, name)
	local out = {}
	for _, square in ipairs(one.kit.effects.told[name]) do
		if square.frame:IsVisible() then out[#out + 1] = square end
	end
	return out
end
local function lacks(one)
	local alert = one.kit.effects.alert
	return alert ~= nil and alert.frame:IsVisible() and plain(alert.frame:GetAlpha()) > 0 and plain(alert.icon:GetTexture()) or nil
end
local function x(one, frame) return frame:GetLeft() - one.kit.body:GetLeft() end

-- What is written on a square, and on a button of a row: the FontString is in a frame of its own, over the rest.
local function counts(one, name)
	local live, out = one.kit.effects.live[name], {}
	for _, seen in ipairs(live and Mock.AuraButtons(live.row.frame) or {}) do
		for _, child in ipairs({ seen.button:GetChildren() }) do
			for _, region in ipairs({ child:GetRegions() }) do
				if region:GetObjectType() == "FontString" then out[#out + 1] = plain(region:GetText()) or "" end
			end
		end
	end
	return table.concat(out, ",")
end
local function stacked(spell, times, extra)
	local one = { name = "x", spellId = spell, icon = spell, sourceUnit = "party2", applications = times }
	for key, value in pairs(extra or {}) do one[key] = value end
	return one
end

describe("effects that are told", function()
	before_boot(load)

	it("show what harms over the health, each kind with its colour and its sign, in every theme", function()
		local one = make({ harmful = { "poison", "magic", "curse", "disease" } })
		for _, theme in ipairs({ "nebula", "aurora", "comet" }) do
			choose("theme", theme)
			local list = told(one, "harmful")
			eq(#list, 4)
			for i, kind in ipairs({ "poison", "magic", "curse", "disease" }) do
				local how = Kit.ThemeData.harms[kind]
				same(list[i].tone, how[1], theme)
				same(list[i].sign, "on-state", theme)
				local file, left = Kit.Media.Icon(how[2], true, 14 / Kit.Client.Pixel())
				eq(list[i].sign:GetTexture(), file)
				eq(Mock.Look(list[i].sign).texCoord[1], left)
				eq(list[i].frame:GetHeight(), 14)
				near(x(one, list[i].frame), 2 + (i - 1) * 15, .01)
				truthy(list[i].frame:GetTop() <= one.kit.body:GetTop() and list[i].frame:GetBottom() >= one.kit.health:GetTop())
			end
		end
		one:Set("harmful", { "magic", "unheard of" })
		eq(#told(one, "harmful"), 1)
		one:Set("harmful", nil)
		eq(#told(one, "harmful"), 0)
	end)

	it("have a different sign for each kind: none is told by its colour alone", function()
		local seen = {}
		for kind, how in pairs(Kit.ThemeData.harms) do
			isNil(seen[how[2]], kind)
			seen[how[2]] = true
			notNil(Kit.IconData.places[how[2]], how[2])
		end
	end)

	it("put what helps from the left and the heals from the right, and leave out what does not fit, the heals last", function()
		local heal = { texture = 7, duration = clock() }
		local one = make({ helpful = { 1, 2, 3, 4, 5, 6, 7, 8 }, heals = { heal, heal } })
		-- (112 - 2 - 3) / 18 is 5 icons in all
		eq(#told(one, "helpful"), 3)
		local heals = told(one, "heals")
		eq(#heals, 2)
		near(one.kit.body:GetRight() - heals[1].frame:GetRight(), 2, .01)
		near(heals[1].frame:GetLeft() - heals[2].frame:GetRight(), 1, .01)
		truthy(told(one, "helpful")[3].frame:GetRight() <= heals[2].frame:GetLeft())
		truthy(heals[1].frame:GetTop() <= one.kit.health:GetBottom() and heals[1].frame:GetBottom() >= one.kit.body:GetBottom())
		one:Set("heals", { heal, heal, heal, heal, heal, heal })
		eq(#told(one, "heals"), 5)
		eq(#told(one, "helpful"), 0)
	end)

	it("cover the part of the time of a heal that has passed", function()
		local time = clock(10)
		local one = make({ heals = { { texture = 7, duration = time }, { texture = 8 } } })
		local list = told(one, "heals")
		local look = Mock.Look(list[1].clock)
		eq(look.duration, time)
		truthy(look.reverse and look.hideNumbers)
		near(look.swipeColor[4], Kit.ThemeData.veils.gone, .001)
		isNil(Mock.Look(list[2].clock).duration, "a heal with no time")
	end)

	it("take a picture the game hides, and show the question mark for one it does not have", function()
		local one = make({ helpful = { Mock.Secret(77) }, heals = { { texture = Mock.Secret(78) }, "not a table" } })
		eq(plain(told(one, "helpful")[1].icon:GetTexture()), 77)
		eq(#told(one, "heals"), 1)
	end)

	it("are not in the frame of a pet, whatever is told", function()
		local pet = make({ variant = "pet", harmful = { "magic" }, helpful = { 1 }, heals = { { texture = 1 } }, lacking = 5, lackingEdge = true })
		for _, name in ipairs({ "harmful", "helpful", "heals" }) do eq(#told(pet, name), 0) end
		isNil(lacks(pet))
	end)

	it("have no trace in the next life of the frame", function()
		local one = make({ harmful = { "magic" }, helpful = { 1 }, heals = { { texture = 1 } }, lacking = 5, lackingEdge = true })
		eq(lacks(one), 5)
		one:Release()
		local again = make({})
		eq(again, one)
		for _, name in ipairs({ "harmful", "helpful", "heals" }) do eq(#told(again, name), 0) end
		isNil(lacks(again))
	end)
end)

describe("how many times an effect is there", function()
	before_boot(load)

	it("is said from two on, on every square that is told, and over the hand of a heal", function()
		local heal = { texture = 7, duration = clock(), count = 4 }
		local one = make({ harmful = { "magic", { kind = "poison", count = 3 }, { kind = "curse", count = 1 } }, helpful = { 1, { texture = 2, count = 12 } },
			heals = { heal, { texture = 8 } } })
		local function said(name)
			local out = {}
			for i, square in ipairs(told(one, name)) do out[i] = square.count:GetText() or "" end
			return table.concat(out, ",")
		end
		eq(said("harmful"), ",3,")
		eq(said("helpful"), ",12")
		eq(said("heals"), "4,")
		eq(told(one, "helpful")[2].icon:GetTexture(), 2)
		local first = told(one, "heals")[1]
		truthy(first.count:GetParent():GetFrameLevel() > first.clock:GetFrameLevel(), "the hand does not cover it")
		one:Set("helpful", { { texture = 2 } })
		eq(said("helpful"), "", "a square used again keeps no number")
	end)

	it("is written by the client on its rows, and follows the effect in a fight", function()
		local one = make({})
		friend("party1")
		auras("party1", stacked(5, 3), stacked(6), stacked(1, 5, { isHarmful = true, dispelName = "Poison" }), stacked(HEAL, 2, { sourceUnit = "player" }))
		Kit.Effects.Follow(one, "party1", HOW)
		wait()
		eq(counts(one, "harmful"), "5")
		eq(counts(one, "helpful"), "3,")
		eq(counts(one, "heals"), "2")
		Mock.EnterCombat()
		auras("party1", stacked(5, 9), stacked(1, nil, { isHarmful = true, dispelName = "Poison" }))
		-- nobody may read a button in a fight: what the client wrote is read after it
		Mock.LeaveCombat()
		eq(counts(one, "harmful"), "")
		eq(counts(one, "helpful"), "9")
		wait()
	end)
end)

describe("the other look of what harms", function()
	before_boot(load)
	local function signs(one) return told(one, "harmful")[1].signs:IsShown(), told(one, "harmful")[1].spells:IsShown() end

	it("is the picture of the spell with a line of the colour of its kind, and the sign of the kind in a corner", function()
		local one = make({ harmful = { { kind = "poison", texture = 31 }, "magic" } })
		local a, b = signs(one)
		eq(a, true)
		eq(b, false)
		choose("harmIcons", "spells")
		a, b = signs(one)
		eq(a, false)
		eq(b, true)
		local list = told(one, "harmful")
		eq(list[1].icon:GetTexture(), 31)
		eq(list[2].icon:GetTexture(), Kit.Client.MISSING, "none was told")
		for i, kind in ipairs({ "poison", "magic" }) do
			local how = Kit.ThemeData.harms[kind]
			same(list[i].edge, how[1])
			same(list[i].mark, how[1])
			eq(list[i].mark:GetTexture(), (Kit.Media.Icon(how[2], true, 7 / Kit.Client.Pixel())))
			truthy(list[i].mark:GetWidth() < list[i].icon:GetWidth() + 1)
		end
		choose("harmIcons", "signs")
		eq((signs(one)), true)
	end)

	it("is a row of its own on the client, made out of a fight; in a fight the one there is stays", function()
		local one = make({})
		friend("party1")
		friend("party2")
		auras("party1", stacked(5, 3, { isHarmful = true, dispelName = "Magic" }))
		auras("party2", stacked(6, nil, { isHarmful = true, dispelName = "Curse" }))
		Kit.Effects.Follow(one, "party1", HOW)
		wait()
		local signRow = one.kit.effects.live.harmful
		eq(signRow.look, "signs")
		Mock.EnterCombat()
		choose("harmIcons", "spells")
		eq(one.kit.effects.live.harmful, signRow)
		truthy(signRow.holder:IsVisible(), "the row there is goes on")
		truthy(one.kit.effects.waits)
		Kit.Effects.Follow(one, "party2", HOW)
		eq(row(one, "harmful"), "Curse")
		Mock.LeaveCombat()
		wait()
		local spellRow = one.kit.effects.live.harmful
		eq(spellRow.look, "spells")
		falsy(signRow.holder:IsVisible())
		eq(row(one, "harmful"), "Curse")
		local button = Mock.AuraButtons(spellRow.row.frame)[1].button
		local pictures = {}
		for _, region in ipairs({ button:GetRegions() }) do pictures[#pictures + 1] = region:GetTexture() end
		local shows = false
		for _, file in ipairs(pictures) do shows = shows or file == 6 end
		truthy(shows, "the picture of the spell")
		eq(counts(one, "harmful"), "")
		-- and back: the first row again, not a third
		local made = #Mock.AuraRows()
		choose("harmIcons", "signs")
		wait()
		eq(one.kit.effects.live.harmful, signRow)
		eq(#Mock.AuraRows(), made)
		eq(row(one, "harmful"), "Curse")
		eq(select(1, one.kit.effects:Made()), 4)
	end)

	it("is the one chosen for a frame that is made after", function()
		choose("harmIcons", "spells")
		local one = make({})
		friend("party1")
		Kit.Effects.Follow(one, "party1", HOW)
		wait()
		eq(one.kit.effects.live.harmful.look, "spells")
		choose("harmIcons", "signs")
	end)
end)

describe("an effect that is lacking", function()
	before_boot(load)

	it("is before the others with a gold line, and around the frame only when asked", function()
		local one = make({ helpful = { 1, 2 }, lacking = 5 })
		eq(lacks(one), 5)
		local alert = one.kit.effects.alert
		near(x(one, alert.square), 2, .01)
		near(x(one, told(one, "helpful")[1].frame), 2 + 18, .01)
		falsy(alert.around:IsVisible())
		one:Set("lackingEdge", true)
		truthy(alert.around:IsVisible())
		truthy(alert.around:GetLeft() < one.kit.body:GetLeft())
		truthy(alert.frame:GetFrameLevel() > one.kit.helpful:GetFrameLevel())
		one:Set("chosen", true)
		truthy(one.kit.chosen:GetFrameLevel() > alert.around:GetFrameLevel(), "the chosen one is seen over it")
		one:Set("lacking", nil)
		isNil(lacks(one))
		near(x(one, told(one, "helpful")[1].frame), 2, .01)
	end)

	it("is around the whole frame of a main one, with its square", function()
		local one = make({ variant = "main", lacking = 5, lackingEdge = true, level = 60 })
		truthy(one.kit.effects.alert.around:GetLeft() < one.kit.square.frame:GetLeft())
		truthy(x(one, one.kit.effects.alert.square) > 0)
	end)

	it("is not said of who is dead, away or out of range, and where the range is hidden the client shows it or not", function()
		for _, no in ipairs({ { "dead", true }, { "away", true }, { "inRange", false }, { "inRange", Mock.Secret(false) } }) do
			local one = make({ lacking = 5, lackingEdge = true, [no[1]] = no[2] })
			isNil(lacks(one), no[1])
			one:Set(no[1], nil)
			eq(lacks(one), 5, no[1])
			one:Release()
		end
		eq(lacks(make({ lacking = 5, inRange = Mock.Secret(true) })), 5)
	end)

	it("pulses with the animations on, and stands still without them", function()
		local begun, ended = 0, 0
		local pulse, stop = Kit.Motion.Pulse, Kit.Motion.StopPulse
		Kit.Motion.Pulse = function(...) begun = begun + 1 return pulse(...) end
		Kit.Motion.StopPulse = function(...) ended = ended + 1 return stop(...) end
		local one = make({ lacking = 5 })
		local square = one.kit.effects.alert.square
		near(square:GetAlpha(), 1, .001)
		eq(begun, 0)
		choose("animations", true)
		one:Set("text", "Oak")
		eq(begun, 1, "once, not at each change of the frame")
		choose("animations", false)
		eq(ended, 1)
		near(square:GetAlpha(), 1, .001)
		choose("animations", true)
		one:Set("lacking", nil)
		eq(ended, 2)
		near(square:GetAlpha(), 1, .001)
	end)
end)

describe("the effects of a unit of the game", function()
	before_boot(load)

	it("are drawn by the client: what harms by kind, what helps with yours first, your heals from the right", function()
		friend("party1")
		Mock.Auras("party1", { theirs(OTHER), mine(MARK), mine(HEAL), theirs(HEAL), harm("Poison"), harm(nil), harm("Magic") })
		local one = make()
		Kit.Effects.Follow(one, "party1", HOW)
		eq(rows(one), "Poison Magic | 21 99 11 | 11")
		auras("party1", harm("Curse"), harm("Disease"))
		eq(rows(one), "Curse Disease |  | ")
		deepEq(Mock.errors, {})
	end)

	it("look as those that are told", function()
		friend("party1")
		Mock.Auras("party1", { harm("Poison"), mine(HEAL) })
		local one = make({ harmful = { "poison" } })
		Kit.Effects.Follow(one, "party1", HOW)
		local live, made = Mock.AuraButtons(one.kit.effects.live.harmful.row.frame)[1].button, told(one, "harmful")[1]
		eq(live:GetWidth(), made.frame:GetWidth())
		near(live:GetLeft(), made.frame:GetLeft(), .01)
		near(live:GetTop(), made.frame:GetTop(), .01)
		local parts = Mock.ui.records[live].parts.kinds
		same(parts[1].texture, "harm-poison")
		same(parts[2].texture, "on-state")
		eq(parts[2].texture:GetTexture(), made.sign:GetTexture())
		deepEq(Mock.Look(parts[2].texture).texCoord, Mock.Look(made.sign).texCoord)
		local heal = Mock.AuraButtons(one.kit.effects.live.heals.row.frame)[1].button
		near(one.kit.body:GetRight() - heal:GetRight(), 2, .01)
		truthy(Mock.Look(Mock.ui.records[heal].parts.clock).duration ~= nil)
	end)

	it("without a list of heals are one row, and none at the right", function()
		friend("party1")
		Mock.Auras("party1", { mine(HEAL), theirs(OTHER) })
		local one = make()
		Kit.Effects.Follow(one, "party1")
		eq(rows(one), " | 11 99 | ")
		isNil(one.kit.effects.live.heals)
	end)

	it("go on in a fight, where nobody can read them", function()
		friend("party1")
		Mock.Auras("party1", { mine(HEAL) })
		local one = make()
		Kit.Effects.Follow(one, "party1", HOW)
		Mock.EnterCombat()
		auras("party1", harm("Magic"), mine(HEAL), theirs(OTHER))
		eq(rows(one), "Magic | 99 | 11")
		-- all that can happen to a frame in a fight
		one:Set({ text = "Oak", dead = true })
		one:Set({ dead = false, chosen = true })
		one:SetFrameLevel(one:GetFrameLevel() + 7)
		one:Set("text", "Elm")
		choose("theme", "aurora")
		choose("palette", "red-green")
		choose("animations", true)
		eq(rows(one), "Magic | 99 | 11")
		Mock.LeaveCombat()
		wait()
		deepEq(Mock.errors, {})
	end)

	it("wait for the end of the fight when the frame was made in it", function()
		friend("party1")
		Mock.EnterCombat()
		Mock.Auras("party1", { harm("Magic") })
		local one = make()
		Kit.Effects.Follow(one, "party1", HOW)
		wait()
		eq(#Mock.AuraRows(), 0)
		Mock.LeaveCombat()
		eq(rows(one), "Magic |  | ")
		eq(#Mock.AuraRows(), 3)
	end)

	it("wait also while the game hides effects out of a fight, and come when it says that this ended", function()
		friend("party1")
		Mock.AurasSecret()
		Mock.Auras("party1", { harm("Magic") })
		local one = make()
		Kit.Effects.Follow(one, "party1", HOW)
		wait()
		eq(#Mock.AuraRows(), 0)
		Mock.AurasSecret(false)
		Mock.Fire("ADDON_RESTRICTION_STATE_CHANGED", 1, 0)
		wait()
		eq(rows(one), "Magic |  | ")
	end)

	it("are of the next unit when the frame is used again, in a fight too, and the rows are the same ones", function()
		friend("party1")
		friend("party2")
		Mock.Auras("party1", { harm("Magic") })
		Mock.Auras("party2", { harm("Curse"), mine(HEAL) })
		local one = make()
		Kit.Effects.Follow(one, "party1", HOW)
		eq(rows(one), "Magic |  | ")
		Mock.EnterCombat()
		one:Release()
		eq(rows(one), " |  | ")
		local again = make()
		eq(again, one)
		eq(rows(again), " |  | ", "nobody follows a unit yet")
		Kit.Effects.Follow(again, "party2", HOW)
		eq(rows(again), "Curse |  | 11")
		eq(#Mock.AuraRows(), 3)
		Kit.Effects.Leave(again)
		eq(rows(again), " |  | ")
		Mock.LeaveCombat()
		deepEq(Mock.errors, {})
	end)

	it("change size only when it is allowed, and are not shown wrong until then", function()
		friend("party1")
		Mock.Auras("party1", { harm("Magic") })
		local one = make()
		Kit.Effects.Follow(one, "party1", HOW)
		Mock.EnterCombat()
		one:Set({ width = 82, height = 50 })
		eq(rows(one), " |  | ")
		Mock.LeaveCombat()
		eq(rows(one), "Magic |  | ")
		eq(Mock.AuraButtons(one.kit.effects.live.harmful.row.frame)[1].button:GetWidth(), 10)
	end)

	it("are of another target at once", function()
		friend("target")
		Mock.Auras("target", { harm("Magic") })
		local one = make({ variant = "main" })
		Kit.Effects.Follow(one, "target", HOW)
		Mock.EnterCombat()
		Mock.Auras("target", { harm("Poison") })
		Mock.Fire("PLAYER_TARGET_CHANGED")
		eq(rows(one), "Poison |  | ")
	end)

	it("hide wholly what a heal lies over in part", function()
		friend("party1")
		Mock.Auras("party1", { mine(HEAL) })
		local one = make()
		Kit.Effects.Follow(one, "party1", HOW)
		local effects = one.kit.effects
		local heal = Mock.AuraButtons(effects.live.heals.row.frame)[1].button
		local under = effects.unders[1]
		local first, step = one.kit.body:GetLeft() + 2, effects.sides.helpful + 1
		truthy(#effects.unders >= 10)
		near((under:GetLeft() - first) % step, 0, .01, "it begins where an icon from the left does")
		truthy(under:GetLeft() <= heal:GetLeft())
		truthy(effects.live.heals.holder:GetFrameLevel() > effects.live.helpful.holder:GetFrameLevel())
	end)

	it("are nothing, and no error, on a client that has no such rows", function()
		friend("party1")
		local plainly = CreateFrame
		_G.CreateFrame = function(kind, ...)
			if kind == "AuraContainer" then error("Unknown frame type") end
			return plainly(kind, ...)
		end
		local one = make({ harmful = { "magic" } })
		Kit.Effects.Follow(one, "party1", HOW)
		wait()
		eq(rows(one), " |  | ")
		eq(#told(one, "harmful"), 1)
		eq(select(3, one.kit.effects:Made()), true)
		deepEq(Mock.errors, {})
	end)
end)

describe("an effect that a unit of the game lacks", function()
	before_boot(load)

	local function follow(token, how)
		local one = make()
		Kit.Units.Give(one, token)
		Kit.Effects.Follow(one, token, how or HOW)
		return one
	end

	it("is said after a second look, and goes when it comes", function()
		friend("party1")
		local one = follow("party1")
		isNil(lacks(one), "not at the first look")
		wait()
		eq(lacks(one), 500)
		auras("party1", theirs(MARK_OF_MANY))
		Mock.NextFrame()
		isNil(lacks(one), "any of the numbers will do, of anybody")
		auras("party1")
		Mock.NextFrame()
		isNil(lacks(one))
		Mock.Advance(.2)
		auras("party1", mine(MARK))
		wait()
		isNil(lacks(one), "it was given again in between")
	end)

	it("is not said of who is dead, offline, out of sight, too far or cannot be helped, nor of nobody", function()
		for what, fields in pairs({ dead = { dead = true }, ghost = { ghost = true }, offline = { connected = false }, ["out of sight"] = { visible = false },
			["too far"] = { distance = 120 }, ["out of range"] = { range = { false, true } }, attackable = { attackable = true }, unsure = { connected = Mock.Secret(true) } }) do
			friend("party1", fields)
			local one = follow("party1")
			wait()
			isNil(lacks(one), what)
			one:Release()
		end
		Mock.Unit("party1", false)
		local one = make()
		Kit.Effects.Follow(one, "party1", HOW)
		wait()
		isNil(lacks(one))
	end)

	it("is said again of who comes back", function()
		local oak = friend("party1", { dead = true })
		local one = follow("party1")
		wait()
		isNil(lacks(one))
		oak.dead = false
		Kit.Units.Give(one, "party1", "health")
		Mock.Fire("UNIT_HEALTH", "party1")
		wait()
		eq(lacks(one), 500)
		oak.connected = false
		Mock.Fire("UNIT_CONNECTION", "party1", false)
		Mock.NextFrame()
		isNil(lacks(one))
	end)

	it("is not said in a fight, nor while the game hides anything of the answer", function()
		friend("party1")
		local one = follow("party1")
		wait()
		eq(lacks(one), 500)
		Mock.EnterCombat()
		isNil(lacks(one), "from its first moment")
		wait()
		isNil(lacks(one))
		Mock.LeaveCombat()
		isNil(lacks(one))
		wait()
		eq(lacks(one), 500)
		Mock.AurasSecret()
		Mock.Fire("ADDON_RESTRICTION_STATE_CHANGED", 1, 2)
		wait()
		isNil(lacks(one))
		Mock.AurasSecret(false)
		auras("party1", { name = "x", spellId = Mock.Secret(MARK), icon = 1 })
		wait()
		isNil(lacks(one), "one that cannot be read may be the one")
	end)

	it("is the first of the list, and another one after it", function()
		friend("party1")
		local one = follow("party1", { lacking = { { spells = { 31 }, texture = 531 }, { spells = { 32 }, texture = 532 } } })
		wait()
		eq(lacks(one), 531)
		auras("party1", mine(31))
		wait()
		eq(lacks(one), 532)
		auras("party1", mine(31), mine(32))
		wait()
		isNil(lacks(one))
	end)

	it("is not said of the next unit by what was seen of the one before", function()
		friend("party1")
		local one = follow("party1")
		wait()
		eq(lacks(one), 500)
		one:Release()
		friend("party2")
		Mock.Auras("party2", { mine(MARK) })
		local again = follow("party2")
		eq(again, one)
		wait()
		isNil(lacks(again))
		auras("party1")
		wait()
		isNil(lacks(again))
		friend("target")
		local main = follow("target")
		wait()
		eq(lacks(main), 500)
		Mock.Auras("target", { mine(MARK) })
		Mock.Fire("PLAYER_TARGET_CHANGED")
		isNil(lacks(main), "another target")
	end)

	it("moves the others one place, and they come back in the event that begins a fight", function()
		friend("party1")
		Mock.Auras("party1", { theirs(OTHER) })
		local one = follow("party1")
		local function first() return x(one, one.kit.effects.live.helpful.holder) end
		near(first(), 2, .01)
		wait()
		near(first(), 20, .01)
		Mock.EnterCombat()
		near(first(), 2, .01)
	end)

	it("is said of nobody without a list", function()
		friend("party1")
		local one = follow("party1", {})
		wait()
		isNil(lacks(one))
	end)
end)

describe("the heals on their way", function()
	before_boot(load)

	local function parts(one)
		local bar = one.kit.health.kit
		return bar.incoming and bar.incoming.more, bar.incoming and bar.incoming.frame, bar.absorb, bar.bar
	end

	it("hang on the end of the health, as long as the bar and with its limits, and are cut at its end", function()
		for _, hide in ipairs({ function(value) return value end, Mock.Secret }) do
			local one = make({ value = hide(40), max = hide(200), incoming = hide(50), absorb = hide(30), marks = false })
			local more, frame, absorb, bar = parts(one)
			truthy(more:IsVisible())
			near(plain(more:GetWidth()), one.kit.health:GetWidth(), .01)
			local limits = Mock.Look(more).limits
			eq(plain(limits[1]), 0)
			eq(plain(limits[2]), 200)
			eq(plain(more:GetValue()), 50)
			for i = 1, more:GetNumPoints() do
				local point, to, at = more:GetPoint(i)
				eq(to, bar:GetStatusBarTexture())
				truthy(point:find("LEFT") and at:find("RIGHT"))
			end
			truthy(Mock.Look(frame).clipsChildren)
			near(frame:GetRight(), bar:GetRight(), .01)
			-- the white goes the other way from the same end
			truthy(absorb.frame:IsVisible())
			one:Release()
		end
	end)

	it("have the colour of the health at half its strength, whatever it is, and follow it", function()
		local one = make({ value = 40, max = 100, incoming = 20, power = "ally" })
		local more = parts(one)
		local function is(token, ...)
			local want = select("#", ...) > 0 and { token, ... } or { Kit.Theme.Colour(token) }
			for i, value in ipairs(rgb(more:GetStatusBarTexture())) do near(value, want[i], .001) end
			near(plain(more:GetStatusBarTexture():GetAlpha()), .5, .001)
			for i, value in ipairs(rgb(one.kit.health.kit.bar:GetStatusBarTexture())) do near(value, rgb(more:GetStatusBarTexture())[i], .001) end
		end
		is("health-ally")
		one:Set({ colours = "class", class = "druid" })
		is("class-druid")
		one:Set("colours", "wounds")
		is(Kit.WoundScale.Colour(.4))
		one:Set("value", 90)
		is(Kit.WoundScale.Colour(.9))
		choose("palette", "red-green")
		is(Kit.WoundScale.Colour(.9))
		one:Set({ value = Mock.Secret(40), byCurve = function() return Mock.Secret(.1), Mock.Secret(.2), Mock.Secret(.3) end })
		deepEq(rgb(more:GetStatusBarTexture()), { .1, .2, .3 })
		near(plain(more:GetStatusBarTexture():GetAlpha()), .5, .001)
	end)

	it("are gone with none, for who is dead, and in the next life of the bar", function()
		local one = make({ value = 40, incoming = 20 })
		local more, frame = parts(one)
		one:Set("incoming", 0)
		falsy(frame:IsShown())
		one:Set("incoming", 20)
		one:Set("dead", true)
		falsy(frame:IsShown())
		one:Set("dead", false)
		truthy(frame:IsShown())
		one:Set("incoming", nil)
		falsy(frame:IsShown())
		one:Set("incoming", 20)
		one:Release()
		falsy(frame:IsShown())
		truthy(more ~= nil)
	end)

	it("come from the game, hidden, with the health", function()
		local oak = friend("party1", { incoming = 25 })
		local one = make()
		Kit.Units.Give(one, "party1")
		truthy(issecretvalue(one:Get("incoming")))
		eq(plain((parts(one)):GetValue()), 25)
		oak.incoming = nil
		Kit.Units.Give(one, "party1", "health")
		isNil(one:Get("incoming"))
		falsy(select(2, parts(one)):IsShown())
	end)
end)
