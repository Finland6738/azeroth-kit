-- The theme engine, third part: the fonts of the texts, their size, and the titles. After Theme.lua and ThemeShape.lua. Lua 5.1. GPL-3.0.
--
-- Every kind of text (ThemeData.type) is one font object of the client, made when the first text asks for it. A text follows its font
-- object, so another font, size of the text or theme changes a few objects and reaches every text. A kind at a size of its own is one
-- object more for each size that is asked, and follows the same changes.
--
-- The font of a kind of text is that of its theme; with the player's choice `readable`, the readable one of ThemeData.readableFonts; in a
-- narrow table with the kit's fonts, the one of ThemeData.narrowFonts.
--
-- A font may lack letters. A text with a letter its font does not draw is written whole in the usual font, never one letter alone: a
-- word in two fonts is worse than another font. The usual font of a title is `text-strong`, that of another text its own, both those of
-- the theme. The check is here, where the text is set, and not in the component or in the addon, so that nobody can forget it: it works
-- on what is written with Theme.SetText. What a font draws or lacks is a list (MediaData.letters, MediaData.lacks) that a test compares
-- with the files: the game cannot say which letters a font has. A title is also in capitals.
--
-- The text sizes come from UI/Theme.lua of Azeroth Unspoken, the least size as drawn from Azeroth Accord; same owner, GPL-3.0.
local _, ns = ...
local Kit = ns.Kit
local D, Client, Media, Settings, Theme = Kit.ThemeData, Kit.Client, Kit.Media, Kit.Settings, Kit.Theme
local letters, lacks = Kit.MediaData.letters, Kit.MediaData.lacks
local inside = Theme.inside
local now, may = inside.now, inside.may

-- --- font objects -----------------------------------------------------------------------------------------------------------

local STRONG = "text-strong"   -- what a title is written in when its font lacks a letter
local objects = {}             -- name -> { object, spec, size, narrow, usual }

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

local function setFont(one)
	local font = one.usual and usualOf(one.spec) or fontOf(one.spec.font, one.narrow)
	Media.SetFont(one.object, font, points(one.size), one.spec.flags or "", now.font)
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
local function fontObject(kind, size, narrow, usual)
	local spec = D.type[kind]
	local own = type(size) == "number"
	local name = Settings.prefix .. "KitFont-" .. kind .. (own and "-" .. size or size == "sm" and spec.sm and "-sm" or "")
		.. (narrow and "-narrow" or "") .. (usual and "-usual" or "")
	local one = objects[name]
	if not one then
		one = { object = CreateFont(name), spec = spec, size = own and size or ofKind(spec, size), narrow = narrow, usual = usual }
		objects[name] = one
		setFont(one)
	end
	return one.object
end

-- --- letters and titles -----------------------------------------------------------------------------------------------------

local CHARACTER = "[%z\1-\127\194-\244][\128-\191]*"
local listed = {}   -- file of a font -> the set of the characters of its list

-- Whether the font `file` draws every character of `text`. MediaData.letters has all that a font with few letters draws,
-- MediaData.lacks what another lacks of the usual one; a font in neither draws what the kit writes with it.
local function draws(file, text)
	local list = letters[file] or lacks[file]
	if not list then return true end
	local set = listed[file]
	if not set then
		set = {}
		for character in list:gmatch(CHARACTER) do set[character] = true end
		listed[file] = set
	end
	local all = letters[file] ~= nil   -- the list is all it draws, not what it lacks
	for character in text:gmatch(CHARACTER) do
		if (set[character] or false) ~= all then return false end
	end
	return true
end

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

-- fontString -> { kind, size, narrow, text, usual }: the texts whose font may lack a letter
local checked = setmetatable({}, { __mode = "k" })

local function wear(fontString, kind, size, narrow, usual)
	fontString:SetFontObject(fontObject(kind, size, narrow, usual))
	inside.colours:Put(fontString)   -- a text takes the colour and the shadow of the font it is given
	inside.letters:Put(fontString)
end

local function write(fontString, one)
	local text, usual = one.text, false
	local spec = D.type[one.kind]
	local file = fontOf(spec.font, one.narrow).file
	if Client.IsSecret(text) then
		usual = letters[file] ~= nil   -- nobody can read it: a font with few letters cannot be said to have them
	elseif text ~= nil then
		text = tostring(text)
		-- a code of the game ("|cff...", "|T...") would not work any more in capitals
		if spec.capitals and not text:find("|", 1, true) then text = capitals(text) end
		usual = not draws(file, text)
	end
	if usual ~= one.usual then
		one.usual = usual
		wear(fontString, one.kind, one.size, one.narrow, usual)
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
	local before = one and one.text
	if spec.capitals or letters[may("font", spec.font).file] or D.readableFonts[spec.font] or narrow then
		one = one or {}   -- the same table again: a list writes its texts at every turn of the wheel
		one.kind, one.size, one.narrow, one.usual = kind, size, narrow, false
		checked[fontString] = one
	else
		checked[fontString] = nil
	end
	wear(fontString, kind, size, narrow, false)
	if before ~= nil then Theme.SetText(fontString, before) end
	return fontString
end

-- How high a control is when its words have a size of their own (the option `fontSize`): `height`, that of its size, and more by as much
-- as `fontString` is drawn larger than a text of the kind `kind` in that size. Never less than `height`.
function Theme.Grown(fontString, kind, size, height)
	local drawn = select(2, fontString:GetFont())
	return height + math.max(math.floor(drawn - points(ofKind(D.type[kind], size)) + 0.5), 0)
end

-- Writes a text. It is this call that puts a title in capitals and looks at the letters of a text; without a font that may lack
-- some, it is SetText.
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
