-- The slash command of the gallery and the list of what it can do.
local _, ns = ...
local Runner, Report, Panel, Look, Walk, Plates, L = ns.Runner, ns.Report, ns.Panel, ns.Look, ns.Walk, ns.Plates, ns.L

local function say(text)
	print(L["PREFIX"]:format(text))
end

local function report()
	Panel.Show(Report.Text())
	say(L["READY"])
end

local commands = {}

-- The windows of the look would take keys and hide what a check shows.
local function clear()
	Walk.Stop()
	Look.Close()
	Plates.Off()
end

function commands.help()
	say(L["HELP"])
	for i = 1, 11 do print(L["HELP_" .. i]) end
end

function commands.look(rest)
	if rest ~= "" and not Look.builders[rest:lower()] then return say(L["NO_PAGE"]:format(table.concat(Look.order, ", "))) end
	Panel.Close()
	Look.Open(rest ~= "" and rest:lower() or nil)
end

function commands.walk(rest)
	if rest ~= "" and not tonumber(rest) or not Walk.Start(tonumber(rest)) then say(L["NO_STOP"]:format(#Walk.Stops)) end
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

function commands.auto()
	clear()
	Panel.Close()
	say(L["AUTO_BEGINS"])
	Runner.Auto(report)
end

function commands.eye()
	clear()
	Runner.Eye(nil, report)
end

function commands.bars()
	clear()
	say(L["BARS_BEGIN"])
	Runner.Eye("bars", report)
end

function commands.line(rest)
	clear()
	local n = tonumber(rest)
	if not (n and Runner.Eye(n, report)) then say(L["NO_LINE"]) end
end

commands.report = report

function commands.paste()
	Panel.Show(Report.Paste())
end

function commands.stop()
	Walk.Stop()
	Plates.Off()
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
