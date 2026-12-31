-- The numbers of the round charts and how a slice is painted: UI/Charts/ChartShares.lua, UI/Charts/ChartAngles.lua, UI/Slices.lua and
-- UI/RoundSheet.lua. The charts that use them are in test_donut_chart.lua and test_radar_chart.lua.
local Kit, prefixes = nil, 0
local TURN = 2 * math.pi

local function load(saved)
	prefixes = prefixes + 1
	saved = saved or {}
	local ns = { KitSettings = { name = "Example Addon", prefix = "ExampleRound" .. prefixes, path = "Interface\\AddOns\\ExampleAddon\\",
		get = function(key) return saved[key] end, set = function(key, value) saved[key] = value end, watch = function() end,
		text = function() end } }
	Mock.LoadList("Kit.xml", "ExampleAddon", ns)
	Mock.LoadFamily("UI/Charts/Charts.xml", "ExampleAddon", ns)
	Kit = ns.Kit
end

local function partsOf(...)
	local series = {}
	for r, points in ipairs({ ... }) do series[r] = { points = points } end
	local list, columns = Kit.ChartData.Series(series, "Test")
	return Kit.ChartShares.Parts(list, columns, "Others")
end

local function sharesOf(slices)
	local out = {}
	for i, slice in ipairs(slices) do out[i] = slice.share end
	return out
end

