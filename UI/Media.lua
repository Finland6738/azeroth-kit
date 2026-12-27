-- The media of the kit: fonts, icons and shapes, as paths built from ns.KitSettings.path (K2.4). A service (layer 2 of ADR 0006).
-- A font file that does not load gives its place to the font of the game, with one line in ns.Kit.Report and no error.
-- It is loaded after ThemeData.lua, IconData.lua and MediaData.lua. Lua 5.1. GPL-3.0.
--
-- Written for the kit. How a font file is tried comes from UI/Theme.lua of Azeroth Threatwarden, same owner, GPL-3.0: on this
-- client SetFont of a FONT OBJECT answers nothing, so its answer never says that a file failed; a FontString answers.
local _, ns = ...
ns.Kit = ns.Kit or {}

local Media = {}
ns.Kit.Media = Media
-- Lines for who looks for a fault (the report of the gallery, K2.7). No widget shows them to the player.
ns.Kit.Report = ns.Kit.Report or {}

local Data = ns.Kit.MediaData
local Theme = ns.Kit.ThemeData
local Icons = ns.Kit.IconData
local floor = math.floor

local said = {}
local function report(line)
	if said[line] then return end
	said[line] = true
	ns.Kit.Report[#ns.Kit.Report + 1] = line
end

-- --- the client ------------------------------------------------------------------------------------------------------------
-- Every call of the client is in these two, until the ground of K2.3 takes them (ADR 0006, point 2).

-- The file of a font object of the game.
local function gameFile(name)
	local object = _G[name]
	local file = object and object:GetFont()
	if type(file) ~= "string" then file = _G.STANDARD_TEXT_FONT end
	return type(file) == "string" and file or Data.lastFont
end

local probe   -- a FontString that is never shown

local function samePath(a, b)
	return a:gsub("/", "\\"):lower() == b:gsub("/", "\\"):lower()
end

local tried = {}   -- file -> whether it loads

-- Whether a font file loads. `known` is a file that does, set first so that a failure cannot be read back as a success.
local function loads(file, known)
	if tried[file] ~= nil then return tried[file] end
	if not probe then
		if not _G.UIParent then return true end   -- nothing to try it on: trusted, and tried again the next time
		probe = _G.UIParent:CreateFontString(nil, "OVERLAY")
	end
	probe:SetFont(known, 12, "")
	local done, ok = pcall(probe.SetFont, probe, file, 12, "")
	if not done then
		ok = false
	elseif type(ok) ~= "boolean" then   -- no answer: read it back, and trust the file when that says nothing either
		local got = probe:GetFont()
		ok = type(got) ~= "string" or samePath(got, file)
	end
	tried[file] = ok
	return ok
end

-- --- what the kit asks -------------------------------------------------------------------------------------------------------

-- The path of a file of the kit. `folder` is a key of MediaData.folders.
function Media.Path(folder, file)
	return ns.KitSettings.path .. Data.folders[folder] .. file
end

-- Sets `file` when it loads, else the game's font `name`, with a line in the report.
local function setFile(object, file, name, size, flags)
	local game = gameFile(name)
	if file and loads(file, game) then
		object:SetFont(file, size, flags or "")
		return "kit"
	end
	if file then report("the font " .. file .. " did not load: " .. name .. " takes its place") end
	object:SetFont(game, size, flags or "")
	return "game"
end

-- Sets the font of `object`, a font object or a FontString. `font` is an id of ThemeData.fonts, or the whole { file, game } a theme
-- puts in its place. `choice` is the setting *font*: with "game" the kit's file is not used. Gives "kit" or "game".
function Media.SetFont(object, font, size, flags, choice)
	local spec = type(font) == "table" and font or assert(Theme.fonts[font], "no font of this name")
	local file
	if choice ~= "game" then file = Media.Path("fonts", spec.file .. ".ttf") end
	return setFile(object, file, spec.game, size, flags)
end

-- The same for a text in another alphabet: `script` is a key of MediaData.alphabets. An addon without ns.KitSettings.alphabets
-- left those fonts out: the game's font, and nothing in the report.
function Media.SetAlphabetFont(object, script, size, flags, choice)
	local name = assert(Data.alphabets[script], "no alphabet of this name")
	local folder, file = ns.KitSettings.alphabets, nil
	if folder and choice ~= "game" then
		if not folder:find("[\\/]$") then folder = folder .. "\\" end
		file = folder .. name .. ".ttf"
	end
	return setFile(object, file, Theme.fonts.text.game, size, flags)
end

-- The sheet of an icon and its cell, as the arguments of SetTexture and SetTexCoord. `pixels`, the side it is drawn at in pixels
-- of the screen, chooses the sheet; without it the large one. `filled` gives the filled drawing of a name that has one, and the
-- usual one of a name that has not. An unknown name gives "info", with a line in the report.
function Media.Icon(name, filled, pixels)
	local index = filled and Icons.filled[name] or Icons.places[name]
	if not index then
		report("no icon named " .. tostring(name) .. ": info takes its place")
		index = Icons.places.info
	end
	local sheet
	for _, one in ipairs(Icons.sheets) do
		sheet = one
		if pixels and one.upTo and pixels <= one.upTo then break end
	end
	local column, row = index % Icons.columns, floor(index / Icons.columns)
	local x, y = column * sheet.pitch, row * sheet.pitch
	return Media.Path("icons", sheet.file .. ".tga"),
		x / sheet.width, (x + sheet.cell) / sheet.width, y / sheet.height, (y + sheet.cell) / sheet.height
end

-- The texture of a shape and the margin of its nine slices, in pixels of the file. `kind` is "fill", "ring" (1 point) or "ring2"
-- (2 points) with `radius`: a number, or "full" with the `height` it is half of. The piece is the largest that is not over the
-- radius (the smallest under it). A radius of 0 has no piece, only a plain colour. Or `kind` is "circle", "shadow", "glow_s" or
-- "glow_l", alone.
function Media.Shape(kind, radius, height)
	local margin = Data.pieces[kind]
	if margin then return Media.Path("shapes", kind .. ".tga"), margin end
	assert(Data.nine[kind], "no shape of this name")
	if radius == "full" then radius = floor(height / 2) end
	if radius == 0 then return nil, 0 end
	local piece = Data.radii[1]
	for _, one in ipairs(Data.radii) do
		if one <= radius then piece = one end
	end
	return Media.Path("shapes", kind .. "_" .. piece .. ".tga"), piece
end
