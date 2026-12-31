-- RadarChart (UI/Charts/RadarChart.lua and its parts): the radar and the polar area. What every component does is in test_components.lua, the
-- numbers and how a slice is painted in test_round_numbers.lua; the legend, the tooltip and the wait that it holds in test_chart_legend.lua.
local ns, Kit, W, TEXTS, saved, prefixes = nil, nil, nil, {}, {}, 0
local TURN = 2 * math.pi

local function load(choices)
	prefixes = prefixes + 1
	saved = choices or {}
	ns = { KitSettings = { name = "Example Addon", prefix = "ExampleRadar" .. prefixes, path = "Interface\\AddOns\\ExampleAddon\\",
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
	local one = W.RadarChart(UIParent, options)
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

local NAMES = { "Damage", "Healing", "Defence", "Deaths", "Presence", "Help", "Speed", "Range", "Control", "Threat", "Gear", "Luck" }

local function web(values, names)
	local out = {}
	for i = 1, #values do out[i] = { y = values[i] or nil, text = (names or NAMES)[i] } end
	return out
end

local function two()
	return { { text = "You", points = web({ 85, 40, 60, 70, 90, 55 }) }, { text = "Group", points = web({ 60, 55, 65, 50, 70, 65 }) } }
end

-- Where a mark of a profile is, from the centre: the angle and how far.
local function markAt(one, i)
	local mark, radius = shownOf(one.kit.points.marks)[i], one.kit.geometry.radius
	local at = Mock.Look(mark)
	local x, y = select(4, mark:GetPoint(1))
	truthy(at)
	return Kit.ChartAngles.Of(x - radius, y - radius)
end

local function box(region) return region:GetLeft(), region:GetRight(), region:GetTop(), region:GetBottom() end

-- No name out of the chart, none on another.
local function clean(one)
	local names = shownOf(one.kit.names)
	for i, name in ipairs(names) do
		local left, right, top, bottom = box(name)
		truthy(left >= one:GetLeft() - .6 and right <= one:GetRight() + .6, name:GetText() .. " is out at a side")
		truthy(top <= one:GetTop() + .6 and bottom >= one:GetBottom() - .6, name:GetText() .. " is out")
		for j = 1, i - 1 do
			local l, r, t, b = box(names[j])
			falsy(left < r and l < right and bottom < t - 1 and b < top - 1, name:GetText() .. " is on " .. names[j]:GetText())
		end
	end
	return names
end

describe("a radar", function()
	before_boot(function() TEXTS = {} load() end)

	it("has a corner for each name and goes round to the first, with its marks, on one scale", function()
		local one = chart({ series = two(), max = 100 })
		local kit = one.kit
		eq(#shownOf(kit.lines), 12)
		eq(#shownOf(kit.points.marks), 12)
		local radius = kit.geometry.radius
		for i, value in ipairs({ 85, 40, 60, 70, 90, 55 }) do
			local angle, far = markAt(one, i)
			near(angle, (i - 1) * TURN / 6, 1e-6)
			near(far, radius * value / 100, 1e-6)
		end
		local last = Mock.Look(shownOf(kit.lines)[6])
		near(last.endPoint[3], radius, 1e-6, "it closes at the top")
		near(last.endPoint[4], radius + radius * .85, 1e-6)
		eq(#pieces(one, "series-1"), 6, "a triangle for each side")
		near(pieces(one, "series-1")[1]:GetAlpha(), .16, 1e-6)
		eq(#shownOf(kit.grid), 4 * 6 + 6, "four rings and the spokes")
		deepEq(labels(kit.names), { "Damage", "Healing", "Defence", "Deaths", "Presence", "Help" })
		deepEq(labels(kit.legend), { "You", "Group" })
		clean(one)
	end)

	it("takes its scale from its values, holds `max`, and has a ring at each `step`", function()
		local one = chart({ series = { { points = web({ 10, 40, 20 }) } } })
		local radius = one.kit.geometry.radius
		near(select(2, markAt(one, 2)), radius, 1e-6)
		one:Set("max", 80)
		near(select(2, markAt(one, 2)), one.kit.geometry.radius / 2, 1e-6)
		one:Set("max", 20)
		near(select(2, markAt(one, 2)), one.kit.geometry.radius, 1e-6, "what is over stays on the edge")
		one:Set({ max = 100, step = 50 })
		eq(#shownOf(one.kit.grid), 2 * 3 + 3)
	end)

	it("begins under zero when a value is there", function()
		local one = chart({ series = { { points = web({ -20, 20, 0 }) } } })
		near(select(2, markAt(one, 1)), 0, 1e-6)
		near(select(2, markAt(one, 3)), one.kit.geometry.radius / 2, 1e-6)
	end)

	it("draws equal values, all zero, one value and one or two names, with no error", function()
		for _, values in ipairs({ { 5, 5, 5, 5 }, { 0, 0, 0 }, { 7 }, { 3, 9 } }) do
			local one = chart({ series = { { points = web(values) } } })
			eq(#shownOf(one.kit.points.marks), #values)
			eq(#shownOf(one.kit.lines), #values >= 3 and #values or #values - 1)
			eq(#pieces(one, "series-1"), #values >= 3 and #values or 0)
			one:Release()
		end
		deepEq(Mock.errors, {})
	end)

	it("opens its line at a value that is missing or hidden, and is not filled", function()
		for _, hole in ipairs({ { y = false, text = "Deaths" }, { y = Mock.Secret(4), text = "Deaths" } }) do
			local points = web({ 85, 40, 60, 70, 90, 55 })
			points[4] = hole
			local one = chart({ series = { { text = "You", points = points }, two()[2] } })
			eq(#pieces(one, "series-1"), 0)
			eq(#pieces(one, "series-2"), 6)
			eq(#shownOf(one.kit.points.marks), 11)
			eq(#shownOf(one.kit.lines), 4 + 6, "from 5 over the top to 3")
			hover(one, TURN / 2, 20)
			deepEq(tip(), { "Deaths", "Group: 50" })
			-- the first one missing: the line does not go round
			points = web({ 85, 40, 60, 70 })
			points[1] = { text = "Damage" }
			one:Set("series", { { points = points } })
			eq(#shownOf(one.kit.lines), 2)
			one:Release()
		end
		deepEq(Mock.errors, {})
	end)

	it("keeps 3, 4 and 12 names inside the chart, none on another, long ones too", function()
		local long = {}
		for i = 1, 12 do long[i] = "A very long name of a thing " .. i end
		for _, n in ipairs({ 3, 4, 12 }) do
			for _, names in ipairs({ NAMES, long }) do
				for _, size in ipairs({ { 360, 200 }, { 180, 180 }, { 600, 300 } }) do
					local values = {}
					for i = 1, n do values[i] = i * 7 end
					local one = chart({ series = { { text = "You", points = web(values, names) } }, width = size[1], height = size[2] })
					local shownNames = clean(one)
					truthy(#shownNames >= 3, n .. " names")
					local most = (size[2] - 40) / 2
					truthy(one.kit.geometry.radius >= .5 * math.min(most, size[1] / 2) - 12, "the drawing keeps its size")
					one:Release()
				end
			end
		end
		local one = chart({ series = { { points = { { y = 1, text = Mock.Secret("Name") }, 2, 3 } } } })
		truthy(issecretvalue(one.kit.names[1]:GetText()))
	end)

	it("has three profiles at most, and says so", function()
		local series = {}
		for i = 1, 4 do series[i] = { points = web({ i, 2, 3 }) } end
		raises(function() chart({ series = series }) end, "at most 3 series")
	end)

	it("tells the profiles by their shapes and dashes, without colour", function()
		local series = two()
		series[2].point, series[2].dash = "diamond", true
		local one = chart({ series = series })
		truthy(#shownOf(one.kit.lines) > 12, "in dashes")
		truthy(shownOf(one.kit.points.marks)[7]:GetTexture():find("mark_diamond", 1, true))
		eq(one.kit.legendPart.items[2].shape, "diamond")
	end)

	it("says all the profiles at the nearest name, over the top too", function()
		local one = chart({ series = two(), text = "Raid" })
		hover(one, .3, 40)
		deepEq(tip(), { "Damage", "You: 85", "Group: 60" })
		eq(#shownOf(one.kit.marks), 2)
		truthy(one.kit.guide:IsShown())
		hover(one, TURN - .3, 40)
		deepEq(tip(), { "Damage", "You: 85", "Group: 60" })
		hover(one, TURN / 6 * 2, 5)
		deepEq(tip(), { "Defence", "You: 60", "Group: 65" })
		hover(one, TURN / 4, one.kit.geometry.radius + 40)
		deepEq(tip(), {})
		falsy(one.kit.guide:IsShown())
	end)

	it("says only the nearest point with `tip` at point, and two at one place together", function()
		local series = two()
		series[2].points[1].y = 85
		local one = chart({ series = series, tip = "point", max = 100 })
		local radius = one.kit.geometry.radius
		hover(one, 0, radius * .85 + 5)
		deepEq(tip(), { "Damage", "You: 85", "Group: 85" })
		hover(one, TURN / 6, radius * .55)
		deepEq(tip(), { "Healing", "Group: 55" })
		hover(one, TURN / 12, radius * .1)
		deepEq(tip(), {})
	end)

	it("hides a profile and leaves the others faint, by the names of the legend", function()
		local one = chart({ series = two(), toggle = true })
		Mock.Hover(one.kit.legendPart.parts[2])
		near(pieces(one, "series-1")[1]:GetAlpha(), .16 * .2, 1e-6)
		near(shownOf(one.kit.lines)[1]:GetAlpha(), .2, 1e-6)
		near(shownOf(one.kit.points.marks)[1]:GetAlpha(), .2, 1e-6)
		near(shownOf(one.kit.lines)[7]:GetAlpha(), 1, 1e-6)
		one.kit.legendPart.parts[2]:Click()
		eq(#shownOf(one.kit.lines), 6)
		eq(#pieces(one, "series-2"), 0)
		TEXTS.KIT_ALL_HIDDEN = "Everything is hidden"
		one:Set("off", { "You", "Group" })
		eq(#shownOf(one.kit.lines), 0)
		eq(one.kit.empty:GetText(), "Everything is hidden")
		eq(#labels(one.kit.legend), 2)
	end)
end)

describe("a polar area", function()
	before_boot(function() TEXTS = {} load() end)

	local function polar(...)
		return { { text = "Damage", points = web({ ... }, { "Fire", "Frost", "Arcane", "Shadow", "Nature", "Holy", "More" }) } }
	end

	it("has slices as wide as each other and as long as their value, over rings with their numbers", function()
		local one = chart({ variant = "polar", series = polar(75, 40, 55, 100, 30) })
		local radius = one.kit.geometry.radius
		for i, value in ipairs({ 75, 40, 55, 100, 30 }) do
			local slice = one.kit.drawn[i]
			near(slice.to - slice.from, TURN / 5, 1e-9)
			near(slice.radius, radius * value / 100, 1e-6)
			near(pieces(one, "series-" .. i)[1]:GetAlpha(), .88, 1e-6)
		end
		deepEq(labels(one.kit.ticks), { "100", "50" })
		eq(#shownOf(one.kit.grid), Kit.ChartAngles.Steps(radius) + Kit.ChartAngles.Steps(radius / 2))
		deepEq(labels(one.kit.legend), { "Fire", "Frost", "Arcane", "Shadow", "Nature" })
		eq(#shownOf(one.kit.names), 0)
	end)

	it("answers in the whole room of a part, a zero too, and says nothing of a hole", function()
		local one = chart({ variant = "polar", series = polar(1000, 1, 0, Mock.Secret(5), -4) })
		local radius = one.kit.geometry.radius
		eq(#pieces(one, "series-3") + #pieces(one, "series-4") + #pieces(one, "series-5"), 0)
		truthy(one.kit.drawn[2].radius >= 2, "still seen")
		local said = { { "Fire", "Damage: 1000" }, { "Frost", "Damage: 1" }, { "Arcane", "Damage: 0" }, {}, {} }
		for i = 1, 5 do
			for _, at in ipairs({ .01, .5, .99 }) do
				hover(one, (i - 1 + at) * TURN / 5, radius * .7)
				deepEq(tip(), said[i], i)
			end
		end
		hover(one, 1, radius + 2)
		deepEq(tip(), {})
		deepEq(Mock.errors, {})
	end)

	it("takes one series and six parts, and one part alone is whole", function()
		local one = chart({ variant = "polar", series = polar(5) })
		eq(#pieces(one, "series-1"), 8)
		raises(function() one:Set("series", polar(1, 2, 3, 4, 5, 6, 7)) end, "at most 6 parts")
		raises(function() one:Set("series", { { points = { 1 } }, { points = { 1 } } }) end, "at most 1 series")
	end)

	it("hides a part, and keeps the place of the others", function()
		local one = chart({ variant = "polar", series = polar(100, 40, 20), toggle = true, legendValues = true })
		eq(one.kit.legendPart.items[2].said, "40")
		one:Set("off", { "Fire" })
		eq(#pieces(one, "series-1"), 0)
		near(one.kit.drawn[2].from, TURN / 3, 1e-9)
		near(one.kit.drawn[2].radius, one.kit.geometry.radius, 1e-6, "the scale is that of what is drawn")
	end)
end)

describe("a round chart with axes of its own", function()
	before_boot(function() TEXTS = { KIT_LOADING = "Loading" } load() end)

	it("says `empty` when nothing has a value, and waits", function()
		for _, variant in ipairs({ "radar", "polar" }) do
			for _, series in ipairs({ {}, { { points = {} } }, { { points = { Mock.Secret(1) } } } }) do
				local one = chart({ variant = variant, series = series, empty = "Nothing yet" })
				eq(one.kit.empty:GetText(), "Nothing yet")
				falsy(one.kit.plot:IsShown())
				one:Release()
			end
			local one = chart({ variant = variant, series = { { points = web({ 1, 2, 3 }) } }, loading = true })
			falsy(one.kit.plot:IsShown())
			one:Set("loading", false)
			truthy(one.kit.plot:IsShown())
			one:Release()
		end
		deepEq(Mock.errors, {})
	end)

	it("draws new data with fewer names or in the other way, and leaves nothing of before", function()
		local one = chart({ series = two() })
		hover(one, 0, 20)
		one:Set("series", { { text = "You", points = web({ 1, 2, 3 }) } })
		deepEq(tip(), { "Damage", "You: 1" })
		eq(#shownOf(one.kit.lines), 3)
		eq(#shownOf(one.kit.names), 3)
		one:Set("variant", "polar")
		eq(#shownOf(one.kit.lines) + #shownOf(one.kit.points.marks) + #shownOf(one.kit.names), 0)
		eq(#pieces(one, "series-3") > 0, true)
		one:Set("variant", "radar")
		eq(#shownOf(one.kit.ticks), 0)
		eq(#pieces(one, "series-3"), 0)
		one:Release()
		local other = chart({ series = { { points = web({ 1, 2, 3, 4 }) } } })
		eq(#shownOf(other.kit.names), 4)
		eq(#shownOf(other.kit.marks), 0)
	end)

	it("grows from its centre once, and is whole after it", function()
		load({ animations = true })
		local one = chart({ series = two() })
		local sheet = one.kit.ground.sheet.frame
		truthy(sheet:GetScale() < .1)
		Mock.Advance(.2)
		one:Set("series", { { points = web({ 1, 2, 3 }) } })
		truthy(sheet:GetScale() < 1)
		Mock.Advance(.5)
		eq(sheet:GetScale(), 1)
	end)

	it("takes another theme, another size of text and any room", function()
		local one = chart({ series = two() })
		Kit.Settings.Set("theme", "aurora")
		painted(colour(one.kit.lines[1]), "series-1")
		one:Set("size", "md")
		for _, variant in ipairs({ "radar", "polar" }) do
			for _, size in ipairs({ { 1, 1 }, { 30, 400 }, { 900, 40 } }) do
				one:Set({ width = size[1], height = size[2], variant = variant, series = { two()[1] } })
			end
		end
		deepEq(Mock.errors, {})
	end)
end)
