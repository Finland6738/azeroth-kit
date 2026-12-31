-- The ground of the charts with axes (UI/Charts/ChartData, ChartTime, ChartScale, ChartGround), without any chart: the numbers, and the room.
local ns, Kit, Data, Scale, Time, Ground, prefixes = nil, nil, nil, nil, nil, nil, 0
local TEXTS = {}

local function load()
	prefixes = prefixes + 1
	local saved = {}
	ns = { KitSettings = { name = "Example Addon", prefix = "ExampleGround" .. prefixes, path = "Interface\\AddOns\\ExampleAddon\\",
		get = function(key) return saved[key] end, set = function(key, value) saved[key] = value end, watch = function() end,
		text = function(key) return TEXTS[key] end } }
	Mock.LoadList("Kit.xml", "ExampleAddon", ns)
	Mock.LoadFamily("UI/Charts/Charts.xml", "ExampleAddon", ns)
	Kit = ns.Kit
	Data, Scale, Time, Ground = Kit.ChartData, Kit.ChartScale, Kit.ChartTime, Kit.ChartGround
end

local function words(ticks)
	local out = {}
	for i, tick in ipairs(ticks) do out[i] = tick.text end
	return out
end

local function places(ticks)
	local out = {}
	for i, tick in ipairs(ticks) do out[i] = tick.x end
	return out
end

-- The scale of the values of one series, on 200 points, a word each 14.
local function values(points, options, length)
	local series = Data.Series({ { points = points } }, "Example")
	local range = Data.Range(series)
	return range and Scale.Values(options or {}, range, length or 200, 14), range
end

