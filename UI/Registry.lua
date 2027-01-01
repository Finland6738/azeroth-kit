-- The base of the components: the registry, the factory and the life of an object (ADR 0003, points 4 to 10; ADR 0006). Lua 5.1. GPL-3.0.
-- Written for the kit. After Options.lua, Pool.lua, States.lua and Behaviours.lua.
--
-- For an addon:
--   local text = Kit.Widgets.Text(parent, { variant = "title", text = L["..."] })
--   text:Set("text", other)     text:Set({ text = other, width = 200 })     text:Get("text")     text:Release()
-- Every component has these three methods, and every option goes through them. The names of the options are in docs/components.md, the same in
-- all. The table that is given is read and not kept. Set tells nobody: onChange and the like speak only of what the player does.
-- What was released is not to be touched: it will be another one's.
--
-- For a component, in its own file, UI/<Family>/<Name>.lua:
--   Kit.Registry.Add({
--     name = "Text", family = "Base",      kind = "Button" when it is one ("Frame" when it is not said)
--     variants = { { id = "body", font = "body-medium", token = "text-1" }, ... },   the first is the usual one
--     sizes = { "sm", "md" },              if it has sizes: names of ThemeData.sizeOrder
--     states = { "loading", "error" },     beside those of its behaviours. For `disabled`, `loading`, `error`, `readonly` and
--                                          `indeterminate` there is an option with the same name
--     behaviours = { "pressable" },        names of Behaviours.lua
--     chosenAs = "on",                     for a selectable one: "selected" when it is not said
--     look = { disabled = { fill = false } },   what a state changes here (States.lua)
--     options = { text = { kind = "text", needed = true }, ... },   (Options.lua). `name = false` takes away an option a behaviour brings
--     still = true,                        it does not shrink when pressed (Behaviours.lua)
--     widthIsLeast = true,                 its `width` is a minimum: what is in it may need more
--   }, methods, how)
-- `methods` are public, copied on the frame. `how` are the functions the base calls, and nobody else sees; each only if it is needed:
--   build(widget)                        once, when the frame is made: its textures and texts, in widget.kit
--   fill(widget, options, changed)       after a Set: changed.<option> says what is new. The first time everything is
--   paint(widget, options)               the colours that States.lua does not put by itself
--   look(widget, changed)                the look changed, for what a token cannot say (Theme.Changed)
--   arrange(widget, child)               a thing it holds (Registry.Hold) has another size, or was shown or hidden
--   drop(widget, child)                  a thing it held was released, or went to another one
--   placed(widget)                       who holds it has placed it, with the others it holds (Layout)
--   click(widget, button), keys          what it does at a click, and its keys (Behaviours.lua)
--   armed(widget)                        for the behaviour `confirm`: it was armed, or is as before
--   scripts = { OnSizeChanged = fn }     put together with those of the behaviours. Nobody else sets a script of a component
--   clear(widget)                        it is released: what the next one must not find
local _, ns = ...
local Kit = ns.Kit
local D, Class, Client, Settings, Theme = Kit.ThemeData, Kit.Class, Kit.Client, Kit.Settings, Kit.Theme
local Options, Pool, States, Behaviours = Kit.Options, Kit.Pool, Kit.States, Kit.Behaviours

local Registry = {}
Kit.Registry = Registry

local components, order = {}, {}   -- name -> component; and the names, as they registered

-- The lists of the families that are loaded, each with the namespace of the folder that loaded it. A list in a second folder would make
-- its tables of the kit again, under what uses the first ones. In one folder the client itself refuses a list a second time (E15).
local lists = {}

-- The first file of each list says it is there, after it has seen that `ns.Kit` is the core of its version (ADR 0001, point 16).
function Kit.Family(list, folder)
	local first = lists[list]
	if first and first ~= folder then
		return Client.Wrong("the list " .. list .. " is loaded by two folders: a family is named in one folder only (ADR 0001, point 16)", 2)
	end
	lists[list] = folder
end

-- The factories, by name. A name that is not there is an error, in the game too: nothing could go on without it.
local Widgets = setmetatable({}, { __index = function(_, name)
	error("the kit has no component " .. tostring(name) .. " here: is its family loaded? (docs/components.md)", 2)
end })
Kit.Widgets = Widgets

-- The states the addon sets, each with the option of its name.
local STATES = {
	disabled = { kind = "flag", usual = false }, loading = { kind = "flag", usual = false }, readonly = { kind = "flag", usual = false },
	indeterminate = { kind = "flag", usual = false }, error = { kind = "error", usual = false },
}

local ALL = setmetatable({}, { __index = function() return true end })   -- `changed` of something new

