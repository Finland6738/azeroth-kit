-- Which letters a text has, and which fonts draw them all (K3.35). A service (layer 2 of ADR 0006), with no texture and no font in it:
-- ThemeText.lua asks it before it writes. The game cannot say what a font draws, so it is a table made from the fonts: LetterData.lua.
-- After LetterData.lua, MediaData.lua and Client.lua. Lua 5.1. GPL-3.0.
--
-- A text is read letter by letter, and what was found so far is one of a few small tables (Flyweight, ADR 0006): the fonts that draw all
-- of it, and the alphabet to write it in when none of the usual fonts does. They are made the first time and kept; after that nothing is
-- made, and no text is remembered. A letter no font draws (Arabic, an emoji) and a broken one say nothing. Who calls has looked that the
-- text is not a secret.
--
-- From Core/TextScript.lua of Azeroth Threatwarden, same owner, GPL-3.0: the order of the alphabets, how the bytes are read, and that a
-- plain text costs one find. New here: what is asked is which fonts draw the text, not only its alphabet; the Han characters one by one.
local _, ns = ...
local Kit = ns.Kit
local Data, Alphabets, Client = Kit.LetterData, Kit.MediaData.alphabets, Kit.Client
local byte, find, floor = string.byte, string.find, math.floor

local Letters = {}
Kit.Letters = Letters

-- The alphabets, from the one that wins in a mixed text: no other font has its letters. For each, those of MediaData.alphabets whose font
-- may draw such a text, the best first: a name in kana takes the Japanese font, although the Chinese one has most of them.
local WINS = { "hangul", "japanese", "han", "cyrillic", "greek", "latin" }
local ORDER = {
	hangul = { "hangul" },
	japanese = { "japanese", "hans", "hant", "hangul" },
	han = { "hans", "hant", "japanese", "hangul" },
	cyrillic = { "cyrillic", "hans", "japanese", "hangul", "hant" },
	greek = { "greek", "hans", "japanese", "hangul", "hant" },
	latin = { "latin", "hans", "japanese", "hangul", "hant" },
}
local RANK = {}
for i, name in ipairs(WINS) do RANK[name] = #WINS - i + 1 end

-- The family of a font from the name of its file: every weight has the same letters.
local families = {}
for name in Data.fonts:gmatch("%S+") do families[name] = name end
local function familyOf(file)
	local family = families[file]
	if family == nil then
		family = families[file:match("^[^-]+")] or false
		families[file] = family
	end
	return family
end

-- --- the classes of the letters, unpacked at the first text that needs them ------------------------------------------------------

local firsts, lasts, classes, hanClasses   -- the ranges in order, side by side; the class of each figure of a Han character

local function setOf(names)
	local set = {}
	for name in names:gmatch("%S+") do set[name] = true end
	return set
end

