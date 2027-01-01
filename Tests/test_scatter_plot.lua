-- ScatterPlot (UI/Charts/ScatterPlot and its parts): points and bubbles on two axes of numbers. What every component does is in
-- test_components.lua; the legend, the tooltip and the wait that it holds are in test_chart_legend.lua.
local ns, Kit, W, TEXTS, saved, prefixes = nil, nil, nil, {}, {}, 0

local function load()
	prefixes = prefixes + 1
	saved = {}
	ns = { KitSettings = { name = "Example Addon", prefix = "ExampleScatter" .. prefixes, path = "Interface\\AddOns\\ExampleAddon\\",
		get = function(key) return saved[key] end, set = function(key, value) saved[key] = value end, watch = function() end,
		text = function(key) return TEXTS[key] end } }
	Mock.LoadList("Kit.xml", "ExampleAddon", ns)
	Mock.LoadFamily("UI/Charts/Charts.xml", "ExampleAddon", ns)
	Kit = ns.Kit
	W = Kit.Widgets
end

local function put(widget)
	widget:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 10, -10)
	return widget
end

local function chart(options)
	options.width = options.width or 400
	options.height = options.height or 200
	return put(W.ScatterPlot(UIParent, options))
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

local function marks(one) return shownOf(one.kit.points.marks) end

-- The centre of a region, from the lower left corner of the plot.
local function centre(one, region)
	local plot = one.kit.plot
	local x, y = region:GetCenter()
	return x - plot:GetLeft(), y - plot:GetBottom()
end

local function hover(one, x, y)
	if not one.kit.hover:IsMouseOver() then Mock.Hover(one.kit.hover) end
	local plot = one.kit.plot
	local scale = plot:GetEffectiveScale()
	Mock.MoveMouse((plot:GetLeft() + x) * scale, (plot:GetBottom() + y) * scale)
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

local function two()
	return { { id = "you", text = "You", points = { { x = 10, y = 300, text = "Mines" }, { x = 30, y = 600 }, { x = 50, y = 450 } } },
		{ id = "group", text = "Group", points = { { x = 20, y = 500 }, { x = 40, y = 900 } } } }
end

local function bubbles()
	return { { text = "Dungeons", points = { { x = 12, y = 300, size = 30, text = "Mines" }, { x = 24, y = 520, size = 120, text = "Abbey" },
		{ x = 38, y = 480, size = 45 } } } }
end

-- The radius each disc was drawn with, from the greatest.
local function discs(one)
	local out = {}
	for i = 1, one.kit.bubbles.count do
		local disc = one.kit.bubbles.discs[i]
		out[i] = disc:GetWidth() / 2
	end
	return out
end

