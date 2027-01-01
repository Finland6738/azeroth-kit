-- The marks along a health (UI/Game/MarkScale.lua, UI/Game/Marks.lua) and the option `marks` of a StatusBar: with a greatest health that can be
-- read, placed by the kit, and with a hidden one, placed by the game. The mock client works out no fill and cuts nothing, so `seen` works out what
-- the game would show if it does both as the facts V2 and V3 say.
local ns, Kit, W, choose, Scale, texts, prefixes = nil, nil, nil, nil, nil, nil, 0

local function load()
	prefixes = prefixes + 1
	local saved = {}
	texts = { KIT_WORTH_THOUSANDS = "%dk", KIT_WORTH_MILLIONS = "%dm" }
	ns = { KitSettings = { name = "Example Addon", prefix = "ExampleMarks" .. prefixes, path = "Interface\\AddOns\\ExampleAddon\\",
		get = function(key) return saved[key] end, set = function(key, value) saved[key] = value end, watch = function() end,
		text = function(key) return texts[key] end } }
	Mock.LoadList("Kit.xml", "ExampleAddon", ns)
	Mock.LoadFamily("UI/Game/Game.xml", "ExampleAddon", ns)
	Kit = ns.Kit
	W, Scale, choose = Kit.Widgets, Kit.MarkScale, function(key, value) Kit.Settings.Set(key, value) end
	choose("animations", false)
end

local function put(options)
	local one = W.StatusBar(UIParent, options)
	one:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 10, -10)
	return one
end

local function every(step, count)
	local out = {}
	for i = 1, count do out[i] = step * i end
	return out
end

