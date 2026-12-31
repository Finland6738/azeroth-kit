-- The ground of the kit (layer 1 of ADR 0006): UI/Class.lua, Signal.lua, Client.lua and Settings.lua, on the mock client. How a font file
-- is tried is in test_media.lua.
local KIT = "Interface\\AddOns\\ExampleAddon\\Libs\\AzerothKit\\"
local FILES = { "UI/ThemeData.lua", "UI/Class.lua", "UI/Signal.lua", "UI/Client.lua", "UI/Settings.lua" }

-- What an addon gives, over a table of saved values. `change(key, value)` is the addon changing one by itself.
local function addon(saved)
	local given = { name = "Example Addon", prefix = "ExampleAddon", path = KIT, text = function() end }
	local callback
	given.get = function(key) return saved[key] end
	given.set = function(key, value) saved[key] = value end
	given.watch = function(fn) callback = fn end
	return given, function(key, value)
		saved[key] = value
		callback(key)
	end
end

local function load(given)
	local ns = { KitSettings = given or addon({}) }
	for _, file in ipairs(FILES) do Mock.Load(file, "ExampleAddon", ns) end
	return ns.Kit
end

describe("a class", function()
	it("gives its methods to an object, with those of its behaviours", function()
		local Class = load().Class
		local loud = { Say = function(self) return self.word:upper() end }
		local Dog = Class.New("Dog", loud)
		function Dog:Legs() return 4 end
		local dog = Class.Object(Dog, { word = "wow" })
		eq(dog:Say(), "WOW")
		eq(dog:Legs(), 4)
		raises(function() Class.New("Two", loud, { Say = print }) end, "Two: two behaviours have the method Say")
	end)

	it("puts the same functions on every frame, and a table for the private values", function()
		local Class = load().Class
		local Lamp = Class.New("Lamp")
		function Lamp:Light() self.kit.lit = true end
		local a, b = Class.Put(CreateFrame("Frame"), Lamp), Class.Put(CreateFrame("Frame"), Lamp)
		a:Light()
		truthy(a.kit.lit)
		isNil(b.kit.lit)
		eq(rawget(a, "Light"), rawget(b, "Light"))
		isNil(a.__index)
	end)

	it("never takes the place of a method of the client", function()
		local Class = load().Class
		local Bad = Class.New("Bad")
		function Bad:Hide() end
		raises(function() Class.Put(CreateFrame("Button"), Bad) end, "Bad: a Button of the client has already Hide")
	end)
end)

