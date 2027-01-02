-- The bars of who is on the screen, large and small, for every relation, sign and control, with example numbers that are not secret, over
-- a ground that imitates the game: a wood, a meadow in the sun, snow.
local _, ns = ...
local Kit = ns.Kit
local LevelScale = Kit.LevelScale
local Parts, Look, Bar, Live, L = ns.Parts, ns.Look, ns.Bar, ns.Live, ns.L

local COLUMNS, WIDTH, HEIGHT = 3, 256, 156
local NOW, SAMPLES, SHIELDS, TOP = 40, 196, 296, 396   -- where the bars of now begin, those of a health and of a shield made here, and the examples
local UNITS = { "player", "target" }
local MADE = { 61, 999, 9096, 45000 }    -- healths the client hides, for the marks the game places
-- the greatest health, the present one and what a shield absorbs, all hidden: a part, larger than the health, as much as it, none
local SHIELDED = { { 3000, 2100, 900 }, { 3000, 1050, 1800 }, { 3000, 3000, 3000 }, { 3000, 2100, 0 } }

-- The grounds of docs/look.md as a base and a colour laid over it: the same mix as the page's.
local SCENES = { { "dark", "vital-back", "call-leaf", 0.16 }, { "light", "on-role", "call-bolt", 0.52 },
	{ "snow", "on-role", "call-snow", 0.14 } }

-- The examples are beside a player of this level. The level of somebody who is not known cannot be read.
local OWN = 60
local LEVELS = { -7, -6, -3, -2, 0, 2, 3, 4, 5, 6, 7 }   -- both sides of each limit of the colours of a level

local function bar(tone, level, who, health, greatest, more)
	local case = { tone = tone, level = level, who = who, health = health, greatest = greatest }
	if tone ~= "unknown" then case.difference = LevelScale.Difference(tonumber(level) or LevelScale.UNKNOWN, OWN) end
	for key, value in pairs(more or {}) do case[key] = value end
	return case
end

local MANA, RAGE = { "vital-mana", 0.7 }, { "vital-rage", 0.4 }
local function beast(more, health, greatest) return bar("hostile", "62", nil, health or 0.7, greatest or 2600, more) end

