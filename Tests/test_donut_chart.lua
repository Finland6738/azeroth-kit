-- DonutChart (UI/Charts/DonutChart.lua and its parts): the ring, the pie and the rings. What every component does is in test_components.lua, the
-- numbers and how a slice is painted in test_round_numbers.lua; the legend, the tooltip and the wait that it holds in test_chart_legend.lua.
local ns, Kit, W, TEXTS, saved, prefixes = nil, nil, nil, {}, {}, 0
local TURN = 2 * math.pi

local function load(choices)
	prefixes = prefixes + 1
	saved = choices or {}
	ns = { KitSettings = { name = "Example Addon", prefix = "ExampleDonut" .. prefixes, path = "Interface\\AddOns\\ExampleAddon\\",
		get = function(key) return saved[key] end, set = function(key, value) saved[key] = value end, watch = function() end,
		text = function(key) return TEXTS[key] end } }
	Mock.LoadList("Kit.xml", "ExampleAddon", ns)
	Mock.LoadFamily("UI/Charts/Charts.xml", "ExampleAddon", ns)
	Kit = ns.Kit
	W = Kit.Widgets
end

local function chart(options)
	options.width = options.width or 360
	options.height = options.height or 200
	local one = W.DonutChart(UIParent, options)
	one:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 10, -10)
	return one
end

