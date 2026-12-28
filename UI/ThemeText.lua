-- The theme engine, third part: the fonts of the texts, their size, and the titles. After Theme.lua and ThemeShape.lua. Lua 5.1. GPL-3.0.
--
-- Every kind of text (ThemeData.type) is one font object of the client, made when the first text asks for it. A text follows its font
-- object, so another font, size of the text or theme changes a few objects and reaches every text.
--
-- A title is in capitals, in a font that has few letters. A title with a letter that font does not draw is written in `text-strong`, whole:
-- one word in two fonts is worse than another font. The check is here, where the text is set, and not in the component or in the addon, so
-- that nobody can forget it. The letters of the font are a list (MediaData.letters) that a test compares with the file: the game cannot
-- say which letters a font has.
--
-- The text sizes come from UI/Theme.lua of Azeroth Unspoken, the least size as drawn from Azeroth Accord; same owner, GPL-3.0.
local _, ns = ...
local Kit = ns.Kit
local D, Client, Media, Settings, Theme = Kit.ThemeData, Kit.Client, Kit.Media, Kit.Settings, Kit.Theme
local letters = Kit.MediaData.letters
local inside = Theme.inside
local now, may = inside.now, inside.may

-- --- font objects -----------------------------------------------------------------------------------------------------------

local STRONG = "text-strong"   -- what a title is written in when its font lacks a letter
local objects = {}             -- name -> { object, spec, size, strong }

-- The size in points: with the size of the text the player chose, and never drawn under the least one once the scale of the window is
-- counted.
local function points(size)
	local least = math.ceil(D.leastText.drawn * 100 / now.scale * 4 - 0.001) / 4
	return math.max(math.floor(size * now.textSize / 100 + 0.5), least)
end

local function setFont(one)
	Media.SetFont(one.object, may("font", one.strong and STRONG or one.spec.font), points(one.size), one.spec.flags or "", now.font)
end

local function fontObject(kind, size, strong)
	local spec = D.type[kind]
	local small = size == "sm" and spec.sm ~= nil
	local name = Settings.prefix .. "KitFont-" .. kind .. (small and "-sm" or "") .. (strong and "-strong" or "")
	local one = objects[name]
	if not one then
		one = { object = CreateFont(name), spec = spec, size = small and spec.sm or spec.size, strong = strong }
		objects[name] = one
		setFont(one)
	end
	return one.object
end

-- --- titles -----------------------------------------------------------------------------------------------------------------

local CHARACTER = "[%z\1-\127\194-\244][\128-\191]*"
local drawn = {}   -- file of a font -> the set of its characters

-- Whether the font `file` draws every character of `text`. A font without a list draws what the kit writes with it.
local function draws(file, text)
	if not letters[file] then return true end
	local has = drawn[file]
	if not has then
		has = {}
		for character in letters[file]:gmatch(CHARACTER) do has[character] = true end
		drawn[file] = has
	end
	for character in text:gmatch(CHARACTER) do
		if not has[character] then return false end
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

local titles = setmetatable({}, { __mode = "k" })   -- fontString -> { kind, size, text, strong }: those in a font with a list

local function wear(fontString, kind, size, strong)
	fontString:SetFontObject(fontObject(kind, size, strong))
	inside.colours:Put(fontString)   -- a text takes the colour and the shadow of the font it is given
	inside.letters:Put(fontString)
end

local function write(fontString, title)
	local text, strong = title.text, false
	if Client.IsSecret(text) then
		strong = true   -- nobody can read it, so nobody can say that the font has its letters
	elseif text ~= nil then
		text = tostring(text)
		-- a code of the game ("|cff...", "|T...") would not work any more in capitals
		if D.type[title.kind].capitals and not text:find("|", 1, true) then text = capitals(text) end
		strong = not draws(may("font", D.type[title.kind].font).file, text)
	end
	if strong ~= title.strong then
		title.strong = strong
		wear(fontString, title.kind, title.size, strong)
	end
	fontString:SetText(text)
end

-- --- what a component calls -------------------------------------------------------------------------------------------------

-- Gives a text its font: `kind` is one of ThemeData.type; `size` "sm" where a compact window writes it smaller (without it, the size of the
-- addon's windows). It works on whatever has a font: a FontString, an edit box.
function Theme.Font(fontString, kind, size)
	if not D.type[kind] then error("no kind of text of this name: " .. tostring(kind), 2) end
	size = size or Settings.size
	local before = titles[fontString]
	if D.type[kind].capitals or letters[may("font", D.type[kind].font).file] then
		titles[fontString] = { kind = kind, size = size, text = before and before.text, strong = false }
	else
		titles[fontString] = nil
	end
	wear(fontString, kind, size, false)
	if before and before.text ~= nil then Theme.SetText(fontString, before.text) end
	return fontString
end

-- Writes a text. For a title it is this call that puts it in capitals and looks at its letters; for another text it is SetText.
function Theme.SetText(fontString, text)
	local title = titles[fontString]
	if not title then
		fontString:SetText(text)
		return
	end
	title.text = text
	write(fontString, title)
end

table.insert(inside.parts, 1, function(changed)   -- first: what follows may measure a text
	local differs = inside.differs("font")
	if differs or changed.font or changed.textSize or changed.scale then
		for _, one in pairs(objects) do setFont(one) end
	end
	if differs then   -- the font of the titles may have other letters
		for fontString, title in pairs(titles) do
			if title.text ~= nil then Client.Call(write, fontString, title) end
		end
	end
	inside.letters:Again()
end)
