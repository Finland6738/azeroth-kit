-- The slash command of the gallery and the list of what it can do.
local _, ns = ...
local Runner, Report, Panel, L = ns.Runner, ns.Report, ns.Panel, ns.L

local function say(text)
	print(L["PREFIX"]:format(text))
end

local function report()
	Panel.Show(Report.Text())
	say(L["READY"])
end

local commands = {}

function commands.help()
	say(L["HELP"])
	for i = 1, 8 do print(L["HELP_" .. i]) end
end

function commands.auto()
	Panel.Close()
	say(L["AUTO_BEGINS"])
	Runner.Auto(report)
end

function commands.eye()
	Runner.Eye(nil, report)
end

function commands.bars()
	say(L["BARS_BEGIN"])
	Runner.Eye("bars", report)
end

function commands.line(rest)
	local n = tonumber(rest)
	if not (n and Runner.Eye(n, report)) then say(L["NO_LINE"]) end
end

commands.report = report

function commands.paste()
	Panel.Show(Report.Paste())
end

function commands.stop()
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
