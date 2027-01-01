-- Part 8: what every widget is made of: its type, its methods, its scripts. The frames and regions are the parts after it.
--
-- Imitates: a widget as the client gives it (a table whose methods are in its metatable, so what an addon writes on it is its
-- own), GetName, GetObjectType, IsForbidden, SetScript, GetScript, HookScript, HasScript. Facts W1 to W3, W7 and W12 of
-- docs/client-facts.md.
--
-- ONE STRICT RULE (docs/adr/0005). Asking a widget for a method:
--   the mock client has it                                   the function
--   the client has it on this type, the mock client does not  an error, with the file and the line
--   neither, or only another type has it                     nil, as in the game: it may be a field of the addon
-- A test that wants to ask anyway says Mock.MayAsk("Frame.SetID").
--
-- Gives the tests:
--   Mock.Look(widget)    what was set on it that only the eye sees: a copy, with a field for each setting (colour, texture, ...)
--   Mock.AddMethod(type, name, fn)   a method the client has and the mock client does not, on every widget of a type and of the
--                                    types made of it ("Region", "Texture", "Frame", ...), for the client of this test only. A name
--                                    the client does not have on that type, or one that is there already, is refused.
--   Mock.ui              for the parts of the mock client, not for tests
local Mock, G, H = ...
local lua = H.lua
local type, error, ipairs, pairs, setmetatable, newproxy, tostring = lua.type, lua.error, lua.ipairs, lua.pairs,
	lua.setmetatable, lua.newproxy, lua.tostring

local ui = {}
Mock.ui = ui

local records = setmetatable({}, { __mode = "k" })   -- widget -> what the mock client holds of it
ui.records = records
ui.kinds = {}   -- name -> type of widget

-- Types ---------------------------------------------------------------------------------------------------------------

local function look(kind, field, key)
	local found = kind[field][key]
	if found ~= nil then return found end
	for _, base in ipairs(kind.bases) do
		found = look(base, field, key)
		if found ~= nil then return found end
	end
end

local function clientHas(kind, key)
	for _, group in ipairs(kind.client) do
		if Mock.clientMethods[group][key] then return true end
	end
	for _, base in ipairs(kind.bases) do
		if clientHas(base, key) then return true end
	end
	return false
end

-- A type of widget. `bases` are the types it has all of; `client` the groups of client_methods.lua that are its own.
function ui.kind(name, bases, client)
	local kind = { name = name, bases = bases or {}, client = client or {}, methods = {}, runs = {}, knows = {} }
	kind.meta = { __index = function(_, key)
		local method = look(kind, "methods", key)
		if method then return method end
		if type(key) == "string" and clientHas(kind, key) and not Mock.IsAsked(name .. "." .. key) then
			error("the client has '" .. key .. "' on a " .. name .. ", the mock client does not: add it to Mock/ with its source", 2)
		end
		return nil
	end }
	ui.kinds[name] = kind
	return kind
end

local function isa(kind, name)
	if kind.name == name then return true end
	for _, base in ipairs(kind.bases) do
		if isa(base, name) then return true end
	end
	return false
end
ui.isa = isa

-- Is `value` a widget of this type?
function ui.is(value, name)
	local record = records[value]
	return record ~= nil and isa(record.kind, name)
end

-- The scripts of a type: `runs` those the mock client runs, `knows` those the client has and the mock client never runs.
function ui.scripts(kind, runs, knows)
	for name in lua.string.gmatch(runs or "", "%S+") do kind.runs[name] = true end
	for name in lua.string.gmatch(knows or "", "%S+") do kind.knows[name] = true end
end

-- Widgets -------------------------------------------------------------------------------------------------------------

function ui.new(kind, name)
	local widget = setmetatable({ [0] = newproxy() }, kind.meta)
	records[widget] = { kind = kind, name = name, object = widget, scripts = {}, hooks = {}, look = {}, points = {} }
	return widget, records[widget]
end

-- What the mock client holds of the widget a method was called on. The errors are those of the caller of the method.
function ui.rec(widget, method)
	local record = records[widget]
	if not record then error(method .. ": call it on a widget, with a colon", 3) end
	return record
end

-- Arguments. Called from a method, so the level 3 is the line of the addon.
local function what(value)
	if G.issecretvalue(value) then return "a secret " .. G.type(value) end
	return type(value)
end
function ui.number(value, name)
	if type(value) ~= "number" or value ~= value then error(name .. ": a number expected, got " .. what(value), 3) end
	return value
end
function ui.optional(value, name)
	if value == nil then return nil end
	if type(value) ~= "number" or value ~= value then error(name .. ": a number expected, got " .. what(value), 3) end
	return value
end
function ui.text(value, name)
	if type(value) == "number" then return tostring(value) end
	if type(value) ~= "string" then error(name .. ": a text expected, got " .. what(value), 3) end
	return value
end
function ui.boolean(value) return value and true or false end
function ui.widget(value, kind, name)
	local record = records[value]
	if not record or not isa(record.kind, kind) then
		error(name .. ": a " .. kind .. " expected, got " .. (record and "a " .. record.kind.name or what(value)), 3)
	end
	return record
end

function Mock.Look(widget)
	local record = records[widget]
	if not record then error("Mock.Look: a widget", 2) end
	local out = {}
	for key, value in pairs(record.look) do out[key] = value end
	return out
end

