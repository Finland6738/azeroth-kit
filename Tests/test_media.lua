-- UI/Media.lua: the paths of the media, and the font of the game in place of one that is not there.
local KIT = "Interface\\AddOns\\ExampleAddon\\Libs\\AzerothKit\\"
local GAME, NUMBERS = "Fonts\\FRIZQT__.TTF", "Fonts\\ARIALN.TTF"
local OUTFIT = KIT .. "Media\\Fonts\\Outfit-Regular.ttf"
local FILES = { "UI/ThemeData.lua", "UI/IconData.lua", "UI/MediaData.lua", "UI/Class.lua", "UI/Signal.lua", "UI/Client.lua",
	"UI/Media.lua" }

local made = 0
local function fontObject()
	made = made + 1
	return CreateFont("ExampleTestFont" .. made)
end

local function text() return CreateFrame("Frame", nil, UIParent):CreateFontString(nil, "ARTWORK") end

local function file(object) return (object:GetFont()) end

local function load(settings)
	settings = settings or { path = KIT }
	settings.prefix = "ExampleAddon"
	local ns = { KitSettings = settings }
	for _, one in ipairs(FILES) do Mock.Load(one, "ExampleAddon", ns) end
	return ns.Kit.Media, ns.Kit
end

describe("the files", function()
	it("write no global", function()
		local before = {}
		for name in pairs(_G) do before[name] = true end
		load()
		for name in pairs(_G) do truthy(before[name], "the global " .. tostring(name)) end
	end)
end)