-- --- one object: set, asked, released ---------------------------------------------------------------------------------------

local function names(map)
	local out = {}
	for name in pairs(map) do out[#out + 1] = name end
	table.sort(out)
	return table.concat(out, ", ")
end

-- Writes one option. `level`: who is told, when it is wrong. In the game a wrong one stays as it was.
local function put(widget, name, value, changed, level)
	local kit = widget.kit
	local component, options = kit.component, kit.options
	local spec = component.options[name]
	if not spec then
		return Client.Wrong(("%s has no option %s: it has %s"):format(component.name, tostring(name), names(component.options)), level + 1)
	end
	if value ~= nil then
		local want = Options.Wrong(spec, value)
		if want then
			local said = Client.IsSecret(value) and "a hidden value" or tostring(value)
			return Client.Wrong(("%s: %s cannot be %s: it takes %s"):format(component.name, name, said, want), level + 1)
		end
	end
	local before = rawget(options, name)
	-- a hidden value cannot be compared, and a list, or a duration object of the client, may have other things in it
	if type(value) ~= "table" and type(value) ~= "userdata" and not Client.IsSecret(value) and not Client.IsSecret(before) and before == value then return end
	options[name] = value
	changed[name] = true
end

local function update(widget, changed)
	local kit = widget.kit
	local component, options, flags = kit.component, kit.options, kit.flags
	kit.variant = component.byId[options.variant]
	for option, state in pairs(component.stateOf) do
		if changed[option] then
			local value = options[option]
			flags[state] = (type(value) == "string" or value == true) and true or nil
		end
	end
	for _, behaviour in ipairs(component.behaviours) do
		if behaviour.fill then behaviour.fill(widget, options, changed) end
	end
	if component.how.fill then component.how.fill(widget, options, changed) end
	States.Draw(widget)
end

-- Whether a widget was released: for a method that changes something, which then does nothing. An error in the tests.
function Registry.Gone(widget)
	if not widget.kit.released then return false end
	Client.Wrong(widget.kit.component.name .. ": it was released", 3)
	return true
end

local Widget = {}

-- One option and its value (nil: the usual one again), or a table of them.
function Widget:Set(name, value)
	if Registry.Gone(self) then return end
	local changed = {}
	if type(name) == "table" then
		for one, its in pairs(name) do put(self, one, its, changed, 2) end
	else
		put(self, name, value, changed, 2)
	end
	if next(changed) ~= nil then update(self, changed) end
end

-- Gives a component that is in another the options of the same name, as they are: also those that are nil, which a table given to Set
-- cannot say (`{ width = nil }` is an empty table in Lua, and the old width would stay).
function Registry.Pass(options, inner, ...)
	local changed = {}
	for i = 1, select("#", ...) do
		local name = select(i, ...)
		put(inner, name, options[name], changed, 2)
	end
	if next(changed) ~= nil then update(inner, changed) end
end

-- The value of an option now: what was set, or the usual one.
function Widget:Get(name)
	local kit = self.kit
	if not kit.component.options[name] then
		return Client.Wrong(("%s has no option %s: it has %s"):format(kit.component.name, tostring(name), names(kit.component.options)), 2)
	end
	return kit.options[name]
end

-- It is not needed any more: hidden, out of its place, and ready to be another one. Scripts the addon hooked on it would stay: who hooks one
-- does not release it.
-- One that holds something protected cannot be hidden in a fight: it is released when the fight ends.
local function giveBack(widget)
	if not widget.kit.released then widget.kit.component.pool:Give(widget) end
end

function Widget:Release()
	local kit = self.kit
	if kit.released then return Client.Wrong(kit.component.name .. ": it was released already", 2) end
	if Client.Locked(self) then return Client.AfterFight(self, giveBack) end
	giveBack(self)
end

local function clean(widget)
	local kit = widget.kit
	local component = kit.component
	Registry.Let(widget)
	kit.released = true   -- before Hide: what a script of hiding would tell, it does not
	widget:Hide()
	for _, behaviour in ipairs(component.behaviours) do
		if behaviour.clear then behaviour.clear(widget) end
	end
	if component.how.clear then component.how.clear(widget) end
	if component.how.look then Theme.Changed:Leave(widget, component.how.look) end
	widget:ClearAllPoints()
	kit.options, kit.flags, kit.width, kit.height = setmetatable({}, component.usual), {}, nil, nil
end

-- --- things that hold others ------------------------------------------------------------------------------------------------

local function tell(widget)
	local holder = widget.kit.holder
	if holder then holder.kit.component.how.arrange(holder, widget) end
end

local function onShown(widget)
	local kit = widget.kit
	local shown = widget:IsShown()
	if kit.shown == shown then return end   -- its window was shown or hidden, not itself
	kit.shown = shown
	tell(widget)
end

-- `holder` places `widget`, and hears by `how.arrange` when it has another size, or is shown or hidden. Only what the kit made can tell; a frame
-- of the addon is placed too, and then the addon calls the holder when it changes.
function Registry.Hold(holder, widget)
	local kit = widget.kit
	if not (kit and kit.component) then return end
	if kit.holder ~= holder then Registry.Let(widget) end
	kit.holder, kit.shown = holder, widget:IsShown()
	if not kit.heard then
		kit.heard = true
		widget:HookScript("OnShow", onShown)
		widget:HookScript("OnHide", onShown)
	end
end

-- Nobody holds it now.
function Registry.Let(widget)
	local kit = widget.kit
	local holder = kit and kit.holder
	if not holder then return end
	kit.holder = nil
	local drop = holder.kit.component.how.drop
	if drop then drop(holder, widget) end
end

-- Who holds it hears of it though its size is the same: something else it needs of its holder changed (the label of a Field).
function Registry.Retell(widget) tell(widget) end

-- The size of a component by its own content. Who holds it is told when it is another one.
function Registry.Resize(widget, width, height)
	local kit = widget.kit
	if width == kit.width and height == kit.height then return end
	kit.width, kit.height = width, height
	widget:SetSize(width, height)
	tell(widget)
end

-- How wide and how high its anchors make a frame, when they hold it from two sides: then its own size does not count. Nothing for a side that
-- is free, or whose size the game hides: what hangs on the fill of a bar with a hidden value (docs/client-facts.md, V13).
function Registry.Room(widget)
	local left, right, top, bottom
	for i = 1, widget:GetNumPoints() do
		local point = widget:GetPoint(i)
		left, right = left or point:find("LEFT"), right or point:find("RIGHT")
		top, bottom = top or point:find("TOP"), bottom or point:find("BOTTOM")
	end
	local width, height = left and right and widget:GetWidth() or nil, top and bottom and widget:GetHeight() or nil
	return Client.Plain(width), Client.Plain(height)
end

-- The width and the height of a thing that is placed, always as numbers: where the game hides them, those its component took by its content,
-- or these.
local WIDTH, HEIGHT = 120, 16
function Registry.Size(widget)
	local kit = widget.kit
	return Client.Plain(widget:GetWidth(), kit and kit.width or WIDTH), Client.Plain(widget:GetHeight(), kit and kit.height or HEIGHT)
end

-- The things for a column of a container: what takes a width and is not pressed (a text, a bar) fills the line, the rest keeps its own
-- size. An entry that says its own place stays as it is.
function Registry.Stretched(list)
	local out = {}
	for i, one in ipairs(list) do
		local component = one.kit and one.kit.component
		if component and component.options.width and not component.has.hover then out[i] = { one, align = "stretch" } else out[i] = one end
	end
	return out
end

-- Calls `fn(widget, component)` for each component in `list` (of frames, or of { frame, ... }) and, after it, for those in what it holds,
-- until one call gives something, which is then given. A released one is passed over.
function Registry.Walk(list, fn)
	for _, entry in ipairs(list or {}) do
		local one = entry.GetObjectType and entry or entry[1]
		local kit = one.kit
		local component = kit and kit.component
		if component and not kit.released then
			local found = fn(one, component)
			if found == nil and component.options.children then found = Registry.Walk(kit.options.children, fn) end
			if found ~= nil then return found end
		end
	end
end

-- The form of a container goes to the components in it that take the keyboard and have none of their own, through what holds others too, in
-- the order they are in. `given` (a table of the container, empty at first) remembers them, with the use they were in.
function Registry.GiveForm(list, form, given)
	if not form then return end
	Registry.Walk(list, function(one, component)
		if component.options.form and not one.kit.options.form then
			given[one] = one.kit.options
			one:Set("form", form)
		end
	end)
end

-- Takes `form` back from those it was given to, if they are still in it and are not used again by another one.
function Registry.TakeForm(given, form)
	for one, options in pairs(given) do
		given[one] = nil
		if one.kit.options == options and not one.kit.released and options.form == form then one:Set("form", nil) end
	end
end

-- --- a component ------------------------------------------------------------------------------------------------------------

-- One function for each script, for all the objects of the component.
local function join(component)
	local all = {}
	local function add(scripts)
		for script, fn in pairs(scripts or {}) do
			all[script] = all[script] or {}
			table.insert(all[script], fn)
		end
	end
	for _, behaviour in ipairs(component.behaviours) do add(behaviour.scripts) end
	add(component.how.scripts)
	for script, list in pairs(all) do
		all[script] = list[2] and function(...)
			for _, fn in ipairs(list) do fn(...) end
		end or list[1]
	end
	return all
end

local function make(component, parent)
	local widget = Class.Put(CreateFrame(component.kind, nil, parent), component.class)
	local kit, how = widget.kit, component.how
	kit.component, kit.parts = component, {}
	for _, behaviour in ipairs(component.behaviours) do
		if behaviour.build then behaviour.build(widget) end
	end
	if how.build then how.build(widget) end
	for script, fn in pairs(component.scripts) do widget:SetScript(script, fn) end
	return widget
end

-- The client tells a frame its size only when it is another one than the last it told. One that is used again between the same edges as in its
-- life before is told nothing, and would keep the size it took before it had edges: it looks by itself, once.
local function measure(widget)
	local kit = widget.kit
	local sized, life = kit.component.scripts.OnSizeChanged, kit.options
	if not sized then return end
	Client.NextFrame(function()
		if kit.options == life and not kit.released then sized(widget) end
	end)
end

local function factory(component)
	local how = component.how
	return function(parent, options)
		parent = parent or UIParent
		local widget, new = component.pool:Take(parent)
		local kit = widget.kit
		kit.options, kit.flags, kit.released = setmetatable({}, component.usual), {}, nil
		if not new then
			widget:SetParent(parent)
			widget:SetAlpha(1)
			widget:Show()
		end
		for name, value in pairs(options or {}) do put(widget, name, value, {}, 2) end
		update(widget, ALL)
		if how.look then Theme.Changed:Listen(widget, how.look) end
		if not new then measure(widget) end
		return widget
	end
end

local function copy(from, to)
	for key, value in pairs(from or {}) do to[key] = value end
	return to
end

-- A component enters, by itself: nothing else has a list of them. The same one again is nothing new: no list of the kit
-- names a file twice (ADR 0003, point 14), and an addon that does it all the same loses nothing.
function Registry.Add(description, methods, how)
	local name, family = description.name, description.family
	if components[name] then
		if components[name].family == family then return end
		error(("the family %s has a component %s already: %s cannot add it"):format(components[name].family, name, family), 2)
	end
	-- a copy: the lists of the description stay as they were written
	local component = copy({ how = how or {}, behaviours = {}, byId = {}, stateOf = {}, states = {}, options = {} }, copy(description, {}))
	component.kind = description.kind or "Frame"

	local ids, has = {}, {}
	for i, variant in ipairs(description.variants) do
		ids[i], component.byId[variant.id] = variant.id, variant
	end
	component.options.variant = { kind = "choice", values = ids, usual = ids[1] }
	if description.sizes then
		local sizes, usual = description.sizes, nil
		for _, size in ipairs(sizes) do usual = size == Settings.size and size or usual end
		component.options.size = { kind = "choice", values = sizes, usual = usual or sizes[1] }
	end

	local given = { Widget }
	for i, one in ipairs(description.behaviours or {}) do
		local behaviour = Behaviours[one] or error(name .. ": there is no behaviour " .. tostring(one), 2)
		component.behaviours[i] = behaviour
		given[#given + 1] = behaviour.methods
		copy(behaviour.options, component.options)
		for _, state in ipairs(behaviour.states or {}) do has[state] = true end
		if behaviour == Behaviours.selectable then
			component.stateOf.chosen = description.chosenAs or "selected"
			has[component.stateOf.chosen] = true
		end
	end
	for _, state in ipairs(description.states or {}) do has[state] = true end
	for _, state in ipairs(D.stateOrder) do
		if has[state] then
			component.states[#component.states + 1] = state
			if STATES[state] then component.options[state], component.stateOf[state] = STATES[state], state end
		end
	end
	copy(description.options, component.options)
	for option, spec in pairs(component.options) do
		if spec == false then component.options[option] = nil end
	end

	local usual = {}
	for option, spec in pairs(component.options) do usual[option] = spec.usual end
	component.has, component.usual = has, { __index = usual }
	given[#given + 1] = methods
	component.class = Class.New(name, unpack(given))
	component.scripts = join(component)
	component.pool = Pool.New(function(parent) return make(component, parent) end, clean)
	components[name], order[#order + 1] = component, name
	rawset(Widgets, name, factory(component))
end

-- What is known of a component: its description, with `options` (those of its behaviours and states too) and `states` whole. Nothing for a name
-- nobody registered.
function Registry.Get(name) return components[name] end

-- The names of the components that are loaded, in the order they registered.
function Registry.Names()
	local out = {}
	for i, name in ipairs(order) do out[i] = name end
	return out
end