-- What must be true of any scale: its ends are apart, its words are few, in order, on it and apart, and every value has a place that is a number.
local function sound(scale, points, length)
	length = length or 200
	truthy(scale.low < scale.high, "the ends are apart: " .. scale.low .. " " .. scale.high .. " of " .. tostring(points and points[1]))
	truthy(#scale.ticks >= 1 and #scale.ticks <= math.max(length / 14, 4) + 2, #scale.ticks .. " words from " .. scale.low .. " to " .. scale.high)
	local place, last = scale.Over(length), nil
	for _, tick in ipairs(scale.ticks) do
		local at = place(tick.x)
		truthy(at >= 0 and at <= length, "a word is on it")
		truthy(last == nil or at > last, "the words are in order: " .. tick.x .. " at " .. at .. " after " .. tostring(last) .. ", from " .. scale.low .. " to " .. scale.high)
		last = at
	end
	for _, value in ipairs(points or {}) do
		local at = place(value)
		truthy(at == at and at >= 0 and at <= length, "a value has a place")
	end
	return scale
end

describe("the data of a chart", function()
	before_boot(function() load() end)

	it("puts the points in the order of x, a column for each x, and the colours by place", function()
		local series, columns = Data.Series({ { text = "A", points = { { x = 3, y = 1, text = "three" }, { x = 1, y = 2 } } },
			{ text = "B", token = "danger", points = { 5, false, 7 } }, { points = { 1 }, token = "no such colour" } }, "Example")
		eq(#series, 3)
		deepEq({ series[1].token, series[2].token, series[3].token }, { "series-1", "danger", "series-3" })
		eq(series[1].points[1].x, 1)
		deepEq(places(columns), { 1, 2, 3 })
		eq(columns[3].text, "three")
		deepEq({ columns[3].values[1], columns[3].values[2] }, { 1, 7 })
		isNil(columns[2].values[2], "false is a hole")
	end)

	it("makes a hole of what is hidden or is no number, and never compares it", function()
		local secret = Mock.Secret(900)
		local series, columns = Data.Series({ { text = Mock.Secret("name"), points = { 1, secret, 0 / 0, math.huge, -math.huge, "7", { y = secret },
			{ x = secret, y = 3 }, 4 } } }, "Example")
		eq(#columns, 8, "one with a hidden x has no column")
		local range = Data.Range(series)
		deepEq({ range.least, range.most, range.above }, { 1, 4, 1 })
		isNil(Data.Range(Data.Series({ { points = { secret, false } } }, "Example")))
		isNil(Data.Range(Data.Series({}, "Example")))
		isNil(Data.Range((Data.Series(nil, "Example"))))
		isNil(Data.Range((Data.Series({ { points = secret } }, "Example"))))
		deepEq(Mock.errors, {})
	end)

	it("a goal widens the range, and alone it is no data", function()
		local goals = Data.Goals({ { value = 50 }, { value = Mock.Secret(900) }, { value = "9" }, { text = "none" } }, "Example")
		eq(#goals, 1)
		local range = Data.Range(Data.Series({ { points = { 10 } } }, "Example"), goals)
		deepEq({ range.least, range.most }, { 10, 50 })
		isNil(Data.Range({}, goals))
	end)

	it("says to the developer what is not a table", function()
		raises(function() Data.Series({ 5 }, "Example") end, "Example: the series 1 is not a table")
		raises(function() Data.Goals({ 5 }, "Example") end, "Example: the line 1 is not a table")
	end)
end)

describe("the scale of the values", function()
	before_boot(function() load() end)

	it("is sound with one value, equal, negative, huge and tiny ones, on every kind and every length", function()
		for _, points in ipairs({ { 7 }, { 0 }, { -7 }, { 5, 5, 5 }, { -30, -10 }, { -30, 20 }, { 1e300, -1e300 }, { 1.7e308, -1.7e308 }, { 1.7e308 },
			{ 1e-300 }, { 1e-12, 3e-12 }, { 4.9e-324 }, { 1e15, 1e15 + 1 }, { 0.1, 0.2, 0.3 }, { 0, 1e-9, 1e9 } }) do
			for _, kind in ipairs({ "plain", "log", "names" }) do
				for _, length in ipairs({ 200, 30, 1 }) do
					for _, options in ipairs({ {}, { min = 5 }, { max = 5 }, { min = 5, max = 5 }, { min = 9, max = 2 }, { atLeast = -3, atMost = 3 },
						{ step = 1 }, { step = 1e-300 }, { step = 1e300 } }) do
						options.scale = kind ~= "plain" and kind or nil
						sound(values(points, options, length), points, length)
					end
				end
			end
		end
	end)

	it("goes from zero to a round step, both ways", function()
		deepEq(words(values({ 10, 40, 25, 100 }).ticks), { "0", "50", "100" })
		deepEq(words(values({ -30, 20 }).ticks), { "-40", "-20", "0", "20" })
		deepEq(words(values({ -30, -10 }).ticks), { "-30", "-20", "-10", "0" })
		deepEq(words(values({ 0.1, 0.35 }).ticks), { "0", "0.1", "0.2", "0.3", "0.4" })
	end)

	it("`atLeast` and `atMost` are ends it has at the least: a value beyond widens them, `min` and `max` win", function()
		local week = { 620, 710, 910 }
		local scale = values(week, { atLeast = 400, atMost = 1200 })
		deepEq({ scale.low, scale.high }, { 400, 1200 })
		scale = values(week, { atLeast = 700, atMost = 800 })
		truthy(scale.low <= 620 and scale.high >= 910, "every value is on it")
		truthy(scale.low > 0, "and it does not go back to zero")
		scale = values(week, { atMost = 2000 })
		deepEq({ scale.low, scale.high }, { 0, 2000 })
		scale = values(week, { atLeast = 400, min = 600, atMost = 1200, max = 900 })
		deepEq({ scale.low, scale.high }, { 600, 900 })
		eq(scale.Over(100)(910), 100, "what is out is on the edge")
		scale = values(week, { atLeast = Mock.Secret(1), atMost = 0 / 0 })
		eq(scale.low, 0)
	end)

	it("`step` is what lies between two words, or 2, 5, 10 times it where its lines have no room", function()
		deepEq(words(values({ 250 }, { step = 100 }).ticks), { "0", "100", "200", "300" })
		deepEq(words(values({ 250 }, { step = 70 }).ticks), { "0", "70", "140", "210", "280" })
		local scale = values({ 250 }, { step = 1 })
		truthy(#scale.ticks <= 200 / 14 + 1, #scale.ticks)
		local step = scale.ticks[2].x - scale.ticks[1].x
		eq(step % 1, 0)
		eq(step, 20)
		eq((values({ 250 }, { step = 7 }).ticks[2].x) % 7, 0, "still a multiple of what was asked")
		deepEq(words(values({ 7 }, { step = 1000, min = 5, max = 9 }).ticks), { "5", "9" }, "the ends, when none of its lines is between them")
		deepEq(words(values({ 7 }, { step = 1000 }).ticks), { "0", "1000" })
		eq(#values({ 250 }, { step = 0 }).ticks, #values({ 250 }).ticks, "zero is no step")
	end)

	it("`log` writes powers of ten, and 2 and 5 times them when they are few", function()
		deepEq(words(values({ 320, 1800, 450000 }, { scale = "log" }).ticks), { "100", "1000", "10000", "100000", "1000000" })
		deepEq(words(values({ 3, 80 }, { scale = "log" }).ticks), { "1", "2", "5", "10", "20", "50", "100" })
		deepEq(words(values({ 5 }, { scale = "log" }).ticks), { "1", "2", "5", "10" })
		local place = values({ 1, 10000 }, { scale = "log" }).Over(100)
		near(place(1), 0, 1e-6)
		near(place(100), 50, 1e-6)
		near(place(10000), 100, 1e-6)
		deepEq(words(values({ 7 }, { scale = "log", min = 6, max = 9 }).ticks), { "6", "9" }, "held between two powers")
		local many = values({ 1e-200, 1e200 }, { scale = "log" })
		truthy(#many.ticks <= 15 and #many.ticks >= 5, #many.ticks)
	end)

	it("`log` puts zero and less on the lower edge, and never begins from them", function()
		local scale = values({ 0, -50, 300, 9000 }, { scale = "log" })
		near(scale.low, 100, 1e-6)
		eq(scale.Over(100)(0), 0)
		eq(scale.Over(100)(-50), 0)
		truthy(scale.Over(100)(300) > 0)
		sound(values({ 0, -5 }, { scale = "log" }), { 0, -5 })
		scale = values({ 300, 9000 }, { scale = "log", min = 0, atLeast = -4 })
		near(scale.low, 100, 1e-6, "an end of zero is no end")
	end)

	it("`names` writes whole numbers by their name, from the least to the greatest, and no line for one without", function()
		local ranks = { "Bronze", "Silver", "Gold", "Diamond" }
		local options = { scale = "names", format = function(value) return ranks[value] end }
		deepEq(words(values({ 1, 2, 4 }, options).ticks), { "Bronze", "Silver", "Gold", "Diamond" })
		deepEq(words(values({ 2, 3 }, options).ticks), { "Silver", "Gold" }, "no zero under it")
		local one = values({ 3 }, options)
		eq(one.Over(100)(3), 50, "one alone is in the middle")
		deepEq(words(one.ticks), { "Silver", "Gold", "Diamond" })
		deepEq(words(values({ 4 }, options).ticks), { "Gold", "Diamond" }, "there is no fifth")
		deepEq(words(values({ 2, 3 }, { scale = "names", format = options.format, atLeast = 1, atMost = 4 }).ticks), ranks)
		local hidden = values({ 1, 2 }, { scale = "names", format = function() return Mock.Secret("name") end })
		eq(#hidden.ticks, 2)
		deepEq(Mock.errors, {})
	end)

	it("the goals: their words, and none where it has no place", function()
		local function goals(options, ...)
			options.lines = { ... }
			local out = {}
			for i, goal in ipairs(Scale.Goals(options, "Example")) do out[i] = goal.name .. "/" .. goal.said end
			return out
		end
		deepEq(goals({}, { value = 750, text = "Goal" }, { value = 5 }), { "Goal/Goal: 750", "5/5" })
		deepEq(goals({ min = 0, max = 100 }, { value = 100 }, { value = 101 }, { value = -1 }), { "100/100" })
		deepEq(goals({ scale = "log" }, { value = 0 }, { value = -5 }, { value = 7 }), { "7/7" })
		local hidden = Scale.Goals({ lines = { { value = 7, text = Mock.Secret("name") } } }, "Example")
		truthy(issecretvalue(hidden[1].name) and issecretvalue(hidden[1].said))
	end)
end)

-- A made-up zone: an hour before UTC in winter, two from the moment `on` to the moment `off`. `early`: for an hour that is not there, the client
-- answers one before it.
local function zone(on, off, winter, early)
	local utcDate, utcTime = date, time
	local function ahead(at) return at >= on and at < off and winter + 3600 or winter end
	_G.date = function(pattern, at) return utcDate(pattern, at + ahead(at)) end
	_G.time = function(parts)
		local at = utcTime(parts)
		local summer = at - winter - 3600
		if summer >= on and summer < off or early and summer < on and at - winter >= on then return summer end
		return at - winter
	end
end

describe("the scale of the time", function()
	before_boot(function() TEXTS = {} load() end)

	local function at(year, month, day, hour, min, sec)
		return time({ year = year, month = month, day = day, hour = hour or 0, min = min or 0, sec = sec or 0 })
	end

	it("writes round moments: hours, days, months and years, as many as have room", function()
		local ticks = Time.Ticks(at(2026, 12, 1, 9, 10), at(2026, 12, 1, 12, 40), 5)
		deepEq(words(ticks), { "10:00", "11:00", "12:00" })
		deepEq(words((Time.Ticks(at(2026, 12, 1, 18), at(2026, 12, 2, 13), 4))), { "18:00", "12-02", "06:00", "12:00" })
		deepEq(words((Time.Ticks(at(2026, 12, 30), at(2027, 1, 2), 4))), { "12-30", "12-31", "01-01", "01-02" })
		deepEq(words((Time.Ticks(at(2026, 11, 20), at(2027, 2, 10), 4))), { "2026-12", "2027-01", "2027-02" })
		deepEq(words((Time.Ticks(at(2001, 3, 1), at(2026, 3, 1), 6))), { "2005", "2010", "2015", "2020", "2025" })
		deepEq(words((Time.Ticks(at(2026, 12, 1, 9, 0, 58), at(2026, 12, 1, 9, 1, 14), 4))), { "09:01:00", "09:01:05", "09:01:10" })
		for _, span in ipairs({ 1, 59, 3601, 86400 * 3, 86400 * 45, 86400 * 400, 86400 * 9000 }) do
			for most = 1, 9 do
				local first = at(2026, 1, 31, 23, 59, 59)
				local some = Time.Ticks(first, first + span, most)
				truthy(#some <= most + 1, span .. " in " .. most)
				for _, tick in ipairs(some) do truthy(tick.x >= first and tick.x <= first + span) end
			end
		end
	end)

	it("takes the words of the addon, and says a whole moment", function()
		TEXTS = { KIT_TIME_DAY = "%d/%m", KIT_TIME_HOUR = "%H.%M", KIT_TIME_MONTH = "%m/%Y" }
		local ticks, say = Time.Ticks(at(2026, 12, 1, 18), at(2026, 12, 2, 13), 4)
		deepEq(words(ticks), { "18.00", "02/12", "06.00", "12.00" })
		eq(say(at(2026, 12, 1, 19, 7)), "01/12 19.07")
		ticks, say = Time.Ticks(at(2026, 11, 20), at(2027, 2, 10), 4)
		deepEq(words(ticks), { "12/2026", "01/2027", "02/2027" })
		eq(say(at(2026, 12, 25)), "25/12")
	end)

	it("one moment alone, and numbers that are no moment", function()
		deepEq(words((Time.Ticks(at(2026, 12, 1), at(2026, 12, 1), 4))), { "12-01" })
		for _, span in ipairs({ { -5, 100 }, { 0, 1e12 }, { 1e300, 1.1e300 } }) do
			local ticks, say = Time.Ticks(span[1], span[2], 4)
			eq(#ticks, 0)
			isNil(say(span[1]))
		end
		deepEq(Mock.errors, {})
	end)

	it("every day is at its midnight over a change of the hour, both ways, and the points keep their seconds", function()
		zone(at(2026, 3, 29, 1), at(2026, 10, 25, 1), 3600)
		for _, span in ipairs({ { 3, 27 }, { 10, 23 } }) do
			local month, first = span[1], span[2]
			local from, to = at(2026, month, first), at(2026, month, first + 4)
			eq((to - from) / 3600, month == 3 and 95 or 97, "four days, an hour less or more")
			local ticks = Time.Ticks(from, to, 5)
			eq(#ticks, 5)
			for i, tick in ipairs(ticks) do
				eq(date("%H:%M", tick.x), "00:00")
				eq(tick.text, ("%02d-%02d"):format(month, first + i - 1))
			end
		end
		-- the hours are 6, 12 and 18 again on the day of the change
		deepEq(words((Time.Ticks(at(2026, 3, 28, 18), at(2026, 3, 29, 18), 5))), { "18:00", "03-29", "06:00", "12:00", "18:00" })
		deepEq(words((Time.Ticks(at(2026, 10, 24, 18), at(2026, 10, 25, 18), 5))), { "18:00", "10-25", "06:00", "12:00", "18:00" })
		local scale = Scale.Time({ { x = at(2026, 3, 28) }, { x = at(2026, 3, 29) }, { x = at(2026, 3, 30) } }, 470, 64)
		near(scale.Over(470)(at(2026, 3, 29)), 240, 1e-6, "the day of 23 hours is narrower")
	end)

	it("a day that has no midnight begins at its first hour, whatever the client answers for the missing one", function()
		local real = { date, time }
		for _, early in ipairs({ false, true }) do
			_G.date, _G.time = real[1], real[2]
			zone(at(2026, 9, 6, 4), at(2027, 4, 4, 3), -4 * 3600, early)   -- at midnight it is one o'clock
			local ticks = Time.Ticks(at(2026, 9, 4), at(2026, 9, 9), 6)
			deepEq(words(ticks), { "09-04", "09-05", "09-06", "09-07", "09-08", "09-09" })
			eq(date("%d %H:%M", ticks[3].x), "06 01:00")
			eq(date("%d %H:%M", ticks[4].x), "07 00:00")
		end
	end)
end)

-- What a chart is to its ground: a frame with its options.
local function owner(options)
	local frame = CreateFrame("Frame", nil, UIParent)
	frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 10, -10)
	frame.kit = { options = options or {} }
	return frame, Ground.New(frame)
end

local function shownOf(pool)
	local out = {}
	for _, one in ipairs(pool) do
		if one:IsShown() then out[#out + 1] = one end
	end
	return out
end

local function texts(pool)
	local out = {}
	for _, one in ipairs(shownOf(pool)) do out[#out + 1] = one:GetText() end
	return out
end

local function painted(region, token)
	local have = Mock.Look(region).vertexColor
	local r, g, b = Kit.Theme.Colour(token)
	near(have[1], r, 1e-6, token)
	near(have[2], g, 1e-6, token)
	near(have[3], b, 1e-6, token)
end

-- Lays a ground with the values on one side: "left", as lines and columns, or "bottom", as bars that lie.
local function lay(ground, points, side, more)
	local options = ground.owner.kit.options
	local series = Data.Series({ { points = points } }, "Example")
	local goals = Scale.Goals(options, "Example")
	local range = Data.Range(series, goals)
	local width, height = ground:Room()
	local spec = { width = width, height = height, goals = goals }
	for key, value in pairs(more or {}) do spec[key] = value end
	local across = side == "bottom"
	spec[side] = { name = across and options.xText or options.yText, grid = true, goals = true, words = true, short = options.scale == "names",
		make = function(length, apart) return Scale.Values(options, range, length, apart) end }
	-- the other one: a place for each value, as columns have
	local places = {}
	for i in ipairs(points) do places[i] = { x = i, text = "place " .. i } end
	spec[across and "left" or "bottom"] = { name = across and options.yText or options.xText, words = true, short = true,
		make = function() return { ticks = places, Over = function(length) return function(i) return (i - 0.5) / #points * length end end } end }
	local g = ground:Lay(spec)
	ground:Names(spec.ends or {})
	return g
end

-- The edges of a region from those of the owner: left, right, top, bottom, all measured from the upper left corner.
local function box(frame, region)
	return region:GetLeft() - frame:GetLeft(), region:GetRight() - frame:GetLeft(), frame:GetTop() - region:GetTop(), frame:GetTop() - region:GetBottom()
end

describe("the ground of a chart", function()
	before_boot(function() TEXTS = {} load() end)

	it("puts the values at the left with level lines, for lines and columns", function()
		local frame, ground = owner({ width = 400, height = 200 })
		local g = lay(ground, { 10, 40, 100 }, "left")
		eq(ground.geometry, g)
		deepEq(texts(ground.leftWords), { "0", "50", "100" })
		deepEq(texts(ground.bottomWords), { "place 3", "place 2", "place 1" })
		eq(#shownOf(ground.grid), 3)
		near(ground.grid[1]:GetWidth(), g.wide, 0.01)
		eq(g.y(0), 0)
		near(g.y(100), g.tall, 0.01)
		near(g.x(1), g.wide / 6, 0.01)
		painted(ground.grid[1], "border")
		eq(frame:GetWidth(), 400)
	end)

	it("puts the values at the bottom with upright lines, for bars that lie", function()
		local _, ground = owner({ width = 400, height = 200, lines = { { value = 60, text = "Goal" } } })
		local g = lay(ground, { 10, 40, 100 }, "bottom")
		deepEq(texts(ground.leftWords), { "place 1", "place 2", "place 3" })
		deepEq(texts(ground.bottomWords), { "100", "50", "0" })
		eq(#shownOf(ground.grid), 3)
		near(ground.grid[1]:GetHeight(), g.tall, 0.01)
		near(ground.grid[2]:GetLeft() - ground.plot:GetLeft(), g.x(50), 1)
		-- the goal goes up, and its name is over its end, inside the chart
		local dashes = shownOf(ground.dashes)
		near(dashes[1]:GetHeight(), 6, 0.01)
		near(dashes[#dashes]:GetLeft() - dashes[1]:GetLeft(), 0, 0.01)
		deepEq(texts(ground.names), { "Goal" })
		local left, right, top, bottom = box(ground.owner, ground.names[1])
		truthy(top >= -0.01 and left >= 0 and right <= 400)
		truthy(bottom <= select(3, box(ground.owner, ground.plot)), "over the plot")
	end)

	it("the goals are dashed lines across the plot, in the second colour of the texts, with their names among the others", function()
		local _, ground = owner({ width = 400, height = 200, lines = { { value = 50, text = "Goal" }, { value = 90 } } })
		local g = lay(ground, { 10, 100 }, "left", { names = { { text = "You", token = "series-1" } }, ends = { { y = 1, text = "You", token = "series-1" } } })
		deepEq(texts(ground.names), { "90", "Goal", "You" }, "the highest first")
		local dashes, long = shownOf(ground.dashes), 0
		for _, dash in ipairs(dashes) do
			long = math.max(long, dash:GetRight() - ground.plot:GetLeft())
			painted(dash, "text-2")
		end
		truthy(long <= g.wide + 0.01, "never out of the plot")
		eq(#dashes, 2 * math.ceil(g.wide / 10))
		ground.owner.kit.options.lines = nil
		lay(ground, { 10, 100 }, "left")
		eq(#shownOf(ground.dashes), 0)
		eq(#shownOf(ground.names), 0)
	end)

	it("the names at the right never lie on each other, and stay beside the plot", function()
		local _, ground = owner({ width = 400, height = 200 })
		local ends = {}
		for i = 1, 5 do ends[i] = { y = 0, text = "N" .. i, token = "series-" .. i } end
		local g = lay(ground, { 10, 100 }, "left", { names = ends, ends = ends })
		local before
		for i, label in ipairs(shownOf(ground.names)) do
			local _, right, top, bottom = box(ground.owner, label)
			truthy(right <= 400)
			truthy(before == nil or top >= before - 0.01, "one under the other " .. i)
			before = bottom
		end
		truthy(g.wide < 400)
	end)

	it("the title, its second line and the names of the axes take room from the plot, and lie on nothing", function()
		local _, bare = owner({ width = 400, height = 240 })
		local plain = lay(bare, { 10, 100 }, "left")
		local frame, ground = owner({ width = 400, height = 240, text = "Damage", note = "This week", xText = "Day", yText = "Each second" })
		local g = lay(ground, { 10, 100 }, "left", { room = { bottom = 30 } })
		truthy(g.tall < plain.tall - 30 and g.wide < plain.wide)
		deepEq(texts(ground.titles), { "Damage", "This week" })
		local plotLeft, _, plotTop, plotBottom = box(frame, ground.plot)
		local _, _, top1, bottom1 = box(frame, ground.titles[1])
		local left2, _, top2, bottom2 = box(frame, ground.titles[2])
		near(left2, plotLeft, 0.01, "in line with the plot")
		truthy(top1 >= 0 and bottom1 <= top2 and bottom2 <= plotTop)
		local _, _, xTop, xBottom = box(frame, ground.bottomName[1])
		local _, _, _, wordsBottom = box(frame, ground.bottomWords[1])
		truthy(xTop >= wordsBottom - 0.01 and wordsBottom > plotBottom)
		truthy(xBottom <= 240 - 30 + 0.01, "the room the chart asked is free")
		-- the name at the left is turned: across it is as high as its letters
		local side = ground.leftName[1]
		near(Mock.Look(side).rotation, math.pi / 2, 1e-6)
		local middle = (side:GetLeft() + side:GetRight()) / 2 - frame:GetLeft()
		local _, size = side:GetFont()
		near(middle, size / 2, 0.01)
		truthy(size <= select(1, box(frame, ground.leftWords[2])) + 0.01, "beside the words, not on them")
		truthy(side:GetWidth() <= g.tall + 0.01)
		ground.owner.kit.options = { width = 400, height = 240 }
		eq(lay(ground, { 10, 100 }, "left").tall, plain.tall)
		eq(#shownOf(ground.titles) + #shownOf(ground.leftName) + #shownOf(ground.bottomName), 0)
	end)

	it("words that do not fit: a number is never cut, a name is cut at a third, at the bottom some are left out", function()
		local long = ("a very long name "):rep(8)
		local _, ground = owner({ width = 300, height = 200, scale = "names", format = function() return long end, yText = long, text = long })
		local g = lay(ground, { 1, 2 }, "left")
		truthy(g.wide >= 150, g.wide)
		near(ground.leftWords[1]:GetWidth(), 100, 0.01)
		truthy(ground.titles[1]:GetWidth() <= 300)
		truthy(ground.leftName[1]:GetWidth() <= g.tall + 0.01)
		_, ground = owner({ width = 300, height = 200, format = function(value) return ("%.0f"):format(value) .. " points of damage each second" end })
		lay(ground, { 1, 2 }, "left")
		falsy(ground.leftWords[2]:IsTruncated())
		local many = {}
		for i = 1, 40 do many[i] = i end
		_, ground = owner({ width = 300, height = 200 })
		lay(ground, many, "left")
		local said = texts(ground.bottomWords)
		eq(said[1], "place 40", "the last is always there")
		truthy(#said <= 5, #said)
		local after
		for _, label in ipairs(shownOf(ground.bottomWords)) do
			local left, right = box(ground.owner, label)
			truthy(after == nil or right <= after, "none on another")
			after = left
		end
	end)

	it("keeps the words the game hides, without measuring them", function()
		local secret = Mock.Secret("hidden")
		local _, ground = owner({ width = 400, height = 200, text = secret, note = secret, xText = secret, yText = secret,
			format = function() return secret end, lines = { { value = 5, text = secret } } })
		lay(ground, { 10, 100 }, "left", { names = { { text = secret, token = "series-1" } }, ends = { { y = 4, text = secret, token = "series-1" } } })
		truthy(issecretvalue(ground.titles[1]:GetText()) and issecretvalue(ground.leftName[1]:GetText()))
		lay(ground, { 10, 100 }, "bottom")
		deepEq(Mock.errors, {})
	end)

	it("says what there is when there is nothing, keeps the title, and is cleared whole", function()
		local _, ground = owner({ width = 400, height = 200, text = "Damage", yText = "Each second" })
		lay(ground, { 10, 100 }, "left")
		ground:Empty("Nothing yet", 400)
		falsy(ground.plot:IsShown())
		eq(ground.empty:GetText(), "Nothing yet")
		deepEq(texts(ground.titles), { "Damage" })
		eq(#shownOf(ground.leftWords) + #shownOf(ground.bottomWords) + #shownOf(ground.leftName) + #shownOf(ground.names), 0)
		isNil(ground.geometry)
		lay(ground, { 10, 100 }, "left")
		falsy(ground.empty:IsShown())
		ground:Clear()
		eq(#shownOf(ground.titles) + #shownOf(ground.grid), 0)
		local _, new = owner()
		new:Clear()
		new:Empty(nil, 100)
		falsy(new.empty:IsShown())
	end)

	it("follows its size, its options and the theme, with the pieces it has", function()
		local frame, ground = owner({})
		local width, height = ground:Room()
		deepEq({ width, height }, { 360, 200 }, "the usual size")
		local g = lay(ground, { 10, 100 }, "left")
		falsy(ground:Resized())
		frame:SetPoint("BOTTOMRIGHT", UIParent, "TOPLEFT", 610, -410)
		truthy(ground:Resized())
		width, height = ground:Room()
		near(width, 600, 0.01)
		near(height, 400, 0.01)
		falsy(ground:Resized())
		local wider = lay(ground, { 10, 100 }, "left")
		truthy(wider.wide > g.wide + 200 and wider.tall > g.tall + 150)
		local made = #ground.grid + #ground.leftWords + #ground.bottomWords
		for _, theme in ipairs({ "aurora", "comet", "nebula" }) do
			Kit.Settings.Set("theme", theme)
			lay(ground, { 10, 100 }, "left")
			painted(ground.grid[1], "border")
		end
		eq(#ground.grid + #ground.leftWords + #ground.bottomWords, made, "nothing new is made")
		-- a chart with no room at all still gives numbers
		frame.kit.options = { width = 1, height = 1, text = "Damage", xText = "Day", yText = "Each second" }
		local none = lay(ground, { 10, 100 }, "left")
		truthy(none.wide >= 1 and none.tall >= 1)
		deepEq(Mock.errors, {})
	end)

	it("gives each chart its own options beside those of all, and changes none", function()
		local mine = Ground.Options({ series = { kind = "list" }, width = { kind = "number", least = 100 } })
		eq(mine.series.kind, "list")
		eq(mine.width.least, 100)
		local all = Ground.Options()
		isNil(all.series)
		eq(all.width.least, 0)
	end)
end)
