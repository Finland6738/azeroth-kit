-- UI/Media.lua: the paths of the media, and the font of the game in place of one that does not load. The mock client has no frames
-- yet (K1.4), so a FontString, a font object and UIParent are small stand-ins here.
local KIT = "Interface\\AddOns\\ExampleAddon\\Libs\\AzerothKit\\"
local GAME, NUMBERS = "Fonts\\GAME.TTF", "Fonts\\NUMBERS.TTF"
local OUTFIT = KIT .. "Media\\Fonts\\Outfit-Regular.ttf"
local FILES = { "UI/ThemeData.lua", "UI/IconData.lua", "UI/MediaData.lua", "UI/Class.lua", "UI/Signal.lua", "UI/Client.lua",
	"UI/Media.lua" }

-- A font object of the client: its SetFont answers nothing.
local function fontObject(file)
	local one = { file = file }
	function one:SetFont(path, size, flags) self.file, self.size, self.flags = path, size, flags end
	function one:GetFont() return self.file, self.size, self.flags end
	return one
end

-- A FontString: it keeps the file unless `missing` has it, and answers, or says nothing when `silent`.
local function fontString(missing, silent)
	local one = { tried = {} }
	function one:SetFont(path)
		self.tried[#self.tried + 1] = path
		if not missing[path] then self.file = path end
		if not silent then return not missing[path] end
	end
	function one:GetFont() return self.file end
	return one
end

-- The client the font functions ask, with `probe` as the FontString of UIParent (none: no UIParent).
local function standIns(probe)
	_G.GameFontNormal, _G.NumberFontNormal = fontObject(GAME), fontObject(NUMBERS)
	_G.UIParent = probe and { CreateFontString = function() return probe end } or nil
end

local function load(settings)
	local ns = { KitSettings = settings or { path = KIT } }
	for _, file in ipairs(FILES) do Mock.Load(file, "ExampleAddon", ns) end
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
	it("is set when it loads, although the font object answers nothing", function()
		standIns(fontString({}))
		local Media, Kit = load()
		local object = fontObject()
		eq(Media.SetFont(object, "text", 13, "OUTLINE"), "kit")
		eq(object.file, OUTFIT)
		eq(object.size, 13)
		eq(object.flags, "OUTLINE")
		eq(#Kit.Report, 0)
	end)

	it("gives its place to the game's when it does not load, with one line in the report", function()
		standIns(fontString({ [OUTFIT] = true }))
		local Media, Kit = load()
		local object = fontObject()
		eq(Media.SetFont(object, "text", 13), "game")
		eq(object.file, GAME)
		eq(object.flags, "")
		eq(Media.SetFont(object, "text", 12), "game")
		eq(#Kit.Report, 1)
		contains(Kit.Report[1], "Outfit-Regular.ttf")
		contains(Kit.Report[1], "GameFontNormal")
		eq(#Mock.errors, 0)
	end)

	it("is replaced by the game's font of its kind", function()
		standIns(fontString({ [KIT .. "Media\\Fonts\\JetBrainsMono-Regular.ttf"] = true }))
		local Media = load()
		local object = fontObject()
		eq(Media.SetFont(object, "number", 12), "game")
		eq(object.file, NUMBERS)
	end)

	it("does not load when trying it is an error", function()
		local probe = fontString({})
		function probe:SetFont(path)
			if path == OUTFIT then error("no such file") end
			return true
		end
		standIns(probe)
		local Media, Kit = load()
		eq(Media.SetFont(fontObject(), "text", 13), "game")
		eq(#Kit.Report, 1)
	end)

	it("is read back when the FontString answers nothing", function()
		standIns(fontString({ [OUTFIT] = true }, true))
		local Media = load()
		local object = fontObject()
		eq(Media.SetFont(object, "text", 13), "game")
		eq(object.file, GAME)
		eq(Media.SetFont(object, "text-medium", 13), "kit")
	end)

	it("is read back with other slashes and capitals", function()
		local probe = fontString({}, true)
		function probe:GetFont() return (self.file:gsub("\\", "/"):upper()) end
		standIns(probe)
		local Media = load()
		eq(Media.SetFont(fontObject(), "title", 18), "kit")
	end)

	it("is trusted when nothing says whether it loaded", function()
		local probe = fontString({}, true)
		function probe:GetFont() return nil end
		standIns(probe)
		local Media, Kit = load()
		eq(Media.SetFont(fontObject(), "text", 13), "kit")
		eq(#Kit.Report, 0)
	end)

	it("is trusted while there is nothing to try it on, and tried later", function()
		standIns(nil)
		local Media = load()
		eq(Media.SetFont(fontObject(), "text", 13), "kit")
		standIns(fontString({ [OUTFIT] = true }))
		eq(Media.SetFont(fontObject(), "text", 13), "game")
	end)

	it("is tried once for each file", function()
		local probe = fontString({})
		standIns(probe)
		local Media = load()
		for _ = 1, 3 do Media.SetFont(fontObject(), "text", 13) end
		eq(#probe.tried, 2)   -- the game's file first, then the file
	end)

	it("is not used when the player chooses the font of the game", function()
		local probe = fontString({})
		standIns(probe)
		local Media, Kit = load()
		local object = fontObject()
		eq(Media.SetFont(object, "text", 13, "", "game"), "game")
		eq(object.file, GAME)
		eq(#probe.tried, 0)
		eq(#Kit.Report, 0)
	end)

	it("can be the one a theme puts in its place", function()
		standIns(fontString({}))
		local Media = load()
		local object = fontObject()
		eq(Media.SetFont(object, { file = "Other-Bold", game = "GameFontNormal" }, 18), "kit")
		eq(object.file, KIT .. "Media\\Fonts\\Other-Bold.ttf")
	end)

	it("finds a font of the game without a font object", function()
		_G.UIParent, _G.GameFontNormal = nil, nil
		local Media, Kit = load()
		local object = fontObject()
		Media.SetFont(object, "text", 13, "", "game")
		eq(object.file, "Fonts\\FRIZQT__.TTF")
		_G.STANDARD_TEXT_FONT = "Fonts\\STANDARD.TTF"
		Media.SetFont(object, "text", 13, "", "game")
		eq(object.file, "Fonts\\STANDARD.TTF")
		eq(#Kit.Report, 0)
	end)
end)

describe("a font of another alphabet", function()
	local FOLDER = "Interface\\AddOns\\ExampleAddon\\Libs\\AzerothKitAlphabets"

	it("comes from the folder the addon names, with or without the last backslash", function()
		standIns(fontString({}))
		for _, folder in ipairs({ FOLDER, FOLDER .. "\\" }) do
			local Media = load({ path = KIT, alphabets = folder })
			local object = fontObject()
			eq(Media.SetAlphabetFont(object, "hangul", 13), "kit")
			eq(object.file, FOLDER .. "\\NotoSansKR-Regular.ttf")
		end
	end)

	it("is the game's, silently, when the addon left the fonts out", function()
		standIns(fontString({}))
		local Media, Kit = load()
		local object = fontObject()
		eq(Media.SetAlphabetFont(object, "cyrillic", 13), "game")
		eq(object.file, GAME)
		eq(#Kit.Report, 0)
	end)

	it("is the game's, with a line in the report, when the folder is named and the file is not there", function()
		standIns(fontString({ [FOLDER .. "\\NotoSansSC-Regular.ttf"] = true }))
		local Media, Kit = load({ path = KIT, alphabets = FOLDER })
		eq(Media.SetAlphabetFont(fontObject(), "hans", 13), "game")
		eq(#Kit.Report, 1)
	end)
end)

describe("an icon", function()
	local SMALL, LARGE = KIT .. "Media\\Icons\\icons_24.tga", KIT .. "Media\\Icons\\icons_48.tga"

	it("is a cell of the sheet that fits the size it is drawn at", function()
		local Media = load()
		deepEq({ Media.Icon("add") }, { LARGE, 0, 48 / 1024, 0, 48 / 1024 })
		deepEq({ Media.Icon("add", false, 16) }, { SMALL, 0, 24 / 512, 0, 24 / 512 })
		eq(Media.Icon("add", false, 28), SMALL)
		eq(Media.Icon("add", false, 29), LARGE)
	end)

	it("counts its place by rows", function()
		local Media, Kit = load()
		local index, columns = Kit.IconData.places.refresh, Kit.IconData.columns
		local _, left, _, top = Media.Icon("refresh")
		eq(left, index % columns * 50 / 1024)
		eq(top, math.floor(index / columns) * 50 / 1024)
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
		deepEq({ Media.Shape("fill", 8) }, { path("fill_8"), 8 })
		deepEq({ Media.Shape("ring", 16) }, { path("ring_16"), 16 })
		deepEq({ Media.Shape("ring2", 28) }, { path("ring2_28"), 28 })
		deepEq({ Media.Shape("fill", 3) }, { path("fill_4"), 4 })
		deepEq({ Media.Shape("fill", 0) }, { nil, 0 })
		deepEq({ Media.Shape("circle") }, { path("circle"), 0 })
		deepEq({ Media.Shape("shadow") }, { path("shadow"), 48 })
		deepEq({ Media.Shape("glow_l") }, { path("glow_l"), 56 })
		raises(function() Media.Shape("square", 8) end, "no shape")
	end)

	it("is round at the ends for every height of the look", function()
		local Media, Kit = load()
		local Look, seen = Kit.ThemeData, 0
		-- the sizes of a kind of thing that are written under another name; a scroll bar has none
		local sizedAs = { button = "control", segment = "control", radio = "checkbox" }
		for kind, radius in pairs(Look.radius) do
			for size, values in pairs(Look.sizes[sizedAs[kind] or kind] or {}) do
				if radius == "full" then
					local _, margin = Media.Shape("fill", "full", values.height)
					eq(margin, values.height / 2, kind .. " " .. size)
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
				eq(margin, radius)
			end
		end
	end)
end)