local function unpackAll()
	local list = {}
	for _, one in ipairs(Data.classes) do
		local class = { script = one[1], fonts = setOf(one[2]) }
		for range in one[3]:gmatch("%S+") do
			local first, last = range:match("^(%x+)%-?(%x*)$")
			list[#list + 1] = { tonumber(first, 16), tonumber(last ~= "" and last or first, 16), class }
		end
	end
	table.sort(list, function(a, b) return a[1] < b[1] end)
	firsts, lasts, classes, hanClasses = {}, {}, {}, {}
	for i, one in ipairs(list) do firsts[i], lasts[i], classes[i] = one[1], one[2], one[3] end
	for figure = 1, 2 ^ #Data.hanFonts - 1 do
		local fonts = {}
		for i, name in ipairs(Data.hanFonts) do fonts[name] = floor(figure / 2 ^ (i - 1)) % 2 == 1 or nil end
		hanClasses[figure] = { script = "han", fonts = fonts }
	end
end

local HAN, LINE, ZERO = Data.hanFirst, Data.hanLine, Data.hanZero
local known = {}   -- code point -> its class, for the letters met of the small alphabets
local HAN_END = HAN + #Data.han * LINE

local function classOf(code)
	if code >= HAN and code < HAN_END then
		local at = code - HAN
		local place = at % LINE
		local pair = byte(Data.han[floor(at / LINE) + 1], floor(place / 2) + 1) - ZERO
		return hanClasses[place % 2 == 0 and floor(pair / 8) or pair % 8]
	end
	local class = known[code]
	if class then return class end
	local low, high = 1, #firsts
	while low <= high do
		local middle = floor((low + high) / 2)
		if code < firsts[middle] then
			high = middle - 1
		elseif code > lasts[middle] then
			low = middle + 1
		else
			if code < 0x3200 then known[code] = classes[middle] end
			return classes[middle]
		end
	end
end

-- --- what was found so far --------------------------------------------------------------------------------------------------------

local found = {}   -- its key -> { fonts, rank, alphabet, after = { class -> the next } }
local nothing = { fonts = setOf(Data.fonts), rank = 0, after = {} }

-- On a Traditional Chinese client the characters that both Chinese fonts have are written as its players know them.
local function alphabets(script)
	local order = ORDER[script]
	if script == "han" and Client.Locale() == "zhTW" then order = { "hant", "hans", "japanese", "hangul" } end
	return order
end

-- What is found when a letter of `class` comes after `state`.
local function add(state, class)
	local fonts, key, rank = {}, {}, math.max(state.rank, RANK[class.script])
	for name in pairs(state.fonts) do
		if class.fonts[name] then
			fonts[name] = true
			key[#key + 1] = name
		end
	end
	local order, alphabet = alphabets(WINS[#WINS - rank + 1]), nil
	for _, one in ipairs(order) do
		if fonts[familyOf(Alphabets[one])] then
			alphabet = one
			break
		end
	end
	-- no font draws it whole: the one of the alphabet that wins, and what it lacks is a box
	alphabet = alphabet or rank == state.rank and state.alphabet or order[1]
	table.sort(key)
	local name = table.concat(key, " ") .. rank .. alphabet
	local one = found[name]
	if not one then
		one = { fonts = fonts, rank = rank, alphabet = alphabet, after = {} }
		found[name] = one
	end
	state.after[class] = one
	return one
end

-- The code point that begins at `i` with the byte `a`, over 127, and where the next one begins; nil for bytes that are no letter.
local function decode(text, i, a)
	if a < 0xC2 or a > 0xF4 then return nil, i + 1 end
	local b, c, d = byte(text, i + 1, i + 3)
	if not b or b < 0x80 or b > 0xBF then return nil, i + 1 end
	if a < 0xE0 then return (a - 0xC0) * 64 + b - 0x80, i + 2 end
	if not c or c < 0x80 or c > 0xBF then return nil, i + 1 end
	if a < 0xF0 then return (a - 0xE0) * 4096 + (b - 0x80) * 64 + c - 0x80, i + 3 end
	if not d or d < 0x80 or d > 0xBF then return nil, i + 1 end
	return (a - 0xF0) * 262144 + (b - 0x80) * 4096 + (c - 0x80) * 64 + d - 0x80, i + 4
end

local SOME, TOP = Data.some, #WINS

-- What is in `text`, a text that can be read; nil when every font draws it, as plain English.
function Letters.Of(text)
	local i = find(text, SOME)
	if not i then return end
	if not firsts then unpackAll() end
	local state = nothing
	repeat
		local code = byte(text, i)
		if code < 128 then i = i + 1 else code, i = decode(text, i, code) end
		local class = code and classOf(code)
		if class then
			state = state.after[class] or add(state, class)
			if state.rank == TOP then return state end   -- one font has this alphabet: nothing after it changes the answer
		end
		i = find(text, SOME, i)
	until not i
	return state ~= nothing and state or nil
end

-- Whether the font `file` draws all that was found. Of a font that is not in the table, one a theme brought from elsewhere, nobody knows:
-- it is taken as the usual font of the kit.
function Letters.Draws(state, file)
	return state.fonts[familyOf(file) or familyOf(Kit.ThemeData.fonts.text.file)] or false
end

-- The key of MediaData.alphabets to write it in when the usual fonts do not draw it.
function Letters.Alphabet(state) return state.alphabet end

-- Whether the font `file` has so few letters that a text nobody can read is better in another.
function Letters.HasFew(file) return Data.few[familyOf(file)] or false end