local function shownOf(pool)
	local out = {}
	for _, one in ipairs(pool) do
		if one:IsShown() then out[#out + 1] = one end
	end
	return out
end

local function labels(pool)
	local out = {}
	for _, one in ipairs(shownOf(pool)) do out[#out + 1] = one:GetText() end
	return out
end

local function middle(one) return labels(one.kit.ground.numbers)[1], labels(one.kit.ground.notes)[1] end

local function painted(have, token, note)
	local r, g, b = Kit.Theme.Colour(token)
	near(have[1], r, 1e-6, note or token)
	near(have[2], g, 1e-6, note or token)
	near(have[3], b, 1e-6, note or token)
end

local function colour(region) return Mock.Look(region).vertexColor end

-- Of the pieces that are painted, those in the colour of `token`.
local function pieces(one, token)
	local out, r, g, b = {}, Kit.Theme.Colour(token)
	for _, piece in ipairs(shownOf(one.kit.slices.pieces)) do
		local c = colour(piece)
		if math.abs(c[1] - r) + math.abs(c[2] - g) + math.abs(c[3] - b) < 1e-6 then out[#out + 1] = piece end
	end
	return out
end

-- Puts the pointer `far` from the centre at `angle`.
local function hover(one, angle, far)
	-- a chart made of another one is under the pointer already: in the game it is told of it again when it is shown
	if not one.kit.hover:GetScript("OnUpdate") then
		Mock.Unhover(one.kit.hover)
		Mock.Hover(one.kit.hover)
	end
	local plot, g = one.kit.plot, one.kit.geometry
	local x, y = Kit.ChartAngles.Point(angle, far)
	local scale = plot:GetEffectiveScale()
	Mock.MoveMouse((plot:GetLeft() + g.x + x) * scale, (plot:GetBottom() + g.y + y) * scale)
	Mock.NextFrame()
end

local function tip()
	local out = {}
	for _, frame in ipairs({ UIParent:GetChildren() }) do
		if frame.kitTip and frame:IsShown() then
			for _, fs in ipairs(frame.kitTip.texts) do
				if fs:IsShown() then out[#out + 1] = fs:GetText() end
			end
		end
	end
	return out
end

local function gold()
	return { { text = "Gold", points = { { y = 520, text = "Quests" }, { y = 310, text = "Kills" }, { y = 260, text = "Sales" }, { y = 150, text = "Gathering" } } } }
end

local function shares(...)
	local out, names = {}, { "Tanks", "Healers", "Damage", "Pets", "Four", "Five", "Six", "Seven" }
	for i, y in ipairs({ ... }) do out[i] = { y = y, text = names[i] } end
	return out
end

describe("a ring", function()
	before_boot(function() TEXTS = {} load() end)

	it("has a slice for each part in its colour, all the way round, and the total in the middle", function()
		local one = chart({ series = gold(), middleText = "gold" })
		local ring = one.kit.rings[1]
		eq(#ring.slices, 4)
		eq(ring.slices[1].from, 0)
		near(ring.slices[1].to, TURN * 520 / 1240, 1e-9)
		eq(ring.slices[4].to, TURN)
		for i = 1, 4 do truthy(#pieces(one, "series-" .. i) >= 2, i) end
		eq(#pieces(one, "surface-3"), 0)
		deepEq({ middle(one) }, { "1240", "gold" })
		deepEq(labels(one.kit.legend), { "Quests", "Kills", "Sales", "Gathering" })
		truthy(one.kit.slices.pieces[1]:GetTexture():find("slice_65", 1, true))
		falsy(one.kit.empty:IsShown())
		local g = one.kit.geometry
		truthy(g.radius * 2 <= g.tall and g.x == g.wide / 2)
	end)

	it("writes in the middle what the addon says, by `format`, smaller where it does not fit, and never cut", function()
		local one = chart({ series = gold(), format = function(value) return value .. " g" end })
		eq((middle(one)), "1240 g")
		one:Set({ middle = "12", middleText = "of 40" })
		deepEq({ middle(one) }, { "12", "of 40" })
		local size = select(2, one.kit.ground.numbers[1]:GetFont())
		one:Set({ middle = "1234567890123" })
		truthy(select(2, one.kit.ground.numbers[1]:GetFont()) < size)
		falsy(one.kit.ground.numbers[1]:IsTruncated())
		one:Set({ middle = ("9"):rep(60) })
		eq((middle(one)), nil)
		one:Set({ variant = "pie", middle = "12" })
		eq((middle(one)), nil)
	end)

	it("goes round whole, with no side, when it is one part; zero has no slice and stays in the legend", function()
		local one = chart({ series = { { points = shares(0, 7, 0) } } })
		eq(one.kit.slices.used, 8)
		eq(#pieces(one, "series-2"), 8)
		eq((middle(one)), "7")
		deepEq(labels(one.kit.legend), { "Tanks", "Healers", "Damage" })
		hover(one, 0, one.kit.geometry.radius * .8)
		deepEq(tip(), { "Healers: 7 \194\183 100%" })
		hover(one, 6, one.kit.geometry.radius * .8)
		deepEq(tip(), { "Healers: 7 \194\183 100%" })
	end)

	it("is an empty ring with the words of `empty` when nothing is over zero", function()
		for _, series in ipairs({ {}, { { points = {} } }, { { points = shares(0, 0) } }, { { points = shares(-3, -1) } }, { { points = shares(Mock.Secret(4)) } } }) do
			local one = chart({ series = series, empty = "No data yet" })
			eq(#pieces(one, "surface-3"), 8)
			eq(one.kit.slices.used, 8)
			eq(one.kit.empty:GetText(), "No data yet")
			truthy(one.kit.empty:IsShown())
			eq(#labels(one.kit.legend), 0)
			eq((middle(one)), nil)
			falsy(one.kit.hover:IsShown())
			one:Set("series", gold())
			eq(#pieces(one, "surface-3"), 0)
			falsy(one.kit.empty:IsShown())
			one:Release()
		end
		deepEq(Mock.errors, {})
	end)

	it("says neither the total nor a share when one is hidden or under zero, and never reads it", function()
		for _, hole in ipairs({ { y = Mock.Secret(5), text = "Hole" }, { y = -5, text = "Hole" }, { text = "Hole" } }) do
			local one = chart({ series = { { text = "Gold", points = { { y = 10, text = "A" }, hole, { y = 30, text = "B" } } } }, legendValues = true })
			eq(#one.kit.rings[1].slices, 2)
			eq((middle(one)), nil)
			deepEq(labels(one.kit.legend), { "A", "Hole", "B" })
			hover(one, 1, one.kit.geometry.radius * .8)
			deepEq(tip(), { "Gold", "A: 10" })
			one:Set("middle", "?")
			eq((middle(one)), "?", "what the addon says is said")
			one:Release()
		end
		deepEq(Mock.errors, {})
	end)

	it("keeps five of more than six parts, and calls the others by the text of the addon", function()
		TEXTS.KIT_OTHERS = "Others"
		load()
		local one = chart({ series = { { points = shares(10, 20, 30, 40, 50, 60, 70, 80) } } })
		eq(#one.kit.rings[1].slices, 6)
		deepEq(labels(one.kit.legend), { "Tanks", "Healers", "Damage", "Pets", "Four", "Others" })
		eq((middle(one)), "360")
		hover(one, TURN - .1, one.kit.geometry.radius * .8)
		deepEq(tip(), { "Others: 210 \194\183 58%" })
	end)

	it("has no word of its own for the others", function()
		local one = chart({ series = { { points = shares(10, 20, 30, 40, 50, 60, 70, 80) } } })
		eq(#one.kit.rings[1].slices, 6)
		eq(#labels(one.kit.legend), 5)
	end)

	it("draws one series only, and says so", function()
		raises(function() chart({ series = { { points = { 1 } }, { points = { 2 } } } }) end, "at most 1 series")
	end)
end)

describe("rings", function()
	before_boot(function() TEXTS = {} load() end)

	it("have each its own total, with ground between them, and the same part in the same colour", function()
		local one = chart({ variant = "rings", series = { { text = "This week", points = shares(45, 30, 25) }, { text = "Last week", points = shares(1, 1, 2) } } })
		local outer, inner = one.kit.rings[1], one.kit.rings[2]
		eq(outer.total, 100)
		eq(inner.total, 4)
		near(outer.radius * outer.hole / 100 - inner.radius, 3, 1e-9)
		eq((middle(one)), nil)
		local function mid(ring) return ring.radius * (1 + ring.hole / 100) / 2 end
		hover(one, .1, mid(outer))
		deepEq(tip(), { "This week", "Tanks: 45 \194\183 45%" })
		hover(one, .1, mid(inner))
		deepEq(tip(), { "Last week", "Tanks: 1 \194\183 25%" })
		hover(one, .1, inner.radius + 1.5)
		deepEq(tip(), {}, "between the two")
		hover(one, .1, inner.radius * inner.hole / 100 - 2)
		deepEq(tip(), {}, "in the hole")
	end)

	it("are three at most, and an empty one has its ground in its place", function()
		local one = chart({ variant = "rings", series = { { points = shares(1, 2) }, { points = shares(0, 0) }, { points = shares(3) } } })
		eq(#one.kit.rings, 3)
		eq(#pieces(one, "surface-3"), 8)
		truthy(one.kit.rings[3].radius * one.kit.rings[3].hole / 100 > 5)
		raises(function() one:Set("series", { { points = { 1 } }, { points = { 1 } }, { points = { 1 } }, { points = { 1 } } }) end, "at most 3 series")
	end)

	it("say in the legend what is in the outer one", function()
		local one = chart({ variant = "rings", legendValues = true, series = { { points = shares(45, 55) }, { points = shares(1, 2) } } })
		eq(one.kit.legendPart.items[1].said, "45")
		eq(one.kit.legendPart.items[1].mark, "square")
	end)
end)

describe("under the pointer, a ring", function()
	before_boot(function() TEXTS = {} load() end)

	it("says every slice, from its first edge to before the next, and nothing in the hole or outside", function()
		local one = chart({ series = gold() })
		local radius = one.kit.geometry.radius
		local said = { "Quests: 520 \194\183 42%", "Kills: 310 \194\183 25%", "Sales: 260 \194\183 21%", "Gathering: 150 \194\183 12%" }
		for i, slice in ipairs(one.kit.rings[1].slices) do
			for _, angle in ipairs({ slice.from + 1e-4, (slice.from + slice.to) / 2, slice.to - 1e-4 }) do
				hover(one, angle, radius * .8)
				deepEq(tip(), { "Gold", said[i] }, i)
				truthy(one.kit.lit.used >= 2)
				painted(colour(one.kit.lit.pieces[1]), "text-1")
			end
		end
		hover(one, 1, radius * .5)
		deepEq(tip(), {})
		eq(one.kit.lit.used, 0)
		hover(one, 1, radius * .8)
		eq(#tip(), 2)
		hover(one, TURN / 8, radius + 3)
		deepEq(tip(), {})
	end)

	it("finds a tiny part, which is still seen", function()
		local one = chart({ series = { { points = shares(100000, 1, 100000) } } })
		local slice, radius = one.kit.rings[1].slices[2], one.kit.geometry.radius
		near((slice.to - slice.from) * radius, 4, 1e-6, "two points beside its gap")
		hover(one, (slice.from + slice.to) / 2 + 3 / radius, radius * .9)
		deepEq(tip(), { "Healers: 1 \194\183 <1%" })
	end)

	it("says nothing with `tip` at none, and gives the addon what it says", function()
		local got
		local one = chart({ series = gold(), tip = "none" })
		hover(one, 1, one.kit.geometry.radius * .8)
		deepEq(tip(), {})
		one:Set({ tip = "point", tipText = function(at) got = at return "more" end })
		hover(one, 1.1, one.kit.geometry.radius * .8)
		deepEq(tip(), { "Gold", "Quests: 520 \194\183 42%", "more" })
		eq(got.x, 1)
		eq(got.values[1].id, "Quests")
		eq(got.values[1].value, 520)
	end)

	it("goes on saying what is there when the data change, with fewer parts too", function()
		local one = chart({ series = gold() })
		hover(one, TURN - .1, one.kit.geometry.radius * .8)
		deepEq(tip(), { "Gold", "Gathering: 150 \194\183 12%" })
		one:Set("series", { { points = shares(1, 3) } })
		deepEq(tip(), { "Healers: 3 \194\183 75%" })
		eq(#pieces(one, "series-3"), 0)
		eq((middle(one)), "4")
	end)
end)

describe("the legend of a ring", function()
	before_boot(function() TEXTS = { KIT_ALL_HIDDEN = "Everything is hidden" } load() end)

	it("hides a part: the others share the whole, and it keeps its colour", function()
		local told
		local one = chart({ series = gold(), toggle = true, onChange = function(_, off) told = off end })
		one.kit.legendPart.parts[1]:Click()
		deepEq(told, { "Quests" })
		deepEq(one:Get("off"), { "Quests" })
		eq((middle(one)), "720")
		eq(#pieces(one, "series-1"), 0)
		truthy(#pieces(one, "series-2") > 0)
		one:Set("off", { "Quests", "Kills", "Sales", "Gathering" })
		eq(#pieces(one, "surface-3"), 8)
		eq(one.kit.empty:GetText(), "Everything is hidden")
		eq((middle(one)), nil)
		eq(#labels(one.kit.legend), 4)
		hover(one, 1, one.kit.geometry.radius * .8)
		deepEq(tip(), {})
		one:Set("off", {})
		eq((middle(one)), "1240")
		falsy(one.kit.empty:IsShown())
	end)

	it("leaves the others faint while the pointer is on a name, and after new data too", function()
		local one = chart({ series = gold(), toggle = true })
		Mock.Hover(one.kit.legendPart.parts[2])
		near(pieces(one, "series-2")[1]:GetAlpha(), 1, 1e-6)
		near(pieces(one, "series-1")[1]:GetAlpha(), .2, 1e-6)
		one:Set("series", { { points = { { y = 1, text = "Quests" }, { y = 1, text = "Kills" } } } })
		near(pieces(one, "series-1")[1]:GetAlpha(), .2, 1e-6)
		Mock.Hover(one.kit.legendPart.parts[1])
		near(pieces(one, "series-1")[1]:GetAlpha(), 1, 1e-6)
	end)

	it("goes on each side, under the title, and the ring stays inside what is left", function()
		for _, side in ipairs({ "bottom", "top", "left", "right", "none" }) do
			local one = chart({ series = gold(), legend = side, text = "Gold of the week", note = "All characters" })
			local g, plot = one.kit.geometry, one.kit.plot
			truthy(g.radius >= 20, side)
			truthy(plot:GetLeft() + g.x - g.radius >= one:GetLeft() - .01, side)
			truthy(plot:GetLeft() + g.x + g.radius <= one:GetRight() + .01, side)
			truthy(plot:GetBottom() + g.y - g.radius >= one:GetBottom() - .01, side)
			deepEq(labels(one.kit.ground.titles), { "Gold of the week", "All characters" })
			eq(#labels(one.kit.legend), side == "none" and 0 or 4)
			one:Release()
		end
	end)
end)

describe("the entry of a ring", function()
	before_boot(function() TEXTS = {} load({ animations = true }) end)

	it("grows from the centre once, whole at the end, and new data do not begin it again", function()
		local one = chart({ series = gold() })
		local sheet = one.kit.ground.sheet.frame
		truthy(sheet:GetScale() < .1)
		Mock.Advance(.2)
		local half = sheet:GetScale()
		truthy(half > .1 and half < 1)
		one:Set("series", { { points = shares(1, 2) } })
		eq(sheet:GetScale(), half, "new data in the middle of it go on")
		eq(#one.kit.rings[1].slices, 2)
		Mock.Advance(.5)
		eq(sheet:GetScale(), 1)
		one:Set("series", gold())
		Mock.Advance(.1)
		eq(sheet:GetScale(), 1)
	end)

	it("is over when the chart is hidden, waits until it is seen, and begins again after a release", function()
		local one = chart({ series = gold() })
		one:Hide()
		eq(one.kit.ground.sheet.frame:GetScale(), 1)
		one:Show()
		eq(one.kit.ground.sheet.frame:GetScale(), 1)
		one:Release()
		local parent = CreateFrame("Frame", nil, UIParent)
		parent:Hide()
		local other = W.DonutChart(parent, { series = gold() })
		eq(other.kit.ground.sheet.frame:GetScale(), 1)
		parent:Show()
		truthy(other.kit.ground.sheet.frame:GetScale() < .1)
	end)

	it("is not there with the animations off", function()
		load({ animations = false })
		eq(chart({ series = gold() }).kit.ground.sheet.frame:GetScale(), 1)
	end)
end)

describe("a ring that changes", function()
	before_boot(function() TEXTS = { KIT_LOADING = "Loading" } load() end)

	it("waits for its data under its title, and comes back", function()
		local one = chart({ series = gold(), text = "Gold", loading = true })
		eq(one.kit.slices.used, 0)
		eq(one.kit.wait.words:GetText(), "Loading")
		deepEq(labels(one.kit.ground.titles), { "Gold" })
		one:Set("loading", false)
		eq((middle(one)), "1240")
		falsy(one.kit.wait.words:IsShown())
	end)

	it("leaves nothing for the next one, and is as a new one", function()
		local one = chart({ series = gold(), middleText = "gold", text = "Title", toggle = true, off = { "Kills" } })
		one:Release()
		local other = chart({ variant = "pie", series = { { points = shares(1) } } })
		eq(other.kit.slices.used, 8)
		truthy(other.kit.slices.pieces[1]:GetTexture():find("slice_0", 1, true))
		eq(#labels(other.kit.ground.titles), 0)
		eq((middle(other)), nil)
		deepEq(labels(other.kit.legend), { "Tanks" })
	end)

	it("takes the colours of another theme, and the size of its room", function()
		local one = chart({ series = gold() })
		Kit.Settings.Set("theme", "aurora")
		painted(colour(one.kit.slices.pieces[1]), "series-1")
		local radius = one.kit.geometry.radius
		one:Set({ width = 120, height = 100 })
		truthy(one.kit.geometry.radius < radius)
		for _, size in ipairs({ { 1, 1 }, { 30, 400 }, { 900, 40 } }) do one:Set({ width = size[1], height = size[2] }) end
		eq(one.kit.rings[1].total, 1240)
		deepEq(Mock.errors, {})
	end)
end)
