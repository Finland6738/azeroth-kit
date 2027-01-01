-- The number of this copy of the kit: its tag, without the v. Between two releases it is that of the last one. Lua 5.1. GPL-3.0.
-- The first file of each list of a family asks for it, so that a family in another folder takes only the core of its version
-- (docs/adr/0001-how-the-kit-reaches-an-addon.md, point 16). tools/check_structure.py keeps them and CHANGELOG.md in step, and
-- `release_notes.py --promote` writes the new number in all of them. Written for the kit.
local _, ns = ...
ns.Kit = ns.Kit or {}
ns.Kit.version = "1.0.0"