-- The marks of a health that can be read: their amounts, from where they lie, and the worth.
local function seenKnown(bar, marks)
	local out, most = {}, bar:Get("max")
	for _, mark in ipairs(marks.known.marks) do
		if mark:IsShown() then
			local _, to, _, x = mark:GetPoint(1)
			eq(to, bar)
			out[#out + 1] = math.floor((x + mark:GetWidth() / 2) / bar.kit.bar:GetWidth() * most + .5)
		end
	end
	return out, marks.known.worth.text:GetText()
end

-- The health of each mark that would be seen, and the worth written with them. `most`: what the game knows, when it is hidden.
local function seen(bar)
	local marks = bar.kit.marks
	if not marks or not marks.frame:IsShown() then return {} end
	if marks.known and marks.known.frame:IsShown() then
		for _, part in ipairs(marks.parts) do falsy(part.above:IsShown(), "the marks of both ways at once") end
		return seenKnown(bar, marks)
	end
	local out, worth, gates, rulers = {}, nil, {}, {}
	for _, gate in ipairs(marks.gates) do gates[gate.fill] = gate.bar end
	for amount, ruler in pairs(marks.rulers) do rulers[ruler.fill] = { amount = amount, bar = ruler.bar } end
	for _, part in ipairs(marks.parts) do
		if part.above:IsShown() then
			-- the two bars the frames hang on: full over a limit
			local _, from = part.above:GetPoint(1)
			local _, to = part.below:GetPoint(1)
			local over, upTo = gates[from], gates[to]
			local greatest = Mock.Reveal(over:GetValue())
			eq(Mock.Reveal(upTo:GetValue()), greatest)
			if greatest > Mock.Look(over).limits[1] and greatest <= Mock.Look(upTo).limits[1] then
				isNil(worth, "two scales are seen at once")
				worth = part.worth.text:GetText()
				for _, mark in ipairs(part.marks) do
					if mark:IsShown() then
						local _, fill = mark:GetPoint(1)
						local ruler = rulers[fill]
						eq(ruler.bar:GetValue(), ruler.amount)
						eq(ruler.bar:GetWidth(), bar.kit.bar:GetWidth())
						local at = ruler.bar:GetWidth() * math.min(1, ruler.amount / Mock.Reveal(Mock.Look(ruler.bar).limits[2]))
						if at - Mock.Reveal(mark:GetWidth()) / 2 < part.ends:GetWidth() then out[#out + 1] = ruler.amount end
					end
				end
			end
		end
	end
	return out, worth
end

-- A number, also one that hangs on a hidden fill.
local function plain(number) return issecretvalue(number) and Mock.Reveal(number) or number end

local function settle() Mock.Advance(1) end

-- What the kit tells of the work of the game's marks: { what, ms, ... }.
local function heard()
	local out = {}
	Kit.Marks.Worked:Listen(out, function(_, ...) out[#out + 1] = { ... } end)
	return out
end

local function count(list, what)
	local n = 0
	for _, one in ipairs(list) do n = n + (one[1] == what and 1 or 0) end
	return n
end

-- greatest health; what lies between two marks and how many there are, in md; the same in sm
local TABLE = { { 1, nil, 0, nil, 0 }, { 20, nil, 0, nil, 0 }, { 61, 20, 3, 20, 3 }, { 100, 20, 4, 20, 4 }, { 101, nil, 0, nil, 0 }, { 200, nil, 0, nil, 0 },
	{ 201, 200, 1, 200, 1 }, { 1000, 200, 4, 200, 4 }, { 1001, 200, 5, 1000, 1 }, { 4200, 200, 20, 1000, 4 }, { 9096, 200, 45, 1000, 9 },
	{ 10000, 200, 49, 1000, 9 }, { 10001, 2000, 5, 10000, 1 }, { 45000, 2000, 22, 10000, 4 }, { 100000, 2000, 49, 10000, 9 } }
local OVER = { { 100001, 20000, 5, 100000, 1 }, { 450000, 20000, 22, 100000, 4 }, { 1000000, 20000, 49, 100000, 9 } }

describe("the scale of the marks", function()
	before_boot(load)

	it("is that of the rules, and says what a mark is worth in a few letters", function()
		for _, one in ipairs({ { 61, 20, 100 }, { 100, 20, 100 }, { 101, 200, 1000 }, { 10000, 200, 1000 }, { 10001, 2000, 10000 },
			{ 450000, 20000, 100000 }, { 4000000, 200000, 1000000 } }) do
			deepEq({ Scale.Of(one[1]) }, { one[2], one[3] }, one[1])
		end
		for _, one in ipairs({ { 20, "20" }, { 200, "200" }, { 1000, "1k" }, { 2000, "2k" }, { 200000, "200k" }, { 2000000, "2m" }, { 200000000, "200m" } }) do
			eq(Scale.Worth(one[1]), one[2])
		end
		-- the letters are the addon's: without them there are only digits
		texts.KIT_WORTH_THOUSANDS, texts.KIT_WORTH_MILLIONS = nil, nil
		eq(Scale.Worth(2000), "2000")
		eq(Scale.Worth(200000000), "200000000")
	end)

	it("gives a hidden health the marks a readable one has, on a bar of any length, never nearer than the rules say", function()
		local rule = Kit.ThemeData.healthMarks
		local healths = { 1, 19, 20, 21, 1000, 1001, 5000, 10000, 10001, 99999, 100000, 100001, 654321, 1000000 }
		for i = 1, 59 do healths[#healths + 1] = math.floor(1.26 ^ i) end
		for _, size in ipairs({ "sm", "md" }) do
			for _, length in ipairs({ 5, 24, 60, 100, 118, 144, 148, 300 }) do
				local groups, limits = Scale.Groups(size, 1000000, length)
				for i = 2, #limits do truthy(limits[i] > limits[i - 1], "the limits, each once") end
				for _, greatest in ipairs(healths) do
					local what = ("%d on %d, %s"):format(greatest, length, size)
					local step, long = Scale.Step(greatest, size, length)
					local found
					for _, one in ipairs(groups) do
						if greatest > one.over and greatest <= one.upTo then
							isNil(found, what .. ": two groups")
							found = one
						end
					end
					eq(found and found.step, step, what)
					eq(found and found.long, long, what)
					if step then truthy(length * step / greatest >= rule.nearest, what .. ": too near") end
				end
			end
		end
	end)
end)

describe("a status bar with marks", function()
	before_boot(load)

	it("makes nothing for them without the option, and nothing for what is no health", function()
		local one = put({ value = 30, max = 4200 })
		isNil(one.kit.marks)
		local children = #{ one:GetChildren() }
		for _, variant in ipairs({ "resource", "experience", "shield", "plain" }) do
			one:Set({ variant = variant, marks = true, max = Mock.Secret(4200) })
			isNil(one.kit.marks, variant)
			eq(one:GetHeight(), 16)
		end
		eq(#{ one:GetChildren() }, children)
		deepEq(Mock.errors, {})
	end)

	for _, hidden in ipairs({ false, true }) do
		it(("has those of the rules, with their worth, for a greatest health %s"):format(hidden and "the game hides" or "it can read"), function()
			local one = put({ value = hidden and Mock.Secret(20) or 20, marks = true, large = true, width = 200 })
			for _, list in ipairs({ TABLE, OVER }) do
				for _, line in ipairs(list) do
					for size, at in pairs({ md = 2, sm = 4 }) do
						one:Set({ size = size, max = hidden and Mock.Secret(line[1]) or line[1] })
						settle()
						local step, many = line[at], line[at + 1]
						local marks, worth = seen(one)
						local what = line[1] .. " " .. size
						deepEq(marks, step and every(step, many) or {}, what)
						eq(worth, step and Scale.Worth(step) or nil, what)
						-- the worth has its room under the bar: always, when nobody can say whether there is one
						local room = (step or hidden) and Kit.ThemeData.sizes.healthBar[size].ruler + 3 or 0
						eq(one:GetHeight(), one.kit.bar:GetHeight() + room, what)
					end
				end
			end
			deepEq(Mock.errors, {})
		end)
	end

	it("has no mark over 100,000 of hidden health without `large`, and makes fewer StatusBars", function()
		local one = put({ marks = true, max = Mock.Secret(450000), width = 200 })
		settle()
		deepEq(seen(one), {})
		local function bars() return #{ one.kit.marks.frame:GetChildren() } end
		local few = bars()
		one:Set("large", true)
		settle()
		deepEq(seen(one), every(20000, 22))
		truthy(bars() > few)
		-- one that can be read needs no such word
		one:Set({ large = false, max = 450000 })
		deepEq(seen(one), every(20000, 22))
	end)

	it("places short ones to half the bar and long ones to all of it, inside its line, in the colour of the rules", function()
		for _, hidden in ipairs({ false, true }) do
			local one = put({ marks = true, max = hidden and Mock.Secret(4200) or 4200, width = 200 })
			settle()
			local marks = one.kit.marks
			local list = hidden and marks.parts[2].marks or marks.known.marks
			eq(plain(list[1]:GetHeight()), 7)
			eq(plain(list[1]:GetWidth()), 1)
			eq(plain(list[5]:GetHeight()), 14)
			eq(plain(list[5]:GetWidth()), 2)
			for i = 1, 20 do
				local have, want = Mock.Look(list[i]).color or Mock.Look(list[i]).vertexColor, { Kit.Theme.Colour("vital-back") }
				for k = 1, 3 do near(have[k], want[k], 1e-6) end
			end
			-- over the bar, under its number
			local level = list[1]:GetParent():GetFrameLevel()
			truthy(level > one.kit.bar:GetFrameLevel() and level < one.kit.over:GetFrameLevel())
			one:Set("size", "sm")
			settle()
			eq(plain((hidden and marks.parts[3].marks or marks.known.marks)[1]:GetWidth()), 1, "a long one in sm")
			one:Release()
		end
	end)

	it("leaves out the marks that would be too near on a short bar, readable or hidden", function()
		for _, hidden in ipairs({ false, true }) do
			local one = put({ marks = true, max = hidden and Mock.Secret(9000) or 9000, width = 60 })
			settle()
			local marks, worth = seen(one)
			deepEq(marks, every(1000, 8))
			eq(worth, "1k")
			one:Set("width", 200)
			settle()
			marks, worth = seen(one)
			deepEq(marks, every(200, 44))
			eq(worth, "200")
			one:Set("width", 5)
			settle()
			deepEq(seen(one), {})
			eq(one:GetHeight(), hidden and 33 or 16, "nobody can say that a hidden health has none")
			-- there and back before the frame that places them
			one:Set("width", 200)
			settle()
			one:Set("width", 60)
			one:Set("width", 200)
			settle()
			eq(#seen(one), 44)
			one:Release()
		end
		deepEq(Mock.errors, {})
	end)

	it("counts from zero: with another `min`, a hidden one or nothing to measure against there are none", function()
		local one = put({ marks = true, value = 30, max = 4200, width = 200 })
		eq(#seen(one), 20)
		one:Set("min", 100)
		deepEq(seen(one), {})
		eq(one:GetHeight(), 16)
		one:Set("min", Mock.Secret(0))
		deepEq(seen(one), {})
		one:Set({ min = 0, max = 0 })
		deepEq(seen(one), {})
		one:Set("max", math.huge)
		deepEq(seen(one), {})
		one:Set({ max = 4200, value = Mock.Secret(12) })
		eq(#seen(one), 20)
		one:Set("marks", false)
		deepEq(seen(one), {})
		eq(one:GetHeight(), 16)
		deepEq(Mock.errors, {})
	end)

	it("follows a greatest health that can be read, also after a hidden one", function()
		local one = put({ marks = true, max = 4200, width = 200 })
		one:Set("max", 9096)
		eq(#seen(one), 45)
		eq((select(2, seen(one))), "200")
		one:Set("max", Mock.Secret(700))
		settle()
		one:Set("max", 45000)
		eq(#seen(one), 22)
		eq((select(2, seen(one))), "2k")
		one:Set("max", 61)
		deepEq(seen(one), { 20, 40, 60 })
		deepEq(Mock.errors, {})
	end)

	it("never shows the marks of another health: they go away until the game has the new ones", function()
		local one = put({ marks = true, max = Mock.Secret(9096), width = 200 })
		deepEq(seen(one), {}, "not before the frame that makes them")
		settle()
		eq(#seen(one), 45)
		one:Set("max", Mock.Secret(500))
		deepEq(seen(one), {})
		eq(one:GetHeight(), 33, "its height does not jump meanwhile")
		settle()
		deepEq(seen(one), { 200, 400 })
		-- one that can be read, and back
		one:Set("max", 4200)
		eq(#seen(one), 20)
		one:Set("max", Mock.Secret(61))
		deepEq(seen(one), {})
		settle()
		deepEq(seen(one), { 20, 40, 60 })
		-- a readable one takes the place of a hidden one that still waits
		one:Set("max", Mock.Secret(9096))
		one:Set("max", 700)
		settle()
		deepEq(seen(one), { 200, 400, 600 })
		deepEq(Mock.errors, {})
	end)

	it("does nothing for a value alone, and makes its StatusBars once", function()
		local one = put({ marks = true, value = Mock.Secret(1), max = Mock.Secret(9096), width = 200 })
		settle()
		local said, frames = heard(), #{ one.kit.marks.frame:GetChildren() }
		for i = 1, 5 do
			one:Set("value", Mock.Secret(i))
			eq(#seen(one), 45, "they stay")
			settle()
		end
		deepEq(said, {})
		one:Set("max", Mock.Secret(5000))
		settle()
		eq(count(said, "made"), 0)
		eq(count(said, "hung"), 0)
		eq(count(said, "filled"), 1)
		eq(#seen(one), 24, "a mark at the greatest health is the end of the bar")
		eq(#{ one.kit.marks.frame:GetChildren() }, frames)
		-- nor for one that can be read
		one:Set("max", 4200)
		local known = one.kit.marks.known.marks[1]
		known:SetWidth(9)
		one:Set("value", 7)
		eq(known:GetWidth(), 9, "not placed again")
	end)

	it("keeps nothing of its old life when it is used again", function()
		local one = put({ marks = true, max = Mock.Secret(9096), width = 200 })
		settle()
		one:Release()
		falsy(one.kit.marks.frame:IsShown())
		local again = put({ width = 200 })
		eq(again, one)
		deepEq(seen(again), {})
		eq(again:GetHeight(), 16)
		again:Release()
		-- of another health, with the same options
		again = put({ marks = true, max = Mock.Secret(700), width = 200 })
		deepEq(seen(again), {})
		settle()
		deepEq(seen(again), { 200, 400, 600 })
		-- released while it waits, and used again before its turn
		again:Set("max", Mock.Secret(9096))
		again:Release()
		settle()
		falsy(again.kit.marks.frame:IsShown())
		again = put({ marks = true, max = Mock.Secret(9096), width = 200 })
		again:Release()
		again = put({ marks = true, max = Mock.Secret(61), width = 200 })
		settle()
		deepEq(seen(again), { 20, 40, 60 })
		again:Release()
		again = put({ marks = true, max = 4200, width = 200 })
		eq(#seen(again), 20)
		again:Release()
		again = put({ max = 4200, width = 200 })
		deepEq(seen(again), {})
		deepEq(Mock.errors, {})
	end)

	it("follows the look and the size of the text, and those of the same health stay meanwhile", function()
		for _, hidden in ipairs({ false, true }) do
			local one = put({ marks = true, max = hidden and Mock.Secret(4200) or 4200, width = 200 })
			settle()
			local marks = one.kit.marks
			local worth = (hidden and marks.parts[2] or marks.known).worth
			for _, theme in ipairs(Kit.ThemeData.themes) do
				choose("theme", theme.id)
				eq(#seen(one), 20, theme.id)
				local have, want = { worth.text:GetTextColor() }, { Kit.Theme.Colour("health-worth") }
				for i = 1, 3 do near(have[i], want[i], 1e-6, theme.id) end
			end
			local said = heard()
			local _, points = worth.text:GetFont()
			choose("textSize", 130)
			eq(#seen(one), 20, "the same health: they stay")
			settle()
			eq(#seen(one), 20)
			truthy(select(2, worth.text:GetFont()) > points, "its letters are larger")
			eq(count(said, "hung"), hidden and 1 or 0, "placed again")
			eq(count(said, "filled"), 0, "the health is the same")
			choose("highContrast", true)
			settle()
			eq(plain((hidden and marks.parts[2].marks or marks.known.marks)[5]:GetHeight()), 16)
			choose("highContrast", false)
			choose("textSize", 100)
			one:Release()
		end
		deepEq(Mock.errors, {})
	end)

	it("is made, filled and released in a fight", function()
		local one = put({ marks = true, max = Mock.Secret(4200), width = 200 })
		Mock.EnterCombat()
		settle()
		eq(#seen(one), 20)
		one:Set("max", Mock.Secret(9096))
		settle()
		eq(#seen(one), 45)
		one:Release()
		one = put({ marks = true, max = 4200, width = 200 })
		eq(#seen(one), 20)
		Mock.LeaveCombat()
		settle()
		deepEq(Mock.errors, {})
		deepEq(Mock.blocked, {})
	end)

	it("stays over the bar when the game changes its level", function()
		for _, hidden in ipairs({ false, true }) do
			local one = put({ marks = true, max = hidden and Mock.Secret(4200) or 4200, width = 200 })
			settle()
			one:SetFrameLevel(60)
			one:Set("value", 5)
			local marks = one.kit.marks
			local mark = (hidden and marks.parts[2] or marks.known).marks[1]
			eq(marks.frame:GetFrameLevel(), 62)
			eq(mark:GetParent():GetFrameLevel(), 62)
			marks.frame:SetFrameLevel(3)
			one:Set("value", 6)
			eq(marks.frame:GetFrameLevel(), 62, "only that of the marks was changed")
			one:Release()
		end
	end)
end)

describe("the marks the game places", function()
	before_boot(load)

	-- How many of three new bars are done in the first frame, when to place the marks of one takes `ms`.
	local function done(ms)
		local slow = {}
		Kit.Marks.Worked:Listen(slow, function(_, what) if what == "hung" then Mock.Work(ms) end end)
		local bars, said = {}, heard()
		for i = 1, 3 do bars[i] = put({ marks = true, max = Mock.Secret(9096) }) end
		Mock.NextFrame()
		local n = count(said, "hung")
		settle()
		eq(count(said, "hung"), 3, "all in the end")
		for _, one in ipairs(bars) do eq(#seen(one), 45) end
		Kit.Marks.Worked:Leave(slow)
		return n
	end

	it("are done bar after bar until about 2 ms of the frame have gone, always at least one", function()
		Mock.Advance(20)
		eq(done(3), 1)
		eq(done(1.5), 2)
		eq(done(.1), 3)
		deepEq(Mock.errors, {})
	end)

	it("are done one bar a frame on a client without a clock, or whose clock was started again", function()
		Mock.Advance(20)
		local clock = _G.debugprofilestop
		_G.debugprofilestop = nil
		eq(done(.1), 1)
		_G.debugprofilestop = clock
		local again = {}
		Kit.Marks.Worked:Listen(again, function(_, what, ms)
			truthy(ms >= 0, "a time below zero")
			if what == "hung" then debugprofilestart() end
		end)
		eq(done(.1), 1)
		Kit.Marks.Worked:Leave(again)
		deepEq(Mock.errors, {})
	end)

	it("tell who measures what was made, placed and filled, and the time it took", function()
		Mock.Advance(20)
		local said = heard()
		local one = put({ marks = true, max = Mock.Secret(9096), width = 200 })
		Mock.NextFrame()
		deepEq({ said[1][1], said[1][3], said[1][4] }, { "made", one, 103 })
		deepEq({ said[2][1], said[2][3], said[2][4] }, { "hung", one, true })
		deepEq({ said[3][1], said[3][3], said[3][4] }, { "filled", one, 103 })
		truthy(issecretvalue(said[3][5]:GetWidth()))
		deepEq({ said[4][1], said[4][3], said[4][4] }, { "frame", 1, 0 })
		eq(#said, 4)
	end)

	it("wait once for each bar, whatever is asked meanwhile, and not at all for one that was released", function()
		local clock = _G.debugprofilestop
		_G.debugprofilestop = nil
		local said, bars = heard(), {}
		for i = 1, 3 do bars[i] = put({ marks = true, max = Mock.Secret(9096), width = 200 }) end
		for i = 1, 3 do bars[i]:Set("max", Mock.Secret(700)) end
		bars[3]:Release()
		Mock.NextFrame()
		eq(said[#said][1], "frame")
		deepEq({ said[#said][3], said[#said][4] }, { 1, 2 })
		settle()
		_G.debugprofilestop = clock
		eq(count(said, "made"), 2)
		for i = 1, 2 do deepEq(seen(bars[i]), { 200, 400, 600 }) end
		deepEq(Mock.errors, {})
	end)

	it("cut what is outside of each scale and of the bar", function()
		local one = put({ marks = true, max = Mock.Secret(9096), width = 200 })
		settle()
		for _, part in ipairs(one.kit.marks.parts) do
			for _, name in ipairs({ "above", "below", "ends" }) do truthy(Mock.Look(part[name]).clipsChildren, name) end
			-- each inside the one that cuts it
			eq(part.below:GetParent(), part.above)
			eq(part.ends:GetParent(), part.below)
		end
		-- wide enough for the bar and its worth
		for _, gate in ipairs(one.kit.marks.gates) do
			eq(gate.bar:GetWidth(), 300)
			truthy(gate.bar:GetHeight() >= 33)
		end
	end)

	-- in the game the alpha of the frame alone left them as white boxes
	it("are transparent in the fill too of the StatusBars that are not seen", function()
		local one = put({ marks = true, max = Mock.Secret(9096), width = 200 })
		settle()
		for _, list in ipairs({ one.kit.marks.gates, one.kit.marks.rulers }) do
			for _, its in pairs(list) do
				eq(its.fill:GetAlpha(), 0)
				eq(its.bar:GetAlpha(), 0)
			end
		end
	end)

	it("have their value again after new limits, for a client that keeps a value inside them", function()
		local one = put({ marks = true, max = Mock.Secret(9096), width = 60 })
		settle()
		for _, gate in ipairs(one.kit.marks.gates) do
			local bar, change = gate.bar, gate.bar.SetMinMaxValues
			bar.SetMinMaxValues = function(self, low, high)
				change(self, low, high)
				self:SetValue(low)
			end
		end
		one:Set("width", 200)
		settle()
		eq(#seen(one), 45)
	end)

	-- Marks on a frame of an addon, as the bars of the gallery have them, with the worth around a middle.
	it("have their worth around a middle, also when its width is hidden, and never after its end", function()
		for _, hidden in ipairs({ false, true }) do
			local owner = CreateFrame("Frame", nil, UIParent)
			owner:SetSize(200, 40)
			owner:SetPoint("CENTER")
			local marks = Kit.Marks.New(owner)
			local places = { size = "md", x = 27, y = 6, length = 148, height = 16, under = 30, middle = 14 }
			local function draw(greatest, key)
				local room = marks:Draw(places, greatest, key or "one")
				settle()
				return room
			end
			eq(draw(nil), 0, "nothing to measure against")
			falsy(marks.frame:IsShown())
			local greatest = hidden and Mock.Secret(9096) or 9096
			eq(draw(greatest), 17)
			local its = hidden and marks.parts[2] or marks.known
			local function from() return (select(4, its.worth.sign:GetPoint(1))) - 7 end
			local text = its.worth.text
			near(from(), 14 - (15 + text:GetStringWidth()) / 2, 1e-6)
			local whole = 15 + (hidden and 3 * 7 or text:GetStringWidth())
			if hidden then   -- a client that hides the width of what hangs on a hidden fill
				local width = text.GetStringWidth
				text.GetStringWidth = function(self) return Mock.Secret(width(self)) end
			end
			places.most = 20
			draw(greatest)
			near(from(), 20 - whole, 1e-6)
			places.most = nil
			-- another font: it may be wider, so it is placed again
			local said = heard()
			draw(greatest)
			local before = count(said, "hung")
			choose("font", "game")
			draw(greatest)
			near(from(), 14 - (15 + (hidden and 3 * 7 or text:GetStringWidth())) / 2, 1e-6)
			if hidden then eq(count(said, "hung"), before + 1) end
			choose("font", "kit")
			draw(greatest)
			-- another health asked and the first one again before the frame that fills: still the first one, in sight
			if hidden then
				marks:Draw(places, Mock.Secret(61), "two")
				falsy(its.above:IsShown())
				marks:Draw(places, greatest, "one")
				truthy(its.above:IsShown())
				settle()
				eq(Mock.Reveal(marks.gates[1].bar:GetValue()), 9096)
			end
		end
		deepEq(Mock.errors, {})
	end)

	it("say when the client would not hang a frame on a fill, and go on", function()
		local said = heard()
		local make = _G.CreateFrame
		_G.CreateFrame = function(kind, ...)
			local frame = make(kind, ...)
			if kind == "Frame" then
				local all = frame.SetAllPoints
				frame.SetAllPoints = function(self, ...)   -- as many arguments as it got: a nil given is not one left out (G12)
					local to = ...
					if to and to.GetObjectType and to:GetObjectType() == "Texture" then error("not on a fill", 2) end
					return all(self, ...)
				end
			end
			return frame
		end
		local one = put({ marks = true, max = Mock.Secret(9096) })
		settle()
		_G.CreateFrame = make
		eq(said[2][4], false)
		contains(said[2][5], "not on a fill")
		eq(one:GetHeight(), 33)
		deepEq(Mock.errors, {})
	end)

	it("of one bar that fails do not stop those of the others", function()
		local bad, good = put({ marks = true, max = Mock.Secret(9096) }), put({ marks = true, max = Mock.Secret(9096) })
		bad.kit.marks.gates = nil
		settle()
		eq(#seen(good), 45)
		eq(#Mock.errors, 1)
		Mock.ClearErrors()
	end)
end)
