-- The window of the look: one window with pages, and above them what can be changed (theme, palette, high contrast, size of the text,
-- animations). A page is a file: it says Look.Add(id, build). build(content) makes the things once and gives layout(), which places them
-- and gives the height they take; it is called again at each change of the look.
local _, ns = ...
local Kit = ns.Kit
local Theme, Keys, Client, Settings = Kit.Theme, Kit.Keys, Kit.Client, Kit.Settings
local Parts, L, Backdrop = ns.Parts, ns.L, ns.Backdrop

local Look = { order = {}, builders = {}, pages = {}, WIDTH = 768 }
ns.Look = Look

local TOP, BOTTOM = 152, 36   -- what is over and under the page
local window

function Look.Add(id, build)
	Look.order[#Look.order + 1] = id
	Look.builders[id] = build
end

-- The line at the bottom: what the pointer is on.
function Look.Say(text)
	if window then window.status:SetText(text) end
end

local function place(page)
	page.pane:Length(page.layout())
end

-- Every choice chip and every page that was built, again in the look of now.
function Look.Refresh()
	if not window then return end
	for _, chip in ipairs(window.chips) do Parts.choose(chip.button, Settings.Get(chip.key) == chip.value) end
	for _, toggle in ipairs(window.toggles) do
		local on = Settings.Get(toggle.key)
		toggle.button.text:SetText(L["TOGGLE_" .. toggle.key]:format(on and L["ON"] or L["OFF"]))
		Parts.choose(toggle.button, on)
	end
	for _, tab in ipairs(window.tabs) do Parts.choose(tab.button, tab.id == Look.current) end
	for _, page in pairs(Look.pages) do place(page) end
end

local function chip(parent, key, value, text, width, x, y)
	local button = Parts.button(parent, text, width, 24, function() Settings.Set(key, value) Look.Refresh() end)
	button:SetPoint("TOPLEFT", x, y)
	window.chips[#window.chips + 1] = { button = button, key = key, value = value }
	return button
end

local function toggle(parent, key, width, x, y)
	local button = Parts.button(parent, "", width, 24, function() Settings.Set(key, not Settings.Get(key)) Look.Refresh() end)
	button:SetPoint("TOPLEFT", x, y)
	window.toggles[#window.toggles + 1] = { button = button, key = key }
	return button
end

local function caption(parent, key, x, y)
	local text = Parts.label(parent, "label-medium", "text-3")
	text:SetPoint("TOPLEFT", x, y - 6)
	text:SetText(L[key])
end

local function choices(parent)
	window.chips, window.toggles = {}, {}
	caption(parent, "THEME", 16, -88)
	local x = 80
	for _, theme in ipairs(ns.Kit.ThemeData.themes) do
		chip(parent, "theme", theme.id, theme.name, 80, x, -88)
		x = x + 86
	end
	caption(parent, "PALETTE", 360, -88)
	x = 430
	for _, palette in ipairs(ns.Kit.ThemeData.palettes) do
		chip(parent, "palette", palette, L["PALETTE_" .. palette], 108, x, -88)
		x = x + 114
	end
	toggle(parent, "highContrast", 180, 16, -118)
	caption(parent, "TEXT_SIZE", 210, -118)
	x = 320
	for _, size in ipairs({ 100, 115, 130 }) do
		chip(parent, "textSize", size, tostring(size), 56, x, -118)
		x = x + 62
	end
	toggle(parent, "animations", 180, 520, -118)
end

local function build()
	window = Parts.window("AzerothKitGalleryLook", 820, 640)
	window:SetPoint("CENTER", -150, 0)
	local title = Parts.label(window, "title-small", "text-1")
	title:SetPoint("TOPLEFT", 16, -16)
	title:SetText("Azeroth Kit Gallery")
	local close = Parts.button(window, L["CLOSE"], 90, 24, function() window:Hide() end)
	close:SetPoint("TOPRIGHT", -12, -10)

	window.tabs = {}
	for i, id in ipairs(Look.order) do
		local tab = Parts.button(window, L["PAGE_" .. id], 93, 28, function() Look.Open(id) end)
		tab:SetPoint("TOPLEFT", 16 + (i - 1) * 98, -48)
		window.tabs[i] = { button = tab, id = id }
	end
	choices(window)

	window.status = Parts.label(window, "label-medium", "text-2", 760)
	window.status:SetPoint("BOTTOMLEFT", 16, 14)

	window:SetScript("OnShow", function() Backdrop.Want("look", true) end)
	window:SetScript("OnHide", function() Backdrop.Want("look", false) end)

	Theme.Changed:Listen(window, Look.Refresh)
	Client.Listen("UI_SCALE_CHANGED", Look, Look.Refresh)
end

-- The page scrolls with the kit's own scrolling: the script of the game's template does sums with the range of its frame, which the client
-- hides when a text in it is hidden.
local function makePage(id)
	local pane = Kit.Scroll.New(window)
	-- the bar is beside the page, which keeps its width
	pane:Place(16, TOP, Look.WIDTH + Kit.Scroll.LANE, window:GetHeight() - TOP - BOTTOM, true)
	local page = { scroll = pane.frame, pane = pane, content = pane.content, layout = Look.builders[id](pane.content) }
	Look.pages[id] = page
	place(page)
	return page
end

-- Shows the window at a page: `id` of one of Look.order, or the one there was.
function Look.Open(id)
	if not window then build() end
	id = id or Look.current or Look.order[1]
	local shown = window:IsShown()
	window:Show()
	-- said once: a page chosen while something is over the window does not put the window over it
	if not shown then Keys.Opened(window, function(frame) frame:Hide() end) end
	local page = Look.pages[id] or makePage(id)
	local changed = id ~= Look.current
	Look.current = id
	for other, one in pairs(Look.pages) do one.scroll:SetShown(other == id) end
	if changed then page.pane:To(0) end
	Look.Say("")
	Look.Refresh()
	return window
end

-- The window and whatever it opened, away.
function Look.Close()
	if window then window:Hide() end
	if ns.KeysSample then ns.KeysSample.Close() end
end
