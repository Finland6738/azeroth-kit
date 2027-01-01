-- The limits of the scale of the windows (K3.34): those of the kit for an addon that asks nothing, those the addon asks, and, on real
-- windows with a table and forms at 50, 75 and 200 %, compact and full, no text out of its place.
local ns, Kit, W, saved, prefixes = nil, nil, nil, {}, 0

local WIDE = { least = 50, most = 200, step = 5 }
local TEXTS = { KIT_THEME = "Theme", KIT_ACTIVE_COLOUR = "Colour of what is on", KIT_ACTIVE_COLOUR_NOTE = "Switches, ticks and tabs",
	KIT_ACTIVE_COLOUR_TEAL = "Teal", KIT_ACTIVE_COLOUR_THEME = "Of the theme", KIT_PALETTE = "Colours", KIT_CONTRAST = "High contrast",
	KIT_ANIMATIONS = "Animations", KIT_GLOWS = "Glows", KIT_TEXT_SIZE = "Size of the text", KIT_FONT = "Font", KIT_SCALE = "Size of the windows",
	KIT_HARM_ICONS = "Harmful effects", KIT_YES = "Yes", KIT_NO = "No" }


-- `style` and `limits` are what the addon gives; `kept`, what was saved before.
local function load(style, limits, kept)
	prefixes = prefixes + 1
	saved = kept or {}
	ns = { KitSettings = { name = "Example Addon", prefix = "ExampleScale" .. prefixes, style = style, scale = limits,
		path = "Interface\\AddOns\\ExampleAddon\\", get = function(key) return saved[key] end,
		set = function(key, value) saved[key] = value end, watch = function() end, text = function(key) return TEXTS[key] end } }
	Mock.LoadList("Kit.xml", "ExampleAddon", ns)
	for _, family in ipairs({ "Base/Base", "Actions/Actions", "Choices/Range", "Inputs/Inputs", "Feedback/Chip", "Choices/Choices",
		"Data/Data", "Windows/Windows" }) do
		Mock.LoadFamily("UI/" .. family .. ".xml", "ExampleAddon", ns)
	end
	Kit = ns.Kit
	W = Kit.Widgets
end

local function set(value) Kit.Settings.Set("scale", value) end

describe("the limits of the scale", function()
	it("are the kit's own for an addon that asks none, value by value", function()
		load()
		deepEq(Kit.ThemeData.choices.scale, { default = 100, least = 80, most = 150, step = 10 })
		for value = 0, 250 do
			local allowed = value >= 80 and value <= 150 and value % 10 == 0
			saved.scale = value
			eq(Kit.Settings.Get("scale"), allowed and value or 100, "saved " .. value)
			if allowed then
				set(value)
			else
				raises(function() set(value) end, "scale cannot be " .. value)
			end
		end
	end)

	it("are those the addon asks, and a saved value that is none of them counts as the first", function()
		load(nil, WIDE)
		deepEq(Kit.ThemeData.choices.scale, { default = 100, least = 50, most = 200, step = 5 })
		for value = 50, 200, 5 do
			set(value)
			eq(Kit.Settings.Get("scale"), value)
		end
		for _, value in ipairs({ 45, 205, 52, 97.5, 1.25, "75" }) do
			saved.scale = value
			eq(Kit.Settings.Get("scale"), 100, "saved " .. tostring(value))
			raises(function() set(value) end, "scale cannot be " .. tostring(value))
		end
	end)

	it("may be narrower than the kit's", function()
		load(nil, { least = 90, most = 110, step = 5 })
		set(95)
		raises(function() set(80) end, "scale cannot be 80")
		raises(function() set(120) end, "scale cannot be 120")
	end)

	it("are refused with what is wrong", function()
		local function refuses(limits, words)
			raises(function() load(nil, limits) end, "ns.KitSettings: " .. words)
		end
		refuses("50-200", "scale is not a table")
		refuses({ least = 50, most = 200 }, "scale.step is not a whole number")
		refuses({ least = "50", most = 200, step = 5 }, "scale.least is not a whole number")
		refuses({ least = 50, most = 152.5, step = 5 }, "scale.most is not a whole number")
		refuses({ least = 40, most = 200, step = 5 }, "scale.least is under 50")
		refuses({ least = 50, most = 300, step = 5 }, "scale.most is over 200")
		refuses({ least = 50, most = 200, step = 0 }, "scale.step is not over 0")
		refuses({ least = 100, most = 100, step = 5 }, "scale.most is not over least")
		refuses({ least = 50, most = 198, step = 5 }, "scale.most is not a whole number of steps from least")
		refuses({ least = 55, most = 195, step = 10 }, "scale.step, least and most leave out 100, the first value")
		refuses({ least = 110, most = 200, step = 5 }, "scale.step, least and most leave out 100, the first value")
		refuses({ least = 50, most = 200, step = 5, by = 5 }, "scale.by is not a name of the kit")
		refuses({ least = 40, most = 300, step = 5 }, "scale.least is under 50; scale.most is over 200")
	end)

	it("are those of the slider of the page of the look", function()
		load(nil, WIDE)
		local page = W.AppearanceForm(UIParent, { width = 600 })
		page:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 10, -10)
		local slider
		for _, row in ipairs(page.kit.rows) do
			if row.key == "scale" then slider = row.control end
		end
		deepEq({ slider:Get("min"), slider:Get("max"), slider:Get("step") }, { 50, 200, 5 })
		set(55)
		eq(slider:Get("value"), 55)
		set(200)
		eq(slider:Get("value"), 200)
	end)

	it("is followed by a window, which fits the screen at 200 % too", function()
		load(nil, WIDE)
		local one = W.Window(UIParent, { id = "w", title = "Example", width = 600, height = 400 })
		for _, value in ipairs({ 50, 75, 125 }) do
			set(value)
			near(one:GetScale(), value / 100, 1e-6)
		end
		set(200)
		near(one:GetScale(), 2, 1e-6)
		truthy(one:GetHeight() * one:GetScale() <= UIParent:GetHeight() + 0.01)
	end)
