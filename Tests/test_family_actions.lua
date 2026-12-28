-- The family Actions: Button, IconButton and SegmentedButtons, what each does beside what every component does (test_components.lua). The two
-- clicks are here.
local ns, Kit, W, choose, prefixes = nil, nil, nil, nil, 0

local function load(style)
	prefixes = prefixes + 1
	local saved = {}
	ns = { KitSettings = { name = "Example Addon", prefix = "ExampleActions" .. prefixes, style = style, path = "Interface\\AddOns\\ExampleAddon\\",
		get = function(key) return saved[key] end, set = function(key, value) saved[key] = value end, watch = function() end,
		text = function() end } }
	Mock.LoadList("Kit.xml", "ExampleAddon", ns)
	Mock.LoadList("UI/Actions/Actions.xml", "ExampleAddon", ns)
	Kit = ns.Kit
	W, choose = Kit.Widgets, function(key, value) Kit.Settings.Set(key, value) end
end

local LONG = "The quick brown fox jumps over the lazy dog and comes back"

local function put(widget)
	widget:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 10, -10)
	return widget
end

local function painted(have, token)
	local r, g, b = Kit.Theme.Colour(token)
	near(have[1], r, 1e-6, token)
	near(have[2], g, 1e-6, token)
	near(have[3], b, 1e-6, token)
end

-- A button that asks twice, and how many times it acted.
local function twice(options)
	local acted = { 0 }
	local all = { text = "Delete", confirm = "Sure?", onClick = function() acted[1] = acted[1] + 1 end }
	for key, value in pairs(options or {}) do all[key] = value end
	return put(W.Button(UIParent, all)), acted
end

local function armed(button) return button.kit.label:GetText() == "Sure?" end

describe("a button", function()
	before_boot(function() load() end)

	it("is as large as its label, and at least as large as its size says", function()
		local short = put(W.Button(UIParent, { text = "A" }))
		eq(short:GetWidth(), 64)
		eq(short:GetHeight(), 32)
		short:Set("size", "sm")
		eq(short:GetWidth(), 32)
		eq(short:GetHeight(), 24)
		short:Set("minWidth", 90)
		eq(short:GetWidth(), 90)
		local long = put(W.Button(UIParent, { text = LONG }))
		truthy(long:GetWidth() > 200)
	end)

	it("has a fixed width, which grows when the label needs more (UI-11)", function()
		local one = put(W.Button(UIParent, { text = "Go", width = 120 }))
		eq(one:GetWidth(), 120)
		one:Set("text", LONG)
		truthy(one:GetWidth() > 200)
		falsy(one.kit.label:IsTruncated())
		one:Set("text", "Go")
		eq(one:GetWidth(), 120)
	end)

	it("is as wide as its anchors say when they hold it from two sides, and cuts the label", function()
		local box = CreateFrame("Frame", nil, UIParent)
		box:SetSize(100, 100)
		box:SetPoint("CENTER")
		local one = W.Button(box, { text = LONG })
		one:SetPoint("TOPLEFT")
		one:SetPoint("TOPRIGHT")
		Mock.NextFrame()
		eq(one:GetWidth(), 100)
		truthy(one.kit.label:IsTruncated())
	end)

	it("is wider by its icon and the gap", function()
		local one = put(W.Button(UIParent, { text = LONG }))
		local width = one:GetWidth()
		one:Set("icon", "check")
		-- the icon and the gap, and 12 of padding where 16 was
		eq(one:GetWidth(), width + 18 + 8 - 4)
		truthy(one.kit.icon:IsShown())
	end)

	it("waits without changing its width, and answers to nothing", function()
		for _, icon in ipairs({ false, true }) do
			local clicks = 0
			local one = put(W.Button(UIParent, { text = "Send it now", icon = icon and "check" or nil, onClick = function() clicks = clicks + 1 end }))
			local width = one:GetWidth()
			one:Set("loading", true)
			eq(one:GetWidth(), width)
			truthy(one.kit.spinner:IsShown())
			eq(one.kit.label:IsShown(), icon, "the words go only without an icon")
			falsy(one.kit.icon:IsShown())
			Mock.Click(one)
			eq(clicks, 0)
			one:Set("loading", false)
			isNil(one.kit.spinner)
			truthy(one.kit.label:IsShown())
			eq(one.kit.icon:IsShown(), icon)
			Mock.Click(one)
			eq(clicks, 1)
		end
	end)

	it("has no line when it is chosen, and the ground of what is on", function()
		local one = put(W.Button(UIParent, { text = "Line", variant = "outline" }))
		truthy(one.kit.parts.edge:IsShown())
		one:Set("chosen", true)
		falsy(one.kit.parts.edge:IsShown())
		painted(Mock.Look(one.kit.parts.ground).vertexColor, "control-active")
	end)

	it("has the ring of the focus around it", function()
		local parent = CreateFrame("Frame", nil, UIParent)
		local form = Kit.Keys.Form(parent)
		local one = put(W.Button(UIParent, { text = "Here", form = form }))
		form:Focus(one)
		truthy(one.kit.flags.focus)
		truthy(one.kit.parts.ring:IsShown())
	end)
end)

