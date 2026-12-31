-- The slash command of the gallery and the list of what it can do.
local _, ns = ...
local Runner, Report, Panel, Look, Walk, Plates, L = ns.Runner, ns.Report, ns.Panel, ns.Look, ns.Walk, ns.Plates, ns.L
local Components, Tour, Measures, Frames, UnitFrames, Groups = ns.Components, ns.Tour, ns.Measures, ns.Frames, ns.UnitFrames, ns.Groups

local function say(text)
	print(L["PREFIX"]:format(text))
end

local function report(plain)
	Panel.Show(Report.Text(), plain)
	say(L["READY"])
end

local commands = {}

-- The windows of the look and of the components would take keys and hide what a check shows, and a walk changes the settings.
local function clear()
	Walk.Stop()
	Tour.Stop()
	Measures.Stop()
	Components.Close()
	Look.Close()
	Plates.Off()
	Frames.Off()
	UnitFrames.Off()
	Groups.Off()
end

function commands.help()
	say(L["HELP"])
	for i = 1, 17 do print(L["HELP_" .. i]) end
end

function commands.look(rest)
	if rest ~= "" and not Look.builders[rest:lower()] then return say(L["NO_PAGE"]:format(table.concat(Look.order, ", "))) end
	Panel.Close()
	Look.Open(rest ~= "" and rest:lower() or nil)
end

-- "part" lists the parts of the walk through the components, "part 2" begins or takes up the second.
function commands.part(rest)
	if rest == "" then return Tour.List() end
	Runner.Stop()
	Measures.Stop()
	Plates.Off()
	Frames.Off()
	UnitFrames.Off()
	Groups.Off()
	local n = tonumber(rest)
	if not (n and Tour.Start(n)) then say(L["NO_PART"]:format(#ns.Stops)) end
end

function commands.walk(rest)
	local part = rest:lower():match("^components%s*(.-)$")
	if part then return commands.part(part) end
	Measures.Stop()
	if rest ~= "" and not tonumber(rest) or not Walk.Start(tonumber(rest)) then say(L["NO_STOP"]:format(#Walk.Stops)) end
end

function commands.components(rest)
	Panel.Close()
	Runner.Stop()
	Measures.Stop()
	Walk.Stop()
	Tour.Stop()
	local name = rest ~= "" and Components.Find(rest) or nil
	if rest ~= "" and not name then return say(L["NO_COMPONENT"]:format(rest)) end
	Components.Open(name)
end

-- "plates" opens the page of the bars; "plates on", "plates on small" and "plates off" are the bars over the real units.
function commands.plates(rest)
	local word, size = rest:lower():match("^(%S*)%s*(.-)$")
	if word == "" then
		Panel.Close()
		Look.Open("bars")
	elseif word == "off" then
		Plates.Off()
		say(L["PLATES_OFF"])
	elseif word == "on" and (size == "" or size == "small") then
		if not Plates.On(size == "small" and "sm" or "md") then return say(L["PLATES_NONE"]) end
		say(L["PLATES_ON"]:format(Plates.Count()))
	else
		say(L["PLATES_HOW"])
	end
end

-- The look on frames that are not of the kit, and "frames off".
function commands.frames(rest)
	local word = rest:lower()
	if word == "off" then
		Frames.Off()
		return say(L[ns.Kit.Client.InCombat() and "FRAMES_OFF_FIGHT" or "FRAMES_OFF"])
	elseif word ~= "" then
		return say(L["FRAMES_HOW"])
	end
	clear()
	Runner.Stop()
	Panel.Close()
	say(L["FRAMES_BEGIN"])
	Frames.On()
end

-- The frames of units, and "units off".
function commands.units(rest)
	local word = rest:lower()
	if word == "off" then
		UnitFrames.Off()
		return say(L[ns.Kit.Client.InCombat() and "FRAMES_OFF_FIGHT" or "UNITS_OFF"])
	elseif word ~= "" then
		return say(L["UNITS_HOW"])
	end
	clear()
	Runner.Stop()
	Panel.Close()
	say(L["UNITS_BEGIN"])
	UnitFrames.On()
end

-- The frames of the units on the screen, and "groups off".
function commands.groups(rest)
	local word = rest:lower()
	if word == "off" then
		Groups.Off()
		return say(L[ns.Kit.Client.InCombat() and "GROUPS_OFF_FIGHT" or "GROUPS_OFF"])
	elseif word ~= "" then
		return say(L["GROUPS_HOW"])
	end
	clear()
	Runner.Stop()
	Panel.Close()
	say(L["GROUPS_BEGIN"])
	Groups.On()
end

-- The measures alone, again: they are taken after the lines of "auto" too.
function commands.measure()
	clear()
	Runner.Stop()
	Panel.Close()
	say(L["MEASURE_BEGINS"])
	Measures.Run(function() report() end)
end

function commands.auto()
	clear()
	Panel.Close()
	say(L["AUTO_BEGINS"])
	Runner.Auto(function() Measures.Run(function() report() end) end)
end

function commands.eye()
	clear()
	Runner.Eye(nil, function() report() end)
end

function commands.bars()
	clear()
	say(L["BARS_BEGIN"])
	Runner.Eye("bars", function() report() end)
end

function commands.line(rest)
	clear()
	local n = tonumber(rest)
	if not (n and Runner.Eye(n, function() report() end)) then say(L["NO_LINE"]:format(#ns.Checks)) end
end

-- "report plain": in the plain box, when the box of the kit does not work.
function commands.report(rest)
	report(rest:lower() == "plain")
end

function commands.paste()
	Panel.Show(Report.Paste())
end

function commands.stop()
	clear()
	Runner.Stop()
	say(L["STOPPED"])
end

SLASH_AZEROTHKITGALLERY1 = "/kitgallery"
SLASH_AZEROTHKITGALLERY2 = "/kitg"
SlashCmdList["AZEROTHKITGALLERY"] = function(message)
	local word, rest = message:match("^%s*(%S*)%s*(.-)%s*$")
	local command = commands[word:lower()] or commands.help
	command(rest)
end
