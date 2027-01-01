-- The walk through the components (/kitg part): parts of a few minutes each, done on any day and in any order. Each stop opens what is to
-- be looked at (Stops.lua), in the theme and at the scale that matter there, says what to do and what should be seen, and takes "as it
-- should be", "not as it should be" or "skip", with a note. The panel is that of the walk through the look (Walk.lua). The answers are kept
-- in the saved variable with the day and the version, so that one report has them all (Report.lua). What the player had chosen comes back at
-- the end of a part, when it is broken off, and after a /reload in the middle.
local _, ns = ...
local Kit = ns.Kit
local Client, Settings, Widgets = Kit.Client, Kit.Settings, Kit.Widgets
local Walk, Kept, Showcase, Panel, Pointer, L = ns.Walk, ns.Kept, ns.Showcase, ns.Panel, ns.Pointer, ns.L

local Tour = {}
ns.Tour = Tour

-- How a stop looks when it does not say otherwise: its own `theme`, `scale` and so on take the place of these.
local LOOK = { theme = "nebula", palette = "standard", highContrast = false, effects = true, animations = true, font = "kit",
	textSize = 100, scale = 100, activeColour = "teal" }
local ORDER = { "theme", "palette", "highContrast", "effects", "animations", "font", "textSize", "scale",
	"activeColour" }

local panel
local lines, keys = {}, {}   -- what the game said at this stop: key -> words, and the keys in the order they came
Tour.running = nil           -- { part = n, stop = n } while a part goes on

local function say(text) print(L["PREFIX"]:format(text)) end

local function store()
	local saved = ns.Saved()
	saved.tour = saved.tour or {}
	saved.tour.answers = saved.tour.answers or {}
	return saved.tour
end

-- The answer given at a stop, of this day or of another: nothing when there is none.
function Tour.Result(part, stop)
	local answers = store().answers[part.id]
	return answers and answers[stop.id]
end

-- How many stops of a part have an answer.
function Tour.Done(part)
	local n = 0
	for _, stop in ipairs(part.stops) do
		if Tour.Result(part, stop) then n = n + 1 end
	end
	return n
end

local function current()
	local run = Tour.running
	local part = ns.Stops[run.part]
	return part, part.stops[run.stop]
end

-- --- the stage: what a stop opens -------------------------------------------------------------------------------------------

local Stage = { cleanups = {} }
Tour.Stage = Stage

