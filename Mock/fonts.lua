-- Part 12: font objects, font strings and the measure of a text.
--
-- Imitates: CreateFont, CreateFontFamily, the game's font objects (GameFontNormal and the others), STANDARD_TEXT_FONT,
-- CreateFontString, and the methods of a text. Facts X1 to X9 of docs/client-facts.md.
--
-- THE MEASURE IS NOT THE CLIENT'S (X5): the mock has no font files. A character is half the height of the font wide, one of the
-- East Asian scripts the whole height, and a line is as high as the font. It is the same on every computer and for every font.
--
-- Gives the parts after it: ui.fontMethods(kind) for the widgets that hold a font, ui.textWidth(text, height), ui.wrap(...).
local Mock, G, H = ...
local lua = H.lua
local type, error, ipairs, pairs, tostring, floor, max, min = lua.type, lua.error, lua.ipairs, lua.pairs, lua.tostring,
	lua.math.floor, lua.math.max, lua.math.min
local gsub, gmatch, match, byte, format, rawget, rawset = lua.string.gsub, lua.string.gmatch, lua.string.match, lua.string.byte,
	lua.string.format, lua.rawget, lua.rawset
local concat = lua.table.concat

local ui = Mock.ui
local records = ui.records

-- The measure -----------------------------------------------------------------------------------------------------------

local CHARACTER = "[%z\1-\127\194-\244][\128-\191]*"
local WIDE = "\1"   -- stands in a text for one piece of a given width