describe("a signal", function()
	it("tells everybody who listens, with who they are", function()
		local Signal = load().Signal
		local signal, heard = Signal.New(), {}
		local function hear(owner, word) heard[owner] = (heard[owner] or "") .. word end
		local a, b = {}, {}
		signal:Listen(a, hear)
		signal:Listen(a, hear)
		signal:Listen(b, hear)
		signal:Fire("x")
		eq(heard[a], "x", "the same function twice counts once")
		signal:Leave(a)
		signal:Fire("y")
		eq(heard[a], "x")
		eq(heard[b], "xy")
	end)

	it("keeps two functions of one owner, and takes away one", function()
		local signal, said = load().Signal.New(), ""
		local owner, one, two = {}, function() said = said .. 1 end, function() said = said .. 2 end
		signal:Listen(owner, one)
		signal:Listen(owner, two)
		signal:Fire()
		eq(said, "12")
		signal:Leave(owner, one)
		signal:Fire()
		eq(said, "122")
	end)

	it("lets go who listens when nobody else holds it", function()
		local signal, heard = load().Signal.New(), 0
		do signal:Listen({}, function() heard = heard + 1 end) end
		collectgarbage()
		signal:Fire()
		eq(heard, 0)
	end)

	it("goes on after an error, which reaches the handler of the game", function()
		local signal, heard = load().Signal.New(), 0
		signal:Listen({ 1 }, function() error("wanted") end)
		local keep = { 2 }
		signal:Listen(keep, function() heard = heard + 1 end)
		local bad = { 3 }
		signal:Listen(bad, function() error("wanted") end)
		signal:Fire()
		eq(heard, 1)
		truthy(#Mock.errors >= 1)
		contains(Mock.errors[1].message, "wanted")
		Mock.ClearErrors()
	end)

	it("can be changed by who hears it", function()
		local signal, late = load().Signal.New(), 0
		local a, b, c = {}, {}, {}
		local other = { [a] = b, [b] = a }
		local calls = 0
		local function leave(owner)
			calls = calls + 1
			signal:Leave(other[owner])
			signal:Listen(c, function() late = late + 1 end)
		end
		signal:Listen(a, leave)
		signal:Listen(b, leave)
		signal:Fire()
		eq(calls, 1, "who was taken away is not called")
		eq(late, 0, "who came is called the next time")
	end)
end)

describe("the client", function()
	it("sends an event of the game to who listens, from one frame", function()
		local Client = load().Client
		local owner, heard = {}, nil
		Client.Listen("ADDON_LOADED", owner, function(self, name) heard = self == owner and name end)
		Client.Listen("PLAYER_LOGIN", owner, function() heard = "in" end)
		Mock.Fire("ADDON_LOADED", "Other")
		eq(heard, "Other")
		Mock.Fire("PLAYER_LOGIN")
		eq(heard, "in")
	end)

	it("sends what happens to one unit to who asked of it, without what the event says, and asks nothing that nobody hears", function()
		Mock.Use("spells")
		local Client = load().Client
		local frames = {}
		hooksecurefunc("CreateFrame", function() frames[#frames + 1] = true end)
		local first, second, heard = {}, {}, {}
		local function hear(owner, ...) heard[#heard + 1] = { owner, select("#", ...) } end
		eq(Client.ListenUnit("UNIT_SPELLCAST_START", "target", first, hear), true)
		Client.ListenUnit("UNIT_SPELLCAST_STOP", "target", first, hear)
		Client.ListenUnit("UNIT_SPELLCAST_START", "target", second, hear)
		eq(#frames, 1, "one frame for a unit")
		Mock.Fire("UNIT_SPELLCAST_START", "player", "Cast-1", 133)
		eq(#heard, 0)
		Client.LeaveUnit("target", second)
		Mock.Fire("UNIT_SPELLCAST_START", "target", "Cast-1", 133)
		deepEq(heard, { { first, 0 } })
		Client.LeaveUnit("target", first)
		Mock.Fire("UNIT_SPELLCAST_START", "target", "Cast-1", 133)
		eq(#heard, 1)
		Client.LeaveUnit("nobody", first)
		_G.KIT_TESTS = nil
		eq(Client.ListenUnit("NO_SUCH_EVENT", "target", first, hear), false)
		deepEq(Mock.errors, {})
	end)

	it("gives every answer of a function of the client, and none for one that is not there or fails", function()
		local Client = load().Client
		_G.ManyAnswers = function(a) return a, nil, 3, nil, 5 end
		local said = Client.Answers("ManyAnswers", 1)
		eq(said[1] + said[3] + said[5], 9)
		isNil(said[2])
		_G.ManyAnswers = function() error("no") end
		deepEq(Client.Answers("ManyAnswers"), {})
		deepEq(Client.Answers("NoAnswers"), {})
	end)

	it("says how large a real pixel is", function()
		local Client = load().Client
		local frame = CreateFrame("Frame", nil, UIParent)
		Mock.SetScreen(2560, 1440, 0.8)
		near(Client.Pixel(frame), 768 / 1440 / 0.8)
		frame:SetScale(1.5)
		near(Client.Pixel(frame), 768 / 1440 / 0.8 / 1.5)
		near(Client.Pixel(), 768 / 1440 / 0.8)
	end)

	it("gives the name and the surname of a player, and only the name of a creature", function()
		local Client = load().Client
		local function of(unit) return { Client.UnitName(unit) } end
		Mock.Name("target", "Aaaa", "Bbbb")
		Mock.Name("nameplate1", "Wolf")
		deepEq(of("player"), { "Tester", "Example" })
		deepEq(of("target"), { "Aaaa", "Bbbb" })
		deepEq(of("nameplate1"), { "Wolf" })
		deepEq(of("nameplate9"), {})
		-- a first result that already holds both is not written twice
		Mock.Name("target", "Aaaa Bbbb", "Bbbb")
		deepEq(of("target"), { "Aaaa Bbbb" })
		-- a realm is not a surname, on a client that has one (the mock client has none: V12)
		_G.GetNormalizedRealmName = function() return "MockRealm" end
		Mock.Name("target", "Aaaa", "MockRealm")
		deepEq(of("target"), { "Aaaa" })
	end)

	it("asks the three calls of a name until one gives the surname, and hands a hidden one as it is", function()
		local Client = load().Client
		Mock.Name("target", "Aaaa", "Bbbb")
		_G.UnitFullName = function() return "Aaaa", "" end
		_G.UnitNameUnmodified = nil
		Mock.MayAsk("UnitNameUnmodified")
		local name, surname = Client.UnitName("target")
		eq(name, "Aaaa")
		eq(surname, "Bbbb")   -- from UnitName
		_G.UnitFullName = function() return Mock.Secret("Aaaa"), Mock.Secret("Cccc") end
		name, surname = Client.UnitName("target")
		truthy(issecretvalue(surname))
		eq(Mock.Reveal(surname), "Cccc")
		_G.UnitFullName = function() error("not for this unit") end
		eq(select(2, Client.UnitName("target")), "Bbbb")
	end)

	it("says whether a value is secret, also where there are none", function()
		local Client = load().Client
		eq(Client.IsSecret(Mock.Secret("a")), true)
		eq(Client.IsSecret("a"), false)
		Mock.Remove("issecretvalue")
		eq(Client.IsSecret("a"), false)
	end)
end)

describe("what the addon gives", function()
	local function refused(change, words)
		local given = addon({})
		change(given)
		raises(function() load(given) end, words)
	end

	it("stops the loading when something needed is missing, by name", function()
		refused(function(given) given.prefix, given.watch = nil, nil end, "prefix is missing; watch is missing")
		raises(function()
			local ns = {}
			for _, file in ipairs(FILES) do Mock.Load(file, "ExampleAddon", ns) end
		end, "ns.KitSettings is missing")
	end)

	it("stops the loading for a wrong or unknown one", function()
		refused(function(given) given.get = "x" end, "get is not a function")
		refused(function(given) given.theme = "x" end, "theme is not a name of the kit")
		refused(function(given) given.style = "tiny" end, 'style is not "full" or "compact"')
		refused(function(given) given.path = "Interface\\AddOns\\X" end, "path does not end with")
	end)

	it("says the size of the windows", function()
		eq(load().Settings.size, "md")
		local given = addon({})
		given.style = "compact"
		eq(load(given).Settings.size, "sm")
	end)

	it("gives the words it has, and nothing for those it has not: the kit has none of its own", function()
		local given = addon({})
		given.text = function(key) return ({ KIT_MORE = "More", KIT_SEARCH = "", KIT_CHOSEN = 3 })[key] end
		local Settings = load(given).Settings
		eq(Settings.Text("KIT_MORE"), "More")
		isNil(Settings.Text("KIT_SEARCH"))
		isNil(Settings.Text("KIT_CHOSEN"))
		isNil(Settings.Text("KIT_NOTHING"))
	end)
end)

describe("what the player chose", function()
	it("is the first value when there is none, or when it cannot be", function()
		local saved = {}
		local Settings = load((addon(saved))).Settings
		eq(Settings.Get("theme"), "nebula")
		eq(Settings.Get("effects"), true)
		saved.theme, saved.scale, saved.highContrast = "warden", 85, "yes"
		eq(Settings.Get("theme"), "nebula")
		eq(Settings.Get("scale"), 100)
		eq(Settings.Get("highContrast"), false)
		saved.theme, saved.scale, saved.effects, saved.palette = "comet", 150, false, "blue-yellow"
		eq(Settings.Get("theme"), "comet")
		eq(Settings.Get("scale"), 150)
		eq(Settings.Get("effects"), false)
		eq(Settings.Get("palette"), "blue-yellow")
	end)

	it("is kept through the addon, and told", function()
		local saved = {}
		local Settings, heard = load((addon(saved))).Settings, {}
		Settings.Listen(heard, function(_, key) heard[#heard + 1] = key end)
		Settings.Set("theme", "aurora")
		eq(saved.theme, "aurora")
		deepEq(heard, { "theme" })
		raises(function() Settings.Set("theme", "warden") end, "theme cannot be warden")
		eq(saved.theme, "aurora")
	end)

	it("has the places of the windows and of the frames and the orders of the tables, and no other name", function()
		local saved = {}
		local Settings = load((addon(saved))).Settings
		Settings.Set("window.main", { x = 1 })
		deepEq(Settings.Get("window.main"), { x = 1 })
		Settings.Set("frame.main", { x = 1, y = 2 })
		deepEq(Settings.Get("frame.main"), { x = 1, y = 2 })
		Settings.Set("table.main", { column = "n", descending = true })
		deepEq(Settings.Get("table.main"), { column = "n", descending = true })
		raises(function() Settings.Get("colour") end, "no setting of this name: colour")
	end)

	it("is followed when the addon changes it, and read again when the player enters", function()
		local given, change = addon({})
		local Settings, heard = load(given).Settings, {}
		Settings.Listen(heard, function(_, key) heard[#heard + 1] = tostring(key) end)
		change("palette", "red-green")
		Mock.Fire("PLAYER_LOGIN")
		deepEq(heard, { "palette", "nil" })
	end)

	it("asks nothing to the addon while the files load", function()
		local given = addon({})
		local function never() error("asked too early") end
		given.get, given.set, given.watch, given.text = never, never, never, never
		load(given)
	end)
end)

describe("a wrong use of the kit", function()
	it("is an error in the tests, on the line that is said, and one line of the report in the game", function()
		local Kit = load()
		local function asks(level) Kit.Client.Wrong("no such thing", level) end
		contains(raises(function() asks(2) end), "test_ground.lua")
		_G.KIT_TESTS = nil
		asks()
		asks()
		deepEq(Kit.Report, { "no such thing" })
	end)
end)

describe("what waits for the end of a fight", function()
	it("is done once, in the order it was asked, with an error of one stopping no other", function()
		local Client = load().Client
		local a, b, done = {}, {}, {}
		local function first(owner) done[#done + 1] = owner == a and "a1" or "b1" end
		local function second() done[#done + 1] = "a2" end
		Mock.EnterCombat()
		Client.AfterFight(a, first)
		Client.AfterFight(b, function() error("one that fails") end)
		Client.AfterFight(b, first)
		Client.AfterFight(a, second)
		Client.AfterFight(a, first)
		deepEq(done, {})
		Mock.LeaveCombat()
		deepEq(done, { "a1", "a2", "b1" })
		eq(#Mock.errors, 1)
		Mock.ClearErrors()
		Mock.EnterCombat()
		Mock.LeaveCombat()
		eq(#done, 3)
	end)

	it("is only what holds something protected, and only in a fight", function()
		local Client = load().Client
		local plain, holder = CreateFrame("Frame"), CreateFrame("Frame")
		CreateFrame("Button", nil, holder, "SecureActionButtonTemplate")
		falsy(Client.Locked(holder))
		truthy(Client.Protected(holder))
		Mock.EnterCombat()
		truthy(Client.Locked(holder))
		falsy(Client.Locked(plain))
	end)
end)

describe("another level", function()
	it("moves what is in the frame as much, also what had a level of its own", function()
		local Client = load().Client
		local frame = CreateFrame("Frame", nil, UIParent)
		local child = CreateFrame("Frame", nil, frame)
		local over = CreateFrame("Frame", nil, child)
		over:SetFrameLevel(frame:GetFrameLevel() + 60)
		local a, b, c = frame:GetFrameLevel(), child:GetFrameLevel(), over:GetFrameLevel()
		Client.SetLevel(frame, a + 500)
		eq(frame:GetFrameLevel(), a + 500)
		eq(child:GetFrameLevel(), b + 500)
		eq(over:GetFrameLevel(), c + 500)
		Client.SetLevel(frame, a)
		eq(over:GetFrameLevel(), c)
	end)
end)