end)

describe("the least size of a text", function()
	local function points(kind, size) return (select(2, Kit.Theme.Font(UIParent:CreateFontString(), kind, size):GetFont())) end

	it("holds from 80 % up, as before, and under it a text shrinks with its window", function()
		load(nil, WIDE)
		set(80)
		deepEq({ points("body-small", "sm"), points("body-small"), points("body-medium") }, { 12.5, 12.5, 13 })
		set(100)
		deepEq({ points("body-small", "sm"), points("body-small") }, { 10, 12 })
		for _, value in ipairs({ 75, 50 }) do
			set(value)
			deepEq({ points("body-small", "sm"), points("body-small"), points("body-medium") }, { 10, 12, 13 }, value .. " %")
		end
		set(200)
		deepEq({ points("body-small", "sm"), points("body-small") }, { 10, 12 })
		set(50)
		Kit.Settings.Set("textSize", 130)
		eq(points("body-medium"), 17, "the size of the text the player chose counts at every scale")
	end)

	it("follows the scale in a text that is shown", function()
		load(nil, WIDE)
		local text = Kit.Theme.Font(UIParent:CreateFontString(), "body-small", "sm")
		for _, one in ipairs({ { 80, 12.5 }, { 75, 10 }, { 150, 10 }, { 90, 11.25 }, { 50, 10 } }) do
			set(one[1])
			eq((select(2, text:GetFont())), one[2], one[1] .. " %")
		end
	end)
end)

-- --- no text out of its place --------------------------------------------------------------------------------------------------

local function column(id, title, width, align) return { id = id, title = title, width = width, align = align } end

local function rows()
	local out = {}
	for i = 1, 12 do
		out[i] = { id = "r" .. i, name = i == 3 and "A member with a rather long name" or "Member " .. i, n = i * 1234, note = "Seen today" }
	end
	return out
end

local function table_(parent)
	return W.Table(parent, { width = 400, visibleRows = 6, search = true, rows = rows(),
		columns = { column("name", "Name"), column("n", "Points", 80, "end"), column("note", "Note", 110) } })
end

local function field(parent, words, control, more)
	local options = { text = words, children = { control } }
	for name, value in pairs(more or {}) do options[name] = value end
	return W.Field(parent, options)
end

local function choices(...)
	local out = {}
	for i, words in ipairs({ ... }) do out[i] = { id = "c" .. i, text = words } end
	return out
end

local function form_(parent, form)
	return W.Form(parent, { form = form, width = 360, children = {
		field(parent, "Name", W.TextBox(parent, { value = "Hello", placeholder = "A name" }), { required = true, hint = "As others see it" }),
		field(parent, "How often", W.Range(parent, { min = 0, max = 10, value = 4 }), { variant = "horizontal" }),
		field(parent, "Who", W.Select(parent, { choices = choices("Everybody", "Only me"), value = "c1" })),
		W.Checkbox(parent, { text = "Say it aloud", value = true }),
		W.Switch(parent, { text = "Sound", value = true }),
		W.RadioGroup(parent, { choices = choices("One", "Two"), value = "c2" }),
		W.ButtonGroup(parent, { choices = choices("Day", "Week", "Month"), value = "c2" }),
		W.ChipGroup(parent, { choices = choices("Tank", "Healer", "Damage") }),
		W.Layout(parent, { variant = "row", gap = "sm", justify = "end", children = {
			W.Button(parent, { variant = "outline", text = "Cancel" }), W.Button(parent, { variant = "primary", text = "Send" }) } }),
	} })
end

local WINDOWS = {
	{ id = "table", width = 460, height = 360, make = function(content) return { table_(content) } end },
	{ id = "form", width = 420, height = 600, make = function(content, form) return { form_(content, form) } end },
	{ id = "look", width = 620, height = 600, make = function(content, form) return { W.AppearanceForm(content, { form = form }) } end },
}

local function open(one, style)
	local window = W.Window(UIParent, { id = one.id, title = "A window with a title", note = "v1.0", variant = style, width = one.width,
		height = one.height, minWidth = 200, minHeight = 120 })
	window:Set("children", one.make(window:Content(), window:Form()))
	Mock.Advance(1)
	return window
end

