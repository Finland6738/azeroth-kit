-- The bars of the gallery over the real units (/kitg plates on), off at every start. One bar hangs on the frame of each nameplate of the
-- game, and the game's own look of that bar is made transparent while this one is there: its alpha is the only thing written, and two
-- hooks keep it so. Nothing of the game is moved, resized or hidden, and /kitg plates off gives back the alpha the game wanted.
local addonName, ns = ...
local Theme, Client = ns.Kit.Theme, ns.Kit.Client
local Live, L = ns.Live, ns.L

local Plates = { on = false, size = "md" }
ns.Plates = Plates

local bars = {}   -- unit -> { plate, widget }
local widgets = setmetatable({}, { __mode = "k" })   -- plate frame -> its widget: the game uses a plate again
local wanted = setmetatable({}, { __mode = "k" })   -- game's frame made transparent -> the alpha the game wants for it
local hooked = setmetatable({}, { __mode = "k" })
local writing, refused = false, false

local function say(text) print(L["PREFIX"]:format(text)) end

local function alpha(frame, value)
	writing = true
	local ok = pcall(frame.SetAlpha, frame, value)
	writing = false
	return ok
end

local function giveBack(frame)
	local value = wanted[frame]
	if value == nil then return end
	wanted[frame] = nil
	alpha(frame, value)
end

-- The game would not have it: its bars stay, under those of the gallery, and it is said once.
local function refuse()
	if refused then return end
	refused = true
	for frame in pairs(wanted) do giveBack(frame) end
	say(L["PLATES_BLOCKED"])
end

-- The game wrote the alpha again, or showed its frame again.
local function guard(frame, value)
	if writing or wanted[frame] == nil then return end
	if value ~= nil and not Client.IsSecret(value) then wanted[frame] = value end
	if not alpha(frame, 0) then refuse() end
end

local function gameFrame(plate)
	local frame = rawget(plate, "UnitFrame")
	if type(frame) ~= "table" or (frame.IsForbidden and frame:IsForbidden()) then return end
	return frame
end

local function hide(frame)
	if refused or wanted[frame] ~= nil then return end
	if not hooked[frame] then
		hooked[frame] = true
		pcall(hooksecurefunc, frame, "SetAlpha", guard)
		pcall(frame.HookScript, frame, "OnShow", function(self) guard(self) end)
	end
	local now = frame:GetAlpha()
	if Client.IsSecret(now) then now = 1 end
	wanted[frame] = now
	if not alpha(frame, 0) then refuse() end
end

local function plateOf(unit)
	local ok, plate = pcall(C_NamePlate.GetNamePlateForUnit, unit, false)
	if not ok or type(plate) ~= "table" then return end
	if plate.IsForbidden and plate:IsForbidden() then return end
	return plate
end

local function draw(unit, one)
	local began = ns.Trace.Clock()
	Live.Draw(one.widget, unit, Plates.size)
	ns.Trace.Drawn(began, one)
	local box = one.widget.box
	-- the middle of the health and resource is the middle of the plate
	one.widget:ClearAllPoints()
	one.widget:SetPoint("TOPLEFT", one.plate, "CENTER", -(box.x + box.length / 2), box.middle)
end

local function add(unit)
	if not Plates.on or type(unit) ~= "string" then return end
	local plate = plateOf(unit)
	if not plate then return end
	local widget = widgets[plate]
	if not widget then
		widget = Live.New(plate)
		widgets[plate] = widget
	end
	local one = { plate = plate, widget = widget }
	Live.Changed(unit)   -- the name of a nameplate goes from one unit to another
	bars[unit] = one
	draw(unit, one)
	local frame = gameFrame(plate)
	if frame then
		hide(frame)
	else
		-- the game has not made its own frame of this plate yet
		Client.NextFrame(function()
			local later = bars[unit] == one and gameFrame(plate)
			if later then hide(later) end
		end)
	end
end

local function remove(unit)
	local one = bars[unit]
	if not one then return end
	bars[unit] = nil
	one.widget:Hide()
	local frame = gameFrame(one.plate)
	if frame then giveBack(frame) end
end

local function redraw()
	local began, n = ns.Trace.Clock(), 0
	for unit, one in pairs(bars) do
		draw(unit, one)
		n = n + 1
	end
	ns.Trace.Redrawn(began, n)
end

local function changed(what, unit)
	if not Plates.on then return end
	if what == "all" then return redraw() end
	local one = unit and bars[unit]
	if not one then return end
	if what == "feed" then
		Live.Feed(one.widget)
	elseif what ~= "aura" or one.widget.case.loss or ns.Control.Ask(unit) then
		draw(unit, one)   -- auras change all the time: the bar is drawn again only for a control
	end
end

local heard = false
local function listen()
	if heard then return end
	heard = true
	Client.Listen("NAME_PLATE_UNIT_ADDED", Plates, function(_, unit) add(unit) end)
	Client.Listen("NAME_PLATE_UNIT_REMOVED", Plates, function(_, unit) remove(unit) end)
	for _, event in ipairs({ "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN" }) do
		Client.Listen(event, Plates, function(_, who) if Plates.on and who == addonName then refuse() end end)
	end
	Live.Listen(Plates, changed)
	Theme.Changed:Listen(Plates, function() if Plates.on then redraw() end end)
end

-- How many units have a bar of the gallery now.
function Plates.Count()
	local n = 0
	for _ in pairs(bars) do n = n + 1 end
	return n
end

function Plates.Off()
	Plates.on = false
	for unit in pairs(bars) do remove(unit) end
	for frame in pairs(wanted) do giveBack(frame) end
	ns.Backdrop.Refresh()
end

-- Puts a bar over each unit that has a nameplate, and over those that come. False when the client has no nameplates to ask.
function Plates.On(size)
	if not (_G.C_NamePlate and C_NamePlate.GetNamePlateForUnit) then return false end
	Plates.Off()
	listen()
	Plates.on, Plates.size, refused = true, size or "md", false
	for i = 1, 40 do add("nameplate" .. i) end
	ns.Backdrop.Refresh()
	return true
end