describe("a button that asks twice", function()
	before_boot(function() load() end)

	it("arms itself at the first click and acts at the second", function()
		local one, acted = twice()
		Mock.Click(one)
		eq(acted[1], 0)
		truthy(armed(one))
		painted(Mock.Look(one.kit.parts.ground).vertexColor, "err")
		Mock.Advance(1)
		Mock.Click(one)
		eq(acted[1], 1)
		falsy(armed(one))
		painted(Mock.Look(one.kit.parts.ground).vertexColor, "secondary-container")
	end)

	it("does not let a double click through, however long it goes on (UI-03)", function()
		local one, acted = twice()
		Mock.Click(one)
		for _ = 1, 8 do
			Mock.Advance(0.2)
			Mock.Click(one)
		end
		eq(acted[1], 0)
		truthy(armed(one))
		Mock.Advance(0.5)
		Mock.Click(one)
		eq(acted[1], 1)
	end)

	it("is as before by itself after some seconds", function()
		local one, acted = twice()
		Mock.Click(one)
		Mock.Advance(7.5)
		truthy(armed(one))
		Mock.Advance(1)
		falsy(armed(one))
		Mock.Click(one)
		eq(acted[1], 0)
		truthy(armed(one))
	end)

	it("counts the seconds of the last arming", function()
		local one = twice()
		Mock.Click(one)
		Mock.Advance(5)
		one:Hide()
		one:Show()
		Mock.Click(one)
		Mock.Advance(5)
		truthy(armed(one), "the timer of the first arming")
	end)

	it("is as before when hidden, disabled, waiting, told something else or released", function()
		for name, change in pairs({
			hidden = function(one) one:Hide(); one:Show() end,
			disabled = function(one) one:Set("disabled", true); one:Set("disabled", false) end,
			loading = function(one) one:Set("loading", true); one:Set("loading", false) end,
			words = function(one) one:Set("confirm", "Really?"); one:Set("confirm", "Sure?") end,
			text = function(one) one:Set("text", "Remove") end,
		}) do
			local one, acted = twice()
			Mock.Click(one)
			change(one)
			falsy(armed(one), name)
			Mock.Advance(1)
			Mock.Click(one)
			eq(acted[1], 0, name)
			one:Release()
		end
		local one = twice()
		Mock.Click(one)
		one:Release()
		local again = W.Button(UIParent, { text = "Other" })
		eq(again, one)
		Mock.Advance(10)
		eq(again.kit.label:GetText(), "Other")
		deepEq(Mock.errors, {})
	end)

	it("only grows when it asks, and is narrow again after", function()
		local one = twice({ text = "OK", confirm = "Yes, delete all of them for good" })
		local width = one:GetWidth()
		Mock.Click(one)
		truthy(one:GetWidth() > width)
		one:Hide()
		one:Show()
		eq(one:GetWidth(), width)
		local wide = twice({ text = LONG })
		width = wide:GetWidth()
		Mock.Click(wide)
		eq(wide:GetWidth(), width, "the words of confirm are shorter")
	end)

	it("asks with the same face when it is chosen, under the pointer and with the keyboard", function()
		for _, variant in ipairs({ "secondary", "primary", "outline", "text", "danger" }) do
			local parent = CreateFrame("Frame", nil, UIParent)
			local form = Kit.Keys.Form(parent)
			local one = twice({ variant = variant, chosen = true, icon = "check", form = form })
			local parts = one.kit.parts
			local function asks(when)
				truthy(parts.ground:IsShown(), variant .. when)
				painted(Mock.Look(parts.ground).vertexColor, "err")
				painted(Mock.Look(one.kit.label).textColor, "on-error")
				painted(Mock.Look(one.kit.icon).vertexColor, "on-error")
				falsy(parts.edge and parts.edge:IsShown(), variant .. when .. ": a line")
			end
			Mock.Click(one)
			asks(", under the pointer")
			Mock.Unhover(one)
			asks(", at rest")
			truthy(form:Focus(one))
			asks(", with the ring")
			Mock.Hover(one)
			asks(", with both")
			one:Hide()
			one:Show()
			painted(Mock.Look(parts.ground).vertexColor, "control-active")
			one:Release()
		end
	end)

	it("asks twice with Enter and with Space, also pressed twice quickly", function()
		for _, key in ipairs({ "ENTER", "SPACE" }) do
			local parent = CreateFrame("Frame", nil, UIParent)
			local form = Kit.Keys.Form(parent)
			local one, acted = twice({ form = form })
			truthy(form:Focus(one))
			Mock.Key(key)
			Mock.NextFrame()
			Mock.Key(key)
			eq(acted[1], 0, key .. " twice quickly")
			truthy(armed(one), key)
			Mock.Advance(1)
			Mock.Key(key)
			eq(acted[1], 1, key)
			one:Release()
		end
	end)
end)

