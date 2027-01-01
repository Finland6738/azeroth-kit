-- The cases of a component, worked out from its description: every variant in every size and state, and every option. The page of the components
-- shows them and Tests/test_components.lua of the kit goes through them, so a variant that is added to a description is in both.
local _, ns = ...

local Cases = {}
ns.Cases = Cases

-- A value for each kind of option (UI/Options.lua). A number has one for its name, or one between its limits.
local NUMBERS = { width = 160, height = 40, maxLines = 1, perRow = 2, minWidth = 200, count = 3, value = 64, max = 100, step = 5,
	rowHeight = 40, visibleRows = 4, maxLetters = 20, maxBytes = 40, fontSize = 24 }
local VALUES = { flag = true, error = true, token = "accent", font = "title-large", icon = "info", space = "lg", id = "sample" }

-- An option that a value of its kind would not show: a function that does nothing, or a list of what it wants.
local function nothing() end
local NAMED = {
	texture = "Interface\\Icons\\INV_Misc_QuestionMark",   -- a picture of the game, in the game
	format = function(value) return value .. " %" end,
	-- the effects in the frame of a unit
	harmful = { "magic", "curse", "poison", "disease" },
	helpful = { "Interface\\Icons\\INV_Misc_QuestionMark" },
	heals = { { texture = "Interface\\Icons\\INV_Misc_QuestionMark" } },
	lacking = "Interface\\Icons\\INV_Misc_QuestionMark",
}

-- What a thing that holds others holds here: boxes that differ in height, the last with a longer word. `parent` is where they are made.
local function children(parent, words)
	local out = {}
	for i = 1, 5 do
		out[i] = ns.Kit.Widgets.Text(parent, { variant = i % 2 == 0 and "body" or "label", text = i == 5 and words.text or words.text:sub(1, 1) .. i })
	end
	return out
end

-- The choices of a component that has them: three, each with words and an icon.
local function choices(words)
	local out = {}
	for i, one in ipairs({ { "one", "list" }, { "two", "grid_view" }, { "three", "calendar_month" } }) do
		out[i] = { id = one[1], text = words.text .. " " .. i, icon = one[2] }
	end
	return out
end

-- The same with all that a choice can say: what is chosen, a number, something new, a second line, why it cannot be taken.
local function full(words)
	local out = choices(words)
	out[1].badge, out[2].chosen, out[2].note, out[3].new = "3", true, words.text, true
	out[4] = { id = "four", text = words.text .. " 4", icon = "lock", disabled = true, note = words.text }
	return out
end

-- The columns of a table and its data: a text, a number at the end and, under the first, two rows of a tree.
local function columns(words)
	return { { id = "text", title = words.text }, { id = "number", title = "%", width = 56, align = "end" } }
end

local function data(words)
	local out = {}
	for i, number in ipairs({ 1280, 34, 512 }) do
		out[i] = { id = "row" .. i, text = words.text .. " " .. i, number = number }
	end
	out[1].under = { { id = "row1a", text = words.text .. " a", number = 7 }, { id = "row1b", text = words.text .. " b", number = 19 } }
	return out
end

local function tree(_, datum) return datum.under end

-- The lines of a chart: two, over five days, one with a hole and one below zero. A variant that says it draws fewer (`series`) gets the first ones.
local function series(words)
	local points = {}
	for i, value in ipairs({ 20, 34, 30, 52, 60 }) do points[i] = { y = value, text = words.text:sub(1, 1) .. i } end
	return { { text = words.text .. " 1", points = points }, { text = words.text .. " 2", points = { 50, 46, false, -12, 8 } } }
end

-- The points of a chart with two axes of numbers (ScatterPlot): the same two series, each point with its place across and a size.
local function points(words)
	local out = series(words)
	for _, one in ipairs(out) do
		for i, value in ipairs(one.points) do
			local y = type(value) == "table" and value.y or value
			one.points[i] = y and { x = i * 10, y = y, size = i, text = words.text:sub(1, 1) .. i } or false
		end
	end
	return out
end

-- The series a component draws.
local function drawn(component, words)
	return (component.options.xScale and points or series)(words)
end

-- What a tooltip says: a title, a line and a line of a kind.
local function lines(words) return { title = words.text, words.text, { text = words.text, token = "warning" } } end

