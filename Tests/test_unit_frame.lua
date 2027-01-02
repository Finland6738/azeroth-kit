-- The component UnitFrame, beside what every component does (test_components.lua): what it shows of a unit, hidden or not. What the game is asked is
-- in test_units.lua.
local ns, Kit, W, choose, prefixes, texts = nil, nil, nil, nil, 0, nil

local function load()
	Mock.Use("units")   -- the curves and the texts of what may be hidden; no unit is asked here
	prefixes = prefixes + 1
	local saved = {}
	texts = { KIT_DEAD = "Dead" }
	ns = { KitSettings = { name = "Example Addon", prefix = "ExampleUnit" .. prefixes, path = "Interface\\AddOns\\ExampleAddon\\",
		get = function(key) return saved[key] end, set = function(key, value) saved[key] = value end, watch = function() end,
		text = function(key) return texts[key] end } }
	Mock.LoadList("Kit.xml", "ExampleAddon", ns)
	Mock.LoadFamily("UI/Game/Game.xml", "ExampleAddon", ns)
	Kit = ns.Kit
	W, choose = Kit.Widgets, function(key, value) Kit.Settings.Set(key, value) end
	choose("animations", false)
end

local function make(options)
	local one = W.UnitFrame(UIParent, options)
	one:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 10, -10)
	return one
end

local function plain(value) return issecretvalue(value) and Mock.Reveal(value) or value end
local function rgb(texture)
	local r, g, b = texture:GetVertexColor()
	return { plain(r), plain(g), plain(b) }
end
local function same(have, token, note)
	local want = { Kit.Theme.Colour(token) }
	for i = 1, 3 do near(have[i], want[i], .001, (note or "") .. " " .. token) end
end
local function fill(one) return rgb(one.kit.health.kit.bar:GetStatusBarTexture()) end
local function inks(text) return { text:GetTextColor() } end
local function shown(text) return text:IsVisible() and plain(text:GetText()) or nil end
local function alpha(one) return plain(one.kit.all:GetAlpha()) end
-- top, bottom, left and right of a part, from the top left of the frame
local function box(one, part)
	local left, bottom, width, height = part:GetRect()
	local x, y, _, whole = one:GetRect()
	local top = y + whole - (bottom + height)
	return { top = top, bottom = top + height, left = left - x, right = left - x + width }
end

local RELATIONS = { self = "health-self", ally = "health-ally", neutral = "plate-neutral", hostile = "plate-hostile", boss = "plate-boss",
	tapped = "plate-tapped", unknown = "plate-unknown" }

