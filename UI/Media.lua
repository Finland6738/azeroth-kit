-- The media of the kit: fonts, icons and shapes, as paths built from ns.KitSettings.path (K2.4). A service (layer 2 of ADR 0006).
-- A text gets its font through a font object, always (X10). A font file that is not there gives its place to the font of the game,
-- with one line in ns.Kit.Report and no error.
-- It is loaded after ThemeData.lua, IconData.lua, MediaData.lua and Client.lua. Lua 5.1. GPL-3.0. Written for the kit.
local _, ns = ...
ns.Kit = ns.Kit or {}

local Media = {}
ns.Kit.Media = Media
-- Lines for who looks for a fault (the report of the gallery, K2.7). No widget shows them to the player.
ns.Kit.Report = ns.Kit.Report or {}

local Data = ns.Kit.MediaData
local Theme = ns.Kit.ThemeData
local Icons = ns.Kit.IconData
local Client = ns.Kit.Client
local floor = math.floor

local said = {}
local function report(line)
	if said[line] then return end
	said[line] = true
	ns.Kit.Report[#ns.Kit.Report + 1] = line
end

-- --- what the kit asks -------------------------------------------------------------------------------------------------------

-- The path of a file of the kit. `folder` is a key of MediaData.folders.
function Media.Path(folder, file)
	return ns.KitSettings.path .. Data.folders[folder] .. file
end

-- The font objects of the kit for a text that was given a file and no object: one for each file, size and flags.
local made, count = {}, 0

local function objectFor(file, size, flags)
	local key = file .. "\1" .. size .. "\1" .. flags
	local object = made[key]
	if object == nil then
		count = count + 1
		object = CreateFont(ns.KitSettings.prefix .. "KitFile-" .. count)
		if not Client.SetFont(object, file, size, flags) then object = false end
		made[key] = object
	end
	return object
end

-- Gives `target` the file: a font object takes it itself; a text (a FontString, an edit box) takes a font object that has it,
-- because SetFont of a font string can keep its old font (X2). False when the client did not take the file.
local function give(target, file, size, flags)
	if target:GetObjectType() == "Font" then return Client.SetFont(target, file, size, flags) end
	local object = objectFor(file, size, flags)
	if not object then return false end
	target:SetFontObject(object)
	return true
end

-- Sets `file` when it is there, else the game's font `name`, with a line in the report.
local function setFile(target, file, name, size, flags)
	flags = flags or ""
	if file and give(target, file, size, flags) then return "kit" end
	if file then report("the font " .. file .. " is not there: " .. name .. " takes its place") end
	give(target, Client.GameFont(name, Data.lastFont), size, flags)
	return "game"
end

-- Sets the font of `object`, a font object or a text. `font` is an id of ThemeData.fonts, or the whole { file, game } a theme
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
-- of the screen, chooses the sheet; without it the large one. `form` true gives the filled drawing of a name that has one,
-- "under" the larger shape that is drawn dark beneath it, and the usual one of a name that has not. An unknown name gives "info", with a line in the report.
function Media.Icon(name, form, pixels)
	local index = form and Icons[form == "under" and "under" or "filled"][name] or Icons.places[name]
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

-- The disc for a thing `height` points high: a quarter larger, because a point is often more than a pixel.
local function discFor(height)
	local disc
	for _, one in ipairs(Data.discs) do
		disc = one
		if one[1] >= height * 1.25 then break end
	end
	return disc
end

-- What is round at its ends: a disc, or its edge. For a height that is not in the list the nearest: as round, its line a little thinner or
-- thicker. Over 64 points, the largest disc, the ends are no longer half the height; nothing of the kit is.
local function round(kind, height)
	local file = Data.rounds[kind]
	if not file then
		local disc = discFor(height)
		return disc[2], disc[1] / 2 - 1
	end
	local nearest = Data.heights[1]
	for _, one in ipairs(Data.heights) do
		if math.abs(one - height) < math.abs(nearest - height) then nearest = one end
	end
	return file .. nearest, discFor(nearest)[1] / 2 - 1
end

-- The texture of a shape and the margin of its nine slices, in pixels of the file. `kind` is "fill", "ring" (1 point) or "ring2"
-- (2 points) with `radius`: a number, or "full" with the `height` it is half of. The piece is the largest that is not over the
-- radius (the smallest under it). A radius of 0 has no piece, only a plain colour. Or `kind` is "circle", "shadow", "glow_s" or
-- "glow_l", alone.
function Media.Shape(kind, radius, height)
	local file, margin = kind, Data.pieces[kind]
	if not margin then
		assert(Data.nine[kind], "no shape of this name")
		if radius == 0 then return nil, 0 end
		if radius == "full" then
			file, margin = round(kind, height)
		else
			local at = 1
			for i, one in ipairs(Data.radii) do
				if one <= radius then at = i end
			end
			file, margin = kind .. "_" .. Data.radii[at], Data.margins[at]
		end
	end
	return Media.Path("shapes", file .. ".tga"), margin
end
