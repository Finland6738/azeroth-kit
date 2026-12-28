-- The family Feedback: Badge, Chip and ProgressBar, what each does beside what every component does (test_components.lua).
local ns, Kit, W, choose, prefixes = nil, nil, nil, nil, 0

local function load(style)
	prefixes = prefixes + 1
	local saved = {}
	ns = { KitSettings = { name = "Example Addon", prefix = "ExampleFeedback" .. prefixes, style = style, path = "Interface\\AddOns\\ExampleAddon\\",
		get = function(key) return saved[key] end, set = function(key, value) saved[key] = value end, watch = function() end,
		text = function() end } }
	Mock.LoadList("Kit.xml", "ExampleAddon", ns)
	Mock.LoadList("UI/Feedback/Feedback.xml", "ExampleAddon", ns)
	Kit = ns.Kit
	W, choose = Kit.Widgets, function(key, value) Kit.Settings.Set(key, value) end
end

local LONG = "The quick brown fox jumps over the lazy dog and comes back"

local function put(widget)
	widget:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 10, -10)
	return widget
end

local function painted(have, token, opacity)
	local r, g, b, a = Kit.Theme.Colour(token)
	near(have[1], r, 1e-6, token)
	near(have[2], g, 1e-6, token)
	near(have[3], b, 1e-6, token)
	if opacity then near(have[4], a * opacity, 1e-6, token .. ", its opacity") end
end

describe("a badge", function()
	before_boot(function() load() end)

	it("is a tone at 16 % on a solid ground, with its words in the tone", function()
		local one = put(W.Badge(UIParent, { text = "New", variant = "accent" }))
		painted(Mock.Look(one.kit.base).vertexColor, "surface-1", 1)
		painted(Mock.Look(one.kit.tone).vertexColor, "accent-text", 0.16)
		painted(Mock.Look(one.kit.label).textColor, "accent-text")
		falsy(one.kit.icon:IsShown())
		eq(one:GetHeight(), 20)
		one:Set("size", "sm")
		eq(one:GetHeight(), 16)
	end)

	it("has a sign before ok, warn and err, or the icon it is given", function()
		for _, variant in ipairs({ "ok", "warn", "err" }) do
			local one = put(W.Badge(UIParent, { text = "Ready", variant = variant }))
			truthy(one.kit.icon:IsShown(), variant)
			local function drawn() return one.kit.icon:GetTexture() .. table.concat(Mock.Look(one.kit.icon).texCoord or {}, " ") end
			local sign = drawn()
			one:Set("icon", "close")
			ne(drawn(), sign, variant)
		end
	end)

	it("writes 99+ above 99, and a number is never narrower than high", function()
		local one = put(W.Badge(UIParent, { variant = "number", count = 3 }))
		eq(one.kit.label:GetText(), "3")
		eq(one:GetWidth(), one:GetHeight())
		painted(Mock.Look(one.kit.tone).vertexColor, "err", 1)
		painted(Mock.Look(one.kit.label).textColor, "on-error")
		one:Set("count", 99)
		eq(one.kit.label:GetText(), "99")
		one:Set("count", 100)
		eq(one.kit.label:GetText(), "99+")
		truthy(one:GetWidth() > one:GetHeight())
	end)

	it("is a dot with the words beside it, or the dot alone", function()
		local one = put(W.Badge(UIParent, { variant = "dot", text = "Online" }))
		truthy(one.kit.dot:IsShown())
		falsy(one.kit.base:IsShown())
		painted(Mock.Look(one.kit.dot).vertexColor, "ok")
		painted(Mock.Look(one.kit.label).textColor, "text-2")
		one:Set("text", nil)
		eq(one:GetWidth(), 6)
		eq(one:GetHeight(), 6)
	end)

	it("cuts its words in a width that its anchors give", function()
		local box = CreateFrame("Frame", nil, UIParent)
		box:SetSize(80, 40)
		box:SetPoint("CENTER")
		local one = W.Badge(box, { text = LONG })
		one:SetPoint("TOPLEFT")
		one:SetPoint("TOPRIGHT")
		Mock.NextFrame()
		eq(one:GetWidth(), 80)
		truthy(one.kit.label:IsTruncated())
	end)
end)

