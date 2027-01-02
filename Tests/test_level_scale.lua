-- The colours of a level beside the player's own (UI/Game/LevelScale.lua): the limits the owner gave on 2027-01-02.
local Kit, Scale

local function load()
	local saved = {}
	local ns = { KitSettings = { name = "Example Addon", prefix = "ExampleLevel", path = "Interface\\AddOns\\ExampleAddon\\",
		get = function(key) return saved[key] end, set = function(key, value) saved[key] = value end, watch = function() end,
		text = function() end } }
	Mock.LoadList("Kit.xml", "ExampleAddon", ns)
	Mock.LoadFamily("UI/Game/Game.xml", "ExampleAddon", ns)
	Kit = ns.Kit
	Scale = Kit.LevelScale
end

describe("the colours of a level", function()
	before_boot(load)

	-- the step of each difference, written here again and not taken from the data
	local STEPS = { [-59] = 1, [-8] = 1, [-7] = 1, [-6] = 2, [-5] = 2, [-3] = 2, [-2] = 3, [-1] = 3, [0] = 3, [1] = 3, [2] = 3, [3] = 4, [4] = 4,
		[5] = 5, [6] = 5, [7] = 6, [8] = 6, [40] = 6 }

	local function is(level, own, number, ground, what)
		deepEq({ Scale.Tokens(Scale.Difference(level, own)) }, { number, ground }, what)
	end

	it("has each limit on both sides, at every level of the player", function()
		for own = 1, 80 do
			for over, step in pairs(STEPS) do
				if own + over > 0 then
					eq(Scale.Difference(own + over, own), over)
					eq(Scale.Step(over), step, over)
					is(own + over, own, "plate-level-" .. step, "plate-level-" .. step .. "-back", own .. " and " .. over)
				end
			end
		end
	end)

	it("puts a level the game does not tell over every limit, also when the player's own is not known", function()
		for _, own in ipairs({ 1, 60, false }) do is(Scale.UNKNOWN, own or nil, "plate-level-6", "plate-level-6-back") end
		is(-1, Mock.Secret(60), "plate-level-6", "plate-level-6-back", "a hidden one of the player")
	end)

	it("guesses nothing of a level that is hidden, missing or none, of the unit or of the player", function()
		local none = { Mock.Secret(60), Mock.Secret(-1), 0, -2, 0 / 0, math.huge, "60", true }
		for i = 1, #none do
			is(none[i], 60, "plate-unknown", "plate-other-back", "the unit, " .. i)
			isNil(Scale.Difference(none[i], 60))
		end
		is(nil, 60, "plate-unknown", "plate-other-back")
		none[2] = -1   -- the player's own is never unknown in this way
		for i = 1, #none do is(60, none[i], "plate-unknown", "plate-other-back", "the player, " .. i) end
		is(60, nil, "plate-unknown", "plate-other-back")
		isNil(Scale.Step(nil))
		deepEq(Mock.errors, {})
	end)

	it("has the player's own always in yellow, whatever the difference", function()
		for over in pairs(STEPS) do
			for _, boss in ipairs({ false, true }) do deepEq({ Scale.Tokens(over, true, boss) }, { "health-self", "health-self-back" }) end
		end
		deepEq({ Scale.Tokens(nil, true) }, { "health-self", "health-self-back" }, "not known")
		deepEq({ Scale.Tokens(nil, true, true) }, { "health-self", "health-self-back" }, "not known, a boss")
	end)

	local function violet(difference, what)
		eq(Scale.Step(difference, true), 6, what)
		deepEq({ Scale.Tokens(difference, false, true) }, { "plate-level-6", "plate-level-6-back" }, what)
		deepEq({ Scale.Tokens(difference, nil, true) }, { "plate-level-6", "plate-level-6-back" }, what)
	end

	it("has a boss always violet, whatever its level", function()
		for _, over in ipairs({ -59, -7, -6, -3, -2, 0, 2, 5, 40 }) do violet(over, over) end
		violet(Scale.Difference(40, 60), "below the player")
		violet(Scale.Difference(60, 60), "equal to it")
		violet(Scale.Difference(62, 60), "above it")
		violet(Scale.Difference(Scale.UNKNOWN, 60), "a level the game does not tell")
		violet(Scale.Difference(Mock.Secret(60), 60), "a hidden level")
		violet(Scale.Difference(60, Mock.Secret(60)), "the player's own hidden")
		violet(nil, "no level at all")
		deepEq(Mock.errors, {})
	end)

	it("guesses nothing of a hidden or missing answer about the boss: the level decides", function()
		for i, answer in ipairs({ Mock.Secret(true), Mock.Secret(false), false, "boss", 1 }) do
			for over, step in pairs(STEPS) do
				eq(Scale.Step(over, answer), step, i)
				deepEq({ Scale.Tokens(over, false, answer) }, { "plate-level-" .. step, "plate-level-" .. step .. "-back" }, i)
			end
			isNil(Scale.Step(nil, answer), i)
			deepEq({ Scale.Tokens(nil, false, answer) }, { "plate-unknown", "plate-other-back" }, i)
		end
		isNil(Scale.Step(nil, nil))
		deepEq({ Scale.Tokens(0) }, { "plate-level-3", "plate-level-3-back" }, "the calls of before")
		deepEq(Mock.errors, {})
	end)

	it("names colours that are the same in every theme", function()
		for _, palette in ipairs(Kit.ThemeData.palettes) do
			Kit.Settings.Set("palette", palette)
			for over in pairs(STEPS) do
				for _, token in ipairs({ Scale.Tokens(over) }) do
					local seen
					for _, theme in ipairs(Kit.ThemeData.themes) do
						Kit.Settings.Set("theme", theme.id)
						local now = { Kit.Theme.Colour(token) }
						seen = seen or now
						deepEq(now, seen, palette .. " " .. theme.id .. " " .. token)
					end
				end
			end
		end
	end)
end)
