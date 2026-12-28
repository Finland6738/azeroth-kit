-- Escape and the keyboard (ns.Kit.Keys, ADR 0007): a window, a menu over it, a dialog over that, and two edit boxes for Tab and Enter.
-- Each says when it was closed and in what order.
local _, ns = ...
local Keys, Client, Kit = ns.Kit.Keys, ns.Kit.Client, ns.Kit
local Parts, Look, L = ns.Parts, ns.Look, ns.L

local Sample = { closed = {} }
ns.KeysSample = Sample

local window, menu, dialog, form
local said, fight

local function status(key, what)
	if said then said:SetText(what and L[key]:format(L[what]) or L[key]) end
end

-- What Escape calls, and the buttons "close".
local function close(frame)
	frame:Hide()
	Sample.closed[#Sample.closed + 1] = frame.what
	status("CLOSED", "WHAT_" .. frame.what)
end

local function open(frame)
	frame:Show()
	Keys.Opened(frame, close)
end

local function sampleWindow(what, width, height, strata, title)
	local frame = Parts.window(nil, width, height, strata)
	frame.what = what
	local name = Parts.label(frame, "title-small", "text-1")
	name:SetPoint("TOPLEFT", 12, -12)
	name:SetText(L[title])
	local shut = Parts.button(frame, L["CLOSE"], 80, 24, function() close(frame) end)
	shut:SetPoint("TOPRIGHT", -8, -8)
	return frame
end

local function buildDialog()
	dialog = sampleWindow("dialog", 340, 200, "FULLSCREEN_DIALOG", "WINDOW_dialog")
	dialog:SetPoint("CENTER", -150, 60)
	local hint = Parts.label(dialog, "body-small", "text-2", 316)
	hint:SetPoint("TOPLEFT", 12, -40)
	hint:SetText(L["DIALOG_HINT"])
	local first, second = Parts.edit(dialog, 316), Parts.edit(dialog, 316)
	first:SetPoint("TOPLEFT", 12, -80)
	second:SetPoint("TOPLEFT", 12, -116)
	local heard = Parts.label(dialog, "label-medium", "success", 316)
	heard:SetPoint("TOPLEFT", 12, -156)
	form = Keys.Form(dialog, function()
		Sample.confirmed = (Sample.confirmed or 0) + 1
		heard:SetText(L["CONFIRMED"]:format(Sample.confirmed))
	end)
	form:Add(first)
	form:Add(second)
	dialog.boxes = { first, second }
end

local function openDialog()
	if not dialog then buildDialog() end
	open(dialog)
	form:Focus()
end

local function openMenu()
	if not menu then
		menu = sampleWindow("menu", 240, 110, "FULLSCREEN", "WINDOW_menu")
		menu:SetPoint("CENTER", -150, -40)
		menu.item = Parts.button(menu, L["OPEN_DIALOG"], 216, 24, openDialog)
		menu.item:SetPoint("TOPLEFT", 12, -44)
		menu.other = Parts.button(menu, L["NOTHING"], 216, 24, function() end)
		menu.other:SetPoint("TOPLEFT", 12, -74)
	end
	open(menu)
end

local function openWindow()
	if not window then
		window = sampleWindow("window", 380, 240, "DIALOG", "WINDOW_window")
		window:SetPoint("CENTER", -150, 0)
		window.menu = Parts.button(window, L["OPEN_MENU"], 180, 32, openMenu)
		window.menu:SetPoint("CENTER")
	end
	open(window)
end

Sample.Open = openWindow
function Sample.Frames() return window, menu, dialog end

-- The three of them away, without saying that they were closed.
function Sample.Close()
	for _, frame in pairs({ window, menu, dialog }) do frame:Hide() end
end

local function inFight()
	if fight then fight:SetText(L["IN_FIGHT"]:format(Client.InCombat() and L["ON"] or L["OFF"])) end
end

Look.Add("keys", function(content)
	local how = Parts.label(content, "body-medium", "text-1", 700)
	how:SetPoint("TOPLEFT", 8, -8)
	how:SetText(L["KEYS_HOW"])
	local start = Parts.button(content, L["OPEN_WINDOW"], 220, 32, openWindow)
	start:SetPoint("TOPLEFT", 8, -80)
	said = Parts.label(content, "label-medium", "accent-text", 700)
	said:SetPoint("TOPLEFT", 8, -124)
	fight = Parts.label(content, "label-medium", "text-2", 700)
	fight:SetPoint("TOPLEFT", 8, -148)
	-- in the first event the client does not say yet that there is a fight: the event does
	Client.Listen("PLAYER_REGEN_DISABLED", Sample, function() fight:SetText(L["IN_FIGHT"]:format(L["ON"])) end)
	Client.Listen("PLAYER_REGEN_ENABLED", Sample, function() fight:SetText(L["IN_FIGHT"]:format(L["OFF"])) end)
	return function()
		inFight()
		return 200
	end
end)
