-- For measure_lines.py, not a test: what six curves of many points cost beside six straight lines. Each line of the result is the reason of a
-- skip: points, way, ms made, ms with new data, lines drawn.
local RUNS, loads = 5, 0

-- A kit of its own each time, so that a chart is made and not taken back from those that were released.
local function load()
	loads = loads + 1
	local saved = {}
	local ns = { KitSettings = { name = "Example Addon", prefix = "ExampleMeasureLines" .. loads, path = "Interface\\AddOns\\ExampleAddon\\",
		get = function(key) return saved[key] end, set = function(key, value) saved[key] = value end, watch = function() end, text = function() end } }
	Mock.LoadList("Kit.xml", "ExampleAddon", ns)
	Mock.LoadFamily("UI/Charts/Charts.xml", "ExampleAddon", ns)
	return ns
end

-- Six series that go up and down, the same at each run.
local function series(count, turn)
	local out = {}
	for i = 1, 6 do
		local points = {}
		for j = 1, count do points[j] = (j * (7 + i) + turn * 13) % 97 end
		out[i] = { text = "Series " .. i, points = points }
	end
	return out
end

local function ms(fn)
	collectgarbage()
	local start = clock()
	fn()
	return (clock() - start) * 1000
end

describe("cost", function()
	for _, points in ipairs({ 400, 40 }) do
		for _, curve in ipairs({ "straight", "smooth" }) do
			it(points .. " " .. curve, function()
				local made, again, lines
				for turn = 1, RUNS do
					local ns = load()
					local data, other, chart = series(points, turn), series(points, turn + 1), nil
					local first = ms(function()
						chart = ns.Kit.Widgets.LineChart(UIParent, { series = data, curve = curve, width = 600, height = 220 })
						chart:SetPoint("TOPLEFT")
					end)
					local second = ms(function() chart:Set("series", other) end)
					made, again = math.min(made or first, first), math.min(again or second, second)
					lines = 0
					for _, line in ipairs(chart.kit.lines) do
						if line:IsShown() then lines = lines + 1 end
					end
					chart:Release()
				end
				skip(("%d %s %.1f %.1f %d"):format(points, curve, made, again, lines))
			end)
		end
	end
end)
