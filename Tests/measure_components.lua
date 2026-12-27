-- For measure_components.py, not a test: what 1,000 of each component cost. Each line of the result is the reason of a skip.
local MANY = 1000
local WORDS = { text = "Ready", long = "The quick brown fox jumps over the lazy dog" }

local function load()
	local saved = {}
	local ns = { KitSettings = { name = "Example Addon", prefix = "ExampleMeasure", path = "Interface\\AddOns\\ExampleAddon\\",
		get = function(key) return saved[key] end, set = function(key, value) saved[key] = value end, watch = function() end, text = function() end } }
	Mock.LoadList("Kit.xml", "ExampleAddon", ns)
	for _, path in ipairs(Mock.List("UI")) do
		local folder, name = path:match("^UI/([^/]+)/([^/]+)%.xml$")
		if folder and folder == name then Mock.LoadList(path, "ExampleAddon", ns) end
	end
	Mock.Load("Gallery/AzerothKitGallery/Cases.lua", "ExampleAddon", ns)
	return ns
end

-- The milliseconds, and the KB that stay, of doing `fn` MANY times.
local function cost(fn)
	collectgarbage()
	collectgarbage()
	local start, before = clock()
	for i = 1, MANY do fn(i) end
	local stop = clock()
	collectgarbage()
	collectgarbage()
	local _, after = clock()
	return (stop - start) * 1000, after - before
end

local ns = load()
describe("cost", function()
	it("bare", function()
		local ns, all = load(), {}
		local class = ns.Kit.Class.New("Nothing", { Set = function() end, Get = function() end, Release = function() end })
		local frame, kb = cost(function(i) all[i] = CreateFrame("Frame", nil, UIParent) end)
		local put, more = cost(function(i) ns.Kit.Class.Put(all[i], class) end)
		skip(("%.1f %.1f 0 0 %.1f %.1f"):format(frame, kb, put, more))
	end)
	for _, name in ipairs(ns.Kit.Registry.Names()) do
		it(name, function()
			local ns, all = load(), {}
			local case = ns.Cases.Of(ns.Kit.Registry.Get(name), WORDS)[1]
			local function make(i)
				all[i] = ns.Cases.Make(ns.Kit.Registry.Get(name), case, UIParent, WORDS)
			end
			local first, kb = cost(make)
			local theme = cost(function(i) if i == 1 then ns.Kit.Settings.Set("theme", "aurora") end end)
			local release = cost(function(i) all[i]:Release() end)
			local again, more = cost(make)
			skip(("%.1f %.1f %.1f %.1f %.1f %.1f"):format(first, kb, again, more, release, theme))
		end)
	end
end)
