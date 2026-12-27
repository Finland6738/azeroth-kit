-- The mock client: builds one client out of its parts. What it answers, and how sure that is: docs/client-facts.md.
--
-- Two tables make a client:
--   G      the globals of the game (`_G`). A plain table: `_G.Name` answers nil for what is not there, as in the game.
--   Mock   what the tests use to move the client (Mock.Advance, Mock.Secret, ...). The game has nothing like it.
-- The code under test runs in `Mock.env`, which reads and writes G but raises, with the file and the line, when a name that
-- is not there is read (docs/adr/0005).
--
-- Every part is a chunk run with (Mock, G, H), in the order of PARTS. H holds what the runner gives:
--   H.read(path)   the text of a file of the repository that is tested; H.readMock(name) one of this folder
--   H.lua          the plain Lua library, before any change (H.lua.type is the real `type`)
--   H.prefix       what stands before the path of a file in the game's AddOns folder ("" for an addon)
-- A part says at its top what it imitates. It uses its own locals of the plain library and never the methods of a string
-- (`s:find()`): the methods of strings belong to the client under test.
local H = ...
local lua = H.lua

local PARTS = {
	"environment.lua",   -- the Lua of the client: what it lacks, what it adds; the error for a missing name
	"bit.lua",
	"errors.lua",        -- the error handler, securecall, hooksecurefunc, debugstack
	"secrets.lua",
	"clock.lua",         -- time, and the loop of the frames
	"timers.lua",
	-- Widgets. A part makes what it needs from the parts before it; OnUpdate runs from Mock.OnFrame, after the timers.
	"client_methods.lua", -- the names of the methods the client has
	"objects.lua",        -- what every widget is made of: types, methods, scripts
	"layout.lua",         -- points, sizes, the screen
	"frames.lua",         -- CreateFrame, showing, events, windows; UIParent and Minimap
	"textures.lua",
	"fonts.lua",          -- font objects, font strings, the measure of a text
	"controls.lua",       -- buttons, edit box, slider, status bar, scroll frame
	"special.lua",        -- SimpleHTML, message frame, cooldown, GameTooltip
	"animations.lua",
	"input.lua",          -- mouse and keyboard of the test, Escape
	"combat.lua",         -- combat, secure frames, protected calls
	"units.lua",          -- the names of the units
}

-- Builds a new client in the two tables, which are emptied first: who holds `Mock` or `_G` keeps a good reference.
return function(Mock, G)
	for _, t in lua.ipairs({ Mock, G }) do
		lua.setmetatable(t, nil)
		for key in lua.pairs(t) do t[key] = nil end
	end
	for _, name in lua.ipairs(PARTS) do
		local chunk, err = lua.loadstring(H.readMock(name), "@Mock/" .. name)
		if not chunk then lua.error(err, 0) end
		chunk(Mock, G, H)
	end
	return Mock, G
end
