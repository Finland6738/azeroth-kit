-- The components of the kit in a window of the kit itself (/kitg components): the list of them at the left, and at the right the page of
-- the chosen one, which scrolls (Showcase.lua). The window follows the scale, the theme and all the rest, which are changed from the button
-- "Appearance". The page is made a few cells at a frame, so that a large one does not stop the game.
local _, ns = ...
local Registry, Widgets = ns.Kit.Registry, ns.Kit.Widgets
local Showcase, L = ns.Showcase, ns.L

-- At each frame: how long may go on cells, in milliseconds, and how many are made at most. Always at least one.
local BUDGET, MOST = 8, 12
local LIST, HEAD = 220, 40

local Components = {}
ns.Components = Components

local window, list, head, area, driver
local page = {}   -- what Showcase.lua keeps of the page (opened, window, things), and current, cases, plan, at, made, flow
Components.page = page

local function closeLook()
	local look = page.look
	if not look then return end
	page.look = nil
	look:Release()
end

local function shut()
	Showcase.Close(page)
	closeLook()
	ns.Backdrop.Want("components", false)
end

-- The window where theme, palette, contrast, text, font, animations and scale are changed: apart and with no backdrop, so that the page under it
-- is seen while they change.
function Components.Appearance()
	if page.look then return closeLook() end
	local look = Widgets.Window(UIParent, { id = "gallery-appearance", title = L["DATA_LOOK"], width = 620, height = 520, onClose = closeLook })
	look:Set("children", { Widgets.AppearanceForm(look:Content(), { form = look:Form() }) })
	page.look = look
end

local function step()
	local plan = page.plan
	local began, now = debugprofilestop(), 0
	while page.at < #plan and now < MOST and (now == 0 or debugprofilestop() - began < BUDGET) do
		page.at, now = page.at + 1, now + 1
		local one = plan[page.at]
		page.made[#page.made + 1] = Showcase.Build(one[1], page.flow, one[2])
	end
	page.flow:Set("children", page.made)
	local took = debugprofilestop() - began
	local stats = page.stats
	stats.frames, stats.total, stats.longest = stats.frames + 1, stats.total + took, math.max(stats.longest, took)
	if page.at >= #plan then driver:SetScript("OnUpdate", nil) end
end

-- Whether cells of the page are still to be made.
function Components.Busy() return page.plan ~= nil and page.at < #page.plan end

-- Makes what is left now, in this frame: for who measures and who tests.
function Components.Finish()
	while Components.Busy() do step() end
end

-- Shows one component: what was there is released, and the next one uses it again.
function Components.Show(name)
	if not window then return end
	Showcase.Close(page)
	if page.flow then page.flow:Release() end
	page.current = name
	local began = debugprofilestop()
	page.plan, page.cases = Showcase.Plan(page, name, window)
	page.at, page.made = 0, {}
	page.flow = Widgets.Layout(window:Content(), { variant = "flow", gap = "xl", align = "start", children = {} })
	area:Set("children", { page.flow })
	area:ScrollTo(0)
	list:Set("value", name)
	head:Set("text", L["COMPONENTS_HEAD"]:format(name, Registry.Get(name).family, #page.cases))
	local took = debugprofilestop() - began
	page.stats = { frames = 0, total = took, longest = 0 }
	step()
	page.stats.longest = math.max(page.stats.longest, took)
	if Components.Busy() then driver:SetScript("OnUpdate", step) end
end

local function build()
	window = Widgets.Window(UIParent, { id = "gallery-components", title = L["COMPONENTS_TITLE"], width = 960, height = 660,
		minWidth = 640, minHeight = 400, onClose = shut })
	local content, form = window:Content(), window:Form()
	local choices = {}
	for i, name in ipairs(Registry.Names()) do choices[i] = { id = name, text = name } end
	list = Widgets.List(content, { choices = choices, form = form, width = LIST,
		onChange = function(_, name) Components.Show(name) end })
	list:SetPoint("TOPLEFT")
	list:SetPoint("BOTTOMLEFT")
	local look = Widgets.Button(content, { variant = "outline", text = L["DATA_LOOK"], icon = "settings", form = form,
		onClick = Components.Appearance })
	look:SetPoint("TOPRIGHT")
	head = Widgets.Text(content, { variant = "title", text = "" })
	head:SetPoint("TOPLEFT", list, "TOPRIGHT", 12, -6)
	area = Widgets.ScrollArea(content, { children = {} })
	area:SetPoint("TOPLEFT", list, "TOPRIGHT", 12, -HEAD)
	area:SetPoint("BOTTOMRIGHT")
	driver = CreateFrame("Frame", nil, window)
	Components.window, Components.list, Components.area, Components.lookButton, Components.head = window, list, area, look, head
end

-- Opens the window, at the component `name` or at the one there was.
function Components.Open(name)
	if not window then build() end
	window:Open()
	ns.Backdrop.Want("components", true)
	if name or not page.current then
		Components.Show(name or Registry.Names()[1])
	end
end

-- The window and whatever it opened, away.
function Components.Close()
	if not window then return end
	shut()
	window:Close()
end

-- The name of a component as somebody typed it, whatever the case: nothing when there is none.
function Components.Find(text)
	for _, name in ipairs(Registry.Names()) do
		if name:lower() == text:lower() then return name end
	end
end