-- The values to show of one option: none when a sample says nothing (a function, a form).
local function samples(component, name, spec, words)
	if NAMED[name] then return { NAMED[name] } end
	if name == "choices" then return { choices(words), full(words) } end
	if name == "series" then return { drawn(component, words), {} } end
	if name == "zones" then
		return { { x = 30, y = 20, topLeft = words.text, topRight = words.text, bottomLeft = words.text, bottomRight = words.text } }
	end
	if name == "lines" then return { { { value = 40, text = words.text }, { value = 12.5 } } } end
	-- the second line of a chart, hidden
	if name == "off" then return { { words.text .. " 2", words.text:sub(1, 1) .. "2" } } end   -- a line, or a part where the parts are named
	if component.options.columns then
		if name == "columns" then return { columns(words) } end
		if name == "rows" then return { data(words) } end
		if name == "sort" then return { { column = "number", descending = true } } end
		if name == "tree" then return { tree } end
	end
	if name == "rows" then return { choices(words) } end
	if name == "menu" then return { full(words) } end
	if name == "value" and component.options.choices then return { "two" } end
	-- what would open over its window is closed here: the page is not covered (PageComponents.lua has a button for it)
	if name == "open" and component.options.backdrop then return { false } end
	if spec.kind == "tip" then return { words.text, lines(words) } end
	if name == "actions" then return { { { text = words.text, variant = "primary" }, { text = words.text } } } end
	if spec.kind == "choice" then return spec.values end
	if spec.kind == "text" then return { words.text } end
	if spec.kind == "number" then
		return { NUMBERS[name] or spec.most and ((spec.least or 0) + spec.most) / 2 or (spec.least or 0) + 1 }
	end
	-- one of the client that counts nothing: a case looks the same at any moment. Those that move are in Showcase.lua
	if spec.kind == "duration" then
		local util = _G.C_DurationUtil
		return { util and util.CreateDuration() }
	end
	if spec.kind == "children" then return { children } end
	return { VALUES[spec.kind] }
end

local function sorted(map)
	local out = {}
	for key in pairs(map) do out[#out + 1] = key end
	table.sort(out)
	return out
end

-- The first `series` of these, when the variant draws no more.
local function fitting(component, variant, list)
	for _, one in ipairs(component.variants) do
		if one.id == (variant or component.variants[1].id) and one.series and #list > one.series then
			return { unpack(list, 1, one.series) }
		end
	end
	return list
end

-- The cases of a component (Registry.Get), in order: { label, options, state }. `words`: { text, long }, what the texts say.
function Cases.Of(component, words)
	local out, needed = {}, {}
	for name, spec in pairs(component.options) do
		if spec.needed then needed[name] = samples(component, name, spec, words)[1] end
	end
	-- what goes away by itself stays, in the page of the components
	if component.options.seconds then needed.seconds = 0 end
	-- what takes rows or choices shows some
	if component.options.rows and component.options.choices then needed.choices = choices(words) end
	if component.options.series then needed.series = drawn(component, words) end
	-- a bar of a cast is empty when nobody casts
	if component.options.casting then needed.casting, needed.value, needed.max = "cast", 1.7, 3 end
	if component.options.columns then
		needed.columns, needed.rows = columns(words), data(words)
		needed.tree = component.options.tree and tree or nil
	end
	local function add(label, options, state)
		for name, value in pairs(needed) do
			if options[name] == nil then options[name] = value end
		end
		if options.series then options.series = fitting(component, options.variant, options.series) end
		out[#out + 1] = { label = label, options = options, state = state }
	end
	for _, variant in ipairs(component.variants) do
		for _, size in ipairs(component.sizes or { false }) do
			local label = variant.id .. (size and " " .. size or "")
			add(label, { variant = variant.id, size = size or nil })
			for _, state in ipairs(component.states) do add(label .. " " .. state, { variant = variant.id, size = size or nil }, state) end
		end
	end
	-- what is not pressed without it answers to the pointer only with it
	if component.plainWithoutClick then add("onClick", { onClick = nothing }) end
	for _, name in ipairs(sorted(component.options)) do
		local spec = component.options[name]
		if name ~= "variant" and name ~= "size" and not component.has[component.stateOf[name] or name] then
			for i, value in ipairs(samples(component, name, spec, words)) do
				local said = type(value) ~= "function" and type(value) ~= "table" and " = " .. tostring(value) or ""
				if type(value) == "table" and i > 1 then said = " " .. i end
				local case = { [name] = value }
				-- a size of the words is seen only with words, and those of a box are its value
				if name == "fontSize" then
					local value = component.options.value
					if component.options.text then case.text = words.text end
					if value then case.value = value.kind == "ids" and "one" or words.text end
				end
				add(name .. said, case)
			end
			if spec.kind == "text" or spec.kind == "tip" then add(name .. ", long", { [name] = words.long, width = component.options.width and 160 or nil }) end
		end
	end
	return out
end

-- Makes one of them on `parent`.
function Cases.Make(component, case, parent, words)
	local options = {}
	for name, value in pairs(case.options) do
		options[name] = value == children and children(parent, words) or value
	end
	local byOption
	for option, state in pairs(component.stateOf) do
		if state == case.state then
			options[option] = true
			byOption = true
		end
	end
	local widget = ns.Kit.Widgets[component.name](parent, options)
	if case.state and not byOption then ns.Kit.States.Put(widget, case.state, true) end
	return widget
end