local function shownTexts(frame, out)
	for _, region in ipairs({ frame:GetRegions() }) do
		if region:GetObjectType() == "FontString" and region:IsVisible() and (region:GetText() or "") ~= "" then out[#out + 1] = region end
	end
	for _, child in ipairs({ frame:GetChildren() }) do
		if child:IsShown() then shownTexts(child, out) end
	end
	return out
end

-- What each text of the window is like: where it is from its frame, how large, and whether it is cut. In the units of the window.
local function picture(window)
	local out = {}
	for i, text in ipairs(shownTexts(window, {})) do
		local parent = text:GetParent()
		-- (the value of the scale's own slider is the one text that says another thing at another scale)
		out[i] = ("%s | %g points | %.2f %.2f %.2fx%.2f | cut %s"):format((text:GetText():gsub("^%d+ %%$", "# %%")), (select(2, text:GetFont())),
			text:GetLeft() - parent:GetLeft(), parent:GetTop() - text:GetTop(), text:GetWidth(), text:GetHeight(), tostring(text:IsTruncated()))
	end
	return out
end

-- The first text that is not as it was, in words: nothing when all of them are.
local function changed(usual, now)
	for i = 1, math.max(#usual, #now) do
		if usual[i] ~= now[i] then return tostring(usual[i]) .. "  ->  " .. tostring(now[i]) end
	end
end

-- The texts that are out of their place: outside the frame they are on, or drawn higher than it.
local function out(window)
	local wrong = {}
	for _, text in ipairs(shownTexts(window, {})) do
		local parent = text:GetParent()
		local words = text:GetText()
		if text:GetLeft() < parent:GetLeft() - 1 or text:GetRight() > parent:GetRight() + 1 then
			wrong[#wrong + 1] = words .. ": out at a side"
		end
		if text:GetTop() > parent:GetTop() + 1 or text:GetBottom() < parent:GetBottom() - 1 then
			wrong[#wrong + 1] = words .. ": out above or below"
		end
		if text:GetStringHeight() > parent:GetHeight() + 1 then wrong[#wrong + 1] = words .. ": higher than its place" end
		if text:GetStringWidth() > text:GetWidth() + 1 then wrong[#wrong + 1] = words .. ": wider than its room, and not cut" end
	end
	-- nor may one text lie on another
	local all = shownTexts(window, {})
	for i, one in ipairs(all) do
		for j = i + 1, #all do
			local other = all[j]
			if math.min(one:GetRight(), other:GetRight()) - math.max(one:GetLeft(), other:GetLeft()) > 1
				and math.min(one:GetTop(), other:GetTop()) - math.max(one:GetBottom(), other:GetBottom()) > 1 then
				wrong[#wrong + 1] = one:GetText() .. " lies on " .. other:GetText()
			end
		end
	end
	return wrong
end

describe("no text out of its place", function()
	-- a screen with room for a window of 620 by 600 at twice its size, so that the window is as large in its own units at every scale
	before_boot(function() Mock.SetScreen(2732, 1536, 0.5) end)

	for _, style in ipairs({ "full", "compact" }) do
		it("in windows with a table and forms at 50, 75 and 200 %, " .. style, function()
			load(style, WIDE)
			for _, one in ipairs(WINDOWS) do
				set(100)
				local window = open(one, style)
				local usual = picture(window)
				truthy(#usual >= (one.id == "table" and 20 or 10), one.id .. ": " .. #usual .. " texts")
				deepEq(out(window), {}, one.id .. " at 100 %")
				for _, value in ipairs({ 50, 75, 200 }) do
					set(value)
					Mock.Advance(1)
					near(window:GetScale(), value / 100, 1e-6, one.id)
					eq(changed(usual, picture(window)), nil, one.id .. " at " .. value .. " %: as at 100 %")
					deepEq(out(window), {}, one.id .. " at " .. value .. " %")
				end
				window:Release()
			end
			deepEq(Mock.errors, {})
		end)

		it("in a window made at 50, 75 or 200 %, " .. style, function()
			for _, value in ipairs({ 50, 75, 200 }) do
				load(style, WIDE, { scale = value })
				for _, one in ipairs(WINDOWS) do
					local window = open(one, style)
					deepEq(out(window), {}, one.id .. " at " .. value .. " %")
					window:Release()
				end
			end
		end)
	end

	it("which the least size of before would break at 50 %: the table cuts its texts, and the check sees it", function()
		local function cut(window)
			local n = 0
			for _, text in ipairs(shownTexts(window, {})) do
				if text:IsTruncated() then n = n + 1 end
			end
			return n
		end
		for _, style in ipairs({ "full", "compact" }) do
			load(style, WIDE)
			local window = open(WINDOWS[1], style)
			local usual, whole = picture(window), cut(window)
			Kit.ThemeData.leastText.from = 0   -- as before this step: a text drawn at 10 points at every scale
			set(50)
			Mock.Advance(1)
			truthy(cut(window) >= whole + 5, style .. ": " .. cut(window) .. " texts cut, " .. whole .. " at 100 %")
			truthy(changed(usual, picture(window)), style)
			window:Release()
		end
	end)
end)
