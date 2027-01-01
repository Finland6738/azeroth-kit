-- The first folder: the window of the addon, and the door of the reports.
local _, ns = ...
local L = ns.L
local main

-- What the other folders of the addon work on. The name is the addon's own: the kit writes no global.
ExampleAddonCore = ns

function ns.ShowMain()
	main = main or ns.Kit.Widgets.Window(UIParent, { id = "main", title = L["TITLE"], minWidth = 320, minHeight = 240 })
	main:Open()
	return main
end

-- The game loads the folder of the reports the first time they are asked, with the tables and the charts of the kit.
function ns.OpenReports()
	if not ns.ShowReports then
		local loaded, why = C_AddOns.LoadAddOn("ExampleAddon_Reports")
		if not loaded then return print(L["NO_REPORTS"]:format(tostring(why))) end
	end
	if ns.ShowReports then return ns.ShowReports() end
end
