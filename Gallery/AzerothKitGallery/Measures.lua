-- The measures the game gives by itself (/kitg auto, after its lines, and /kitg measure), for the report: how long the largest page of
-- components takes to make, a change of theme with it open, a table of a thousand rows made and sorted, and the memory of the gallery after
-- every page was opened and closed twice. One thing at a frame, and nothing is asked. What the numbers are worth is judged by who reads them.
local addonName, ns = ...
local Registry = ns.Kit.Registry
local Settings = ns.Kit.Settings
local Cases, Components, Showcase, L = ns.Cases, ns.Components, ns.Showcase, ns.L

local Measures = {}
ns.Measures = Measures

local driver, job   -- the job that runs: { found, steps, at, done, table }

local function timed(fn)
	local began = debugprofilestop()
	fn()
	return debugprofilestop() - began
end

-- The memory of the gallery in kilobytes, with what is no longer used thrown away: nothing when the client does not say.
local function memory()
	local update, get = _G.UpdateAddOnMemoryUsage, _G.GetAddOnMemoryUsage
	if not (update and get) then return nil end
	if _G.collectgarbage then pcall(_G.collectgarbage, "collect") end
	update()
	return get(addonName)
end

-- The frames and the textures and texts of a frame and of what is in it.
local function objects(frame)
	local n = 1 + select("#", frame:GetRegions())
	for _, child in ipairs({ frame:GetChildren() }) do n = n + objects(child) end
	return n
end

-- The component whose page has the most cases.
local function largest()
	local best, most = nil, -1
	for _, name in ipairs(Registry.Names()) do
		local ok, cases = pcall(Cases.Of, Registry.Get(name), { text = L["SAMPLE_WORD"], long = L["SAMPLE_LONG"] })
		if ok and #cases > most then best, most = name, #cases end
	end
	return best
end

local function release()
	local rows = job and job.table
	if not rows then return end
	job.table = nil
	rows:Release()
end

local function finish()
	release()
	Components.Close()
	driver:SetScript("OnUpdate", nil)
	job = nil
end

-- Each step is done at a frame of its own; one that gives false is called again at the next.
local function steps()
	local found = job.found
	local out = { function() found.before = memory() end }

	local function add(fn) out[#out + 1] = fn end

	local name = largest()
	add(function() Components.Open(name) end)
	add(function()
		if Components.Busy() then return false end
		local page = Components.page
		found.page = { name = name, cases = #page.cases, objects = objects(page.flow), total = page.stats.total,
			longest = page.stats.longest, frames = page.stats.frames }
	end)
	add(function()
		local theme = Settings.Get("theme")
		found.theme = timed(function() Settings.Set("theme", theme == "aurora" and "comet" or "aurora") end)
		Settings.Set("theme", theme)   -- in the same frame: no break can leave the other one
	end)
	add(function()
		local made = timed(function()
			job.table = ns.Thousand(Components.window:Content())
			job.table:SetPoint("TOPLEFT")
		end)
		found.table = { made = made }
	end)
	add(function()
		found.table.number = timed(function() job.table:Set("sort", { column = "count", descending = true }) end)
	end)
	add(function()
		found.table.words = timed(function() job.table:Set("sort", { column = "name" }) end)
		release()
	end)
	for round, key in ipairs({ "first", "second" }) do
		add(function() Components.Open(Registry.Names()[1]) end)
		for i, one in ipairs(Registry.Names()) do
			add(function()
				Components.Show(one)
				Components.Finish()
			end)
		end
		add(function()
			Components.Close()
			found[key] = memory()
		end)
	end
	return out
end

local function run()
	local step = job.steps[job.at]
	if not step then
		local done, found = job.done, job.found
		found.day, found.version = date("%Y-%m-%d"), ns.Version()
		ns.Saved().measures = found
		finish()
		if done then done() end
		return
	end
	local ok, more = pcall(step)
	if not ok then Showcase.Failed("a measure", more) end
	if not ok or more ~= false then job.at = job.at + 1 end
end

function Measures.Running() return job ~= nil end

-- Measures, one thing at a frame, then calls `done`.
function Measures.Run(done)
	if job then return end
	job = { found = {}, at = 1, done = done }
	job.steps = steps()
	driver = driver or CreateFrame("Frame")
	driver:SetScript("OnUpdate", run)
end

-- Broken off: the theme of before, and nothing is kept.
function Measures.Stop()
	if job then finish() end
end