describe("an icon button", function()
	before_boot(function() load() end)

	it("is a square of its size, with its icon", function()
		local one = put(W.IconButton(UIParent, { icon = "check" }))
		eq(one:GetWidth(), 32)
		eq(one:GetHeight(), 32)
		one:Set("size", "sm")
		eq(one:GetWidth(), 24)
		eq(one.kit.icon:GetWidth(), 16)
	end)

	it("is full with the filled icon when chosen", function()
		local one = put(W.IconButton(UIParent, { icon = "check" }))
		painted(Mock.Look(one.kit.icon).vertexColor, "text-2")
		one:Set("chosen", true)
		painted(Mock.Look(one.kit.icon).vertexColor, "surface-1")
		painted(Mock.Look(one.kit.parts.ground).vertexColor, "control-active")
		eq(one:Get("chosen"), true)
		choose("theme", "aurora")
		painted(Mock.Look(one.kit.parts.ground).vertexColor, "control-active")
	end)
end)

describe("segmented buttons", function()
	before_boot(function() load() end)

	local CHOICES = { { id = "day", text = "Day", icon = "list" }, { id = "week", text = "Week", icon = "grid_view" },
		{ id = "month", text = "Month", icon = "calendar_month" } }

	local function segments(more, parent)
		local options = { choices = CHOICES }
		for k, v in pairs(more or {}) do options[k] = v end
		return put(W.SegmentedButtons(parent or UIParent, options))
	end

	local function chosen(one)
		local out = {}
		for i, part in ipairs(one.kit.segments) do
			if part:IsShown() and part.kit.flags.on then out[#out + 1] = i end
		end
		return out
	end

	local function key(name)
		Mock.Key(name)
		Mock.NextFrame()
	end

	local function window(width)
		local frame = CreateFrame("Frame", nil, UIParent)
		frame:SetSize(width or 400, 300)
		frame:SetPoint("CENTER")
		return frame
	end

	it("has one choice, taken by a click, and tells only another one, never a Set", function()
		local heard = {}
		local one = segments({ value = "day", onChange = function(_, v) heard[#heard + 1] = v end })
		Mock.Click(one.kit.segments[1])
		Mock.Click(one.kit.segments[3])
		deepEq(heard, { "month" })
		deepEq(chosen(one), { 3 })
		one:Set("value", "week")
		deepEq(chosen(one), { 2 })
		deepEq(heard, { "month" })
	end)

	it("does not come back to who sets it from inside onChange", function()
		local told = 0
		local one = segments()
		one:Set("onChange", function(self)
			told = told + 1
			self:Set("value", "day")
		end)
		Mock.Click(one.kit.segments[2])
		eq(told, 1)
		deepEq(chosen(one), { 1 })
	end)

	it("takes more than one with multiple, gives them in the order of the choices, and keeps its own list", function()
		local heard = {}
		local given = { "month" }
		local one = segments({ multiple = true, value = given, onChange = function(_, v) heard[#heard + 1] = v end })
		given[1] = "day"
		deepEq(chosen(one), { 3 })
		Mock.Click(one.kit.segments[1])
		deepEq(heard[1], { "day", "month" })
		heard[1][1] = "week"   -- what it told is the addon's
		deepEq(chosen(one), { 1, 3 })
		Mock.Click(one.kit.segments[3])
		deepEq(one:Get("value"), { "day" })
		Mock.Click(one.kit.segments[1])
		deepEq(one:Get("value"), {})
		deepEq(chosen(one), {})
	end)

	it("is one stop of Tab: the arrows move and take, over what cannot be chosen", function()
		local heard = {}
		local frame = window()
		local form = Kit.Keys.Form(frame)
		local choices = { CHOICES[1], { id = "week", text = "Week", disabled = true }, CHOICES[3] }
		local one = segments({ choices = choices, value = "day", form = form, onChange = function(_, v) heard[#heard + 1] = v end }, frame)
		truthy(form:Focus())
		truthy(one.kit.segments[1].kit.parts.ring:IsShown())
		key("RIGHT")
		key("RIGHT")
		key("LEFT")
		key("SPACE")
		deepEq(heard, { "month", "day", "month" })
		truthy(one.kit.segments[3].kit.parts.ring:IsShown())
	end)

	it("moves with the arrows and turns with Space when more than one can be chosen", function()
		local heard = {}
		local frame = window()
		local form = Kit.Keys.Form(frame)
		local one = segments({ multiple = true, form = form, onChange = function(_, v) heard[#heard + 1] = v end }, frame)
		form:Focus()
		key("RIGHT")
		deepEq(heard, {}, "moving takes nothing")
		truthy(one.kit.segments[2].kit.parts.ring:IsShown())
		key("SPACE")
		key("RIGHT")
		key("SPACE")
		key("SPACE")
		deepEq(heard, { { "week" }, { "week", "month" }, { "week" } })
	end)

	it("has the check before the words of the chosen one, or the filled icon", function()
		local one = segments({ value = "week" })
		falsy(one.kit.segments[1].kit.icon:IsShown())
		truthy(one.kit.segments[2].kit.icon:IsShown())
		truthy(one.kit.segments[2]:GetWidth() > 0)
		one:Set("variant", "icon")
		for i = 1, 3 do
			truthy(one.kit.segments[i].kit.icon:IsShown())
			falsy(one.kit.segments[i].kit.label:IsShown())
		end
		local filled = table.concat(Mock.Look(one.kit.segments[2].kit.icon).texCoord, " ")
		one:Set("value", "day")
		truthy(table.concat(Mock.Look(one.kit.segments[2].kit.icon).texCoord, " ") ~= filled, "not filled any more")
	end)

	it("is round at the ends of each line only", function()
		local one = segments({ value = "week" })
		local first, middle, last = one.kit.segments[1].kit, one.kit.segments[2].kit, one.kit.segments[3].kit
		falsy(middle.fill[1]:IsShown())
		truthy(middle.fill[2]:IsShown())
		falsy(middle.fill[3]:IsShown())
		one:Set("value", "day")
		truthy(first.fill[1]:IsShown() and first.fill[2]:IsShown())
		falsy(first.fill[3]:IsShown())
		one:Set("value", "month")
		truthy(last.fill[3]:IsShown())
		painted(Mock.Look(last.fill[2]).vertexColor, "control-active")
		eq(one.kit.lines, 1)
	end)

	it("goes on more lines where they do not fit, or after perRow, and cuts the words when it may not", function()
		local choices = {}
		for i = 1, 4 do choices[i] = { id = i, text = "A rather long choice " .. i } end
		local frame = window(330)
		local one = W.SegmentedButtons(frame, { choices = choices, value = 2 })
		one:SetPoint("TOPLEFT")
		one:SetPoint("TOPRIGHT")
		Mock.NextFrame()
		truthy(one.kit.lines > 1)
		eq(one:GetHeight(), one.kit.lines * 32 + (one.kit.lines - 1) * 12)
		for i = 1, 4 do truthy(one.kit.segments[i]:GetRight() <= one:GetRight() + 0.01) end
		one:Set("wrap", false)
		eq(one.kit.lines, 1)
		for i = 1, 4 do truthy(one.kit.segments[i]:GetRight() <= one:GetRight() + 0.01) end
		truthy(one.kit.segments[1].kit.label:GetWidth() < 100)
		local two = segments({ perRow = 2 })
		eq(two.kit.lines, 2)
		eq(two:GetHeight(), 76)
		two:Set("perRow", nil)
		eq(two.kit.lines, 1)
		falsy(two.kit.lineFrames[2]:IsShown())
	end)

	it("is weaker where something cannot be chosen, and no stop when nothing can", function()
		local frame = window()
		local form = Kit.Keys.Form(frame)
		local one = segments({ form = form }, frame)
		painted(Mock.Look(one.kit.lineFrames[1].edge.kit.sides and one.kit.lineFrames[1].edge.kit.sides[1]
			or one.kit.lineFrames[1].edge.kit.ring).vertexColor, "outline")
		one:Set("disabled", true)
		painted(Mock.Look(one.kit.lineFrames[1].edge.kit.ring).vertexColor, "border")
		falsy(form:Focus(one))
		Mock.Click(one.kit.segments[2])
		isNil(one:Get("value"))
		one:Set("disabled", false)
		truthy(form:Focus(one))
	end)

	it("shows fewer choices than before, and refuses one without an id", function()
		local one = segments()
		one:Set("choices", { { id = "only", text = "Only" } })
		falsy(one.kit.segments[2]:IsShown())
		truthy(one.kit.segments[1].kit.first and one.kit.segments[1].kit.last)
		raises(function() one:Set("choices", { { text = "no id" } }) end, "no id")
		raises(function() one:Set("choices", { { id = "x", icon = "no-such-icon" } }) end, "no icon")
	end)
end)

describe("a button with a menu", function()
	before_boot(function() load() end)

	local function menu() return { { id = "edit", text = "Edit" }, { id = "copy", text = "Copy" } } end

	it("has an arrow after its words, which turns when it is open, and is wider by it", function()
		local one = W.Button(UIParent, { text = "Actions for this" })
		one:SetPoint("CENTER")
		local before = one:GetWidth()
		one:Set("menu", menu())
		local arrow = one.kit.arrow
		eq(one:GetWidth(), before + 8 + 18 - 4)
		near(arrow:GetLeft(), one.kit.label:GetRight() + 8, 0.01)
		near(arrow:GetRight(), one:GetRight() - 12, 0.01)
		Mock.Click(one)
		truthy(Kit.Popup.Of(one))
		near(Mock.Look(arrow).rotation, math.pi, 1e-6)
		Mock.Click(one)
		falsy(Kit.Popup.Of(one))
		eq(Mock.Look(arrow).rotation, 0)
		one:Set("menu", nil)
		falsy(arrow:IsShown())
		eq(one:GetWidth(), before)
	end)

	it("tells onClick at every click, before the menu opens, so that it can give the menu of now", function()
		local clicks = 0
		local one
		one = W.IconButton(UIParent, { icon = "more_vert", menu = menu(), onClick = function(who, button)
			clicks = clicks + 1
			eq(button, "LeftButton")
			eq(Kit.Popup.Of(who), clicks == 2)
			who:Set("menu", { { id = clicks, text = "Click " .. clicks } })
		end })
		one:SetPoint("CENTER")
		Mock.Click(one)
		truthy(Kit.Popup.Of(one))
		eq(one.kit.menu[1].text, "Click 1")
		Mock.Click(one)
		falsy(Kit.Popup.Of(one))
		eq(clicks, 2)
	end)

	it("with two clicks to confirm opens at the second", function()
		local one = W.Button(UIParent, { text = "Delete", confirm = "Sure?", menu = menu() })
		one:SetPoint("CENTER")
		Mock.Click(one)
		falsy(Kit.Popup.Of(one))
		Mock.Advance(1)
		Mock.Click(one)
		truthy(Kit.Popup.Of(one))
	end)
end)

-- --- Toolbar ----------------------------------------------------------------------------------------------------------------

describe("a toolbar", function()
	before_boot(function() load() end)

	local function things()
		local out = {}
		for i, word in ipairs({ "Search", "Filter", "Reload", "New" }) do out[i] = W.Button(UIParent, { text = word, width = 100 }) end
		return out
	end

	it("places its things in a row in the middle of the line, gap apart, and a new line where there is no room", function()
		local all = things()
		local one = put(W.Toolbar(UIParent, { children = all }))
		eq(one:GetWidth(), 4 * 100 + 3 * 8, "without a width, one line")
		eq(one:GetHeight(), all[1]:GetHeight())
		eq(all[2]:GetLeft(), all[1]:GetRight() + 8)
		one:Set("width", 230)
		eq(all[1]:GetTop(), all[2]:GetTop())
		truthy(all[3]:GetTop() < all[2]:GetBottom(), "on the next line")
		eq(one:GetHeight(), 2 * all[1]:GetHeight() + 8)
		one:Set("gap", "lg")
		eq(all[2]:GetLeft(), all[1]:GetRight() + 16)
		-- what grows takes what the line leaves, and the next thing goes to the end
		local small = W.IconButton(UIParent, { icon = "close" })
		local spacer = CreateFrame("Frame", nil, UIParent)
		spacer:SetSize(1, 1)
		one:Set({ gap = "sm", width = 400, children = { all[1], { spacer, grow = true }, small } })
		eq(small:GetRight(), one:GetRight())
		falsy(all[2].kit.released, "taken out, not released")
		-- as wide as its anchors
		one:Set("width", nil)
		one:SetPoint("TOPRIGHT", UIParent, "TOPLEFT", 310, -10)
		Mock.NextFrame()
		eq(small:GetRight(), one:GetRight())
		deepEq(Mock.errors, {})
	end)

	it("is one form of the keyboard, in the order of its things, and releases them with itself", function()
		local form, other = Kit.Keys.Form(CreateFrame("Frame", nil, UIParent)), Kit.Keys.Form(CreateFrame("Frame", nil, UIParent))
		local all = things()
		all[3]:Set("form", other)
		local one = put(W.Toolbar(UIParent, { form = form, children = all }))
		eq(all[1]:Get("form"), form)
		eq(all[3]:Get("form"), other, "its own stays")
		form:Focus(all[1])
		Mock.Key("TAB")
		Mock.NextFrame()
		Mock.Key("TAB")
		Mock.NextFrame()
		truthy(all[4].kit.flags.focus, "over the one of another form")
		one:Set("form", nil)
		isNil(all[1]:Get("form"))
		eq(all[3]:Get("form"), other)
		one:Set("form", form)
		-- released from what one of them does
		all[2]:Set("onClick", function() one:Release() end)
		Mock.Click(all[2])
		truthy(one.kit.released)
		for i, button in ipairs(all) do truthy(button.kit.released, i) end
		Mock.Advance(0.5)
		local again = put(W.Toolbar(UIParent, { children = things() }))
		eq(again, one)
		deepEq(Mock.errors, {})
	end)
end)
