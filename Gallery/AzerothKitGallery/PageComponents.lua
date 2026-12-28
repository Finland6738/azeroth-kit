-- The components of the kit, one at a time: every case of its description (Cases.lua) with its name over it. The components are those that
-- registered themselves; no list of them is written here. The page itself is made with a Layout of the kit.
local _, ns = ...
local Registry, Widgets = ns.Kit.Registry, ns.Kit.Widgets
local Parts, Look, Cases, L = ns.Parts, ns.Look, ns.Cases, ns.L

local CHIP, ROW, PER_ROW = 104, 30, 7

-- `case` with its name over it.
local function cell(parent, component, case, words)
	local widget = Cases.Make(component, case, parent, words)
	return Widgets.Layout(parent, { variant = "column", gap = "xs", children = {
		Widgets.Text(parent, { variant = "caption", size = "sm", text = case.label }), widget } })
end

-- A component with data as an addon has them, not only words that show each option: a table with its search and its menu, a sheet, a chart and
-- a box to copy. No name of a person, a realm or a guild.
local function list(text)
	local out = {}
	for one in text:gmatch("[^|]+") do out[#out + 1] = one end
	return out
end

local SHOWCASE = {}

function SHOWCASE.Table(parent)
	local rows, counts = {}, { 42, 3, 118, 16, 2, 67, 240, 9 }
	for i, name in ipairs(list(L["DATA_ITEMS"])) do
		rows[i] = { id = i, name = name, count = counts[i], note = counts[i] < 10 and L["DATA_LOW"] or L["DATA_ENOUGH"] }
	end
	return Widgets.Table(parent, { id = "sample-materials", width = 460, visibleRows = 5, search = true, onChange = function() end,
		columns = { { id = "name", title = L["DATA_ITEM"] }, { id = "count", title = L["DATA_COUNT"], width = 90, align = "end" },
			{ id = "note", title = L["DATA_NOTE"], width = 130 } }, rows = rows,
		menu = { { id = "ask", text = L["DATA_WHISPER"], icon = "chat" }, { id = "hide", text = L["DATA_HIDE"], icon = "visibility_off" } } })
end

function SHOWCASE.Sheet(parent)
	return Widgets.Sheet(parent, { variant = "name-and-value", width = 320, text = L["DATA_HOW_TEXT"], rows = { { title = L["DATA_HOW"] },
		{ text = L["DATA_NEEDED"], value = L["DATA_NEEDED_VALUE"] }, { text = L["DATA_WHERE"], value = L["DATA_WHERE_VALUE"] } } })
end

function SHOWCASE.LineChart(parent)
	local days, gathered, used = list(L["DATA_DAYS"]), {}, {}
	for i, value in ipairs({ 24, 36, 31, 52, 60, 78, 66 }) do gathered[i] = { y = value, text = days[i] } end
	for i, value in ipairs({ 18, 22, 40, 34, false, 55, 48 }) do used[i] = value end
	return Widgets.LineChart(parent, { width = 460, height = 220, series = { { text = L["DATA_GATHERED"], points = gathered },
		{ text = L["DATA_USED"], points = used } } })
end

function SHOWCASE.CopyBox(parent)
	return Widgets.CopyBox(parent, { width = 320, value = "KIT-7F3C-22", text = L["DATA_COPY"] })
end

-- What opens over a window is not open in the page, which it would cover: a button opens it over the gallery, and it is released when it closes.
local function over(page, component, variant, words, window)
	local options = { variant = variant, title = words.text, open = true,
		actions = { { text = words.text, variant = "outline" }, { text = words.text, variant = "primary" } } }
	if component.options.text then options.text = words.long end
	if component.options.children then
		options.children = { Widgets.Text(window, { variant = "body", text = words.long, wrap = true }) }
		if variant == "question-with-text" then
			options.children[2] = Widgets.TextBox(window, { placeholder = words.text })
		end
	end
	options.onClose = function(widget)
		page.opened = nil
		widget:Release()
	end
	page.opened = Widgets[component.name](window, options)
end

-- The same for what goes to a corner of the screen: the kit releases it when it is gone.
local function corner(component, variant, words)
	Widgets[component.name](nil, { variant = variant, text = words.text .. "\n" .. words.long, actions = { { text = words.text } } })
end

local function closeWindow(page)
	local window = page.window
	if not window then return end
	page.window = nil
	if page.opened then page.opened:Release() end
	page.opened = nil
	for _, thing in ipairs(page.things) do thing:Release() end
	window:Release()
end

-- A real window over the gallery, with its pages at the side, what opens on it, and a button that locks it. It keeps its place as those of an
-- addon do.
local function openWindow(page, variant, words)
	closeWindow(page)
	local narrow = variant == "compact"
	local window = Widgets.Window(UIParent, { variant = variant, id = "sample-" .. variant, title = words.text, note = words.long, icon = "hub",
		onClose = function() closeWindow(page) end })
	local content, form = window:Content(), window:Form()
	local choices = {}
	for i, icon in ipairs({ "home", "account_balance", "assignment", "receipt_long", "group_add", "person", "settings", "lock" }) do
		choices[i] = { id = i, text = words.text .. " " .. i, icon = icon, badge = i == 3 and 3 or nil, new = i == 5, disabled = i == 8,
			note = i == 8 and words.long or nil }
	end
	local pages = Widgets.Navigation(content, { variant = narrow and "icons-only" or "side-menu", choices = choices, value = 2, form = form,
		width = narrow and 44 or 200 })
	pages:SetPoint("TOPLEFT")
	pages:SetPoint("BOTTOMLEFT")
	local lock = Widgets.IconButton(window:TitleBar(), { icon = "lock", form = form, onClick = function(self)
		local locked = not window:Get("locked")
		window:Set("locked", locked)
		self:Set("chosen", locked)
	end })
	window:TitleBar():Add(lock)
	local list = { Widgets.Text(content, { variant = "body", text = words.long, wrap = true }) }
	for i, one in ipairs({ { "Dialog", "confirmation" }, { "SidePanel", "right" } }) do
		list[i + 1] = Widgets.Button(content, { text = one[1], form = form, onClick = function()
			if page.opened then page.opened:Release() end
			over(page, Registry.Get(one[1]), one[2], words, window)
		end })
	end
	local area = Widgets.ScrollArea(content, { children = list })
	area:SetPoint("TOPLEFT", pages, "TOPRIGHT", 12, 0)
	area:SetPoint("BOTTOMRIGHT")
	page.window, page.things = window, { pages, area }
end

-- The buttons for that, one for each variant.
local function openers(page, component, words, content)
	local window, out = content:GetParent():GetParent(), {}
	local covers, piles, stands = component.options.veil, component.options.seconds and component.options.closable, component.options.resizable
	if not (covers or piles or stands) then return out end
	for i, variant in ipairs(component.variants) do
		local open = Widgets.Button(content, { variant = "primary", text = L["SHOW_OVER"], onClick = function()
			if piles then return corner(component, variant.id, words) end
			if stands then return openWindow(page, variant.id, words) end
			if page.opened then page.opened:Release() end
			over(page, component, variant.id, words, window)
		end })
		out[i] = Widgets.Layout(content, { variant = "column", gap = "xs", children = {
			Widgets.Text(content, { variant = "caption", size = "sm", text = variant.id }), open } })
	end
	return out
end

Look.Add("components", function(content)
	local names = Registry.Names()
	local page = { chips = {} }
	ns.ComponentsPage = page
	local top = math.ceil(#names / PER_ROW) * ROW + 12

	-- Shows one component: what was there is released, and the next one uses it again.
	function page.Show(name)
		if page.cells then page.cells:Release() end
		if page.opened then page.opened:Release() end
		page.opened = nil
		closeWindow(page)
		local component, words = Registry.Get(name), { text = L["SAMPLE_WORD"], long = L["SAMPLE_LONG"] }
		local cells = openers(page, component, words, content)
		if SHOWCASE[name] then cells[#cells + 1] = SHOWCASE[name](content) end
		page.current, page.cases = name, Cases.Of(component, words)
		for _, case in ipairs(page.cases) do cells[#cells + 1] = cell(content, component, case, words) end
		page.cells = Widgets.Layout(content, { variant = "flow", gap = "xl", align = "start", width = Look.WIDTH, children = cells })
		page.cells:SetPoint("TOPLEFT", 0, -top)
	end

	for i, name in ipairs(names) do
		local chip = Parts.button(content, name, CHIP, 24, function()
			page.Show(name)
			Look.Refresh()
		end)
		chip:SetPoint("TOPLEFT", (i - 1) % PER_ROW * (CHIP + 5), -math.floor((i - 1) / PER_ROW) * ROW)
		page.chips[name] = chip
	end

	return function()
		if not page.current and names[1] then page.Show(names[1]) end
		for name, chip in pairs(page.chips) do Parts.choose(chip, name == page.current) end
		return top + (page.cells and page.cells:GetHeight() or 0) + 8
	end
end)
