-- What every component of the kit has to do, whatever it is: the tests go through all those that are registered, and take their cases from the
-- descriptions (Gallery/AzerothKitGallery/Cases.lua). A new component, or a new variant, is in them by itself. What only one component does
-- is in a file of its family, test_family_<name>.lua. It is slow, so the runner divides it: a component is a group, and each group is in one part.
-- run_tests: parts 4
local ADDON = "ExampleAddon"
local WORDS = { text = "Ready", long = "The quick brown fox jumps over the lazy dog, and then it comes back to see whether the dog is still there" }

local ns, Kit, choose, prefixes = nil, nil, nil, 0

-- The lists of the families, and with `parts` those of their parts, as UI/Choices/Range.xml.
local function families(parts)
	local out = {}
	for _, path in ipairs(Mock.List("UI")) do
		local folder, name = path:match("^UI/([^/]+)/([^/]+)%.xml$")
		if folder and (parts or folder == name) then out[#out + 1] = path end
	end
	return out
end

-- `only`: one list, with what it says it needs; else every family.
local function load(style, only)
	Mock.Use("spells")   -- the time of a cast is counted by the client
	prefixes = prefixes + 1
	local saved = {}
	ns = { KitSettings = { name = "Example Addon", prefix = "ExampleComponents" .. prefixes, style = style,
		path = "Interface\\AddOns\\ExampleAddon\\Libs\\AzerothKit\\", get = function(key) return saved[key] end,
		set = function(key, value) saved[key] = value end, watch = function() end, text = function() end } }
	Mock.LoadList("Kit.xml", ADDON, ns)
	for _, path in ipairs(only and { only } or families()) do Mock.LoadFamily(path, ADDON, ns) end
	Mock.Load("Gallery/AzerothKitGallery/Cases.lua", ADDON, ns)
	Kit = ns.Kit
	choose = function(key, value) Kit.Settings.Set(key, value) end
end

local function window()
	local frame = CreateFrame("Frame", nil, UIParent)
	frame:SetSize(400, 300)
	frame:SetPoint("CENTER")
	return frame
end

-- Makes a case and puts it in the middle of `parent`.
local function made(component, case, parent)
	local widget = ns.Cases.Make(component, case, parent, WORDS)
	widget:SetPoint("CENTER")
	return widget
end

local function said(value)
	if type(value) ~= "table" then return tostring(value) end
	if value.GetObjectType then return "<" .. value:GetObjectType() .. ">" end
	local keys, out = {}, {}
	for key in pairs(value) do keys[#keys + 1] = tostring(key) end
	table.sort(keys)
	for i, key in ipairs(keys) do
		local one = value[key]
		if one == nil then one = value[tonumber(key)] end
		out[i] = key .. "=" .. said(one)
	end
	return "{" .. table.concat(out, " ") .. "}"
end

-- Everything that is seen of a thing, in words: what is shown in it, how large, where, and how it is painted.
local function seen(widget)
	local out = {}
	local function visit(one, depth)
		local points = {}
		for i = 1, one:GetNumPoints() do
			local point, _, other, x, y = one:GetPoint(i)
			points[i] = ("%s %s %.2f %.2f"):format(point, other, x, y)
		end
		table.sort(points)
		-- the opacity of SetVertexColor and SetAlpha are one value (G9), said by GetAlpha; the look keeps the last one of the vertex colour
		local looks = CopyTable(Mock.Look(one))
		if looks.vertexColor then looks.vertexColor[4] = nil end
		-- what the end of a line is anchored to is a frame of this thing, and another one in another thing
		for _, key in ipairs({ "startPoint", "endPoint" }) do
			if looks[key] then looks[key][2] = "anchored" end
		end
		out[#out + 1] = ("%d %s %.2f x %.2f alpha %.2f at %s: %s %s"):format(depth, one:GetObjectType(), one:GetWidth(), one:GetHeight(),
			one:GetAlpha(), table.concat(points, ", "), said(looks), one.GetText and tostring(one:GetText()) or "")
		if one.GetRegions then
			for _, region in ipairs({ one:GetRegions() }) do if region:IsShown() then visit(region, depth + 1) end end
			for _, child in ipairs({ one:GetChildren() }) do if child:IsShown() then visit(child, depth + 1) end end
		end
	end
	visit(widget, 0)
	table.sort(out)
	return table.concat(out, "\n")
end

local function same(a, b, note)
	if a == b then return end
	local x, y = a:gmatch("[^\n]+"), b:gmatch("[^\n]+")
	for p in x do
		local q = y()
		if p ~= q then fail(note .. "\n  this one: " .. p .. "\n  another:  " .. tostring(q)) end
	end
	fail(note .. "\n  one more: " .. tostring(y()))
end

local function has(component, behaviour)
	for _, one in ipairs(component.behaviours) do
		if one == Kit.Behaviours[behaviour] then return true end
	end
	return false
end

local function first(component) return ns.Cases.Of(component, WORDS)[1] end

load()
local names = Kit.Registry.Names()

describe("the components", function()
	it("are found in the families", function() truthy(names[1], "no component is registered") end)
end)

for _, name in ipairs(names) do
	describe(name, function()
		local component
		before_boot(function()
			load()
			component = Kit.Registry.Get(name)
		end)

		it("is described with names that exist, each once", function()
			local D, ids = Kit.ThemeData, {}
			-- a token that does not exist is an error of the theme, with its name
			local function colours(entry)
				for _, key in ipairs({ "fill", "text", "ink", "line", "token" }) do
					if entry[key] then Kit.Theme.Colour(entry[key]) end
				end
			end
			local function looks(ofStates, whose)
				for state, entry in pairs(ofStates or {}) do
					truthy(component.has[state], whose .. ": a look for the state " .. state)
					colours(entry)
				end
			end
			matches(component.name, "^%u%a+$")
			for _, variant in ipairs(component.variants) do
				matches(variant.id, "^%l[%l-]*$")
				falsy(ids[variant.id], variant.id .. " is there twice")
				ids[variant.id] = true
				colours(variant)
				looks(variant.look, variant.id)
				if variant.font then notNil(D.type[variant.font], variant.font) end
			end
			for _, size in ipairs(component.sizes or {}) do contains(D.sizeOrder, size) end
			for state in pairs(component.has) do contains(D.stateOrder, state) end
			looks(component.look, "the component")
			for option, spec in pairs(component.options) do
				truthy(Kit.Options.Has(spec.kind), option .. ": the kind " .. tostring(spec.kind))
				if spec.usual ~= nil then isNil(Kit.Options.Wrong(spec, spec.usual), option .. ": its usual value") end
			end
		end)

		it("is made in every case, and follows every look while it is visible", function()
			local parent, all = window(), {}
			for i, case in ipairs(ns.Cases.Of(component, WORDS)) do
				all[i] = made(component, case, parent)
				truthy(all[i]:IsVisible(), case.label)
				truthy(all[i]:GetWidth() > 0 and all[i]:GetHeight() > 0, case.label .. ": it has no size")
			end
			for _, theme in ipairs(Kit.ThemeData.themes) do
				choose("theme", theme.id)
				for _, palette in ipairs(Kit.ThemeData.palettes) do choose("palette", palette) end
				-- one made now is painted as the one that was there
				local case = first(component)
				same(seen(all[1]), seen(made(component, case, parent)), "theme " .. theme.id)
			end
			choose("highContrast", true)
			choose("textSize", 130)
			choose("animations", false)
			Mock.NextFrame()
			same(seen(all[1]), seen(made(component, first(component), parent)), "larger texts, high contrast, no animations")
			deepEq(Mock.errors, {})
		end)

		-- G13: a picture smaller than its file is drawn smaller, corners and lines too. Only what is round is made for that, at its own height.
		-- The ring of a bubble is as wide as its data says, so no list of heights has it: it takes the nearest drawing, and stays a circle as long
		-- as it is no larger than the file. Its line is then a little thinner or thicker, never more than an eighth thicker.
		it("draws every shape as large as its file, or round at its own height, in every case", function()
			local parent, wrong = window(), {}
			local data, sides, free = Kit.MediaData, {}, {}
			for _, disc in ipairs(data.discs) do sides[disc[2]] = disc[1] end
			local function look(region, note)
				local file = region:GetObjectType() == "Texture" and region:GetTexture()
				local name = type(file) == "string" and file:match("Media\\Shapes\\(.-)%.tga$")
				local cut = name and Mock.Look(region).sliceMargins
				if not cut or cut[1] == 0 or data.pieces[name] and name ~= "circle" then return end
				local low = math.min(region:GetWidth(), region:GetHeight())
				local height, radius = name:match("^round2?_(%d+)$"), name:match("^[fr]i[ln][lg]2?_(%d+)$")
				local good
				if height and free[region] then
					local part = low / height
					good = low <= 2 * cut[1] + 2 and part >= .7 and part <= 1.125 + 1e-6
				elseif height then
					good = math.abs(low - height) < 1.01
				elseif radius then
					good = low >= (tonumber(radius) <= 8 and 16 or tonumber(radius) <= 16 and 32 or 64) - .01
				else
					good = low <= sides[name] + .01
				end
				if not good then wrong[#wrong + 1] = ("%s: %s on %.1f x %.1f"):format(note, name, region:GetWidth(), region:GetHeight()) end
			end
			local function visit(frame, note)
				for _, region in ipairs({ frame:GetRegions() }) do
					if region:IsVisible() then look(region, note) end
				end
				for _, child in ipairs({ frame:GetChildren() }) do visit(child, note) end
			end
			for _, case in ipairs(ns.Cases.Of(component, WORDS)) do
				-- a dialog with nothing in it is only its padding, and one of 40 points has no room for its title: nobody opens them
				if name == "Dialog" then
					case.options.title, case.options.text = case.options.title or WORDS.text, case.options.text or WORDS.text
					case.options.height = case.options.height and 120
				end
				local widget = made(component, case, parent)
				for _, ring in ipairs(widget.kit.bubbles and widget.kit.bubbles.rings or {}) do free[ring] = true end
				visit(widget, case.label)
			end
			deepEq(wrong, {})
		end)

		-- G12: a part anchored to a nil would be as large as the screen. A shadow and the ring of the keyboard have their own measure.
		it("draws no ground, layer or edge larger than what it is of, in every case", function()
			local parent, wrong = window(), {}
			local function inside(part, of, note)
				local left, bottom, width, height = part:GetRect()
				local l, b, w, h = of:GetRect()
				if not (left and l) then return end
				if left < l - .5 or bottom < b - .5 or left + width > l + w + .5 or bottom + height > b + h + .5 then
					wrong[#wrong + 1] = ("%s: %.0f x %.0f on a thing of %.0f x %.0f"):format(note, width, height, w, h)
				end
			end
			local function visit(frame, note)
				local parts = frame.kit and frame.kit.parts
				if parts then
					for _, key in ipairs({ "ground", "layer", "edge" }) do
						if parts[key] then inside(parts[key], frame, note .. ", " .. key) end
					end
				end
				for _, child in ipairs({ frame:GetChildren() }) do visit(child, note) end
			end
			for _, case in ipairs(ns.Cases.Of(component, WORDS)) do
				local widget = made(component, case, parent)
				visit(widget, case.label)
				widget:Release()
			end
			eq(wrong[1], nil)
		end)

		it("takes each option, gives it back, and has the usual one again without it", function()
			local parent = window()
			local widget = made(component, first(component), parent)
			local cases, others = ns.Cases.Of(component, WORDS), {}
			-- a variant may take less than another (a ring draws one series): what a case of a variant says goes to a thing of that variant
			local function of(variant)
				if not variant or variant == component.variants[1].id then return widget end
				for _, case in ipairs(cases) do
					if not others[variant] and case.options.variant == variant then others[variant] = made(component, case, parent) end
				end
				return others[variant]
			end
			for _, case in ipairs(cases) do
				for option, value in pairs(case.options) do
					local spec = component.options[option]
					if type(value) ~= "function" and not spec.needed then
						-- the variant itself is set on the first, which is of another one
						local one = option == "variant" and widget or of(case.options.variant)
						one:Set(option, value)
						eq(one:Get(option), value, option)
						one:Set(option, nil)
						eq(one:Get(option), spec.usual, option)
					end
				end
			end
			-- what a case needs to show something, though the description does not: a list its choices
			for option, value in pairs(first(component).options) do
				local spec = component.options[option]
				if option ~= "variant" and option ~= "size" and not spec.needed and type(value) ~= "function" then widget:Set(option, value) end
			end
			local usual = made(component, first(component), parent)
			if component.sizes then usual:Set("size", nil) end
			same(seen(widget), seen(usual), "all the options taken away")
			widget:Set({})
			local given = {}
			made(component, first(component), parent)
			Kit.Widgets[name](parent, given)
			deepEq(given, {}, "the table of the caller")
		end)

		it("refuses in the tests a variant, a size, a state and an option it does not have, and says those it has", function()
			local widget = made(component, first(component), window())
			-- the id of a variant may have a hyphen, which a Lua pattern reads as a sign
			matches(raises(function() widget:Set("variant", "nothing") end, name .. ".-nothing"), (component.variants[1].id:gsub("%-", "%%-")))
			raises(function() Kit.Widgets[name](UIParent, { variant = "nothing" }) end, "nothing")
			raises(function() widget:Set("size", "enormous") end, component.sizes and "enormous.-" .. component.sizes[1] or "no option size")
			raises(function() Kit.States.Put(widget, "burning", true) end, "no state burning")
			raises(function() widget:Set("nothing", true) end, "no option nothing")
			raises(function() widget:Get("nothing") end, "no option nothing")
			-- the error is on the line of who wrote it
			matches(raises(function() widget:Set("nothing", true) end), "test_components%.lua")
			matches(raises(function() Kit.Widgets[name](UIParent, { nothing = true }) end), "test_components%.lua")
		end)

		it("does nothing of it in the game, and leaves one line in the report", function()
			local widget = made(component, first(component), window())
			local before = seen(widget)
			_G.KIT_TESTS = nil
			for _ = 1, 3 do
				widget:Set("variant", "nothing")
				widget:Set("size", "enormous")
				widget:Set("nothing", true)
				Kit.States.Put(widget, "burning", true)
			end
			same(seen(widget), before, "after a wrong option")
			eq(#Kit.Report, 4)
			local other = Kit.Widgets[name](UIParent, { variant = "nothing" })
			eq(other:Get("variant"), component.variants[1].id)
			eq(#Kit.Report, 4)
		end)

		it("is hidden and shown, and keeps nothing of the mouse", function()
			local parent = window()
			local widget = made(component, first(component), parent)
			local before = seen(widget)
			if component.has.hover then
				Mock.Hover(widget)
				-- what is pressed only with `onClick` takes no mouse without it
				if not component.plainWithoutClick then Mock.MouseDown(widget) end
				Mock.Advance(0.05)
			end
			widget:Hide()
			widget:Show()
			parent:Hide()
			parent:Show()
			Mock.Advance(1)
			same(seen(widget), before, "after it was hidden")
		end)

		it("is released and used again as a new one, in every case", function()
			local parent, other = window(), window()
			local cases = ns.Cases.Of(component, WORDS)
			for i, case in ipairs(cases) do
				local widget = made(component, case, parent)
				if component.has.hover then Mock.Hover(widget) end
				widget:SetAlpha(.3)
				widget:Release()
				falsy(widget:IsShown())
				eq(widget:GetNumPoints(), 0)
				raises(function() widget:Set("variant", component.variants[1].id) end, "released")
				raises(function() widget:Release() end, "released already")
				local next_ = cases[i % #cases + 1]
				local again = made(component, next_, other)
				eq(again, widget, "another object was made")
				eq(again:GetParent(), other)
				Mock.Advance(1)
				-- before the new one is made: only one menu is open at a time, so that one closes this one's
				local used = seen(again)
				-- in a window of its own: beside another of its kind a component may draw more (the line between two accordions)
				local new = made(component, next_, window())
				Mock.Advance(1)
				same(used, seen(new), case.label .. ", then " .. next_.label)
				again:Release()
			end
			deepEq(Mock.errors, {})
		end)

		it("shows a long text inside its width, and one the game hides without reading it", function()
			for option, spec in pairs(component.options) do
				if spec.kind == "text" then
					local case = first(component)
					case.options[option] = WORDS.long
					if component.options.width then case.options.width = 100 end
					local widget = made(component, case, window())
					-- some are never narrower than their words
					if component.widthIsLeast then
						truthy(widget:GetWidth() >= 100, option)
					elseif component.options.width then
						near(widget:GetWidth(), 100, 0.01, option)
					end
					widget:Set(option, Mock.Secret(WORDS.long))
					truthy(widget:GetWidth() > 0 and widget:GetHeight() > 0, option)
					if component.options.width then widget:Set("width", nil) end
					widget:Set(option, Mock.Secret(WORDS.text))
					widget:Set(option, WORDS.text)
					widget:Set(option, Mock.Secret(WORDS.text))
					choose("textSize", 115)
					widget:Release()
					choose("textSize", 100)
				elseif spec.kind ~= "error" and not spec.hidden then
					local widget = made(component, first(component), window())
					raises(function() widget:Set(option, Mock.Secret(1)) end, "hidden", option)
				end
			end
			deepEq(Mock.errors, {})
		end)

		it("is there when a fight starts, and is made, set and released in it", function()
			local parent = window()
			local cases = ns.Cases.Of(component, WORDS)
			local before = made(component, cases[1], parent)
			Mock.EnterCombat()
			local during = made(component, cases[#cases], parent)
			for option, value in pairs(cases[#cases].options) do
				if type(value) ~= "function" then before:Set(option, value) end
			end
			before:Release()
			during:Release()
			made(component, cases[1], parent)
			Mock.Advance(1)
			Mock.LeaveCombat()
			deepEq(Mock.errors, {})
			deepEq(Mock.blocked, {})
		end)

		it("answers to a click and to the keyboard if it can be pressed, and to nothing when it is disabled", function()
			if not has(component, "pressable") then return end
			local parent, clicks = window(), 0
			local case = first(component)
			local widget = made(component, case, parent)
			-- one that clicks by itself may tell it with other words than onClick
			local own = component.how.click ~= nil
			if component.options.onClick then
				widget:Set("onClick", function(who, button)
					eq(who, widget)
					eq(button, "LeftButton")
					clicks = clicks + 1
				end)
			end
			Mock.Click(widget)
			if not own then eq(clicks, 1, "one click") end
			local form = has(component, "focusable") and Kit.Keys.Form(parent)
			if form then
				widget:Set("form", form)
				form:Focus()
				truthy(widget.kit.flags.focus, "the ring of the focus")
				if not component.how.keys then
					Mock.Key("ENTER")
					Mock.NextFrame()
					Mock.Key("SPACE")
					Mock.NextFrame()
					if not own then eq(clicks, 3, "Enter and Space") end
				end
			end
			clicks = 0
			for _, state in ipairs({ "disabled", "loading" }) do
				if component.has[state] then
					widget:Set(state, true)
					falsy(widget:IsEnabled(), state)
					local at = seen(widget)
					Mock.Hover(widget)
					Mock.Click(widget)
					widget:Click()
					eq(clicks, 0, state)
					Mock.Advance(1)
					same(seen(widget), at, state .. ", under the mouse")
					Mock.Unhover(widget)
					if form then falsy(form:Focus(widget), "the keyboard goes on it, " .. state) end
					widget:Set(state, false)
					truthy(widget:IsEnabled(), state)
				end
			end
			-- the call of the client is followed too
			widget:Disable()
			eq(widget:Get("disabled"), true)
			widget:Enable()
			eq(widget:Get("disabled"), false)
			deepEq(Mock.errors, {})
		end)

		it("is made with the functions of its class, the same for all", function()
			-- in a page: what is open over the screen has a hook of its own, that of UI/Keys.lua
			local a, b = made(component, first(component), window()), made(component, first(component), window())
			eq(a.Set, b.Set)
			for script in pairs(component.scripts) do eq(a:GetScript(script), b:GetScript(script), script) end
		end)
	end)
end

describe("a list alone", function()
	for _, path in ipairs(families(true)) do
		it(path .. " has all its components need, with only what it says it needs", function()
			load(nil, path)
			for _, name in ipairs(Kit.Registry.Names()) do
				local component = Kit.Registry.Get(name)
				local parent = window()
				for _, case in ipairs(ns.Cases.Of(component, WORDS)) do
					-- the samples of what holds others are texts, of the family Base
					if rawget(Kit.Widgets, "Text") or not case.options.children then made(component, case, parent) end
				end
			end
			Mock.Advance(1)
			deepEq(Mock.errors, {})
		end)
	end
end)
