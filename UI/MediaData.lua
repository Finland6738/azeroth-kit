-- Where the media of the kit are and what there is of them (K2.4). Data only, read by Media.lua. Lua 5.1, no function. GPL-3.0.
-- A folder is inside the folder of the kit, which the addon gives in ns.KitSettings.path. The files are made by the tools of
-- tools/ (Media/README.md); Tests/test_media.py checks that each one named here is there.
local _, ns = ...
ns.Kit = ns.Kit or {}

ns.Kit.MediaData = {
	folders = { fonts = "Media\\Fonts\\", icons = "Media\\Icons\\", shapes = "Media\\Shapes\\" },

	-- The fonts of the other alphabets, in the folder of ns.KitSettings.alphabets. An addon may leave them out.
	alphabets = {
		latin = "NotoSans-Regular", greek = "NotoSans-Regular", cyrillic = "NotoSans-Regular",   -- latin: the letters Outfit lacks
		hangul = "NotoSansKR-Regular", hans = "NotoSansSC-Regular", hant = "NotoSansTC-Regular",
		japanese = "NotoSansJP-Regular",
	},

	-- The last font: when not even the game says where its own is.
	lastFont = "Fonts\\FRIZQT__.TTF",

	-- The characters a font draws, for a font that has few: a text with another one is written in another font (ThemeText.lua). The space
	-- that does not break is \194\160. A theme with a title font of its own adds it here. Tests/test_media.py reads the file and compares.
	letters = {
		["Orbitron-Bold"] = " !\"#$%&'()*+,-./0123456789:;<=>?@ABCDEFGHIJKLMNOPQRSTUVWXYZ[\\]_`abcdefghijklmnopqrstuvwxyz{|}~\194\160"
			.. "¡¢£¨°´¶¸¿ÀÁÂÃÄÅÆÇÈÉÊËÌÍÎÏÑÒÓÔÕÖ×ÙÚÛÜÝßàáâãäåæçèéêëìíîïñòóôõö÷ùúûüýÿıŒœŠšŸŽžˆˇ˘˙˚˜–—‘’“”•…€−",
	},

	-- The characters the usual fonts of the kit draw and these do not: those that take their place with ThemeData.readableFonts and
	-- narrowFonts. A text with one of them is written in the usual font (ThemeText.lua). Tests/test_media.py compares with the files.
	lacks = {
		["AtkinsonHyperlegibleNext-Regular"] = "µŊŋŌōŖŗŬŭ←↑→↓", ["AtkinsonHyperlegibleNext-Medium"] = "µŊŋŌōŖŗŬŭ←↑→↓",
		["AtkinsonHyperlegibleNext-SemiBold"] = "µŊŋŌōŖŗŬŭ←↑→↓",
		["RobotoCondensed-Regular"] = "←↑→↓▲▼", ["RobotoCondensed-Medium"] = "←↑→↓▲▼",
	},

	-- The shapes cut in nine of which there is one file for each radius (fill_8, ring_8, ring2_8): their margin is the radius.
	-- "Full", half the height, is among these radii for every height of ThemeData.sizes.
	nine = { fill = true, ring = true, ring2 = true },
	radii = { 4, 7, 8, 9, 10, 12, 16, 20, 28 },
	-- The other shapes, each one file, with its margin (0: it is not cut).
	pieces = { circle = 0, shadow = 48, glow_s = 48, glow_l = 56 },
}
