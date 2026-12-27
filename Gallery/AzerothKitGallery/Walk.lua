-- The walk through the look (/kitg walk): each stop sets a theme, a palette and a page, says what to look at, and takes "as on the
-- page", "not as on the page" or "skip", with a note. The order is the one of the check of K2.7: every theme and palette, then a change
-- of the scale of the interface, then Escape, then a fight with a window open. The answers go in the report (Report.lua). The panel is
-- apart from the window of the look, which Escape closes.
local _, ns = ...
local Settings, Client = ns.Kit.Settings, ns.Kit.Client
local Parts, Look, L = ns.Parts, ns.Look, ns.L

-- page, theme, palette; say: the key of what to look at; contrast and text: the high contrast and the size of the text there.
local STOPS = {
	{ "colours", "nebula", "standard", say = "COLOURS" },
	{ "texts", "nebula", "standard", say = "TEXTS" },
	{ "icons", "nebula", "standard", say = "ICONS" },
	{ "shapes", "nebula", "standard", say = "SHAPES" },
	{ "bars", "nebula", "standard", say = "BARS" },
	{ "motion", "nebula", "standard", say = "MOTION" },
	{ "bars", "nebula", "red-green", say = "PALETTE_BARS" },
	{ "bars", "nebula", "blue-yellow", say = "PALETTE_BARS" },
	{ "colours", "aurora", "standard", say = "LIGHT" },
	{ "texts", "aurora", "standard", say = "LIGHT_TEXTS" },
	{ "colours", "aurora", "red-green", say = "PALETTE_COLOURS" },
	{ "bars", "aurora", "blue-yellow", say = "PALETTE_BARS" },
	{ "shapes", "comet", "standard", say = "COMET" },
	{ "bars", "comet", "red-green", say = "PALETTE_BARS" },
	{ "colours", "comet", "blue-yellow", say = "PALETTE_COLOURS" },
	{ "texts", "nebula", "standard", say = "CONTRAST", contrast = true, text = 130 },
	{ "shapes", "nebula", "standard", say = "SCALE" },
	{ "keys", "nebula", "standard", say = "ESCAPE" },
	{ "keys", "nebula", "standard", say = "FIGHT" },
}

local Walk = { Stops = STOPS, results = {} }
ns.Walk = Walk

local panel
local KEPT = { "theme", "palette", "highContrast", "textSize", "animations" }

local function themeName(id)
	for _, theme in ipairs(ns.Kit.ThemeData.themes) do
		if theme.id == id then return theme.name end
	end
end

