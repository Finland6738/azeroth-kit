-- What may be drawn on what (ThemeData.contrast), for the page of the colours. The theme engine lets these rules go when it loads, so
-- the .toc reads the data of the kit once before the engine does, and this file keeps them.
local _, ns = ...
ns.Contrast = ns.Kit.ThemeData.contrast
