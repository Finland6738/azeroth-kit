-- For measure_families.py, not a test: the memory of the lists of charts and of tables, loaded and with nothing made. Each line of the result is
-- the reason of a skip: what, KB of the core, KB of what the lists need, KB of the lists. The program runs one case in each Lua state, because a
-- text that is there already costs nothing.
local function memory()
	collectgarbage()
	collectgarbage()
	return collectgarbage("count")
end

local CASES = {
	{ "line", { "Base/Base", "Feedback/Progress" }, { "Charts/LineChart" } },
	{ "charts", { "Base/Base", "Feedback/Progress" }, { "Charts/LineChart", "Charts/Charts" } },
	{ "data", { "Inputs/Inputs" }, { "Data/Data" } },
	{ "second", { "Inputs/Inputs" }, { "Feedback/Progress", "Charts/LineChart", "Charts/Charts", "Data/Data" } },
}

describe("cost", function()
	for _, case in ipairs(CASES) do
		it(case[1], function()
			local saved = {}
			local ns = { KitSettings = { name = "Example Addon", prefix = "ExampleMeasureFamilies", path = "Interface\\AddOns\\ExampleAddon\\",
				get = function(key) return saved[key] end, set = function(key, value) saved[key] = value end, watch = function() end, text = function() end } }
			local start = memory()
			Mock.LoadList("Kit.xml", "ExampleAddon", ns)
			local core = memory()
			for _, one in ipairs(case[2]) do Mock.LoadFamily("UI/" .. one .. ".xml", "ExampleAddon", ns) end
			local needs = memory()
			-- Their files alone: what they need is there already.
			for _, one in ipairs(case[3]) do Mock.LoadList("UI/" .. one .. ".xml", "ExampleAddon", ns) end
			skip(("%s %.1f %.1f %.1f"):format(case[1], core - start, needs - core, memory() - needs))
		end)
	end
end)
