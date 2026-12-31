-- For measure_areas.py, not a test: what six areas of many points cost beside the same six lines. Each line of the result is the reason of a
-- skip: points, what, ms made, ms with new data, lines drawn, pieces of area drawn.
local RUNS, loads = 3, 0

-- A kit of its own each time, so that a chart is made and not taken back from those that were released.
local function load()
	loads = loads + 1
	local saved = {}
	local ns = { KitSettings = { name = "Example Addon", prefix = "ExampleMeasureAreas" .. loads, path = "Interface\\AddOns\\ExampleAddon\\",
		get = function(key) return saved[key] end, set = function(key, value) saved[key] = value end, watch = function() end, text = function() end } }
	Mock.LoadList("Kit.xml", "ExampleAddon", ns)
	Mock.LoadFamily("UI/Charts/Charts.xml", "ExampleAddon", ns)
	return ns
end

-- Six series that go up and down with no order, or pieces that go on straight would be one: the same at each run and in each way.
local function series(count, turn, what)
	local out = {}
	for i = 1, 6 do
		local points = {}
		for j = 1, count do points[j] = (j * j * (7 + i) + turn * 13) % 97 end
		out[i] = { text = "Series " .. i, points = points, area = what == "area" and "zero" or nil, fade = what == "fade" or nil }
	end
	return out
end

local function ms(fn)
	collectgarbage()
	local start = clock()
	fn()
	return (clock() - start) * 1000
end

local function count(pool)
	local n = 0
	for _, one in ipairs(pool or {}) do
		if one:IsShown() then n = n + 1 end
	end
	return n
end

describe("cost", function()
	for _, points in ipairs({ 400, 40 }) do
		for _, what in ipairs({ "lines", "area", "fade", "stacked" }) do
			it(points .. " " .. what, function()
				local made, again, lines, pieces
				for turn = 1, RUNS do
					local ns = load()
					local data, other, chart = series(points, turn, what), series(points, turn + 1, what), nil
					local first = ms(function()
						chart = ns.Kit.Widgets.LineChart(UIParent, { series = data, stacked = what == "stacked", width = 600, height = 220 })
						chart:SetPoint("TOPLEFT")
					end)
					local second = ms(function() chart:Set("series", other) end)
					made, again = math.min(made or first, first), math.min(again or second, second)
					local fill = chart.kit.drawer.fill or {}
					lines, pieces = count(chart.kit.lines), count(fill.plain) + count(fill.fading)
					chart:Release()
				end
				skip(("%d %s %.1f %.1f %d %d"):format(points, what, made, again, lines, pieces))
			end)
		end
	end
end)
