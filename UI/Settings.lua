-- The ground: what the addon gives in ns.KitSettings, and what the player chose (docs/look.md, "What an addon gives"). Lua 5.1. GPL-3.0.
-- After ThemeData.lua and Client.lua. Written for the kit.
--
-- Nothing is asked to the addon while the files load: its saved values are not there yet. They are read when somebody asks, and once more
-- when the player enters the game (PLAYER_LOGIN).
local _, ns = ...
local Kit = ns.Kit
local Data = Kit.ThemeData

local Settings = { Changed = Kit.Signal.New() }   -- Changed: (owner, key); without a key, everything may have changed
Kit.Settings = Settings

-- --- what the addon gives ---------------------------------------------------------------------------------------------------

-- name -> its type, and whether the kit cannot do without it
local NAMES = {
	name = { "string", true }, prefix = { "string", true }, path = { "string", true },
	get = { "function", true }, set = { "function", true }, watch = { "function", true }, text = { "function", true },
	style = { "string" }, logo = { "string" }, alphabets = { "string" },
}
local STYLES = { full = true, compact = true }

local given = ns.KitSettings
do
	if type(given) ~= "table" then error("ns.KitSettings is missing: the addon writes it before it loads the kit", 0) end
	local wrong = {}
	for name, want in pairs(NAMES) do
		local value = given[name]
		if value == nil then
			if want[2] then wrong[#wrong + 1] = name .. " is missing" end
		elseif type(value) ~= want[1] then
			wrong[#wrong + 1] = name .. " is not a " .. want[1]
		end
	end
	for name in pairs(given) do
		if not NAMES[name] then wrong[#wrong + 1] = tostring(name) .. " is not a name of the kit" end
	end
	if given.style ~= nil and not STYLES[given.style] then wrong[#wrong + 1] = 'style is not "full" or "compact"' end
	if type(given.path) == "string" and not given.path:find("[\\/]$") then wrong[#wrong + 1] = "path does not end with \\" end
	if wrong[1] then
		table.sort(wrong)
		error("ns.KitSettings: " .. table.concat(wrong, "; "), 0)
	end
end

Settings.prefix = given.prefix
-- The name of the addon and the path of its logo, for the title of a window. There may be no logo.
Settings.name, Settings.logo = given.name, given.logo
-- The size a component has when it does not say its own.
Settings.size = given.style == "compact" and "sm" or "md"

-- A text of the kit in the language of the player, by its key: the addon has it (docs/look.md, "The texts the kit asks"). Nothing when it
-- has none: the kit writes no words of its own.
function Settings.Text(key)
	local text = given.text(key)
	if type(text) == "string" and text ~= "" then return text end
end

-- --- what the player chose --------------------------------------------------------------------------------------------------

local function has(list, value)
	for _, one in ipairs(list) do
		if one == value or (type(one) == "table" and one.id == value) then return true end
	end
	return false
end

local function allowed(choice, value)
	if choice.values then
		return has(type(choice.values) == "string" and Data[choice.values] or choice.values, value)
	end
	return type(value) == "number" and value >= choice.least and value <= choice.most and (value - choice.least) % choice.step == 0
end

-- The choice of this name; nil for the place of a window or of a frame and for what a table keeps, which have no list of values.
local function choiceOf(key)
	local choice = Data.choices[key]
	if not choice and not (type(key) == "string" and (key:find("^window%.") or key:find("^table%.") or key:find("^frame%."))) then
		error("no setting of this name: " .. tostring(key), 3)
	end
	return choice
end

-- The value in use. One that is not in the list counts as the first (the setting of another version, or of another addon).
function Settings.Get(key)
	local choice = choiceOf(key)
	local value = given.get(key)
	if not choice or allowed(choice, value) then return value end
	return choice.default
end

-- Keeps what the player chose, and tells who listens.
function Settings.Set(key, value)
	local choice = choiceOf(key)
	if choice and not allowed(choice, value) then error(key .. " cannot be " .. tostring(value), 2) end
	given.set(key, value)
	Settings.Changed:Fire(key)
end

local following = false

-- `fn(owner, key)` runs when a value changes, whoever changes it; without a key, everything may have.
function Settings.Listen(owner, fn)
	Settings.Changed:Listen(owner, fn)
	if following then return end
	following = true
	given.watch(function(key) Settings.Changed:Fire(key) end)
	Kit.Client.Listen("PLAYER_LOGIN", Settings, function(self) self.Changed:Fire() end)
end