describe("a font of the kit", function()
	it("is set on a font object, although it answers nothing", function()
		local Media, Kit = load()
		local object = fontObject()
		eq(Media.SetFont(object, "text", 13, "OUTLINE"), "kit")
		deepEq({ object:GetFont() }, { OUTFIT, 13, "OUTLINE" })
		eq(#Kit.Report, 0)
	end)

	it("reaches a text through a font object, since a text answers false and keeps its font", function()
		local Media, Kit = load()
		local one, two = text(), text()
		eq(one:SetFont(OUTFIT, 13, ""), false)
		isNil(file(one))
		eq(Media.SetFont(one, "text", 13), "kit")
		eq(file(one), OUTFIT)
		Media.SetFont(two, "text", 13)
		eq(one:GetFontObject(), two:GetFontObject(), "one object for one file, size and flags")
		Media.SetFont(two, "text", 14)
		truthy(one:GetFontObject() ~= two:GetFontObject())
		eq(#Kit.Report, 0)
	end)

	it("gives its place to the game's when it is not there, with one line in the report", function()
		Mock.MissingFile(OUTFIT)
		local Media, Kit = load()
		local object, one = fontObject(), text()
		eq(Media.SetFont(object, "text", 13), "game")
		deepEq({ object:GetFont() }, { GAME, 13, "" })
		eq(Media.SetFont(one, "text", 12), "game")
		eq(file(one), GAME)
		eq(Media.SetFont(one, "text", 12), "game")   -- the same file again: not tried again
		eq(#Kit.Report, 1)
		contains(Kit.Report[1], "Outfit-Regular.ttf")
		contains(Kit.Report[1], "GameFontNormal")
		eq(#Mock.errors, 0)
	end)

	it("is replaced by the game's font of its kind", function()
		Mock.MissingFile(KIT .. "Media\\Fonts\\JetBrainsMono-Regular.ttf")
		CreateFont("NumberFontNormal"):SetFont(NUMBERS, 12, "")
		local Media = load()
		local object = fontObject()
		eq(Media.SetFont(object, "number", 12), "game")
		eq(file(object), NUMBERS)
	end)

	it("is not used when the player chooses the font of the game", function()
		local Media, Kit = load()
		local object = fontObject()
		eq(Media.SetFont(object, "text", 13, "", "game"), "game")
		eq(file(object), GAME)
		eq(#Kit.Report, 0)
	end)

	it("can be the one a theme puts in its place", function()
		local Media = load()
		local object = fontObject()
		eq(Media.SetFont(object, { file = "Other-Bold", game = "GameFontNormal" }, 18), "kit")
		eq(file(object), KIT .. "Media\\Fonts\\Other-Bold.ttf")
	end)

	it("finds a font of the game without a font object of the game", function()
		_G.GameFontNormal = nil
		local Media, Kit = load()
		local object = fontObject()
		Media.SetFont(object, "text", 13, "", "game")
		eq(file(object), "Fonts\\FRIZQT__.TTF")
		_G.STANDARD_TEXT_FONT = "Fonts\\STANDARD.TTF"
		Media.SetFont(object, "text", 13, "", "game")
		eq(file(object), "Fonts\\STANDARD.TTF")
		eq(#Kit.Report, 0)
	end)
end)

describe("a font of another alphabet", function()
	local FOLDER = "Interface\\AddOns\\ExampleAddon\\Libs\\AzerothKitAlphabets"

	it("comes from the folder the addon names, with or without the last backslash", function()
		for _, folder in ipairs({ FOLDER, FOLDER .. "\\" }) do
			local Media = load({ path = KIT, alphabets = folder })
			local object = fontObject()
			eq(Media.SetAlphabetFont(object, "hangul", 13), "kit")
			eq(file(object), FOLDER .. "\\NotoSansKR-Regular.ttf")
		end
	end)

	it("is the game's, silently, when the addon left the fonts out", function()
		local Media, Kit = load()
		local object = fontObject()
		eq(Media.SetAlphabetFont(object, "cyrillic", 13), "game")
		eq(file(object), GAME)
		eq(#Kit.Report, 0)
	end)

	it("is the game's, with a line in the report, when the folder is named and the file is not there", function()
		Mock.MissingFile(FOLDER .. "\\NotoSansSC-Regular.ttf")
		local Media, Kit = load({ path = KIT, alphabets = FOLDER })
		eq(Media.SetAlphabetFont(text(), "hans", 13), "game")
		eq(#Kit.Report, 1)
	end)
end)

describe("an icon", function()
	local SMALL, LARGE = KIT .. "Media\\Icons\\icons_24.tga", KIT .. "Media\\Icons\\icons_48.tga"

	it("is a cell of the sheet that fits the size it is drawn at", function()
		local Media = load()
		deepEq({ Media.Icon("add") }, { LARGE, 0, 48 / 1024, 0, 48 / 2048 })
		deepEq({ Media.Icon("add", false, 16) }, { SMALL, 0, 24 / 512, 0, 24 / 1024 })
		eq(Media.Icon("add", false, 28), SMALL)
		eq(Media.Icon("add", false, 29), LARGE)
	end)

	it("counts its place by rows", function()
		local Media, Kit = load()
		local index, columns = Kit.IconData.places.refresh, Kit.IconData.columns
		local _, left, _, top = Media.Icon("refresh")
		eq(left, index % columns * 50 / 1024)
		eq(top, math.floor(index / columns) * 50 / 2048)
	end)

	it("is a square cell inside its sheet, for every name and form, though a sheet is higher than wide", function()
		local Media, Kit = load()
		local Icons, seen = Kit.IconData, 0
		for _, sheet in ipairs(Icons.sheets) do
			local pixels = sheet.upTo or 100
			for _, one in ipairs({ { Icons.places }, { Icons.filled, true }, { Icons.under, "under" } }) do
				for name in pairs(one[1]) do
					local file, left, right, top, bottom = Media.Icon(name, one[2], pixels)
					contains(file, sheet.file)
					truthy(left >= 0 and right <= 1 and top >= 0 and bottom <= 1, name .. " is outside its sheet")
					eq((right - left) * sheet.width, sheet.cell, name)
					eq((bottom - top) * sheet.height, sheet.cell, name)
					seen = seen + 1
				end
			end
		end
		truthy(seen > 800, "every cell of both sheets")
	end)

	it("is filled where there is a filled one", function()
		local Media, Kit = load()
		local plain, filled = { Media.Icon("star") }, { Media.Icon("star", true) }
		truthy(plain[2] ~= filled[2] or plain[4] ~= filled[4])
		deepEq({ Media.Icon("add", true) }, { Media.Icon("add") })
		eq(#Kit.Report, 0)
	end)

	it("gives the shape under a sign, and the usual drawing where there is none", function()
		local Media, Kit = load()
		local sign, under = { Media.Icon("ruler") }, { Media.Icon("ruler", "under") }
		truthy(sign[2] ~= under[2] or sign[4] ~= under[4])
		deepEq({ Media.Icon("star", "under") }, { Media.Icon("star") })
		eq(#Kit.Report, 0)
	end)

	it("that no sheet has is info, with a line in the report", function()
		local Media, Kit = load()
		deepEq({ Media.Icon("nothing_like_this") }, { Media.Icon("info") })
		eq(#Kit.Report, 1)
		contains(Kit.Report[1], "nothing_like_this")
	end)

	it("is there for every sign and state of the look", function()
		local _, Kit = load()
		local Look, places = Kit.ThemeData, Kit.IconData.places
		for sign, name in pairs(Look.signs) do notNil(places[name], sign .. ": " .. name) end
		local found = 0
		local function search(t)
			for key, value in pairs(t) do
				if key == "icon" and type(value) == "string" then
					found = found + 1
					notNil(places[value], value)
				elseif type(value) == "table" then
					search(value)
				end
			end
		end
		search(Look.states)
		truthy(found >= 3, "the states name their icons")
	end)
end)

describe("a shape", function()
	local function path(name) return KIT .. "Media\\Shapes\\" .. name .. ".tga" end

	it("is the piece of its radius", function()
		local Media = load()
		deepEq({ Media.Shape("fill", 8) }, { path("fill_8"), 7 })
		deepEq({ Media.Shape("ring", 16) }, { path("ring_16"), 15 })
		deepEq({ Media.Shape("ring2", 28) }, { path("ring2_28"), 28 })
		deepEq({ Media.Shape("fill", 3) }, { path("fill_4"), 4 })
		deepEq({ Media.Shape("fill", 0) }, { nil, 0 })
		deepEq({ Media.Shape("circle") }, { path("circle"), 0 })
		deepEq({ Media.Shape("shadow") }, { path("shadow"), 48 })
		deepEq({ Media.Shape("glow_l") }, { path("glow_l"), 56 })
		raises(function() Media.Shape("square", 8) end, "no shape")
	end)

	it("is a disc for what is round, as large as its height asks, and its edge is that of the height", function()
		local Media = load()
		deepEq({ Media.Shape("fill", "full", 6) }, { path("disc_16"), 7 })
		deepEq({ Media.Shape("fill", "full", 20) }, { path("disc_32"), 15 })
		deepEq({ Media.Shape("fill", "full", 32) }, { path("circle"), 31 })
		deepEq({ Media.Shape("ring", "full", 24) }, { path("round_24"), 15 })
		deepEq({ Media.Shape("ring2", "full", 40) }, { path("round2_40"), 31 })
		deepEq({ Media.Shape("ring", "full", 37) }, { path("round_40"), 31 }, "the nearest height")
	end)

	-- The client makes a picture smaller than its file whole (G13): the corner is `margin` at the height over the side of the file.
	it("is round at the ends for every height of the look", function()
		local Media, Kit = load()
		local sides, listed = { [path("circle")] = 64 }, {}
		for _, disc in ipairs(Kit.MediaData.discs) do sides[path(disc[2])] = disc[1] end
		for _, height in ipairs(Kit.MediaData.heights) do listed[height] = true end
		local focus = Kit.ThemeData.states.focus
		local out = 2 * (focus.ringWidth + focus.ringGap)
		local Look, seen = Kit.ThemeData, 0
		-- the sizes of a kind of thing that are written under another name; a scroll bar has none
		local sizedAs = { button = "control", segment = "control", radio = "checkbox" }
		for kind, radius in pairs(Look.radius) do
			for size, values in pairs(Look.sizes[sizedAs[kind] or kind] or {}) do
				if radius == "full" then
					local what = kind .. " " .. size
					local file, margin = Media.Shape("fill", "full", values.height)
					local side = sides[file]
					notNil(side, what .. ": " .. file)
					truthy(side >= values.height, what .. ": the disc is lower than it")
					near(margin * values.height / side, values.height / 2, 1, what)   -- a pixel of the file is left for the middle
					truthy(listed[values.height] and listed[values.height + out], what .. ": its edge and the ring around it are drawn for it")
					seen = seen + 1
				end
			end
		end
		eq(seen, 14, "button, segment, iconButton, badge, switch and radio in each size")
	end)

	it("has a piece for every radius of the look", function()
		local Media, Kit = load()
		for _, radius in ipairs(Kit.ThemeData.radii) do
			if radius ~= "full" and radius ~= 0 then
				local _, margin = Media.Shape("fill", radius)
				truthy(margin <= radius and margin >= radius - 1)
			end
		end
	end)
end)
