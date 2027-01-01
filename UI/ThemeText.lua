-- The theme engine, third part: the fonts of the texts, their size, and the titles. After Theme.lua and ThemeShape.lua. Lua 5.1. GPL-3.0.
--
-- Every kind of text (ThemeData.type) is one font object of the client, made when the first text asks for it. A text follows its font
-- object, so another font, size of the text or theme changes a few objects and reaches every text. A kind at a size of its own is one
-- object more for each size that is asked, and follows the same changes.
--
-- The font of a kind of text is that of its theme; with the player's choice `readable`, the readable one of ThemeData.readableFonts; in a
-- narrow table with the kit's fonts, the one of ThemeData.narrowFonts.
--
-- A font may lack letters. A text with a letter its font does not draw is written whole in another one, never one letter alone: a word in
-- two fonts is worse than another font. First the usual font (of a title `text-strong`, of another text its own, both those of the theme),
-- then, for a name or a word in another alphabet, the font of that alphabet, at the size and with the flags of its kind. The check is here,
-- where the text is set, and not in the component or in the addon, so that nobody can forget it: it works on what is written with
-- Theme.SetText. Which fonts draw a text, Letters.lua says. A title is also in capitals.
--
-- The text sizes come from UI/Theme.lua of Azeroth Unspoken, the least size as drawn from Azeroth Accord, the font that follows the text
-- from Theme.SetNameText of Azeroth Threatwarden (its ADR 0035); same owner, GPL-3.0.
local _, ns = ...
local Kit = ns.Kit
local D, Client, Media, Settings, Theme = Kit.ThemeData, Kit.Client, Kit.Media, Kit.Settings, Kit.Theme
local Letters = Kit.Letters
local inside = Theme.inside
local now, may = inside.now, inside.may

-- --- font objects -----------------------------------------------------------------------------------------------------------

local STRONG = "text-strong"   -- what a title is written in when its font lacks a letter
local USUAL = "usual"          -- the look of a text whose own font lacks a letter that the usual one has
local objects = {}             -- name -> { object, spec, size, narrow, look }

-- The font { file, game } of `id` (ThemeData.fonts) in the look of now. With the font of the game only `game` of it is used.
local function fontOf(id, narrow)
	if now.font == "readable" and D.readableFonts[id] then return D.readableFonts[id] end
	if now.font == "kit" and narrow and D.narrowFonts[id] then return D.narrowFonts[id] end
	return may("font", id)
end

-- What a text of the kind `spec` is written in when that font lacks one of its letters.
local function usualOf(spec) return may("font", spec.capitals and STRONG or spec.font) end

-- The size in points: with the size of the text the player chose and, from the scale `leastText.from` up, never drawn under the least
-- one once the scale of the window is counted. Under that scale a text shrinks with its window: a least size there would draw a text
-- larger than its place, twice as large at half the size.
local function points(size)
	local asked = math.floor(size * now.textSize / 100 + 0.5)
	if now.scale < D.leastText.from then return asked end
	local least = math.ceil(D.leastText.drawn * 100 / now.scale * 4 - 0.001) / 4
	return math.max(asked, least)
end

-- `look` is false for the font of the kind, USUAL, or an alphabet (MediaData.alphabets). A player who chose the font of the game has the
-- kit's for an alphabet which that one is not made for (MediaData.gameAlphabets).
local function setFont(one)
	local look, size, flags = one.look, points(one.size), one.spec.flags or ""
	if look and look ~= USUAL then
		local own = Kit.MediaData.gameAlphabets[Client.Locale()]
		return Media.SetAlphabetFont(one.object, look, size, flags, own and own[look] and now.font or "kit")
	end
	Media.SetFont(one.object, look and usualOf(one.spec) or fontOf(one.spec.font, one.narrow), size, flags, now.font)
end

-- The points of a kind of text before the player's choices: its own, or that of `sm` where the kind writes it smaller.
local function ofKind(spec, size) return size == "sm" and spec.sm or spec.size end

-- A size of its own: whole points, from the least of a text to the most (docs/look.md, "Fonts"). What is not a number is the least.
local function held(size)
	size = math.floor(size + 0.5)
	if not (size >= D.leastText.md) then return D.leastText.md end
	return math.min(size, D.mostText)
end

-- `size`: "sm" or "md", or the points of a size of its own.
local function fontObject(kind, size, narrow, look)
	local spec = D.type[kind]
	local own = type(size) == "number"
	local name = Settings.prefix .. "KitFont-" .. kind .. (own and "-" .. size or size == "sm" and spec.sm and "-sm" or "")
		.. (narrow and "-narrow" or "") .. (look and "-" .. look or "")
	local one = objects[name]
	if not one then
		one = { object = CreateFont(name), spec = spec, size = own and size or ofKind(spec, size), narrow = narrow, look = look }
		objects[name] = one
		setFont(one)
	end
	return one.object
end

-- --- letters and titles -----------------------------------------------------------------------------------------------------

