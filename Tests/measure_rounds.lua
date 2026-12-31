-- For measure_rounds.py, not a test: what the round charts cost, made and with new data, beside a chart of columns. Each line of the result is
-- the reason of a skip: what, ms made, ms with new data, pieces of a picture, lines, all the textures, lines and texts on the screen.
local RUNS, loads = 5, 0

-- A kit of its own each time, so that a chart is made and not taken back from those that were released.
local function load()
	loads = loads + 1
	local saved = {}
	local ns = { KitSettings = { name = "Example Addon", prefix = "ExampleMeasureRounds" .. loads, path = "Interface\\AddOns\\ExampleAddon\\",
		get = function(key) return saved[key] end, set = function(key, value) saved[key] = value end, watch = function() end, text = function() end } }
	Mock.LoadList("Kit.xml", "ExampleAddon", ns)
	Mock.LoadFamily("UI/Charts/Charts.xml", "ExampleAddon", ns)
	return ns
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
	local n, lines = 0, 0
	if not frame:IsShown() then return 0, 0 end
	for _, region in ipairs({ frame:GetRegions() }) do
		if region:IsShown() then
			n = n + 1
			if region:GetObjectType() == "Line" then lines = lines + 1 end
		end
	end
	for _, child in ipairs({ frame:GetChildren() }) do
		local more, others = seen(child)
		n, lines = n + more, lines + others
	end
	return n, lines
end

local CASES = {
	{ "ring", "DonutChart", { variant = "ring" }, 1, 6 },
	{ "rings", "DonutChart", { variant = "rings" }, 3, 6 },
	{ "radar", "RadarChart", { variant = "radar" }, 3, 8 },
	{ "polar", "RadarChart", { variant = "polar" }, 1, 6 },
	{ "columns", "BarChart", { variant = "columns" }, 3, 8 },
}

describe("cost", function()
	for _, case in ipairs(CASES) do
		it(case[1], function()
			local made, again, pieces, lines, all
			for turn = 1, RUNS do
				local ns = load()
				local options, other, chart = { series = series(case[4], case[5], turn), width = 360, height = 220 }, series(case[4], case[5], turn + 1), nil
				for key, value in pairs(case[3]) do options[key] = value end
				local first = ms(function()
					chart = ns.Kit.Widgets[case[2]](UIParent, options)
					chart:SetPoint("TOPLEFT")
				end)
				local second = ms(function() chart:Set("series", other) end)
				made, again = math.min(made or first, first), math.min(again or second, second)
				pieces = chart.kit.slices and chart.kit.slices.used or 0
				all, lines = seen(chart)
				chart:Release()
			end
			skip(("%s %.1f %.1f %d %d %d"):format(case[1], made, again, pieces, lines, all))
		end)
	end
end)