describe("the frame of a unit", function()
	before_boot(load)

	it("has its parts one under the other and none over another, at every size a group has", function()
		for _, size in ipairs({ { 112, 72 }, { 100, 66 }, { 90, 58 }, { 82, 50 }, { 160, 120 } }) do
			for _, variant in ipairs({ "member", "main" }) do
				local note = variant .. " " .. size[1] .. " x " .. size[2]
				local one = make({ variant = variant, width = variant == "main" and 275 or size[1], height = size[2], resource = "mana", value = 50 })
				local harmful, helpful = one.kit.harmful, one.kit.helpful
				local side, other = one.kit.effects.sides.harmful, one.kit.effects.sides.helpful
				local a, b, c, d = box(one, harmful), box(one, one.kit.health), box(one, one.kit.resource), box(one, helpful)
				near(a.top, 1, .01, note)
				near(b.top - a.bottom, 1, .01, note)
				near(c.top - b.bottom, 1, .01, note)
				near(d.top - c.bottom, 0, .01, note)
				near(size[2] - d.bottom, 1, .01, note)
				truthy(b.bottom - b.top > math.max(a.bottom - a.top, c.bottom - c.top, d.bottom - d.top), note .. ": the health is the largest")
				eq(side, a.bottom - a.top, note)
				eq(other, d.bottom - d.top - 1, note)
				one:Release()
			end
		end
	end)

	it("gives the room of the resource to the health of who has none, and has no strips for a pet", function()
		local one = make({ value = 50, resource = "rage" })
		local before = box(one, one.kit.health)
		same(rgb(one.kit.resource.kit.bar:GetStatusBarTexture()), "vital-rage")
		one:Set("resource", nil)
		falsy(one.kit.resource:IsVisible())
		eq(box(one, one.kit.health).bottom, before.bottom + 5)
		local pet = make({ variant = "pet", value = 50, resource = "energy", text = "Wolf" })
		falsy(pet.kit.harmful:IsVisible())
		eq(pet:GetHeight(), 26)
		truthy(pet.kit.sign:IsVisible())
		falsy(pet.kit.inner:IsVisible(), "a pet has no role")
	end)

	it("colours the health by whose it is, by the class or by how much is left, and an enemy always by who it is", function()
		for _, palette in ipairs(Kit.ThemeData.palettes) do
			choose("palette", palette)
			for power, token in pairs(RELATIONS) do
				local one = make({ power = power, value = 50, class = "druid" })
				same(fill(one), token, palette)
				one:Set("colours", "class")
				local friend = power == "self" or power == "ally"
				same(fill(one), friend and "class-druid" or token, palette)
				one:Set({ colours = "wounds", value = 10 })
				same(fill(one), friend and "wound-grave" or token, palette)
				one:Release()
			end
		end
		local one = make({ power = "ally", colours = "class", value = 50 })
		same(fill(one), "health-ally", "a class nobody said")
	end)

	it("goes from green to yellow, orange and red as health is lost, and follows the palette", function()
		local one = make({ colours = "wounds", max = 100 })
		for part, token in pairs({ [100] = "wound-none", [90] = "wound-none", [65] = "wound-light", [40] = "wound-serious", [20] = "wound-grave",
			[0] = "wound-grave" }) do
			one:Set("value", part)
			same(fill(one), token, tostring(part))
		end
		one:Set("value", 30)
		local low, high, now = { Kit.Theme.Colour("wound-grave") }, { Kit.Theme.Colour("wound-serious") }, fill(one)
		for i = 1, 3 do near(now[i], (low[i] + high[i]) / 2, .001) end
		one:Set("value", 95)
		choose("palette", "red-green")
		same(fill(one), "wound-none", "red-green")
	end)

	it("colours a hidden health with what the game reads on the curve of the kit, and by whose it is when it refuses", function()
		local part = .4
		local one = make({ power = "ally", colours = "wounds", value = Mock.Secret(40), max = Mock.Secret(100),
			byCurve = function(curve)
				local r, g, b = curve.At(part)
				return Mock.Secret(r), Mock.Secret(g), Mock.Secret(b)
			end })
		same(fill(one), "wound-serious")
		part = .1
		one:Set("value", Mock.Secret(10))
		same(fill(one), "wound-grave", "another value")
		part = 1
		choose("palette", "red-green")
		same(fill(one), "wound-none", "another palette has another curve")
		one:Set("byCurve", function() error("not here") end)
		same(fill(one), "health-ally", "it fails")
		one:Set("byCurve", function() end)
		same(fill(one), "health-ally", "it says nothing")
		one:Set("byCurve", nil)
		same(fill(one), "health-ally")
		one:Set("colours", nil)
		choose("theme", "aurora")
		same(fill(one), "health-ally")
		deepEq(Mock.errors, {})
	end)

	it("covers with white what a shield absorbs in the three ways, hidden or not", function()
		for _, way in ipairs({ "relation", "class", "wounds" }) do
			local one = make({ power = "ally", class = "priest", colours = way, value = 60, max = 100, absorb = 20 })
			local absorb = one.kit.health.kit.absorb
			truthy(absorb.frame:IsVisible(), way)
			eq(absorb.white:GetValue(), 20)
			same(rgb(absorb.white:GetStatusBarTexture()), "health-absorb", way)
			one:Set({ value = Mock.Secret(60), max = Mock.Secret(100), absorb = Mock.Secret(30) })
			eq(plain(absorb.white:GetValue()), 30)
			one:Set("absorb", nil)
			falsy(absorb.frame:IsVisible(), way)
		end
	end)

	it("has the marks along the top of the health, without their worth, and none for a pet or without the option", function()
		local one = make({ value = 50, max = 4200 })
		local marks = one.kit.health.kit.marks
		truthy(marks.frame:IsVisible())
		isNil(marks.known.worth.text)
		local high = one.kit.health:GetHeight()
		for _, mark in ipairs(marks.known.marks) do
			if mark:IsShown() then
				near(box(one, mark).top, box(one, one.kit.health).top, .01)
				truthy(mark:GetHeight() <= high * .43)
			end
		end
		eq(one:GetHeight(), 72, "the worth takes no room")
		one:Set("marks", false)
		falsy(marks.frame:IsVisible())
		local pet = make({ variant = "pet", value = 50, max = 4200 })
		isNil(pet.kit.health.kit.marks)
	end)

	it("writes nothing, what is missing, what there is or both, when it can be read", function()
		_G.AbbreviateNumbers = nil
		local one = make({ value = 1500, max = 4000, text = "Oak" })
		isNil(shown(one.kit.number))
		eq(shown(one.kit.name), "Oak")
		for number, words in pairs({ missing = "-2500", current = "1500", both = "1500 / 4000" }) do
			one:Set("number", number)
			eq(shown(one.kit.number), words)
		end
		one:Set({ number = "missing", value = 4000 })
		isNil(shown(one.kit.number), "nothing is missing")
		one:Set("format", function(amount) return amount .. " hp" end)
		one:Set("value", 3000)
		eq(shown(one.kit.number), "-1000 hp")
		-- the larger one says both, and its resource, without being told
		local large = make({ variant = "main", value = 1500, max = 4000, resource = "mana", resourceValue = 700, resourceMax = 900 })
		eq(shown(large.kit.number), "1500 / 4000")
		eq(shown(large.kit.left), "700")
		large:Set("number", "none")
		isNil(shown(large.kit.number))
		isNil(shown(large.kit.left))
	end)

	it("writes hidden amounts without reading them", function()
		_G.AbbreviateNumbers = function(amount) return Mock.Secret(plain(amount) .. "!") end
		local one = make({ value = Mock.Secret(1500), max = Mock.Secret(4000), missing = Mock.Secret(2500), text = Mock.Secret("Oak") })
		for number, words in pairs({ missing = "-2500", current = "1500!", both = "1500! / 4000!" }) do
			one:Set("number", number)
			eq(shown(one.kit.number), words)
		end
		eq(shown(one.kit.name), "Oak")
		one:Set("number", "missing")
		one:Set("missing", nil)
		isNil(shown(one.kit.number), "the game says nothing of it")
		-- a client without the two calls that know a 0
		_G.C_StringUtil = nil
		one:Set("missing", Mock.Secret(300))
		eq(shown(one.kit.number), "-300!")
		-- a format that computes with it
		one:Set("format", function(amount) return amount + 1 end)
		eq(shown(one.kit.number), "-300!")
		deepEq(Mock.errors, {})
	end)

	it("cuts the name where the number begins, and keeps a long number in the frame", function()
		_G.AbbreviateNumbers = nil
		local one = make({ value = 1500, max = 4000, number = "current", role = "tank", text = "A name that is much longer than the frame is" })
		truthy(box(one, one.kit.name).right <= box(one, one.kit.number).left)
		truthy(box(one, one.kit.name).left >= box(one, one.kit.disc).right)
		one:Set({ number = "both", value = 123456789, max = 987654321 })
		truthy(box(one, one.kit.number).left >= 0)
		truthy(box(one, one.kit.number).right <= 112)
	end)

	it("shows the role on a disc of its colour", function()
		local one = make({ value = 50 })
		falsy(one.kit.disc:IsVisible())
		for _, role in ipairs({ "tank", "healer", "damage" }) do
			one:Set("role", role)
			truthy(one.kit.sign:IsVisible())
			same(rgb(one.kit.inner), "role-" .. role)
			same(rgb(one.kit.sign), "on-role")
			local function drawn() return table.concat(Mock.Look(one.kit.sign).texCoord, " ") end
			local full = drawn()
			one:Set("away", true)
			local outline = drawn()
			ne(outline, full, "farther than 100 yards: only the outline")
			one:Set({ away = false, inRange = false })
			eq(drawn(), full, "too far for a spell, and not for this")
			one:Set("dead", true)
			eq(drawn(), outline, "dead")
			one:Set({ dead = false, inRange = true })
			eq(drawn(), full)
		end
		one:Set("role", nil)
		falsy(one.kit.sign:IsVisible())
	end)

	it("fades who is far, whether the game says it or hides it, and not who was not looked at", function()
		local one = make({ value = 50 })
		eq(alpha(one), 1)
		one:Set("inRange", false)
		eq(alpha(one), .45)
		one:Set("inRange", true)
		eq(alpha(one), 1)
		one:Set("inRange", Mock.Secret(false))
		eq(alpha(one), .45)
		one:Set("inRange", Mock.Secret(true))
		eq(alpha(one), 1)
		one:Set("inRange", nil)
		eq(alpha(one), 1)
	end)

	it("is grey and faded when dead, also far, and as before when alive again", function()
		local one = make({ variant = "main", power = "ally", colours = "class", class = "mage", value = Mock.Secret(0), max = Mock.Secret(4000),
			absorb = Mock.Secret(10), resource = "mana", resourceValue = 50, role = "tank", who = "player", level = 60, ownLevel = 60, inRange = false,
			text = "Oak" })
		one:Set("dead", true)
		eq(alpha(one), .5)
		same(fill(one), "health-dead")
		eq(one.kit.health.kit.bar:GetValue(), 1, "the whole bar")
		eq(one.kit.resource.kit.bar:GetValue(), 0)
		falsy(one.kit.health.kit.absorb.frame:IsVisible())
		falsy(one.kit.health.kit.marks.frame:IsVisible())
		same(rgb(one.kit.inner), "health-dead")
		same(rgb(one.kit.square.who), "plate-tapped")
		eq(shown(one.kit.number), "Dead")
		eq(shown(one.kit.name), "Oak")
		isNil(shown(one.kit.left))
		one:Set({ dead = false, value = Mock.Secret(900) })
		eq(alpha(one), .45)
		same(fill(one), "class-mage")
		eq(plain(one.kit.health.kit.bar:GetValue()), 900)
		eq(plain(Mock.Look(one.kit.health.kit.bar).limits[2]), 4000)
		truthy(one.kit.health.kit.absorb.frame:IsVisible())
		texts.KIT_DEAD = nil
		one:Set("dead", true)
		isNil(shown(one.kit.number), "an addon without the word")
	end)

	it("lights a line around the chosen one, outside of it", function()
		local one = make({ value = 50 })
		falsy(one.kit.chosen:IsVisible())
		one:Set("chosen", true)
		truthy(one.kit.chosen:IsVisible())
		truthy(box(one, one.kit.chosen).left < 0)
		truthy(one.kit.chosen:GetParent() == one, "it is not faded with the frame")
	end)

	it("has a square as high as itself, joined to it, with who it is and the level in the colours of each", function()
		local one = make({ variant = "main", power = "hostile", who = "elite", value = 50, level = 63, ownLevel = 60 })
		local square, body = box(one, one.kit.square.frame), box(one, one.kit.body)
		eq(square.bottom - square.top, 86)
		eq(square.right - square.left, 86)
		near(square.right - body.left, Kit.Client.Pixel(one), .01, "one line between the two")
		near(body.right, 275, .01)
		same(rgb(one.kit.square.who), "plate-hostile")
		same(rgb(one.kit.square.veil), "plate-hostile")
		near(one.kit.square.veil:GetAlpha(), Kit.ThemeData.veils.square, .001)
		eq(shown(one.kit.square.level), "63")
		same(inks(one.kit.square.level), "plate-level-4")
		truthy(box(one, one.kit.square.who).bottom <= box(one, one.kit.square.level).top, "the level is under it")
		one:Set("level", -1)
		eq(shown(one.kit.square.level), "??")
		same(inks(one.kit.square.level), "plate-level-6")
		one:Set("ownLevel", nil)
		one:Set("level", 60)
		same(inks(one.kit.square.level), "health-worth", "nobody can judge it")
		one:Set("who", nil)
		falsy(one.kit.square.who:IsVisible())
		local middle = box(one, one.kit.square.level)
		near((middle.top + middle.bottom) / 2, 43, 1, "alone it is in the middle")
	end)

	it("has the level of a boss violet whatever the number, told by who it is or by its power", function()
		local function boss(one, level, what)
			for _, number in ipairs({ level, 40, 60, 62, -1 }) do
				one:Set("level", number)
				same(inks(one.kit.square.level), "plate-level-6", what .. " " .. number)
			end
		end
		local one = make({ variant = "main", power = "ally", who = "boss", level = 55, ownLevel = 60 })
		eq(shown(one.kit.square.level), "55", "the number stays")
		boss(one, 55, "a friendly one")
		one:Set("power", "tapped")
		boss(one, 55, "one taken by others")
		one:Set("power", "hostile")
		boss(one, 55, "who says so, and power does not")
		one:Set("who", "elite")
		one:Set("level", 60)
		same(inks(one.kit.square.level), "plate-level-3", "no boss any more")
		one:Set("power", "boss")
		boss(one, 55, "power alone")
		local unread = make({ variant = "main", power = "ally", who = "boss" })
		same(inks(unread.kit.square.level), "plate-level-6", "no level at all")
		eq(shown(unread.kit.square.level), "??")
		local own = make({ variant = "main", power = "self", who = "boss", level = 60, ownLevel = 60 })
		same(inks(own.kit.square.level), "health-self")
		one:Set("dead", true)
		same(inks(one.kit.square.level), "health-worth", "a dead one keeps its number as it was")
		deepEq(Mock.errors, {})
	end)

	it("has your own level always yellow, whatever the steps would say", function()
		for _, own in ipairs({ 60, 70, 10, false }) do
			local one = make({ variant = "main", power = "self", who = "player", level = 60, ownLevel = own or nil })
			same(inks(one.kit.square.level), "health-self")
		end
	end)

	it("lets the game show one of two signs when the flag for PvP is hidden", function()
		for _, flagged in ipairs({ true, false }) do
			local one = make({ variant = "main", power = "hostile", who = "player", level = 60, flagged = Mock.Secret(flagged) })
			eq(plain(one.kit.square.who:GetAlpha()), flagged and 0 or 1)
			eq(plain(one.kit.square.pvp:GetAlpha()), flagged and 1 or 0)
			choose("theme", flagged and "aurora" or "comet")
			eq(plain(one.kit.square.who:GetAlpha()), flagged and 0 or 1, "another theme")
			one:Set("flagged", nil)
			falsy(one.kit.square.pvp:IsVisible())
			eq(one.kit.square.who:GetAlpha(), 1)
		end
	end)

	it("changes only what moves when a value moves", function()
		local one = make({ variant = "main", value = 50, text = "Oak", number = "current", level = 60 })
		local sized, wrote = 0, false
		hooksecurefunc(one.kit.body, "SetSize", function() sized = sized + 1 end)
		hooksecurefunc(one.kit.square.level, "SetText", function() wrote = true end)
		one:Set({ value = 40, absorb = 5 })
		eq(one.kit.health.kit.bar:GetValue(), 40)
		eq(shown(one.kit.number), "40")
		deepEq({ sized, wrote }, { 0, false })
		one:Set("height", 90)
		deepEq({ sized, wrote }, { 1, true })
	end)

	it("does not place the marks of a hidden health again when only the health moves", function()
		local one = make({ value = Mock.Secret(50), max = Mock.Secret(4000) })
		Mock.NextFrame()
		local filled = 0
		Kit.Marks.Worked:Listen(one, function(_, what) if what == "filled" then filled = filled + 1 end end)
		one:Set("value", Mock.Secret(40))
		one:Set("chosen", true)
		Mock.NextFrame()
		eq(filled, 0)
		one:Set("max", Mock.Secret(5000))
		Mock.NextFrame()
		eq(filled, 1)
	end)

	it("keeps the words over the bars and the marks, whatever its own level is", function()
		local one = make({ value = 50, max = 4200, chosen = true })
		one:SetFrameLevel(40)
		one:Set("text", "Oak")
		local health = one.kit.health
		truthy(health:GetFrameLevel() > 40)
		truthy(one.kit.over:GetFrameLevel() > health.kit.marks.frame:GetFrameLevel())
		truthy(one.kit.harmful:GetFrameLevel() > health:GetFrameLevel())
		truthy(one.kit.chosen:GetFrameLevel() > one.kit.over:GetFrameLevel())
	end)

	it("gives back its bars as they were: an ordinary bar has its edge and its own colour again", function()
		local one = make({ power = "ally", colours = "class", class = "rogue", value = 50 })
		local inner = { [one.kit.health] = true, [one.kit.resource] = true }
		one:Release()
		for _ = 1, 2 do
			local bar = W.StatusBar(UIParent, { value = 50 })
			truthy(inner[bar])
			truthy(bar.kit.edge:IsShown())
			same(rgb(bar.kit.bar:GetStatusBarTexture()), "health-self")
			same(Mock.Look(bar.kit.ground).vertexColor or Mock.Look(bar.kit.ground).color, "vital-back")
		end
	end)
end)