describe("a chip", function()
	before_boot(function() load() end)

	it("has a box like a checkbox when it is a filter, full and ticked when chosen", function()
		local one = put(W.Chip(UIParent, { variant = "filter", text = "Healers" }))
		truthy(one.kit.tick:IsShown())
		truthy(one.kit.edge:IsShown())
		falsy(one.kit.box:IsShown())
		falsy(one.kit.mark:IsShown())
		local width = one:GetWidth()
		one:Set("chosen", true)
		falsy(one.kit.edge:IsShown())
		truthy(one.kit.box:IsShown())
		truthy(one.kit.mark:IsShown())
		eq(one:GetWidth(), width, "it does not move when chosen")
		painted(Mock.Look(one.kit.box).vertexColor, "control-active")
		painted(Mock.Look(one.kit.label).textColor, "control-active")
		falsy(one.kit.parts.ground:IsShown(), "a filter has no ground of its own")
		one:Set("disabled", true)
		painted(Mock.Look(one.kit.box).vertexColor, "text-1", 0.55)
	end)

	it("has a check in front when it is a chosen choice, and no line", function()
		local one = put(W.Chip(UIParent, { text = "Tank" }))
		falsy(one.kit.tick:IsShown())
		falsy(one.kit.icon:IsShown())
		truthy(one.kit.parts.edge:IsShown())
		local width = one:GetWidth()
		one:Set("chosen", true)
		truthy(one.kit.icon:IsShown())
		truthy(one:GetWidth() > width)
		falsy(one.kit.parts.edge:IsShown())
		painted(Mock.Look(one.kit.parts.ground).vertexColor, "control-active")
	end)

	it("only tells that it was clicked: the addon chooses", function()
		local clicks = 0
		local one = put(W.Chip(UIParent, { text = "Tank", onClick = function() clicks = clicks + 1 end }))
		Mock.Click(one)
		eq(clicks, 1)
		eq(one:Get("chosen"), false)
	end)

	it("goes with its cross, which only a closable one has", function()
		local closed, clicks = {}, 0
		local function onClose(who) closed[#closed + 1] = who end
		local one = put(W.Chip(UIParent, { text = "Tank", onClose = onClose, onClick = function() clicks = clicks + 1 end }))
		falsy(one.kit.close:IsShown())
		local width = one:GetWidth()
		one:Set("closable", true)
		truthy(one:GetWidth() > width)
		truthy(one.kit.close:IsShown())
		Mock.Hover(one.kit.close)
		truthy(one.kit.over:GetAlpha() > 0, "the layer under the pointer")
		Mock.Click(one.kit.close)
		eq(#closed, 1)
		eq(closed[1], one)
		eq(clicks, 0, "the cross is not the chip")
		falsy(one:IsShown())
		one:Show()
		eq(one.kit.over:GetAlpha(), 0)
		one:Set("disabled", true)
		Mock.Click(one.kit.close)
		eq(#closed, 1, "disabled")
		truthy(one:IsShown())
	end)

	it("goes with Delete or Backspace, and is pressed with Enter and Space", function()
		for _, key in ipairs({ "DELETE", "BACKSPACE" }) do
			local parent = CreateFrame("Frame", nil, UIParent)
			local form = Kit.Keys.Form(parent)
			local closed, clicks = 0, 0
			local one = put(W.Chip(UIParent, { text = "Tank", form = form, onClose = function() closed = closed + 1 end,
				onClick = function() clicks = clicks + 1 end }))
			truthy(form:Focus(one))
			Mock.Key(key)
			eq(closed, 0, key .. ": not closable")
			Mock.NextFrame()
			Mock.Key("ENTER")
			Mock.NextFrame()
			Mock.Key("SPACE")
			eq(clicks, 2)
			Mock.NextFrame()
			one:Set("closable", true)
			Mock.Key(key)
			eq(closed, 1, key)
			falsy(one:IsShown(), key)
			one:Release()
		end
		deepEq(Mock.errors, {})
	end)
end)

describe("a progress bar", function()
	before_boot(function() load() end)

	local function filled(one)
		local least, most = unpack(Mock.Look(one.kit.bar).limits)
		return one.kit.bar:GetValue(), most, least
	end

	it("is a thin bar of its size, thicker with high contrast", function()
		local one = put(W.ProgressBar(UIParent, { value = 40 }))
		eq(one:GetWidth(), 200)
		eq(one:GetHeight(), 4)
		one:Set("size", "sm")
		eq(one:GetHeight(), 3)
		choose("highContrast", true)
		eq(one:GetHeight(), 5)
		eq(one.kit.bar:GetHeight(), 5)
		choose("highContrast", false)
		eq(one:GetHeight(), 3)
	end)

	it("has the width it is given, in its track and in its fill (the thin bar of an addon ignored it)", function()
		local one = put(W.ProgressBar(UIParent, { value = 40, width = 80 }))
		eq(one:GetWidth(), 80)
		eq(one.kit.track:GetWidth(), 80)
		eq(one.kit.bar:GetWidth(), 80)
	end)

	it("fills to its value of max, in the tone of its variant or of its token", function()
		local one = put(W.ProgressBar(UIParent, { value = 30, max = 60 }))
		local value, most = filled(one)
		eq(value, 30)
		eq(most, 60)
		painted(Mock.Look(one.kit.bar:GetStatusBarTexture()).vertexColor, "accent")
		painted(Mock.Look(one.kit.track).textureColor or Mock.Look(one.kit.track).vertexColor, "surface-3")
		one:Set("variant", "warn")
		painted(Mock.Look(one.kit.bar:GetStatusBarTexture()).vertexColor, "warn")
		one:Set("token", "state-safe")
		painted(Mock.Look(one.kit.bar:GetStatusBarTexture()).vertexColor, "state-safe")
	end)

	it("keeps a value inside the limits, and refuses one that is not a number", function()
		local one = put(W.ProgressBar(UIParent, { value = 250 }))
		eq(filled(one), 100)
		one:Set("value", -5)
		eq(filled(one), 0)
		one:Set("value", math.huge)
		eq(filled(one), 100)
		raises(function() one:Set("value", 0 / 0) end, "value")
		raises(function() one:Set("value", "half") end, "value")
		raises(function() one:Set("max", -1) end, "max")
		for _, most in ipairs({ 0, math.huge }) do
			one:Set({ value = 5, max = most })
			local value, top = filled(one)
			eq(value, 0, "nothing of " .. most)
			eq(top, 1)
		end
		one:Set({ value = math.huge, max = math.huge })
		eq(filled(one), 0)
		-- in the game the wrong value is not taken: the one before stays
		one:Set({ value = 3, max = 10 })
		_G.KIT_TESTS = nil
		one:Set("value", 0 / 0)
		eq(filled(one), 3)
		deepEq(Mock.errors, {})
	end)

	it("takes a value the game hides, and gives it to the fill as it is", function()
		local value, most = Mock.Secret(30), Mock.Secret(60)
		local one = put(W.ProgressBar(UIParent, { value = value, max = most }))
		local have, top = filled(one)
		truthy(issecretvalue(have))
		eq(Mock.Reveal(have), 30)
		eq(Mock.Reveal(top), 60)
		one:Set("max", 100)
		have = filled(one)
		truthy(issecretvalue(have), "it is not read, and not put inside the limits")
		one:Set({ value = 30, max = most })
		eq(filled(one), 30)
		deepEq(Mock.errors, {})
	end)

	it("writes over the bar what format says, and nothing when it says nothing", function()
		local one = put(W.ProgressBar(UIParent, { value = 30, max = 60, format = function(value, most) return value .. " / " .. most end }))
		eq(one.kit.figure:GetText(), "30 / 60")
		truthy(one.kit.figure:IsShown())
		truthy(one:GetHeight() > 4)
		one:Set("format", function() end)
		falsy(one.kit.figure:IsShown())
		eq(one:GetHeight(), 4)
		one:Set("format", function(value, most) return math.floor(value / most * 100) .. " %" end)
		eq(one.kit.figure:GetText(), "50 %")
		-- arithmetic on a hidden value raises: there are no words, and no error
		one:Set("value", Mock.Secret(30))
		falsy(one.kit.figure:IsShown())
		deepEq(Mock.errors, {})
		-- what can write it as it is, does
		local words = Mock.Secret("30 %")
		one:Set("format", function() return words end)
		truthy(one.kit.figure:IsShown())
		deepEq(Mock.errors, {})
	end)
end)