local function cases()
	local out = {
		{ "BAR_YOU", bar("self", "60", "player", 0.9, 3400, { resource = MANA, numbers = { "3.1K / 3.4K", "2.8K" } }) },
		{ "BAR_FRIEND", bar("ally", "58", "player", 0.75, 4200, { resource = { "vital-mana", 0.6 } }) },
		{ "BAR_ENEMY", bar("hostile", "61", "player", 0.65, 3900, { resource = RAGE }) },
		{ "BAR_NEUTRAL", bar("neutral", "60", nil, 1, 3000) },
		{ "BAR_TAPPED", bar("tapped", "60", nil, 0.85, 3000) },
		{ "BAR_UNKNOWN", bar("unknown", "??", nil, 1, 0) },
		{ "BAR_PVP_YOU", bar("self", "60", "pvp", 0.9, 3400, { resource = MANA }) },
		{ "BAR_PVP_FRIEND", bar("ally", "58", "pvp", 0.75, 4200, { resource = { "vital-mana", 0.6 } }) },
		{ "BAR_PVP_ENEMY", bar("hostile", "61", "pvp", 0.65, 3900, { resource = RAGE }) },
		{ "BAR_RARE", bar("hostile", "62", "rare", 0.8, 5200) },
		{ "BAR_ELITE", bar("hostile", "64", "elite", 0.8, 7400, { resource = RAGE }) },
		{ "BAR_BOSS", bar("boss", "??", "boss", 0.8, 45000, { resource = MANA }) },
		{ "BAR_BOSS_FRIEND", bar("ally", "??", "boss", 0.8, 45000) },
		{ "BAR_BOSS_TAPPED", bar("tapped", "??", "boss", 0.8, 45000) },
		{ "BAR_WORTH_1", bar("hostile", "62", "elite", 0.55, 30000) },
		{ "BAR_WORTH_2", bar("boss", "??", "boss", 0.6, 450000) },
		{ "BAR_WORTH_3", bar("boss", "??", "boss", 0.6, 4000000, { percent = true, numbers = { "2.4M / 4.0M" } }) },
		{ "BAR_MAGIC", bar("ally", "58", "player", 0.75, 4200, { shape = "magic" }) },
		-- on three of them: the bar keeps the colour of who it is, and on yours alone the yellow would look made by the protection
		{ "BAR_FULL", bar("self", "60", "player", 0.9, 3400, { shape = "full" }) },
		{ "BAR_FULL_FRIEND", bar("ally", "58", "player", 0.75, 4200, { shape = "full" }) },
		{ "BAR_FULL_ENEMY", bar("hostile", "61", "player", 0.65, 3900, { shape = "full" }) },
		{ "BAR_UNDYING", beast({ above = "undying", who = "elite" }) },
		{ "BAR_RETURNS", bar("ally", "58", "player", 0.75, 4200, { above = "returns" }) },
	}
	-- the colours of a level: the same enemy at each limit, then one the game does not tell, and one that cannot be read
	for i, one in ipairs(LEVELS) do
		local case = bar("hostile", tostring(OWN + one), nil, 0.7, 2600)
		table.insert(out, 6 + i, { "BAR_LEVEL", case, { one, LevelScale.Step(case.difference) } })
	end
	table.insert(out, 7 + #LEVELS, { "BAR_LEVEL_UNKNOWN", bar("hostile", "??", nil, 0.7, 2600) })
	local hidden = bar("hostile", "??", nil, 0.7, 2600)
	hidden.difference = nil
	table.insert(out, 8 + #LEVELS, { "BAR_LEVEL_HIDDEN", hidden })
	-- a boss is violet whatever its number: that of a dungeon, far under the player
	table.insert(out, 9 + #LEVELS, { "BAR_LEVEL_BOSS", bar("boss", tostring(OWN - 7), "boss", 0.7, 45000) })
	-- what a shield absorbs, white at the end of the health
	for _, one in ipairs({ { "YOU", bar("self", "60", "player", 1, 3400, { absorb = 0.2, resource = MANA }) },
		{ "FRIEND", bar("ally", "58", "player", 0.6, 4200, { absorb = 0.2 }) }, { "ENEMY", beast({ absorb = 0.25 }, 0.65) },
		{ "NEUTRAL", bar("neutral", "60", nil, 1, 3000, { absorb = 0.3 }) },
		{ "BOSS", bar("boss", "??", "boss", 0.8, 45000, { absorb = 0.15, resource = MANA }) },
		{ "LARGER", bar("self", "60", "player", 0.35, 3400, { absorb = 0.6 }) },
		{ "MAGIC", bar("ally", "58", "player", 0.9, 4200, { absorb = 0.25, shape = "magic" }) } }) do
		out[#out + 1] = { "BAR_SHIELD_" .. one[1], one[2] }
	end
	for _, kind in ipairs({ "armour", "magic", "both" }) do
		for _, way in ipairs({ "more", "less" }) do
			out[#out + 1] = { "BAR_" .. kind .. "_" .. way, beast({ marks = { { kind, way } } }) }
		end
	end
	out[#out + 1] = { "BAR_TWO_MARKS", beast({ marks = { { "armour", "less" }, { "magic", "more" } } }) }
	for _, kind in ipairs({ "stunned", "afraid", "charmed", "asleep", "changed", "disoriented", "unknown", "silenced", "locked",
		"disarmed", "taunted", "rooted", "slowed", "immune", "rising" }) do
		out[#out + 1] = { "LOSS_" .. kind, beast({ loss = kind, percent = true }, 0.72) }
	end
	out[#out + 1] = { "BAR_LOSS_YOU", bar("self", "60", "player", 0.9, 3400, { loss = "stunned", resource = MANA }) }
	out[#out + 1] = { "BAR_LOSS_FRIEND", bar("ally", "58", "player", 1, 4200, { loss = "rooted" }) }
	out[#out + 1] = { "BAR_ALMOST_FULL", beast({ loss = "stunned", percent = true }, 0.92) }
	out[#out + 1] = { "BAR_EVERYTHING", bar("boss", "??", "boss", 0.8, 45000, { above = "returns", resource = { "vital-mana", 0.6 },
		marks = { { "armour", "less" }, { "magic", "more" } }, loss = "slowed", percent = true }) }
	out[#out + 1] = { "BAR_THREAT", bar("boss", "??", "boss", 0.8, 45000, { name = "SAMPLE_BANDIT", threat = "danger",
		percent = true, resource = { "vital-mana", 0.6 } }) }
	-- a tank holds it: only an addon can say so, the game's threat alone does not
	out[#out + 1] = { "BAR_WARD", bar("hostile", "62", nil, 0.86, 4200, { name = "SAMPLE_BANDIT", threat = "ward", percent = true }) }
	-- what an addon puts over a bar: the kit reads nothing for it
	out[#out + 1] = { "BAR_ROWS", bar("hostile", "62", nil, 0.86, 4200, { name = "SAMPLE_BANDIT", threat = "warning", percent = true,
		advice = { words = "SAMPLE_ADVICE", tool = "SAMPLE_TOOL", icon = "block", state = "state-warning" },
		call = { "medical_services", "call-leaf" } }) }
	out[#out + 1] = { "BAR_CALL", bar("ally", "58", "player", 0.75, 4200, { name = "SAMPLE_FRIEND",
		call = { "medical_services", "call-leaf" } }) }
	return out
end
ns.BarCases = cases

-- `args`: what the words of `key` are made with.
local function cell(content, key, case, args)
	local frame = CreateFrame("Frame", nil, content)
	frame:SetSize(WIDTH, HEIGHT)
	local name = Parts.label(frame, "label-small", "health-worth", WIDTH - 8)
	name:SetPoint("TOPLEFT", 4, -2)
	name:SetText(args and L[key]:format(unpack(args)) or L[key])
	name:SetShadowOffset(1, -1)
	local large, small = Bar.New(frame), Bar.New(frame)
	return { frame = frame, name = name, case = case, large = large, small = small }
end

Look.Add("bars", function(content)
	local base, tint = Parts.rect(content, "vital-back", "BACKGROUND", -8), Parts.rect(content, "call-leaf", "BACKGROUND", -7, 0.16)
	base:SetAllPoints()
	tint:SetAllPoints()
	local scene = 1
	local button = Parts.button(content, "", 200, 24, function()
		scene = scene % #SCENES + 1
		local one = SCENES[scene]
		Kit.Theme.Fill(base, one[2])
		Kit.Theme.Fill(tint, one[3], one[4])
		Look.Refresh()
	end)
	button:SetPoint("TOPLEFT", 4, -4)
	-- you and your target as the game says them now, for who has no enemy near
	local head = Parts.label(content, "label-medium", "health-worth")
	head:SetPoint("TOPLEFT", 8, -NOW)
	head:SetText(L["NOW"])
	local missing = Parts.label(content, "label-small", "health-worth", Look.WIDTH - 16)
	missing:SetPoint("TOPLEFT", 8, -NOW - 96)
	missing:SetText(L["NOW_MISSING"])
	local now = {}
	for i, unit in ipairs(UNITS) do
		local name = Parts.label(content, "label-small", "health-worth", 300)
		name:SetPoint("TOPLEFT", 8 + (i - 1) * 384, -NOW - 18)
		now[i] = { unit = unit, name = name, widget = Live.New(content) }
		now[i].widget:SetPoint("TOPLEFT", 76 + (i - 1) * 384, -NOW - 40)
	end
	local made, samples = {}, {}
	local function sample(i, y, amount, health, absorb)
		local one = { amount = amount, health = health, absorb = absorb, widget = Live.New(content) }
		one.widget:SetPoint("TOPLEFT", 8 + (i - 1) * Look.WIDTH / #MADE, -y - 30)
		samples[#samples + 1] = one
	end
	for i, one in ipairs({ { SAMPLES, "MADE" }, { SHIELDS, "MADE_SHIELD" } }) do
		made[i] = Parts.label(content, "label-small", "health-worth", Look.WIDTH - 16)
		made[i]:SetPoint("TOPLEFT", 8, -one[1])
		made[i]:SetText(L[one[2]])
	end
	for i, amount in ipairs(MADE) do sample(i, SAMPLES, amount) end
	for i, one in ipairs(SHIELDED) do sample(i, SHIELDS, unpack(one)) end
	local function live()
		head:SetShadowColor(Kit.Theme.Colour("vital-back"))
		for _, one in ipairs(now) do
			local there = one.unit == "player" or (_G.UnitExists and UnitExists(one.unit)) or false
			one.name:SetText(L[there and "NOW_" .. one.unit or "NOW_NO_TARGET"])
			if there then
				Live.Draw(one.widget, one.unit, "md")
			else
				one.widget:Hide()
			end
		end
	end
	Live.Listen(content, function(what, unit)
		if not content:IsVisible() then return end
		if what == "feed" then
			for _, one in ipairs(now) do
				if one.unit == unit and one.widget:IsShown() then Live.Feed(one.widget) end
			end
		elseif what == "all" or unit == "player" or unit == "target" then
			live()
		end
	end)

	local cells = {}
	for i, one in ipairs(cases()) do
		cells[i] = cell(content, unpack(one))
		cells[i].frame:SetPoint("TOPLEFT", (i - 1) % COLUMNS * WIDTH, -TOP - math.floor((i - 1) / COLUMNS) * HEIGHT)
	end

	return function()
		button.text:SetText(L["GROUND"]:format(L["GROUND_" .. SCENES[scene][1]]))
		live()
		for _, one in ipairs(made) do one:SetShadowColor(Kit.Theme.Colour("vital-back")) end
		for _, one in ipairs(samples) do
			if not Live.Sample(one.widget, one.amount, "md", one.health, one.absorb) then one.widget:Hide() end
		end
		local lowest = TOP + math.ceil(#cells / COLUMNS) * HEIGHT
		for i, one in ipairs(cells) do
			-- the pill of the threat lies left of the square
			local x = one.case.threat and 76 or 8
			one.name:SetShadowColor(Kit.Theme.Colour("vital-back"))
			local _, height = Bar.Draw(one.large, one.case, "md")
			one.large:ClearAllPoints()
			one.large:SetPoint("TOPLEFT", x, -18)
			local _, little = Bar.Draw(one.small, one.case, "sm")
			one.small:ClearAllPoints()
			one.small:SetPoint("TOPLEFT", x, -24 - height)
			-- a bar with rows over it is taller: those are the last, so the page grows under them
			lowest = math.max(lowest, TOP + math.floor((i - 1) / COLUMNS) * HEIGHT + 24 + height + little)
		end
		return lowest
	end
end)
