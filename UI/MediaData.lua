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

	-- The alphabets the game's own font is made for, by the language of the client. On the others it draws Latin letters, and it was seen to
	-- draw boxes for the rest.
	gameAlphabets = { ruRU = { cyrillic = true }, koKR = { hangul = true }, zhCN = { hans = true, hant = true },
		zhTW = { hans = true, hant = true } },

	-- The last font: when not even the game says where its own is.
	lastFont = "Fonts\\FRIZQT__.TTF",

	-- The shapes cut in nine of which there is one file for each radius (fill_8, ring_8, ring2_8), and where each is cut (`margins`). The
	-- client makes a picture smaller than its file whole, corners too (docs/client-facts.md, G13): each file is as small as its corners let it
	-- be, and is right on what is at least as large: 16 points up to the radius 8, 32 up to 16, 64 for 28.
	nine = { fill = true, ring = true, ring2 = true },
	radii = { 4, 8, 12, 16, 28 },
	margins = { 4, 7, 12, 15, 28 },
	-- What is "full", half the height, takes a disc that is made smaller: `discs`, the side of each and its file, for what is lower than
	-- that. Its edge is a file for each height (round_32, round2_32), so that the line has the same width on all: `heights`, those of
	-- ThemeData.sizes and each with the ring of the focus around it.
	discs = { { 16, "disc_16" }, { 32, "disc_32" }, { 64, "circle" } },
	rounds = { ring = "round_", ring2 = "round2_" },
	heights = { 14, 16, 18, 20, 22, 24, 26, 28, 32, 40, 48 },
	-- The other shapes, each one file, with its margin (0: it is not cut).
	pieces = { circle = 0, shadow = 48, glow_s = 48, glow_l = 56, mark_diamond = 0, mark_triangle = 0, mark_star = 0,
		fade = 0, slice_0 = 0, slice_45 = 0, slice_65 = 0, slice_72 = 0, slice_80 = 0 },
	-- The quarters of a ring, `slice_<hole>`: the side of the picture, how far the centre is from its lower left corner, the radius, all in
	-- its pixels, and the holes there are, in hundredths of the radius.
	slices = { side = 128, centre = 6, radius = 106, holes = { 0, 45, 65, 72, 80 } },
}
