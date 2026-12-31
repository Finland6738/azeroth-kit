-- For measure_points.py, not a test: what points, bubbles and the heatmap cost, made and with new data, beside a chart of columns. Each line of
-- the result is the reason of a skip: what, ms made, ms with new data, all the textures, lines and texts on the screen.
local RUNS, loads = 5, 0

-- A kit of its own each time, so that a chart is made and not taken back from those that were released.
local function load()
	loads = loads + 1
	local saved = {}
	local ns = { KitSettings = { name = "Example Addon", prefix = "ExampleMeasurePoints" .. loads, path = "Interface\\AddOns\\ExampleAddon\\",
		get = function(key) return saved[key] end, set = function(key, value) saved[key] = value end, watch = function() end, text = function() end } }
	Mock.LoadList("Kit.xml", "ExampleAddon", ns)
	Mock.LoadFamily("UI/Charts/Charts.xml", "ExampleAddon", ns)
	return ns
end

local function dots(count, each, turn)
	local out = {}
	for i = 1, count do
		local list = {}
		for j = 1, each do
			list[j] = { x = (j * 37 + i * 11 + turn * 5) % 101, y = (j * j * (7 + i) + turn * 13) % 997 + 3, size = (j * 29 + i) % 90 + 1 }
		end
		out[i] = { text = "Series " .. i, points = list }
	end
	return out
end

local function grid(rows, columns, turn)
	local out = {}
	for r = 1, rows do
		local list = {}
		for c = 1, columns do list[c] = { x = c, y = (r * 7 + c * 3 + turn * 5) % 41, text = ("%02d"):format(c - 1) } end
		out[r] = { text = "Row " .. r, points = list }
	end
	return out
end

local function series(count, points, turn)
	local out = {}
	for i = 1, count do
		local list = {}
		for j = 1, points do list[j] = { y = (j * j * (7 + i) + turn * 13) % 97 + 3, text = "Name " .. j } end
		out[i] = { text = "Series " .. i, points = list }
	end
	return out
end

local function ms(fn)
	collectgarbage()
	local start = clock()
	fn()
	return (clock() - start) * 1000
end

-- How many textures, lines and texts are seen in a frame and in what it holds.
local function seen(frame)
	local n = 0
	if not frame:IsShown() then return 0 end
	for _, region in ipairs({ frame:GetRegions() }) do
		if region:IsShown() then n = n + 1 end
	end
	for _, child in ipairs({ frame:GetChildren() }) do n = n + seen(child) end
	return n
end

local CASES = {
	{ "points", "ScatterPlot", { variant = "points" }, function(turn) return dots(4, 100, turn) end },
	{ "bubbles", "ScatterPlot", { variant = "bubbles" }, function(turn) return dots(2, 30, turn) end },
	{ "heatmap", "Heatmap", {}, function(turn) return grid(7, 24, turn) end },
	{ "columns", "BarChart", { variant = "columns" }, function(turn) return series(3, 8, turn) end },
}

describe("cost", function()
	for _, case in ipairs(CASES) do
		it(case[1], function()
			local made, again, all
			for turn = 1, RUNS do
				local ns = load()
				local options, other, chart = { series = case[4](turn), width = 360, height = 220 }, case[4](turn + 1), nil
				for key, value in pairs(case[3]) do options[key] = value end
				local first = ms(function()
					chart = ns.Kit.Widgets[case[2]](UIParent, options)
					chart:SetPoint("TOPLEFT")
				end)
				local second = ms(function() chart:Set("series", other) end)
				made, again = math.min(made or first, first), math.min(again or second, second)
				all = seen(chart)
				chart:Release()
			end
			skip(("%s %.1f %.1f %d"):format(case[1], made, again, all))
		end)
	end
end)
