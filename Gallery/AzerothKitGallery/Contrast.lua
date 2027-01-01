-- What may be drawn on what (ThemeData.contrast), for the page of the colours. The theme engine lets these rules go when it loads, so
-- this file, which the .toc names before the kit, makes the table of the kit and hears what is written in it: the first name after ThemeData
-- (`version` comes before it) comes when the data is whole and the engine is not there yet. Then nothing is heard any more. No file of the kit is loaded for it.
local _, ns = ...
ns.Kit = setmetatable({}, { __newindex = function(kit, name, value)
	rawset(kit, name, value)
	if name == "ThemeData" or not rawget(kit, "ThemeData") then return end
	ns.Contrast = kit.ThemeData.contrast
	setmetatable(kit, nil)
end })