-- Puts `fn` away for when the stop is left: the last is called first.
function Stage.Later(fn) Stage.cleanups[#Stage.cleanups + 1] = fn end

-- A component that goes away with the stop. One that was released already, and perhaps used again, is left alone.
function Stage.Keep(widget)
	local life = widget.kit.options
	Stage.Later(function()
		if widget.kit.options == life and not widget.kit.released then widget:Release() end
	end)
	return widget
end

function Stage.Make(name, parent, options) return Stage.Keep(Widgets[name](parent, options)) end

-- A window of the kit for the stop, at `place` ({ x, y, width, height } from the middle of the screen). After the /reload that a stop asks,
-- the place is the one that was kept.
function Stage.Window(options, place)
	options.id = options.id or "gallery-stage"
	if place and not Stage.resumed then Settings.Set("window." .. options.id, place) end
	local window = Stage.Keep(Widgets.Window(UIParent, options))
	Stage.main = Stage.main or window
	return window
end

function Stage.Clear()
	local cleanups = Stage.cleanups
	Stage.cleanups = {}
	for i = #cleanups, 1, -1 do
		local ok, wrong = pcall(cleanups[i])
		if not ok then Showcase.Failed("clearing a stop", wrong) end
	end
	Stage.main, Stage.paste = nil, nil
end

local paint

-- What the game, or the gallery, saw at this stop, under what to do. The same `key` replaces what it said.
function Stage.Note(key, text)
	if not lines[key] then keys[#keys + 1] = key end
	lines[key] = text
	if paint then paint() end
end

local function heard()
	local out = {}
	for i, key in ipairs(keys) do out[i] = lines[key] end
	return out
end

-- --- the panel --------------------------------------------------------------------------------------------------------------

paint = function()
	if not (Tour.running and panel) then return end
	local part, stop = current()
	panel.title:SetText(L["TOUR_STOP_OF"]:format(Tour.running.part, Tour.running.stop, #part.stops))
	panel.where:SetText(L["PART_" .. part.id])
	panel.look:SetText(L["TOUR_" .. part.id .. "_" .. stop.id])
	local done = Tour.Result(part, stop)
	panel.done:SetText(done and L["TOUR_ANSWERED_" .. done.mark] or "")
	panel.heard:SetText(table.concat(heard(), "\n"))
end

local function sceneOf(stop)
	local ok, wrong = pcall(stop.scene, Stage)
	if ok then return end
	Showcase.Failed("the stop " .. stop.id, wrong)
	Stage.Note("failed", L["TOUR_FAILED"])
end

-- Stop `n` of part `p`: its look, its scene and the panel. `resumed`: after the /reload the stop asked.
function Tour.Go(p, n, resumed)
	local part = ns.Stops[p]
	local stop = part.stops[n]
	ns.Components.Close()
	Stage.Clear()
	Tour.running = { part = p, stop = n }
	store().running = { part = part.id, stop = stop.id, reload = stop.reload or nil }
	for _, key in ipairs(ORDER) do
		local want = stop[key]
		if want == nil then want = LOOK[key] end
		if Settings.Get(key) ~= want then Settings.Set(key, want) end
	end
	lines, keys, Stage.resumed = {}, {}, resumed
	ns.Backdrop.World(part.world)   -- there the player picks a creature and fights it
	ns.Backdrop.Want("tour", true)
	panel:Show()
	paint()
	sceneOf(stop)
	if stop.watch then
		Pointer.Watch(Stage.main, stop.watch == "note" and panel.note or nil)
		Stage.Later(Pointer.Stop)
	end
	local done = Tour.Result(part, stop)
	panel.note:SetText(done and done.note or "")
	paint()
end

local listening

-- What the game says while a stop goes on: a fight, another scale.
local function listen()
	if listening then return end
	listening = true
	local function scaled()
		if Tour.running then Stage.Note("scale", L["HEARD_SCALE"]:format(("%.2f"):format(UIParent:GetScale()))) end
	end
	Client.Listen("UI_SCALE_CHANGED", Tour, scaled)
	Client.Listen("DISPLAY_SIZE_CHANGED", Tour, scaled)
	Client.Listen("PLAYER_REGEN_DISABLED", Tour, function()
		if Tour.running then Stage.Note("fight", L["HEARD_FIGHT"]) end
	end)
	Client.Listen("PLAYER_REGEN_ENABLED", Tour, function()
		if Tour.running and lines.fight then Stage.Note("fight", L["HEARD_FIGHT_OVER"]) end
	end)
end

-- Begins part `p`, or takes it up at its first stop with no answer. False when there is no such part.
function Tour.Start(p, resumed, at)
	local part = ns.Stops[p]
	if not part then return false end
	Walk.Stop()
	Panel.Close()
	ns.Look.Close()
	Kept.Take()
	listen()
	panel = Walk.Panel(Tour.mode, "FULLSCREEN_DIALOG", L["AS_SHOULD"], L["NOT_AS_SHOULD"])
	if not at then
		at = 1
		for i, stop in ipairs(part.stops) do
			if not Tour.Result(part, stop) then
				at = i
				break
			end
		end
	end
	Tour.Go(p, at, resumed)
	return true
end

-- The panel and the scene away, and what the player had chosen back. The answers stay.
function Tour.Stop()
	if not Tour.running then return end
	ns.Components.Close()
	Stage.Clear()
	Tour.running = nil
	store().running, store().place = nil, nil
	ns.Backdrop.Want("tour", false)
	ns.Backdrop.World(false)
	panel:Hide()
	Kept.Back()
end

-- `mark`: "yes", "no" or "skip".
function Tour.Answer(mark)
	local run = Tour.running
	local part, stop = current()
	local note = panel.note:GetText()
	if stop.check then stop.check(Stage) end
	local answers = store().answers
	answers[part.id] = answers[part.id] or {}
	local got = heard()
	if stop.watch then
		for _, line in ipairs(Pointer.Lines()) do got[#got + 1] = line end
	end
	if stop.lines then
		for _, line in ipairs(stop.lines()) do got[#got + 1] = line end
	end
	answers[part.id][stop.id] = { mark = mark, note = note, got = got, day = date("%Y-%m-%d"), version = ns.Version() }
	panel.note:ClearFocus()
	if run.stop < #part.stops then
		ns.Report.Text()
		return Tour.Go(run.part, run.stop + 1)
	end
	Tour.Stop()
	say(L["TOUR_PART_DONE"]:format(L["PART_" .. part.id]))
	Tour.List()
	Panel.Show(ns.Report.Text())
end

-- The parts, how long each takes and what is done, in the chat.
function Tour.List()
	say(L["TOUR_LIST"])
	for i, part in ipairs(ns.Stops) do
		print(L["TOUR_LINE"]:format(i, L["PART_" .. part.id], Tour.Done(part), #part.stops, part.minutes))
	end
end

Tour.mode = {
	answer = function(mark) Tour.Answer(mark) end,
	back = function() Tour.Go(Tour.running.part, math.max(Tour.running.stop - 1, 1)) end,
	again = function() Tour.Go(Tour.running.part, Tour.running.stop) end,
	stop = function() Tour.Stop() end,
}

-- --- a /reload --------------------------------------------------------------------------------------------------------------

-- Where the window of the stop is now, in the points of the screen.
local function rect()
	local window = Stage.main
	if not window then return end
	local scale = window:GetEffectiveScale()
	local left, top = window:GetLeft(), window:GetTop()
	if not (left and top) then return end
	return { left * scale, top * scale, window:GetWidth() * scale, window:GetHeight() * scale }
end

local function compare(before)
	local now = rect()
	if not now then return end
	local same = true
	for i = 1, 4 do same = same and math.abs(now[i] - before[i]) < 2 end
	Stage.Note("place", L[same and "TOUR_PLACE_SAME" or "TOUR_PLACE_MOVED"])
end

-- At the entry: the stop that asked the /reload goes on; a walk that was cut short gives back what the player had chosen.
local function entered()
	local tour = store()
	local run, place = tour.running, tour.place
	tour.place = nil
	if run and run.reload then
		for p, part in ipairs(ns.Stops) do
			for n, stop in ipairs(part.stops) do
				if part.id == run.part and stop.id == run.stop then
					-- a moment after the entry, when the screen has its size
					return C_Timer.After(1, function()
						Tour.Start(p, true, n)
						if place then C_Timer.After(0.5, function() compare(place) end) end
					end)
				end
			end
		end
	end
	tour.running = nil
	if Kept.Back() then say(L["TOUR_BROKEN"]) end
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_LOGOUT")
events:SetScript("OnEvent", function(_, event)
	if event == "PLAYER_LOGIN" then
		entered()
	elseif Tour.running then
		store().place = rect()
	end
end)
