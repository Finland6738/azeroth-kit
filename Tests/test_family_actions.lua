-- The family Actions: Button and IconButton, what each does beside what every component does (test_components.lua). The two clicks are here.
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