-- What the game said during the walk, under what to look at.
local function heard()
	local out = {}
	if Walk.scale then out[#out + 1] = L["HEARD_SCALE"]:format(Walk.scale) end
	if Walk.fight then out[#out + 1] = L[Walk.fighting and "HEARD_FIGHT" or "HEARD_FIGHT_OVER"] end
	panel.heard:SetText(table.concat(out, "\n"))
end

local function paint()
	local stop = STOPS[Walk.at]
	panel.title:SetText(L["STOP_OF"]:format(Walk.at, #STOPS))
	local where = L["WHERE"]:format(themeName(stop[2]), L["PALETTE_" .. stop[3]], L["PAGE_" .. stop[1]])
	panel.where:SetText(where)
	panel.look:SetText(L["WALK_" .. stop.say])
	local done = Walk.results[Walk.at]
	panel.done:SetText(done and L["ANSWERED_" .. done.mark] or "")
	panel.note:SetText(done and done.note or "")
	heard()
end

local function buildPanel()
	local frame = Parts.window("AzerothKitGalleryWalk", 330, 500, "DIALOG")
	frame:SetPoint("TOPRIGHT", -20, -100)
	frame.title = Parts.label(frame, "title-small", "accent-text", 306)
	frame.title:SetPoint("TOPLEFT", 12, -12)
	frame.where = Parts.label(frame, "label-medium", "text-2", 306)
	frame.where:SetPoint("TOPLEFT", 12, -34)
	frame.look = Parts.label(frame, "body-medium", "text-1", 306)
	frame.look:SetPoint("TOPLEFT", 12, -58)
	frame.heard = Parts.label(frame, "label-medium", "ok", 306)
	frame.heard:SetPoint("TOPLEFT", frame.look, "BOTTOMLEFT", 0, -8)

	frame.note = Parts.edit(frame, 306)
	frame.note:SetPoint("BOTTOMLEFT", 12, 148)
	frame.note:SetScript("OnEscapePressed", function(box) box:ClearFocus() end)
	frame.note:SetScript("OnEnterPressed", function(box) box:ClearFocus() end)
	local caption = Parts.label(frame, "label-small", "text-3", 306)
	caption:SetPoint("BOTTOMLEFT", frame.note, "TOPLEFT", 0, 4)
	caption:SetText(L["NOTE"])
	frame.done = Parts.label(frame, "label-small", "accent-text", 306)
	frame.done:SetPoint("BOTTOMLEFT", caption, "TOPLEFT", 0, 4)

	for i, way in ipairs({ { "yes", "AS_PAGE" }, { "no", "NOT_AS_PAGE" }, { "skip", "SKIP" } }) do
		local button = Parts.button(frame, L[way[2]], 306, 28, function() Walk.Answer(way[1]) end)
		button:SetPoint("BOTTOMLEFT", 12, 144 - i * 34)
		frame[way[1]] = button
	end
	frame.back = Parts.button(frame, L["BACK"], 90, 24, function() Walk.Go(math.max(Walk.at - 1, 1)) end)
	frame.back:SetPoint("BOTTOMLEFT", 12, 10)
	frame.again = Parts.button(frame, L["SHOW_AGAIN"], 110, 24, function() Look.Open(STOPS[Walk.at][1]) end)
	frame.again:SetPoint("BOTTOMLEFT", 110, 10)
	frame.stop = Parts.button(frame, L["STOP"], 90, 24, function() Walk.Stop() end)
	frame.stop:SetPoint("BOTTOMRIGHT", -12, 10)
	return frame
end

local listening

-- What the game says of the two things a stop waits for.
local function listen()
	if listening then return end
	listening = true
	local function scaled()
		if not Walk.running then return end
		Walk.scale = ("%.2f"):format(UIParent:GetScale())
		heard()
	end
	-- in the first event the client does not say yet that there is a fight: the events are what is followed
	local function fought(on)
		Walk.fighting = on
		if not Walk.running then return end
		if on then Walk.fight = true end
		heard()
	end
	Client.Listen("UI_SCALE_CHANGED", Walk, scaled)
	Client.Listen("DISPLAY_SIZE_CHANGED", Walk, scaled)
	Client.Listen("PLAYER_REGEN_DISABLED", Walk, function() fought(true) end)
	Client.Listen("PLAYER_REGEN_ENABLED", Walk, function() fought(false) end)
end

-- Stop `n`: its theme and palette, its page, and the panel.
function Walk.Go(n)
	local stop = STOPS[n]
	Walk.at = n
	ns.KeysSample.Close()
	Settings.Set("theme", stop[2])
	Settings.Set("palette", stop[3])
	Settings.Set("highContrast", stop.contrast or false)
	Settings.Set("textSize", stop.text or 100)
	Settings.Set("animations", true)
	Look.Open(stop[1])
	panel:Show()
	paint()
end

-- Begins the walk; with `n`, at that stop, keeping the answers given. False when there is no such stop.
function Walk.Start(n)
	if n and not STOPS[n] then return false end
	if not Walk.running then
		Walk.kept = {}
		for _, key in ipairs(KEPT) do Walk.kept[key] = Settings.Get(key) end
		Walk.running = true
	end
	if not n then
		Walk.results, Walk.scale, Walk.fight = {}, nil, nil
		Walk.fighting = Client.InCombat()
		if Walk.fighting then Walk.fight = true end
	end
	Walk.started = true
	ns.Panel.Close()
	listen()
	panel = panel or buildPanel()
	Walk.Go(n or 1)
	return true
end

-- The look of before again, and the panel away. The answers stay for the report.
function Walk.Stop()
	if not Walk.running then return end
	Walk.running = false
	panel:Hide()
	ns.KeysSample.Close()
	for _, key in ipairs(KEPT) do Settings.Set(key, Walk.kept[key]) end
	Look.Refresh()
end

-- `mark`: "yes", "no" or "skip". The report is saved at once, so that a /reload keeps it.
function Walk.Answer(mark)
	Walk.results[Walk.at] = { mark = mark, note = panel.note:GetText() }
	panel.note:ClearFocus()
	if Walk.at < #STOPS then
		ns.Report.Text()
		Walk.Go(Walk.at + 1)
	else
		Walk.Stop()
		Look.Close()
		ns.Panel.Show(ns.Report.Text())
	end
end
