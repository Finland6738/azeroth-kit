-- The base of the components: what an option takes (docs/components.md). Lua 5.1. GPL-3.0. Written for the kit.
-- After the data and Client.lua. A description says of each of its options { kind = "number", least = 0, usual = 4 }:
--   kind      one of the kinds below
--   usual     the value when nobody says one. Without it the component decides: the entry of its variant, or its content
--   needed    true when the component shows nothing without it
--   values    of a "choice": the list; `least` and `most` of a "number"
--   hidden    true for one that may be hidden by the game, and then is not looked at
local _, ns = ...
local Kit = ns.Kit
local D, Client = Kit.ThemeData, Kit.Client

local Options = {}
Kit.Options = Options

local function is(kind) return function(value) return type(value) == kind end end
local function frame(value) return type(value) == "table" and type(value.GetObjectType) == "function" end
local function id(value) return not Client.IsSecret(value) and (type(value) == "string" or type(value) == "number") end

-- kind -> { whether a value is one, how the message calls it }. Only a text, and an option with `hidden`, may be a value the game hides:
-- the others are looked at.
local kinds = {
	text = { function(value) return type(value) == "string" or type(value) == "number" end, "a text" },
	number = { function(value, spec)
		return type(value) == "number" and value == value and value >= (spec.least or value) and value <= (spec.most or value)
	end, "a number" },
	flag = { is("boolean"), "true or false" },
	-- the state `error`, with the words that explain it when the component has a place for them
	error = { function(value) return type(value) == "boolean" or type(value) == "string" end, "true, false or a text" },
	choice = { function(value, spec)
		for _, one in ipairs(spec.values) do
			if one == value then return true end
		end
		return false
	end },
	call = { is("function"), "a function" },
	-- what the client counts by itself: its duration object, handed on and never asked
	duration = { function(value) return type(value) == "userdata" or type(value) == "table" and not frame(value) end, "a duration object of the client" },
	token = { function(value) return D.shared.colours[value] ~= nil or D.themes[1].colours[value] ~= nil end, "a token of a colour" },
	font = { function(value) return D.type[value] ~= nil end, "a kind of text (ThemeData.type)" },
	icon = { function(value) return Kit.IconData.places[value] ~= nil end, "the name of an icon" },
	-- a distance: a name of ThemeData.space, or points
	space = { function(value) return D.space[value] ~= nil or type(value) == "number" and value >= 0 end, "a space (ThemeData.space) or points" },
	-- things on the screen: a list of frames, or of { frame, ... } with more words on its place
	children = { function(value)
		if type(value) ~= "table" or frame(value) then return false end
		for _, one in ipairs(value) do
			if not frame(one) and not (type(one) == "table" and frame(one[1])) then return false end
		end
		return true
	end, "a list of frames" },
	list = { function(value) return type(value) == "table" and not frame(value) end, "a list" },
	-- what a tooltip says: a text, or a list of lines, with `title` when it has one (UI/Tip.lua)
	tip = { function(value)
		return type(value) == "string" or type(value) == "number" or type(value) == "table" and not frame(value)
	end, "a text, or a list of lines" },
	-- the id of a choice, or a list of them where more than one can be chosen
	ids = { function(value)
		if type(value) ~= "table" then return id(value) end
		if frame(value) then return false end
		for _, one in ipairs(value) do
			if not id(one) then return false end
		end
		return true
	end, "the id of a choice, or a list of them" },
	-- what the addon calls something by, and the player never reads
	id = { id, "an id: a text or a number" },
	form = { function(value) return type(value) == "table" and type(value.Add) == "function" and type(value.Remove) == "function" end,
		"a form (Keys.Form)" },
}

function Options.Has(kind) return kinds[kind] ~= nil end

-- Nothing when `value` fits, otherwise what the option wants, in words.
function Options.Wrong(spec, value)
	local kind = kinds[spec.kind]
	if Client.IsSecret(value) then
		if spec.kind == "text" or spec.hidden then return end
		return "a value that is not hidden by the game"
	end
	if kind[1](value, spec) then return end
	if spec.values then return "one of " .. table.concat(spec.values, ", ") end
	local words = kind[2]
	if spec.least then words = words .. " from " .. spec.least end
	if spec.most then words = words .. " to " .. spec.most end
	return words
end

-- The choices of a list as the kit keeps them: a copy of each, with an `id` that can be read. One without it is left out, and said; so is an
-- icon that does not exist.
-- With `headers` (a menu, a Nav) a choice with `header = true` is a title over the choices after it: of it only the words are kept, so
-- that nothing can press or choose it, and it is kept only when a choice comes under it. Without `headers` the word says nothing.
function Options.Choices(list, name, headers)
	local out, title = {}, nil
	for i, one in ipairs(list or {}) do
		if headers and type(one) == "table" and one.header then
			local words = one.text
			if Client.IsSecret(words) or words ~= nil then title = { header = true, text = words } end
		elseif type(one) == "table" and id(one.id) then
			local copy = {}
			for key, value in pairs(one) do copy[key] = value end
			copy.header = nil
			copy.disabled = one.disabled and true or nil
			if copy.icon ~= nil and not Kit.IconData.places[copy.icon] then
				Client.Wrong(("%s: there is no icon %s"):format(name, tostring(copy.icon)), 3)
				copy.icon = nil
			end
			if title then
				out[#out + 1], title = title, nil
			end
			out[#out + 1] = copy
		else
			Client.Wrong(("%s: the choice %d has no id"):format(name, i), 3)
		end
	end
	return out
end

-- Whether `value`, the id of a choice or a list of them, has the choice `id`. A hidden value has none.
function Options.IsChosen(value, id)
	if Client.IsSecret(value) then return false end
	if type(value) ~= "table" then return value == id end
	for _, one in ipairs(value) do
		if one == id then return true end
	end
	return false
end

-- What `value` becomes when the player takes the choice `id` of `choices`: with `multiple` the list of the chosen ones, in the order of the
-- choices, with that one turned; without it the id. Nothing when nothing changes: the only one chosen is not let go.
function Options.Picked(choices, value, id, multiple)
	if not multiple then
		if Options.IsChosen(value, id) then return end
		return id
	end
	local was, out = Options.IsChosen(value, id), {}
	for _, one in ipairs(choices) do
		if one.id == id then
			if not was then out[#out + 1] = one.id end
		elseif Options.IsChosen(value, one.id) then
			out[#out + 1] = one.id
		end
	end
	return out
end

-- The points of a "space".
function Options.Space(value) return D.space[value] or value end