describe("the parts of a whole", function()
	before_boot(function() load() end)

	it("have a name, a key and a colour of their own, else those of their place", function()
		local parts = partsOf({ { y = 1, text = "Quests" }, { y = 2, id = "kills", token = "danger" }, 3, { y = 4, token = "no such" } })
		deepEq({ parts[1].key, parts[2].key, parts[3].key }, { "Quests", "kills", 3 })
		deepEq({ parts[1].token, parts[2].token, parts[3].token, parts[4].token }, { "series-1", "danger", "series-3", "series-4" })
		local same = partsOf({ { y = 1, text = "A" }, { y = 2, text = "A" } })
		deepEq({ same[1].key, same[2].key }, { "A", 2 }, "two with one name are still two")
		local hidden = partsOf({ { y = 1, text = Mock.Secret("A"), id = Mock.Secret("B") } })
		eq(hidden[1].key, 1)
		truthy(issecretvalue(hidden[1].text))
	end)

	it("have their share of what is drawn, in their order; zero has none", function()
		local parts = partsOf({ 50, 0, 25, 25 })
		local ring = Kit.ChartShares.Ring(parts, 1, {})
		eq(ring.total, 100)
		eq(#ring.slices, 3)
		deepEq(sharesOf(ring.slices), { .5, .25, .25 })
		eq(ring.slices[2].part, 3)
		ring = Kit.ChartShares.Ring(parts, 1, { true })
		eq(ring.total, 50)
		deepEq(sharesOf(ring.slices), { .5, .5 })
		eq(#Kit.ChartShares.Ring(partsOf({ 0, 0 }), 1, {}).slices, 0)
		eq(#Kit.ChartShares.Ring(partsOf({}), 1, {}).slices, 0)
	end)

	it("say no total when one is hidden, missing or under zero, unless the player hid that one", function()
		for _, hole in ipairs({ { y = Mock.Secret(5) }, { y = -5 }, false, { y = 0 / 0 }, { text = "none" } }) do
			local parts = partsOf({ 10, hole, 30 })
			local ring = Kit.ChartShares.Ring(parts, 1, {})
			eq(#ring.slices, 2)
			eq(ring.total, nil)
			falsy(ring.known)
			eq(Kit.ChartShares.Ring(parts, 1, { [2] = true }).total, 40)
		end
	end)

	it("are the same in each ring, and a ring may leave one out", function()
		local parts = partsOf({ 10, 20, 30 }, { 1, 3 })
		eq(#parts, 3)
		local inner = Kit.ChartShares.Ring(parts, 2, {})
		eq(inner.total, 4)
		deepEq(sharesOf(inner.slices), { .25, .75 })
		eq(Kit.ChartShares.Ring(parts, 1, {}).total, 60)
	end)

	it("are six at most: the first five and the others together", function()
		local parts = partsOf({ 1, 2, 3, 4, 5, 6, 7, 8 }, { 1, 1, 1, 1, 1, 1, false })
		eq(#parts, 6)
		eq(parts[6].text, "Others")
		eq(parts[6].key, "others")
		eq(parts[6].token, "series-6")
		eq(parts[6].values[1], 21)
		eq(parts[6].values[2], nil, "one of them is not known")
		truthy(parts[6].unknown[2])
		eq(Kit.ChartShares.Ring(parts, 1, {}).total, 36)
		eq(Kit.ChartShares.Ring(parts, 2, {}).total, nil)
		eq(#partsOf({ 1, 2, 3, 4, 5, 6 }), 6)
		eq(partsOf({ 1, 2, 3, 4, 5, { y = 6, text = "Six" } })[6].text, "Six")
	end)

	it("add up near the largest numbers there are, and near the smallest", function()
		local ring = Kit.ChartShares.Ring(partsOf({ 1e308, 1e308 }), 1, {})
		deepEq(sharesOf(ring.slices), { .5, .5 })
		eq(ring.total, nil, "no number can say it")
		deepEq(sharesOf(Kit.ChartShares.Ring(partsOf({ 1e-300, 3e-300 }), 1, {}).slices), { .25, .75 })
	end)

	it("go all the way round, and the smallest is still seen", function()
		local slices = { { share = .5 }, { share = 1e-6 }, { share = .5 - 1e-6 } }
		Kit.ChartShares.Spread(slices, TURN, 0, .05)
		eq(slices[1].from, 0)
		eq(slices[3].to, TURN)
		near(slices[2].to - slices[2].from, .05, 1e-9)
		eq(slices[1].to, slices[2].from)
		near(slices[1].to - slices[1].from, slices[3].to - slices[3].from, 1e-5)
		local tiny = { { share = 1 - 5e-6 } }
		for i = 2, 6 do tiny[i] = { share = 1e-6 } end
		Kit.ChartShares.Spread(tiny, TURN, 0, 100)
		for i = 1, 6 do truthy(tiny[i].to > tiny[i].from, "never none, however small the chart") end
		eq(tiny[6].to, TURN)
	end)
end)

describe("the angles", function()
	before_boot(function() load() end)

	it("go from the top, clockwise, and back", function()
		local A = Kit.ChartAngles
		for i, want in ipairs({ { 0, 10 }, { 10, 0 }, { 0, -10 }, { -10, 0 } }) do
			local x, y = A.Point(A.Corner(i, 4), 10)
			near(x, want[1], 1e-9)
			near(y, want[2], 1e-9)
			local angle, far = A.Of(x, y)
			near(angle % TURN, A.Corner(i, 4), 1e-9)
			near(far, 10, 1e-9)
		end
		local angle = A.Of(-1e-20, 1)
		truthy(angle >= 0 and angle < TURN)
		eq((A.Of(0, 0)), 0)
	end)

	it("find the slice of an angle: its first edge is its own, its second that of the next", function()
		local A = Kit.ChartAngles
		local slices = { { from = 0, to = 1 }, { from = 1, to = 4 }, { from = 4, to = TURN } }
		eq(A.Find(slices, 0, 80), slices[1])
		eq(A.Find(slices, .5, 80), slices[1])
		eq(A.Find(slices, 1, 80), slices[2])
		eq(A.Find(slices, 4 - 1e-9, 80), slices[2])
		eq(A.Find(slices, 4, 80), slices[3])
		eq(A.Find(slices, TURN - 1e-9, 80), slices[3])
		eq(A.Find({}, 1, 80), nil)
		eq(A.Find({ { from = 0, to = TURN } }, 3, 80) ~= nil, true)
	end)

	it("find a thin slice from beside it, over the top too, and of two the nearer", function()
		local A = Kit.ChartAngles
		local slices = { { from = 0, to = .02 }, { from = .02, to = 3 }, { from = 3, to = 3.02 }, { from = 3.02, to = 3.04 }, { from = 3.04, to = TURN } }
		eq(A.Find(slices, .05, 80), slices[1], "four points to each side of its middle")
		eq(A.Find(slices, TURN - .03, 80), slices[1])
		eq(A.Find(slices, .07, 80), slices[2])
		eq(A.Find(slices, 3.005, 80), slices[3])
		eq(A.Find(slices, 3.035, 80), slices[4])
	end)

	it("say the nearest corner and the sector, past the top too", function()
		local A = Kit.ChartAngles
		eq(A.Nearest(0, 6), 1)
		eq(A.Nearest(TURN - .1, 6), 1)
		eq(A.Nearest(TURN / 6 + .1, 6), 2)
		eq(A.Nearest(3, 1), 1)
		eq(A.Sector(0, 4), 1)
		eq(A.Sector(TURN / 4, 4), 2)
		eq(A.Sector(TURN - 1e-12, 4), 4)
		truthy(A.Steps(80) >= 30 and A.Steps(80) <= 60)
		truthy(A.Steps(.1) >= 3)
	end)
end)

-- The four corners of a piece from the centre of its sheet, clockwise from the outer one at the first angle, each with its place in the picture.
local function cornersOf(texture, half)
	local look = Mock.Look(texture)
	local c, t = look.corners, look.texCoord
	return { { c[1][1] - half, c[1][2] + half, t[1], t[2] }, { c[3][1] + half, c[3][2] + half, t[5], t[6] },
		{ c[4][1] + half, c[4][2] - half, t[7], t[8] }, { c[2][1] - half, c[2][2] - half, t[3], t[4] } }
end

local function painted(slices)
	local out = {}
	for i = 1, slices.used do out[i] = cornersOf(slices.pieces[i], slices.half) end
	return out
end

local function far(p) return math.sqrt(p[1] ^ 2 + p[2] ^ 2) end

describe("a slice", function()
	before_boot(function() load() end)

	local function new(radius)
		local sheet = Kit.RoundSheet.New(UIParent)
		sheet:Place(UIParent, 300, 300, radius)
		local slices = Kit.Slices.New(sheet.frame)
		slices:Begin(2 * radius)
		return slices, sheet
	end

	it("is made of pieces of at most an eighth of a turn that share their corners by the same numbers", function()
		for _, turn in ipairs({ .05, 1, 2, 4, 6.2 }) do
			local slices = new(80)
			slices:Put("a", "series-1", 1, 80, 65, 1, 1 + turn)
			slices:End()
			local all = painted(slices)
			eq(#all, 2 * math.max(math.ceil(turn / 2 / (math.pi / 4)), 1), turn)
			local half = #all / 2
			for i = 1, half - 1 do
				near(all[i][2][1], all[i + 1][1][1], 1e-9)
				near(all[i][3][2], all[i + 1][4][2], 1e-9)
			end
			-- the two halves meet on the middle line
			near(all[half][2][1], all[#all][1][1], 1e-6)
			near(all[half][3][2], all[#all][4][2], 1e-6)
			-- the first side begins at its angle, the second ends at its own
			near(math.atan2(all[1][1][1], all[1][1][2]) % TURN, 1, 1e-9)
			near(math.atan2(all[half + 1][2][1], all[half + 1][2][2]) % TURN, (1 + turn) % TURN, 1e-9)
		end
	end)

	it("never bends its picture, stays in it, and covers the ring from outside to inside", function()
		local picture = Kit.MediaData.slices
		for _, radius in ipairs({ 10, 20, 48, 80, 200 }) do
			for _, hole in ipairs(picture.holes) do
				local slices = new(radius)
				slices:Put("a", "series-1", 1, radius, hole, 5, 9.5)
				slices:Put("b", "series-1", 1, radius, hole, 0, 0, true)
				slices:End()
				for _, piece in ipairs(painted(slices)) do
					for i = 1, 4 do
						local p, q = piece[i], piece[i % 4 + 1]
						truthy(p[3] >= -1e-9 and p[3] <= 1 + 1e-9 and p[4] >= -1e-9 and p[4] <= 1 + 1e-9, "outside its picture")
						-- as long in the picture as on the screen, in its measure
						local screen = math.sqrt((p[1] - q[1]) ^ 2 + (p[2] - q[2]) ^ 2) / radius
						local inside = math.sqrt((p[3] - q[3]) ^ 2 + (p[4] - q[4]) ^ 2) * picture.side / picture.radius
						near(inside, screen, 1e-6, "bent")
					end
					local middle = { (piece[1][1] + piece[2][1]) / 2, (piece[1][2] + piece[2][2]) / 2 }
					truthy(far(middle) > radius, "the outer edge is in it")
					truthy(far(piece[3]) <= radius * hole / 100, "and the hole begins in it")
				end
			end
		end
	end)

	it("leaves two points between two of them, the same at the rim and at the hole", function()
		local slices = new(80)
		local picture = Kit.MediaData.slices
		slices:Put("a", "series-1", 1, 80, 65, 0, 2)
		slices:End()
		-- how far the soft side of the picture is from the edge of the slice, in points: the same at the rim and at the hole
		local function side(p) return ((1 - p[4]) * picture.side - picture.centre) * 80 / picture.radius end
		local all = painted(slices)
		near(side(all[1][1]), -1, 1e-6)
		near(side(all[1][4]), -1, 1e-6)
		near(side(all[3][2]), -1, 1e-6)
		near(side(all[3][3]), -1, 1e-6)
	end)

	it("uses its pieces again, tints them and takes away those that are not needed", function()
		local slices = new(80)
		slices:Put("a", "series-1", 1, 80, 0, 0, 3)
		slices:Put("b", "series-2", .5, 80, 65, 3, TURN)
		slices:Flat("c", "series-3", .2, 0, 10, 10, 0)
		slices:End()
		local n = slices.used
		slices:Fade(function(one) return one == "a" and 1 or .2 end)
		near(slices.pieces[1]:GetAlpha(), 1, 1e-6)
		near(slices.pieces[n - 1]:GetAlpha(), .1, 1e-6)
		near(slices.pieces[n]:GetAlpha(), .04, 1e-6)
		local flat = painted(slices)[n]
		deepEq({ flat[3][1], flat[3][2], flat[4][1], flat[4][2] }, { 0, 0, 0, 0 })
		slices:Begin(100)
		slices:Put("a", "series-1", 1, 50, 80, 0, 1)
		slices:End()
		eq(#slices.pieces, n)
		falsy(slices.pieces[3]:IsShown())
		truthy(slices.pieces[1]:GetTexture():find("slice_80", 1, true))
		slices:Rest()
		falsy(slices.pieces[1]:IsShown())
	end)

	it("takes the picture with the nearest hole", function()
		local S = Kit.Slices
		deepEq({ S.Hole(0), S.Hole(.5), S.Hole(.64), S.Hole(.7), S.Hole(1) }, { 0, 45, 65, 72, 80 })
	end)
end)

describe("a part of the whole", function()
	before_boot(function() load() end)

	it("is never 0% when it is something, nor 100% when it is not all", function()
		local percent = Kit.RoundSheet.Percent
		deepEq({ percent(0), percent(.001), percent(.42), percent(.425), percent(.999), percent(1) }, { "0%", "<1%", "42%", "43%", "99%", "100%" })
		deepEq({ percent(.729, true), percent(.72, true), percent(1.2, true), percent(.29, true) }, { "72%", "72%", "120%", "29%" })
	end)
end)