describe("points", function()
	before_boot(function() load() end)

	it("puts each where its x and y say, with a scale for each axis from 0 in round steps", function()
		local one = chart({ series = two() })
		local g = one.kit.geometry
		eq(#marks(one), 5)
		deepEq(labels(one.kit.yLabels), { "0", "500", "1000" })
		deepEq(labels(one.kit.xLabels), { "60", "40", "20", "0" })
		local x, y = centre(one, marks(one)[1])
		near(x, g.wide * 10 / 60, 0.01)
		near(y, g.tall * 300 / 1000, 0.01)
		deepEq(Mock.errors, {})
	end)

	it("takes the names and the ends of both axes, and the format of each", function()
		local one = chart({ series = two(), xText = "Level", yText = "Damage", xMin = 0, xMax = 100, xStep = 50, min = 0, max = 2000,
			xFormat = function(v) return v .. " lv" end, format = function(v) return v .. " dps" end })
		deepEq(labels(one.kit.xLabels), { "100 lv", "50 lv", "0 lv" })
		contains(labels(one.kit.yLabels)[1], "dps")
		eq(one.kit.ground.leftName[1]:GetText(), "Damage")
		eq(one.kit.ground.bottomName[1]:GetText(), "Level")
		local x, y = centre(one, marks(one)[1])
		near(x, one.kit.geometry.wide * 0.1, 0.01)
		near(y, one.kit.geometry.tall * 0.15, 0.01)
	end)

	it("draws the goals of the axis at the left, and widens it to them", function()
		local one = chart({ series = two(), lines = { { value = 1500, text = "Aim" } } })
		eq(#shownOf(one.kit.ground.dashes) > 0, true)
		truthy(one.kit.ground.left.high >= 1500)
	end)

	it("has one point alone, equal x, equal y and negative values", function()
		for _, points in ipairs({ { { x = 5, y = 5 } }, { { x = 5, y = 1 }, { x = 5, y = 2 } }, { { x = 1, y = 7 }, { x = 2, y = 7 } },
			{ { x = -10, y = -200 }, { x = 30, y = 100 } }, { { x = 0, y = 0 } } }) do
			local one = chart({ series = { { text = "A", points = points } } })
			local g = one.kit.geometry
			eq(#marks(one), #points)
			for _, mark in ipairs(marks(one)) do
				local x, y = centre(one, mark)
				truthy(x >= -0.01 and x <= g.wide + 0.01 and y >= -0.01 and y <= g.tall + 0.01, "inside")
			end
			one:Release()
		end
		deepEq(Mock.errors, {})
	end)

	it("keeps huge and tiny values on the plot", function()
		for _, points in ipairs({ { { x = 1e300, y = 1e-300 }, { x = -1e300, y = -1e300 } }, { { x = 1e-300, y = 1e-300 }, { x = 2e-300, y = 3e-300 } },
			{ { x = 1, y = 1e300 } } }) do
			local one = chart({ series = { { text = "A", points = points } } })
			local g = one.kit.geometry
			for _, mark in ipairs(marks(one)) do
				local x, y = centre(one, mark)
				truthy(x >= -0.01 and x <= g.wide + 0.01 and y >= -0.01 and y <= g.tall + 0.01, "inside")
			end
			one:Release()
		end
		deepEq(Mock.errors, {})
	end)

	it("leaves out a point without a value in x or in y, and one the game hides", function()
		local one = chart({ series = { { text = Mock.Secret("name"), points = { { x = 1, y = 2 }, { x = 3 }, { y = 4 }, 5, false, { x = Mock.Secret(1), y = 2 },
			{ x = 2, y = Mock.Secret(3) }, { x = 0 / 0, y = 1 }, { x = 4, y = math.huge }, { x = 8, y = 9, size = Mock.Secret(2), text = Mock.Secret("here") } } } } })
		eq(#marks(one), 2)
		deepEq(Mock.errors, {})
		one:Set("series", { { points = { { x = Mock.Secret(1), y = 1 } } } })
		eq(#marks(one), 0)
		deepEq(Mock.errors, {})
	end)

	it("says it has nothing in place of the axes, with the words of `empty`", function()
		for _, series in ipairs({ {}, { { points = {} } }, { { points = { { x = 1 } } } } }) do
			local one = chart({ series = series, empty = "Nothing yet" })
			eq(one.kit.empty:GetText(), "Nothing yet")
			eq(one.kit.geometry, nil)
			eq(#marks(one), 0)
			falsy(one.kit.hover:IsShown())
			one:Release()
		end
	end)

	it("tells the series apart by the shape of their points, in the legend and in the tooltip too", function()
		local one = chart({ series = two() })
		eq(one.kit.series[1].point, "circle")
		eq(one.kit.series[2].point, "triangle")
		local key = one.kit.keys[2]
		contains(key:GetTexture(), "mark_triangle")
		local g = one.kit.geometry
		local x, y = g.x(20), g.y(500)
		hover(one, x, y)
		deepEq(tip(), { "Group", "20", "500" })
	end)

	it("takes the shape a series says, and one series alone is round", function()
		local one = chart({ series = { { text = "You", point = "star", points = { { x = 1, y = 1 } } } } })
		contains(marks(one)[1]:GetTexture(), "mark_star")
		local other = chart({ series = { { text = "You", points = { { x = 1, y = 1 } } } } })
		contains(marks(other)[1]:GetTexture(), "circle")
	end)
end)

describe("bubbles", function()
	before_boot(function() load() end)

	it("have an area that follows their size, the greatest the largest", function()
		local one = chart({ variant = "bubbles", series = bubbles() })
		local radii = discs(one)
		eq(#radii, 3)
		local most = Kit.ThemeData.bubbles.most
		near(radii[1], most, 0.01, "120 is the largest")
		near(radii[2] ^ 2 / radii[1] ^ 2, 45 / 120, 0.001)
		near(radii[3] ^ 2 / radii[1] ^ 2, 30 / 120, 0.001)
		deepEq(Mock.errors, {})
	end)

	it("are never larger than the most nor smaller than the least", function()
		local one = chart({ variant = "bubbles", series = { { points = { { x = 1, y = 1, size = 1e300 }, { x = 2, y = 2, size = 1e-300 },
			{ x = 3, y = 3, size = 1 } } } } })
		local radii = discs(one)
		near(radii[1], Kit.ThemeData.bubbles.most, 0.01)
		eq(radii[2], Kit.ThemeData.bubbles.least)
		eq(radii[3], Kit.ThemeData.bubbles.least)
		deepEq(Mock.errors, {})
	end)

	it("are all the largest when their sizes are equal, and are smaller in a small chart", function()
		local one = chart({ variant = "bubbles", series = { { points = { { x = 1, y = 1, size = 7 }, { x = 2, y = 2, size = 7 } } } } })
		deepEq(discs(one), { Kit.ThemeData.bubbles.most, Kit.ThemeData.bubbles.most })
		one:Set("height", 90)
		deepEq(discs(one), { 9, 9 })
	end)

	it("are not there with a size of zero, under zero, hidden or missing", function()
		local one = chart({ variant = "bubbles", series = { { points = { { x = 1, y = 900, size = 0 }, { x = 2, y = 900, size = -5 },
			{ x = 3, y = 900, size = Mock.Secret(9) }, { x = 4, y = 900 }, { x = 5, y = 5, size = 2 } } } } })
		eq(one.kit.bubbles.count, 1)
		-- nor do they decide the scales: the only bubble is at 5
		truthy(one.kit.ground.left.high < 100)
		deepEq(Mock.errors, {})
		one:Set("series", { { points = { { x = 1, y = 1, size = 0 } } } })
		eq(one.kit.geometry, nil, "nothing to draw")
	end)

	it("stay whole on the plot at each of its four edges", function()
		local one = chart({ variant = "bubbles", series = { { points = { { x = 0, y = 0, size = 10 }, { x = 100, y = 0, size = 10 },
			{ x = 0, y = 100, size = 10 }, { x = 100, y = 100, size = 10 }, { x = 500, y = 500, size = 10 } } } }, xMax = 100, max = 100 })
		local g = one.kit.geometry
		for i = 1, one.kit.bubbles.count do
			local ring = one.kit.bubbles.rings[i]
			local x, y = centre(one, ring)
			local half = ring:GetWidth() / 2
			truthy(x - half >= -0.01 and x + half <= g.wide + 0.01 and y - half >= -0.01 and y + half <= g.tall + 0.01, "bubble " .. i)
		end
	end)

	-- G13: a drawing larger than the ring is made smaller whole, so the ring stays a circle; its line, 2 points on the height of the drawing, is
	-- as much thinner or thicker as the ring is lower or higher than that height.
	it("have a round ring of about 2 points at every size, from the least to the most", function()
		local least, most = Kit.ThemeData.bubbles.least, Kit.ThemeData.bubbles.most
		local points = {}
		for half = 2 * least, 2 * most do
			points[#points + 1] = { x = half, y = half, size = (half / (2 * most)) ^ 2 }
		end
		local one = chart({ variant = "bubbles", series = { { points = points } } })
		eq(one.kit.bubbles.count, #points)
		for i = 1, one.kit.bubbles.count do
			local ring = one.kit.bubbles.rings[i]
			local side, drawn = ring:GetWidth(), tonumber(ring:GetTexture():match("round2_(%d+)%.tga$"))
			truthy(side <= 2 * Mock.Look(ring).sliceMargins[1] + 2, side .. ": larger than its drawing")
			local line = 2 * side / drawn
			truthy(line >= 1.4 and line <= 2.25 + 1e-6, side .. ": a line of " .. line)
		end
		deepEq(Mock.errors, {})
	end)

	it("lie the larger under the smaller, each with its ring over its own disc", function()
		local one = chart({ variant = "bubbles", series = { { points = { { x = 5, y = 5, size = 100 }, { x = 5, y = 5, size = 4 }, { x = 5, y = 5, size = 25 } } } } })
		local under = {}
		for i = 1, one.kit.bubbles.count do
			local disc, ring = one.kit.bubbles.discs[i], one.kit.bubbles.rings[i]
			local discLayer, discLevel = Mock.Look(disc).layer, Mock.Look(disc).sublevel
			local ringLayer, ringLevel = Mock.Look(ring).layer, Mock.Look(ring).sublevel
			eq(discLayer, ringLayer)
			eq(ringLevel, discLevel + 1)
			under[i] = { disc:GetWidth(), discLevel }
		end
		truthy(under[1][1] > under[2][1] and under[2][1] > under[3][1], "the larger first")
		truthy(under[1][2] < under[2][2] and under[2][2] < under[3][2], "and under")
	end)

	it("are half transparent, with the ring in the colour of the ground", function()
		local one = chart({ variant = "bubbles", series = bubbles() })
		near(Mock.Look(one.kit.bubbles.discs[1]).vertexColor[4], Kit.ThemeData.veils.bubble, 1e-6)
		painted(colour(one.kit.bubbles.discs[1]), "series-1")
		painted(colour(one.kit.bubbles.rings[1]), "surface-1")
	end)

	it("have the shape of their series in the middle when there is more than one, so that the colour is not alone", function()
		local one = chart({ variant = "bubbles", series = bubbles() })
		eq(#shownOf(one.kit.bubbles.marks), 0)
		local series = bubbles()
		series[2] = { text = "Raids", points = { { x = 30, y = 700, size = 90 } } }
		one:Set("series", series)
		eq(#shownOf(one.kit.bubbles.marks), 4)
		contains(shownOf(one.kit.bubbles.marks)[2]:GetTexture(), "mark_triangle")
	end)

	it("say the size in the tooltip, with its name and its format", function()
		local one = chart({ variant = "bubbles", series = bubbles(), xText = "Time", yText = "Experience", sizeText = "Gold",
			sizeFormat = function(v) return v .. " g" end })
		local g = one.kit.geometry
		hover(one, g.x(24), g.y(520))
		deepEq(tip(), { "Abbey", "Time: 24", "Experience: 520", "Gold: 120 g" })
	end)
end)

describe("the pointer", function()
	before_boot(function() load() end)

	it("finds a point from 12 away and not from 13", function()
		local one = chart({ series = { { text = "A", points = { { x = 5, y = 5 } } } }, xMin = 0, xMax = 10, min = 0, max = 10 })
		local g = one.kit.geometry
		local x, y = g.x(5), g.y(5)
		hover(one, x + 12, y)
		deepEq(tip(), { "A", "5", "5" })
		eq(#shownOf(one.kit.marks), 1)
		hover(one, x + 13, y)
		deepEq(tip(), {})
		eq(#shownOf(one.kit.marks), 0)
	end)

	it("says every point that lies at the same place, one line each", function()
		local one = chart({ series = { { text = "You", points = { { x = 5, y = 5, text = "One" }, { x = 5, y = 5 } } },
			{ text = "Group", points = { { x = 5, y = 5, text = "Two" } } } } })
		local g = one.kit.geometry
		hover(one, g.x(5), g.y(5))
		deepEq(tip(), { "One: 5 \194\183 5", "You: 5 \194\183 5", "Two: 5 \194\183 5" })
	end)

	it("names ten of them, and counts the others", function()
		local points = {}
		for i = 1, 13 do points[i] = { x = 5, y = 5, text = "P" .. i } end
		local one = chart({ series = { { points = points } } })
		local g = one.kit.geometry
		hover(one, g.x(5), g.y(5))
		local said = tip()
		eq(#said, 11)
		eq(said[11], "+3")
	end)

	it("is on the bubble under it, the smallest one where more lie on each other, and on one from 12 away", function()
		local one = chart({ variant = "bubbles", series = { { points = { { x = 5, y = 5, size = 100, text = "Big" }, { x = 5, y = 5.5, size = 1, text = "Small" } } } },
			xMin = 0, xMax = 10, min = 0, max = 10 })
		local g = one.kit.geometry
		local x, y = g.x(5), g.y(5.5)
		hover(one, x, y)
		eq(tip()[1], "Small")
		-- 15 from the middle of the big one, inside its disc of 18 and farther than 12 from both
		hover(one, g.x(5) + 16, g.y(5))
		eq(tip()[1], "Big")
		hover(one, g.x(5) + 30, g.y(5))
		deepEq(tip(), {})
	end)

	it("does not go through the points again while it does not move", function()
		local one = chart({ series = two() })
		local searched, real = 0, Kit.ChartScatter.Find
		Kit.ChartScatter.Find = function(...)
			searched = searched + 1
			return real(...)
		end
		local g = one.kit.geometry
		hover(one, g.x(10), g.y(300))
		searched = 0
		Mock.NextFrame()
		Mock.NextFrame()
		eq(searched, 0)
		hover(one, g.x(10) + 1, g.y(300))
		eq(searched, 1)
		-- and looks again after new data, at the same place
		one:Set("series", two())
		eq(searched, 2)
		Kit.ChartScatter.Find = real
	end)

	it("is found again when it comes back where it was", function()
		local one = chart({ series = two() })
		local g = one.kit.geometry
		hover(one, g.x(10), g.y(300))
		Mock.Unhover(one.kit.hover)
		deepEq(tip(), {})
		Mock.Hover(one.kit.hover)
		hover(one, g.x(10), g.y(300))
		truthy(#tip() > 0)
	end)

	it("says nothing with tip none", function()
		local one = chart({ series = two(), tip = "none" })
		falsy(one.kit.hover:IsShown())
	end)

	it("gives the addon what is said, with the size of a bubble and the id of its point", function()
		local told
		local series = bubbles()
		series[1].points[1].id = "mines"
		local one = chart({ variant = "bubbles", series = series, tipText = function(at) told = at return "More" end })
		local g = one.kit.geometry
		hover(one, g.x(12), g.y(300))
		eq(told.point, "mines")
		eq(told.size, 30)
		eq(told.x, 12)
		eq(told.values[1].value, 12)
		contains(table.concat(tip(), "|"), "More")
	end)
end)

describe("zones", function()
	before_boot(function() load() end)

	local NAMES = { x = 30, y = 500, topLeft = "Fast and rich", topRight = "Long and rich", bottomLeft = "Fast and poor", bottomRight = "Long and poor" }

	local function zoned(more)
		local zones = {}
		for key, value in pairs(NAMES) do zones[key] = value end
		for key, value in pairs(more or {}) do zones[key] = value end
		return zones
	end

	it("part the plot in four where the values are, two weaker and two stronger, with a name in each outer corner", function()
		local one = chart({ series = two(), zones = zoned() })
		local veils = shownOf(one.kit.zones.veils)
		eq(#veils, 4)
		local g = one.kit.geometry
		near(veils[1]:GetWidth(), g.x(30), 0.01)
		near(veils[1]:GetHeight(), g.tall - g.y(500), 0.01)
		near(veils[1]:GetAlpha(), Kit.ThemeData.veils.zone, 1e-6, "top left")
		near(veils[2]:GetAlpha(), Kit.ThemeData.veils.zoneStrong, 1e-6, "top right")
		near(veils[3]:GetAlpha(), Kit.ThemeData.veils.zoneStrong, 1e-6, "bottom left")
		deepEq(labels(one.kit.zones.names), { "Fast and rich", "Long and rich", "Fast and poor", "Long and poor" })
	end)

	it("widen the scales to the two values", function()
		local one = chart({ series = two(), zones = { x = 300, y = 5000 } })
		truthy(one.kit.ground.bottom.high >= 300 and one.kit.ground.left.high >= 5000)
	end)

	it("leave only the side they are on when a parting is out of a held end", function()
		local one = chart({ series = two(), zones = zoned({ x = 300 }), xMax = 100 })
		local veils = shownOf(one.kit.zones.veils)
		eq(#veils, 2)
		near(veils[1]:GetWidth(), one.kit.geometry.wide, 0.01)
		deepEq(labels(one.kit.zones.names), { "Fast and rich", "Fast and poor" })
		one:Set({ zones = zoned({ x = 5, y = -1 }), xMin = 10, min = 0 })
		eq(#shownOf(one.kit.zones.veils), 1, "beyond both: the whole plot is one zone")
		deepEq(labels(one.kit.zones.names), { "Long and rich" })
	end)

	it("cut a name that does not fit, and leave it out where there is no room for one", function()
		local long = ("very long words "):rep(20)
		local one = chart({ series = two(), zones = zoned({ topLeft = long }) })
		local label = shownOf(one.kit.zones.names)[1]
		eq(label:GetWidth() <= one.kit.geometry.x(30) - 7.9, true)
		one:Set({ zones = zoned({ x = 1 }), xMin = 0, xMax = 100 })
		deepEq(labels(one.kit.zones.names), { "Long and rich", "Long and poor" })
	end)

	it("are not there without the two values, or with one the game hides", function()
		local one = chart({ series = two(), zones = zoned({ x = Mock.Secret(3) }) })
		eq(#shownOf(one.kit.zones.veils), 0)
		one:Set("zones", { y = 500 })
		eq(#shownOf(one.kit.zones.veils), 0)
		one:Set("zones", zoned())
		eq(#shownOf(one.kit.zones.veils), 4)
		one:Set("zones", nil)
		eq(#shownOf(one.kit.zones.veils), 0)
		deepEq(Mock.errors, {})
	end)
end)

describe("a scatter plot", function()
	before_boot(function() load() end)

	it("takes the colour of tokenOf, which is asked of y, the series, x, the size and the point", function()
		local told = {}
		local series = bubbles()
		series[1].points[2].id = "abbey"
		local one = chart({ variant = "bubbles", series = series, tokenOf = function(y, id, x, size, point)
			told[#told + 1] = { y, id, x, size, point }
			return size >= 80 and "series-1" or "text-3"
		end })
		painted(colour(one.kit.bubbles.discs[1]), "series-1")
		painted(colour(one.kit.bubbles.discs[2]), "text-3")
		deepEq(told[2], { 520, "Dungeons", 24, 120, "abbey" })
	end)

	it("is that of the series when tokenOf says nothing, a wrong token or one the game hides", function()
		for _, answer in ipairs({ function() end, function() return "no-such-token" end, function() return Mock.Secret("danger") end }) do
			local one = chart({ series = two(), tokenOf = answer })
			painted(colour(marks(one)[1]), "series-1")
			one:Release()
		end
		deepEq(Mock.errors, {})
	end)

	it("draws when tokenOf raises, and the error goes to the game", function()
		local one = chart({ series = two(), tokenOf = function() error("boom") end })
		eq(#marks(one), 5)
		contains(Mock.errors[1].message, "boom")
		Mock.ClearErrors()
	end)

	it("hides a series that off names, and makes the scales again; the others keep their colour and shape", function()
		local one = chart({ series = two(), off = "you", toggle = true })
		eq(#marks(one), 2)
		painted(colour(marks(one)[1]), "series-2")
		contains(marks(one)[1]:GetTexture(), "mark_triangle")
		Mock.Click(one.kit.legendPart.parts[2])
		eq(#marks(one), 0)
		TEXTS.KIT_ALL_HIDDEN = "All hidden"
		one:Set("off", { "you", "group" })
		eq(one.kit.empty:GetText(), "All hidden")
		TEXTS.KIT_ALL_HIDDEN = nil
		truthy(one.kit.geometry, "the scales of the whole stay")
	end)

	it("makes the others faint while the pointer is on a name", function()
		local one = chart({ series = two(), toggle = true })
		Mock.Hover(one.kit.legendPart.parts[1])
		near(marks(one)[1]:GetAlpha(), 1, 1e-6)
		near(marks(one)[4]:GetAlpha(), Kit.ThemeData.veils.faint, 1e-6)
		Mock.Unhover(one.kit.legendPart.parts[1])
		near(marks(one)[4]:GetAlpha(), 1, 1e-6)
	end)

	it("takes the pieces of before back with fewer points, and works again after a release", function()
		local one = chart({ variant = "bubbles", series = bubbles() })
		one:Set("series", { { points = { { x = 1, y = 1, size = 1 } } } })
		eq(#shownOf(one.kit.bubbles.discs), 1)
		eq(#shownOf(one.kit.bubbles.rings), 1)
		one:Set("variant", "points")
		eq(#shownOf(one.kit.bubbles.discs), 0)
		eq(#marks(one), 1)
		one:Release()
		local again = chart({ series = two() })
		eq(again, one, "used again")
		eq(#marks(again), 5)
		eq(#shownOf(again.kit.bubbles.discs), 0)
		again:Release()
		local third = chart({ series = {} })
		eq(#marks(third), 0)
		eq(#shownOf(third.kit.zones.veils), 0)
		deepEq(Mock.errors, {})
	end)

	it("has x in moments and y in powers of ten", function()
		local at = time({ year = 2026, month = 12, day = 1, hour = 0 })
		local one = chart({ series = { { points = { { x = at, y = 1 }, { x = at + 86400 * 5, y = 100000 } } } }, xScale = "time", scale = "log" })
		local g = one.kit.geometry
		local x1 = centre(one, marks(one)[1])
		local x2 = centre(one, marks(one)[2])
		near(x1, 0, 0.01)
		near(x2, g.wide, 0.01)
		truthy(#labels(one.kit.xLabels) > 0)
		hover(one, g.x(at + 86400 * 5), g.y(100000))
		contains(table.concat(tip(), "|"), "100000")
		-- beyond a held end it is on it
		one:Set({ xMax = at + 86400 })
		near(centre(one, marks(one)[2]), one.kit.geometry.wide, 0.01)
		deepEq(Mock.errors, {})
	end)

	it("waits for its data with a bar, and keeps its title", function()
		TEXTS.KIT_LOADING = "Loading"
		local one = chart({ series = two(), loading = true, text = "Title" })
		TEXTS.KIT_LOADING = nil
		truthy(one.kit.wait.skeleton)
		eq(#marks(one), 0)
		eq(one.kit.ground.titles[1]:GetText(), "Title")
		one:Set("loading", false)
		eq(#marks(one), 5)
		falsy(one.kit.wait.skeleton)
	end)

	it("takes the colours of another theme and the size of its room", function()
		local one = chart({ series = two(), zones = { x = 30, y = 500 } })
		Kit.Settings.Set("theme", "aurora")
		painted(colour(marks(one)[1]), "series-1")
		painted(colour(marks(one)[1]), "series-1")
		one:Set({ width = 600, height = 300 })
		near(one.kit.plot:GetWidth(), one.kit.geometry.wide, 0.01)
		truthy(one.kit.geometry.wide > 450)
		deepEq(Mock.errors, {})
		Kit.Settings.Set("theme", "nebula")
	end)
end)

describe("the numbers of a scatter plot", function()
	before_boot(function() load() end)

	it("hold the radius between the two, and give none for no size", function()
		local R = Kit.ChartScatter.Radius
		near(R(25, 100, 1, 10), 5, 1e-9)
		eq(R(100, 100, 1, 10), 10)
		eq(R(1e-300, 1e300, 4, 18), 4)
		eq(R(0, 100, 4, 18), nil)
		eq(R(-1, 100, 4, 18), nil)
		eq(R(nil, 100, 4, 18), nil)
		eq(R(1, nil, 4, 18), nil)
	end)

	it("stack no deeper than there are layers", function()
		local list = {}
		for i = 1, 30 do list[i] = { x = 0, y = 0, r = 5, series = 1, n = i } end
		Kit.ChartScatter.Depths(list, 11)
		eq(list[1].depth, 1)
		eq(list[11].depth, 11)
		eq(list[30].depth, 11)
	end)

	it("give the same depth to what does not lie on each other", function()
		local list = { { x = 0, y = 0, r = 5, series = 1, n = 1 }, { x = 100, y = 0, r = 5, series = 1, n = 2 } }
		Kit.ChartScatter.Depths(list, 11)
		eq(list[1].depth, 1)
		eq(list[2].depth, 1)
	end)
end)