local CHARACTER = "[%z\1-\127\194-\244][\128-\191]*"
local function capital(character)
	local a, b, more = character:byte(1, 3)
	if not b then return a >= 97 and a <= 122 and string.char(a - 32) or nil end
	if more then return nil end   -- three bytes: no small letter of the languages below
	local code = (a - 192) * 64 + b - 128
	if code == 0xDF then return "SS" end
	if code == 0x131 then return "I" end
	if code == 0xFF then
		code = 0x178
	elseif (code >= 0xE0 and code < 0xFF and code ~= 0xF7) or (code >= 0x430 and code <= 0x44F) then
		code = code - 32
	elseif code >= 0x450 and code <= 0x45F then
		code = code - 80
	elseif (code >= 0x100 and code <= 0x137) or (code >= 0x14A and code <= 0x177) or (code >= 0x218 and code <= 0x21B) then
		code = code - code % 2
	elseif (code >= 0x139 and code <= 0x148) or (code >= 0x179 and code <= 0x17E) then
		code = code - 1 + code % 2
	else
		return nil
	end
	return string.char(192 + math.floor(code / 64), 128 + code % 64)
end

-- A text in capitals: the letters of the Latin languages and the Cyrillic ones; the others stay as they are. string.upper knows a to z
-- only. Character by character: two bytes in the middle of a Korean letter look like a small Latin one. A Turkish title comes in capitals from the addon: its small "i" has another one.
local function capitals(text) return (text:gsub(CHARACTER, capital)) end
Theme.Capitals = capitals   -- for who compares two texts whatever their case (the search of a menu)

-- fontString -> { kind, size, narrow, text, look }
local checked = setmetatable({}, { __mode = "k" })

local function wear(fontString, kind, size, narrow, look)
	fontString:SetFontObject(fontObject(kind, size, narrow, look))
	inside.colours:Put(fontString)   -- a text takes the colour and the shadow of the font it is given
	inside.letters:Put(fontString)
end

-- The font `text` is written in, as `look` of setFont.
local function lookOf(spec, narrow, text)
	local there = Letters.Of(text)
	if not there or Letters.Draws(there, fontOf(spec.font, narrow).file) then return false end
	return Letters.Draws(there, usualOf(spec).file) and USUAL or Letters.Alphabet(there)
end

local function write(fontString, one)
	local text, look = one.text, false
	local spec = D.type[one.kind]
	if Client.IsSecret(text) then
		-- Nobody can read it, so it says nothing of its font: that of its kind, whatever was written before. One with few letters cannot be
		-- said to have them.
		look = Letters.HasFew(fontOf(spec.font, one.narrow).file) and USUAL
	elseif text ~= nil then
		text = tostring(text)
		-- a code of the game ("|cff...", "|T...") would not work any more in capitals
		if spec.capitals and not text:find("|", 1, true) then text = capitals(text) end
		look = lookOf(spec, one.narrow, text)
	end
	if look ~= one.look then
		one.look = look
		wear(fontString, one.kind, one.size, one.narrow, look)
	end
	fontString:SetText(text)
end

-- --- what a component calls -------------------------------------------------------------------------------------------------

-- Gives a text its font: `kind` is one of ThemeData.type; `size` "sm" where a compact window writes it smaller (without it, the size of the
-- addon's windows). It works on whatever has a font: a FontString, an edit box. `inTable` is true for a text of a column of a table:
-- in the size "sm" it is in a narrow font.
-- `size` may also be a number: the points of a size of its own, that the player chose, in place of those of the kind. It keeps its font, its
-- weight and its flags, is held between the least and the most, follows the size of the text the player chose as every text does, and is
-- changed with the same call.
function Theme.Font(fontString, kind, size, inTable)
	local spec = D.type[kind]
	if not spec then error("no kind of text of this name: " .. tostring(kind), 2) end
	size = size or Settings.size
	if type(size) == "number" then size = held(size) end
	local narrow = inTable and size == "sm" and D.narrowFonts[spec.font] ~= nil or false
	local one = checked[fontString]
	if not one then   -- the same table again: a list writes its texts at every turn of the wheel
		one = {}
		checked[fontString] = one
	end
	one.kind, one.size, one.narrow = kind, size, narrow
	if one.text ~= nil then
		one.look = nil   -- none yet: what is written chooses it
		write(fontString, one)
	else
		one.look = false
		wear(fontString, kind, size, narrow, false)
	end
	return fontString
end

-- How high a control is when its words have a size of their own (the option `fontSize`): `height`, that of its size, and more by as much
-- as `fontString` is drawn larger than a text of the kind `kind` in that size. Never less than `height`.
function Theme.Grown(fontString, kind, size, height)
	local drawn = select(2, fontString:GetFont())
	return height + math.max(math.floor(drawn - points(ofKind(D.type[kind], size)) + 0.5), 0)
end

-- Writes a text. It is this call that puts a title in capitals and gives a text a font that draws it: whoever writes a name writes it
-- here. Of a text that was not given to Theme.Font nothing is known: it is SetText.
function Theme.SetText(fontString, text)
	local one = checked[fontString]
	if not one then
		fontString:SetText(text)
		return
	end
	one.text = text
	write(fontString, one)
end

function inside.unwrite(object)
	checked[object] = nil
	inside.letters:Forget(object)
end

table.insert(inside.parts, 1, function(changed)   -- first: what follows may measure a text
	local differs = inside.differs("font")
	if differs or changed.font or changed.textSize or changed.scale then
		for _, one in pairs(objects) do setFont(one) end
	end
	if differs or changed.font then   -- the fonts may have other letters
		for fontString, one in pairs(checked) do
			if one.text ~= nil then Client.Call(write, fontString, one) end
		end
	end
	inside.letters:Again()
end)