-- What a test adds is the test's own answer: the mock client gives none. It is protected in combat as the client protects it.
function Mock.AddMethod(typeName, method, fn)
	local kind = ui.kinds[typeName]
	if not kind then
		error("Mock.AddMethod: no type of widget '" .. tostring(typeName) .. "' (those of a domain are there after Mock.Use)", 2)
	end
	if type(method) ~= "string" or type(fn) ~= "function" then error("Mock.AddMethod: a type, the name of a method and a function", 2) end
	if look(kind, "methods", method) then
		error("Mock.AddMethod: a " .. typeName .. " has '" .. method .. "' already: a test adds a method, it does not replace one", 2)
	end
	if not clientHas(kind, method) then error("Mock.AddMethod: the client has no '" .. method .. "' on a " .. typeName, 2) end
	kind.methods[method] = function(self, ...)
		local record = ui.rec(self, method)
		if ui.blocked(record, method) then return end
		return fn(self, ...)
	end
end

-- Methods that only keep what the eye would see: a kind, a method, the field of Mock.Look, and how the arguments are checked.
function ui.keep(kind, method, field, check)
	kind.methods[method] = function(self, ...)
		local record = ui.rec(self, method)
		if ui.blocked(record, method) then return end
		local value, more = check(method, ...)
		record.look[field] = value
		if more then
			for key, extra in pairs(more) do record.look[key] = extra end
		end
	end
end
-- The checks of ui.keep. They are two calls below the line of the addon.
ui.check = {
	flag = function(_, value) return value and true or false end,
	number = function(method, value)
		if type(value) ~= "number" then error(method .. ": a number expected, got " .. what(value), 3) end
		return value
	end,
	text = function(method, value)
		if type(value) ~= "string" then error(method .. ": a text expected, got " .. what(value), 3) end
		return value
	end,
	-- `n` numbers, as a list
	numbers = function(n)
		return function(method, ...)
			local out = { ... }
			for i = 1, n do
				if type(out[i]) ~= "number" then error(method .. ": " .. n .. " numbers expected", 3) end
			end
			return out
		end
	end,
	-- one of the words of the client
	one = function(words)
		local ok = {}
		for word in lua.string.gmatch(words, "%S+") do ok[word] = true end
		return function(method, value)
			if not ok[value] then error(method .. ": one of " .. words .. " expected, got " .. tostring(value), 3) end
			return value
		end
	end,
}

-- Protected calls in combat (combat.lua replaces it): true when the call must do nothing.
function ui.blocked() return false end

-- The base types ------------------------------------------------------------------------------------------------------

local named = ui.kind("Named")
ui.Named = named
function named.methods.GetName(self) return ui.rec(self, "GetName").name end
function named.methods.GetObjectType(self) return ui.rec(self, "GetObjectType").kind.name end
function named.methods.IsForbidden(self) ui.rec(self, "IsForbidden") return false end

local object = ui.kind("Object", { named }, { "Object" })
ui.Object = object
function object.methods.GetParent(self) return ui.rec(self, "GetParent").parent end

-- Scripts -------------------------------------------------------------------------------------------------------------

local function checkScript(record, name, method)
	if type(name) ~= "string" then error(method .. ": the name of a script expected", 3) end
	if look(record.kind, "runs", name) then return end
	if look(record.kind, "knows", name) then
		error("the client runs '" .. name .. "' on a " .. record.kind.name .. ", the mock client does not: add it to Mock/", 3)
	end
	-- W7
	error(record.kind.name .. ':' .. method .. '(): the ' .. record.kind.name .. ' has no script "' .. name .. '"', 3)
end

-- Runs the script and then the hooks, each as the client calls a function of an addon.
function ui.run(widget, name, ...)
	local record = records[widget]
	local script, hooks = record.scripts[name], record.hooks[name]
	if script then Mock.Run(script, widget, ...) end
	if hooks then
		for _, hook in ipairs({ lua.unpack(hooks) }) do Mock.Run(hook, widget, ...) end
	end
end
function ui.has(widget, name)
	local record = records[widget]
	return record.scripts[name] ~= nil or record.hooks[name] ~= nil
end

-- Who wants to know that a script was set (the sizes, the update of each frame).
ui.watchers = {}

-- SetScript, GetScript, HookScript and HasScript, for a type that has scripts.
function ui.scriptable(kind)
	function kind.methods.SetScript(self, name, fn)
		local record = ui.rec(self, "SetScript")
		checkScript(record, name, "SetScript")
		if fn ~= nil and type(fn) ~= "function" then error("SetScript(): a function or nil expected", 2) end
		record.scripts[name], record.hooks[name] = fn, nil   -- W1: what was hooked is gone
		if record.hooked then record.hooked[name] = nil end
		for _, watch in ipairs(ui.watchers) do watch(record, name) end
	end
	function kind.methods.HookScript(self, name, fn)
		local record = ui.rec(self, "HookScript")
		checkScript(record, name, "HookScript")
		if type(fn) ~= "function" then error("HookScript(): a function expected", 2) end
		if not record.scripts[name] and not record.hooks[name] then
			record.scripts[name] = fn   -- W2
		else
			record.hooks[name] = record.hooks[name] or {}
			record.hooks[name][#record.hooks[name] + 1] = fn
			if record.hooked then record.hooked[name] = nil end
		end
		for _, watch in ipairs(ui.watchers) do watch(record, name) end
		return true
	end
	function kind.methods.GetScript(self, name)
		local record = ui.rec(self, "GetScript")
		checkScript(record, name, "GetScript")
		local script, hooks = record.scripts[name], record.hooks[name]
		if not hooks then return script end
		-- W3: with hooks it is another function, which runs the script and then them
		record.hooked = record.hooked or {}
		if not record.hooked[name] then
			local all = { script, lua.unpack(hooks) }
			record.hooked[name] = function(...)
				for i = 1, #all do all[i](...) end
			end
		end
		return record.hooked[name]
	end
	function kind.methods.HasScript(self, name)
		local record = ui.rec(self, "HasScript")
		return (look(record.kind, "runs", name) or look(record.kind, "knows", name)) and true or false
	end
end
