-- The first file of a folder that takes families of the kit: before its lists it puts in its `ns` the Kit of the core, which the first folder
-- gives the others. Nothing else. Without it, or with the kit of another tag, the files of the kit say so in words (ADR 0001, point 16).
local _, ns = ...
local core = _G.ExampleAddonCore
ns.core = core
ns.Kit = core and core.Kit
