-- Refuses a theme that is not whole, when the kit is loaded: the message names the theme, the palette and the token. After ThemeData.lua.
-- Lua 5.1. GPL-3.0. Written for the kit.
--
-- It runs once and keeps nothing: no name in ns.Kit, and its functions are let go. What a theme may hold is written in ThemeData.lua, so a
-- new theme, group or palette needs no line here. The colours themselves (contrast, distance) are measured by Tests/test_look.py.
local _, ns = ...
local D = ns.Kit.ThemeData

local wrong = {}
local function refuse(...) wrong[#wrong + 1] = table.concat({ ... }) end

local function set(list)
	local out = {}
	for _, one in ipairs(list) do out[one] = true end
	return out
end

local function quoted(kind, name) return kind .. ' "' .. tostring(name) .. '"' end

-- What each half of the look has to hold: the groups of a theme, and the shared ones.
local ofTheme, ofAll = { colours = {}, palettes = {} }, { colours = {}, palettes = {} }
local tokens = {}
for _, group in ipairs(D.groups) do
	local half = group.shared and ofAll or ofTheme
	for _, token in ipairs(group.tokens) do
		tokens[token], half.colours[token] = true, true
		if group.palette then half.palettes[token] = true end
	end
end

local function isColour(value)
	local hex, opacity = value, 1
	if type(value) == "table" then hex, opacity = value[1], value[2] end
	return type(hex) == "string" and hex:find("^#%x%x%x%x%x%x$") ~= nil and type(opacity) == "number" and opacity >= 0 and opacity <= 1
end

-- `values` has a colour for each token of `wanted`, and nothing else. `elsewhere` are the tokens of the other half.
local function whole(where, values, wanted, elsewhere)
	for token in pairs(wanted) do
		if values[token] == nil then
			refuse(where, ": ", quoted("the token", token), " is missing")
		elseif not isColour(values[token]) then
			refuse(where, ": ", quoted("the token", token), " is not a colour")
		end
	end
	for token in pairs(values) do
		if not wanted[token] then
			local why = " does not exist"
			if elsewhere[token] then why = " is the same in every theme" elseif tokens[token] then why = " has one value in every palette" end
			refuse(where, ": ", quoted("the token", token), why)
		end
	end
end

local usual, others = D.palettes[1], {}   -- the first palette is the theme as it is
for i = 2, #D.palettes do others[D.palettes[i]] = true end

local function half(name, values, wanted, elsewhere)
	whole(name .. ", " .. quoted("palette", usual), values.colours or {}, wanted.colours, elsewhere)
	local palettes = values.palettes or {}
	for id in pairs(others) do whole(name .. ", " .. quoted("palette", id), palettes[id] or {}, wanted.palettes, elsewhere) end
	for id in pairs(palettes) do
		if not others[id] then refuse(name, ": ", quoted("the palette", id), " does not exist") end
	end
end

-- --- what a theme may set besides its colours --------------------------------------------------------------------------------

local radii, moves = set(D.radii), set(D.ambientMoves)

local function token(name) return type(name) == "string" and tokens[name] == true end
local function above0(number) return type(number) == "number" and number > 0 end
local function drawing(value)
	return value == false or (type(value) == "table" and type(value.file) == "string" and above0(value.size) and token(value.colour))
end

local LAYER = {
	file = function(v) return type(v) == "string" end, size = above0, colour = token, seconds = above0, count = above0,
	opacity = function(v) return above0(v) and v <= 1 end, move = function(v) return moves[v] == true end,
}

local CHECKS = {
	shape = function(_, value) return radii[value] == true end,
	frame = function(key, value)
		if key == "line" then return token(value) end
		if key == "inner" then return value == false or token(value) end
		if key == "lineWidth" then return above0(value) end
		if key == "highlight" then return type(value) == "boolean" end
		return drawing(value)
	end,
	font = function(_, value) return type(value) == "table" and type(value.file) == "string" and type(value.game) == "string" end,
	ambient = function(_, layers)
		if type(layers) ~= "table" then return false end
		for _, layer in pairs(layers) do
			if type(layer) ~= "table" then return false end
			for key, good in pairs(LAYER) do
				if not good(layer[key]) then return false end
			end
			for key in pairs(layer) do
				if not LAYER[key] then return false end
			end
		end
		return true
	end,
}

local FIELDS = set({ "id", "name", "dark", "extra", "colours", "palettes" })

local function beside(name, theme)
	for field, values in pairs(theme) do
		if D.themeMay[field] then
			local known = D[D.themeMay[field]]
			for key, value in pairs(type(values) == "table" and values or {}) do
				if known[key] == nil then
					refuse(name, ": ", field, " has no ", tostring(key))
				elseif not CHECKS[field](key, value) then
					refuse(name, ": ", field, ": ", tostring(key), " has a value it cannot have")
				end
			end
		elseif not FIELDS[field] then
			refuse(name, ": a theme does not set ", tostring(field))
		end
	end
end

-- --- all of them -------------------------------------------------------------------------------------------------------------

half("every theme", D.shared, ofAll, {})
local seen, extra = {}, false
for i, theme in ipairs(D.themes) do
	local name = quoted("theme", theme.id or i)
	if type(theme.id) ~= "string" or type(theme.name) ~= "string" then refuse(name, ": id and name are missing") end
	if seen[theme.id or i] then refuse(name, ": there are two with this id") end
	if extra and not theme.extra then refuse(name, ": a theme of the family comes before the extra ones") end
	seen[theme.id or i], extra = true, extra or theme.extra
	half(name, theme, ofTheme, ofAll.colours)
	beside(name, theme)
end
if D.themes[1].extra then refuse("the first theme is the default, and cannot be an extra one") end

if wrong[1] then
	table.sort(wrong)
	local more = #wrong > 10 and "\nand " .. #wrong - 10 .. " more" or ""
	error("the look is not whole:\n" .. table.concat(wrong, "\n", 1, math.min(#wrong, 10)) .. more, 0)
end