-- A text as the player sees it: colour codes and links leave no mark (X6); a texture or an atlas is one piece as wide as it
-- says, or as the font is high. Gives the text and the widths of the pieces, in the order they come.
local function seen(text, height)
	local pieces = {}
	local function picture(spec)
		local first, second = match(spec, "^[^:]*:?(%-?%d*%.?%d*):?(%-?%d*%.?%d*)")
		local width = lua.tonumber(second) or lua.tonumber(first) or 0
		pieces[#pieces + 1] = width > 0 and width or height
		return WIDE
	end
	text = gsub(text, "||", "\2")
	text = gsub(text, "|c%x%x%x%x%x%x%x%x", "")
	text = gsub(text, "|cn[%u%d_]+:", "")
	text = gsub(text, "|r", "")
	text = gsub(text, "|T(.-)|t", picture)
	text = gsub(text, "|A:(.-)|a", picture)
	text = gsub(text, "|H.-|h", "")
	text = gsub(text, "|h", "")
	text = gsub(text, "|n", "\n")
	text = gsub(text, "\2", "|")
	return text, pieces
end

local function codepoint(character)
	local n = #character
	if n == 1 then return byte(character, 1) end
	local value = byte(character, 1) % (2 ^ (7 - n))
	for i = 2, n do value = value * 64 + byte(character, i) % 64 end
	return value
end

-- The width of one character; `pieces` gives the width of the next picture.
local function widthOf(character, height, pieces)
	if character == WIDE then
		pieces.next = (pieces.next or 0) + 1
		return pieces[pieces.next] or height
	end
	return codepoint(character) >= 0x2E80 and height or height / 2
end

-- The lines of a text: each { width }. `limit` is the width a line may have (nil: no limit); a word longer than a line is cut.
local function wrap(text, height, limit, words)
	local pieces
	text, pieces = seen(text, height)
	local lines = {}
	for line in gmatch(text .. "\n", "(.-)\n") do
		local width, start = 0, true
		for space, word in gmatch(line, "( *)([^ ]*)") do
			local list, total = {}, 0
			for character in gmatch(word, CHARACTER) do
				local w = widthOf(character, height, pieces)
				list[#list + 1], total = w, total + w
			end
			local gap = #space * height / 2
			if limit and words and not start and width + gap + total > limit + 0.001 then
				lines[#lines + 1] = width
				width, gap, start = 0, 0, true
			end
			if limit and words and total > limit + 0.001 then
				width = width + gap
				for _, w in ipairs(list) do
					if width > 0 and width + w > limit + 0.001 then
						lines[#lines + 1] = width
						width = 0
					end
					width = width + w
				end
			else
				width = width + gap + total
			end
			if word ~= "" or space ~= "" then start = false end
		end
		lines[#lines + 1] = width
	end
	return lines
end

local function widest(lines, most)
	local width = 0
	for i = 1, min(#lines, most or #lines) do width = max(width, lines[i]) end
	return width
end

function ui.textWidth(text, height) return widest(wrap(text, height, nil, false)) end
ui.wrap = wrap

-- Holding a font --------------------------------------------------------------------------------------------------------

-- What a font, or a widget with one, answers: its own setting first, then that of the font object it has.
local function get(record, field)
	local guard = 0
	while record and guard < 20 do
		if record.look[field] ~= nil then return record.look[field] end
		record = record.fontObject and records[record.fontObject]
		guard = guard + 1
	end
end
ui.fontValue = get

local function fontArgument(value, name)
	if type(value) == "string" then value = rawget(G, value) end
	if not ui.is(value, "Font") then error(name .. ": a font object or its name expected", 3) end
	return value
end

local taken = {}   -- the files a font object has had

-- SetFont, GetFont, SetFontObject, GetFontObject, SetTextColor, the justify and the shadow. A file that is not there raises on
-- both. SetFont of a font object answers nothing (X1) and keeps the file; that of a widget answers false for a file of an addon and
-- keeps the font it had (X2), as the game did, unless a font object has had the file; and true for a file of the game.
function ui.fontMethods(kind, isObject)
	local m = kind.methods
	function m.SetFont(self, file, height, flags)
		local record = ui.rec(self, "SetFont")
		if type(file) ~= "string" then error("SetFont: the file of a font expected", 2) end
		if not (type(height) == "number" and height > 0) then error("SetFont: a height above 0 expected", 2) end
		if flags == nil and not isObject then flags = "" end
		if type(flags) ~= "string" then error("SetFont: the flags as a text expected", 2) end
		if ui.missing[file] then
			error(("%s:SetFont(): Invalid font asset (%s): file not found"):format(isObject and "Font" or "FontString", file), 2)
		end
		if not (isObject or taken[file]) and file:lower():gsub("/", "\\"):find("^interface\\addons\\") then return false end
		if isObject then taken[file] = true end
		record.look.font = { file, height, flags }
		if isObject then return end
		return true
	end
	function m.GetFont(self)
		local font = get(ui.rec(self, "GetFont"), "font")
		if font then return font[1], font[2], font[3] end
	end
	function m.SetFontObject(self, font)
		local record = ui.rec(self, "SetFontObject")
		font = fontArgument(font, "SetFontObject")
		local up, guard = font, 0
		while up and guard < 20 do
			if up == self then error("SetFontObject: the fonts would make a loop", 2) end
			up, guard = records[up].fontObject, guard + 1
		end
		record.fontObject, record.look.font = font, nil
		record.look.shadowColor, record.look.shadowOffset = nil, nil   -- X9: a colour given to the text stays
	end
	function m.GetFontObject(self) return ui.rec(self, "GetFontObject").fontObject end
	function m.SetTextColor(self, red, green, blue, alpha)
		ui.rec(self, "SetTextColor").look.textColor = ui.colour("SetTextColor", red, green, blue, alpha)
	end
	-- The colour of its own, else that of its font, else white.
	function m.GetTextColor(self)
		local c = get(ui.rec(self, "GetTextColor"), "textColor")
		if c then return c[1], c[2], c[3], c[4] or 1 end
		return 1, 1, 1, 1
	end
	ui.keep(kind, "SetJustifyH", "justifyH", ui.check.one("LEFT CENTER RIGHT"))
	ui.keep(kind, "SetJustifyV", "justifyV", ui.check.one("TOP MIDDLE BOTTOM"))
	ui.keep(kind, "SetShadowColor", "shadowColor", ui.check.numbers(3))
	ui.keep(kind, "SetShadowOffset", "shadowOffset", ui.check.numbers(2))
end

-- Font objects ----------------------------------------------------------------------------------------------------------

local font = ui.kind("Font", { ui.Named }, { "Font" })
ui.fontMethods(font, true)
-- SetAlpha of a font object is for its text.
function font.methods.SetAlpha(self, alpha) ui.rec(self, "SetAlpha").look.alpha = ui.number(alpha, "SetAlpha") end
function font.methods.GetAlpha(self) return get(ui.rec(self, "GetAlpha"), "alpha") or 1 end

local function newFont(name)
	if type(name) ~= "string" then error("CreateFont: the name of the font expected", 3) end
	if rawget(G, name) ~= nil then error("CreateFont: a global '" .. name .. "' already exists (W10)", 3) end
	local object, record = ui.new(font, name)
	rawset(G, name, object)
	return object, record
end

function G.CreateFont(name)
	local object = newFont(name)
	return object
end

-- A font object with a file for each alphabet. The mock measures and answers with the first one.
function G.CreateFontFamily(name, members)
	if type(members) ~= "table" or not members[1] then error("CreateFontFamily: a list of members expected", 2) end
	for _, one in ipairs(members) do
		if type(one) ~= "table" or one.alphabet == nil or type(one.file) ~= "string" or type(one.height) ~= "number"
			or type(one.flags) ~= "string" then
			error("CreateFontFamily: each member has alphabet, file, height and flags", 2)
		end
	end
	local object, record = newFont(name)
	record.look.font = { members[1].file, members[1].height, members[1].flags }
	record.look.members = members
	return object
end

-- The game's own, as its interface code declares them (X7).
G.STANDARD_TEXT_FONT = "Fonts\\FRIZQT__.TTF"
G.UNIT_NAME_FONT = G.STANDARD_TEXT_FONT
local GOLD, WHITE = { 1, 0.82, 0, 1 }, { 1, 1, 1, 1 }
for name, spec in pairs({ GameFontNormal = { 12, GOLD }, GameFontHighlight = { 12, WHITE }, GameFontNormalSmall = { 10, GOLD },
	GameFontHighlightSmall = { 10, WHITE }, GameFontNormalLarge = { 16, GOLD }, GameFontHighlightLarge = { 16, WHITE } }) do
	local _, record = newFont(name)
	record.look.font = { G.STANDARD_TEXT_FONT, spec[1], "" }
	record.look.textColor = spec[2]
	record.look.shadowColor, record.look.shadowOffset = { 0, 0, 0, 1 }, { 1, -1 }
end

-- Font strings ----------------------------------------------------------------------------------------------------------

local text = ui.kind("FontString", { ui.Region }, { "FontString" })
ui.fontMethods(text)
local m = text.methods

local function height(record)
	local set = get(record, "font")
	return set and set[2] or 0
end

-- The lines shown, the height of the font, the limit of the width and whether something is cut.
local function layout(record)
	local value = record.text
	if value == nil then return {}, height(record), nil, false end
	if G.issecretvalue(value) then value = Mock.Reveal(value) end
	local size, limit = height(record), ui.widthLimit(record)
	if value == "" then return {}, size, limit, false end
	local words = record.look.wordWrap ~= false
	local lines = wrap(value, size, limit, words)
	local truncated = false
	if limit and not words and widest(lines) > limit + 0.001 then truncated = true end
	local most = record.look.maxLines
	if record.height and record.height > 0 then
		local fit = max(1, floor(record.height / size))
		if not most or most == 0 or fit < most then most = fit end
	end
	if most and most > 0 and #lines > most then
		truncated = true
		while #lines > most do lines[#lines] = nil end
	end
	return lines, size, limit, truncated
end

-- A secret text has secret measures (W15).
local function maybeSecret(record, value)
	if G.issecretvalue(record.text) then return Mock.Secret(value) end
	return value
end

local function natural(record, width)
	local value = record.text
	if value == nil then return 0, height(record) end
	if G.issecretvalue(value) then value = Mock.Reveal(value) end
	local unbounded = widest(wrap(value, height(record), nil, false))
	if record.width and record.width > 0 then width = record.width end
	local lines = wrap(value, height(record), width and width > 0 and width or nil, record.look.wordWrap ~= false)
	local n = #lines
	if record.look.maxLines and record.look.maxLines > 0 then n = min(n, record.look.maxLines) end
	return unbounded, n * height(record)
end

local function needFont(record, name)
	if not get(record, "font") then error("FontString:" .. name .. "(): Font not set", 3) end   -- X3
end

local function assign(record, value)
	record.text = value
	for _, watch in ipairs(ui.textWatchers) do watch(record) end
end
ui.textWatchers = {}

function m.SetText(self, value)
	local record = ui.rec(self, "SetText")
	needFont(record, "SetText")
	if value ~= nil and not G.issecretvalue(value) then value = ui.text(value, "SetText") end
	assign(record, value)
end
function m.SetFormattedText(self, pattern, ...)
	local record = ui.rec(self, "SetFormattedText")
	needFont(record, "SetFormattedText")
	assign(record, G.string.format(pattern, ...))
end
function m.GetText(self) return ui.rec(self, "GetText").text end   -- X4: nil when nothing was set

function m.GetStringWidth(self)
	local record = ui.rec(self, "GetStringWidth")
	local lines, _, limit = layout(record)
	local width = widest(lines)
	if limit then width = min(width, limit) end
	return maybeSecret(record, width)
end
function m.GetUnboundedStringWidth(self)
	local record = ui.rec(self, "GetUnboundedStringWidth")
	local value = record.text
	if value == nil then return 0 end
	if G.issecretvalue(value) then value = Mock.Reveal(value) end
	return maybeSecret(record, widest(wrap(value, height(record), nil, false)))
end
function m.GetStringHeight(self)
	local record = ui.rec(self, "GetStringHeight")
	local lines, size = layout(record)
	return maybeSecret(record, #lines * size)
end
function m.IsTruncated(self)
	local _, _, _, truncated = layout(ui.rec(self, "IsTruncated"))
	return truncated
end

ui.keep(text, "SetWordWrap", "wordWrap", ui.check.flag)
-- X12: a text wraps until it is told not to.
function m.CanWordWrap(self) return ui.rec(self, "CanWordWrap").look.wordWrap ~= false end
ui.keep(text, "SetNonSpaceWrap", "nonSpaceWrap", ui.check.flag)
ui.keep(text, "SetMaxLines", "maxLines", ui.check.number)
ui.keep(text, "SetRotation", "rotation", ui.check.number)

function ui.Frame.methods.CreateFontString(self, globalName, layer, inherits)
	ui.rec(self, "CreateFontString")
	layer = ui.layer(layer or "ARTWORK", "CreateFontString")
	if inherits ~= nil then inherits = fontArgument(inherits, "CreateFontString(inherits)") end
	local widget, record = ui.newRegion(text, self, globalName)
	record.look.layer, record.natural, record.fontObject = layer, natural, inherits
	return widget
end
