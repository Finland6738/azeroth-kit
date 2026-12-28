-- The family Base: Text, Icon, Divider, Layout, Placeholder and Spinner, what each does beside what every component does (test_components.lua).
local ns, Kit, W, choose, prefixes = nil, nil, nil, nil, 0

local function load(style, family)
	prefixes = prefixes + 1
	local saved = {}
	ns = { KitSettings = { name = "Example Addon", prefix = "ExampleFamily" .. prefixes, style = style, path = "Interface\\AddOns\\ExampleAddon\\",
		get = function(key) return saved[key] end, set = function(key, value) saved[key] = value end, watch = function() end,
		text = function() end } }
	Mock.LoadList("Kit.xml", "ExampleAddon", ns)
	Mock.LoadFamily(family or "UI/Base/Base.xml", "ExampleAddon", ns)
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

describe("a text", function()
	before_boot(function() load() end)

	it("has the font and the colour of its role, or those it is given", function()
		local one = W.Text(UIParent, { variant = "caption", text = "Hello" })
		painted(Mock.Look(one.kit.text).textColor, "text-3")
		local _, size = one.kit.text:GetFont()
		eq(size, Kit.ThemeData.type["body-small"].size)
		one:Set({ font = "title-large", token = "accent" })
		painted(Mock.Look(one.kit.text).textColor, "accent")
		_, size = one.kit.text:GetFont()
		eq(size, Kit.ThemeData.type["title-large"].size)
		one:Set("font", nil)
		_, size = one.kit.text:GetFont()
		eq(size, Kit.ThemeData.type["body-small"].size)
	end)

	it("is as large as its text, and goes to a new line in its width", function()
		local one = put(W.Text(UIParent, { text = LONG }))
		local width, height = one:GetSize()
		truthy(width > 200)
		one:Set("width", 100)
		eq(one:GetWidth(), 100)
		truthy(one:GetHeight() >= height * 3)
		falsy(one:IsCut())
		one:Set("maxLines", 2)
		eq(one:GetHeight(), height * 2)
		truthy(one:IsCut())
		one:Set({ wrap = false })
		eq(one:GetHeight(), height)
		truthy(one:IsCut())
		one:Set("width", nil)
		one:Set("maxLines", nil)
		eq(one:GetWidth(), width)
		falsy(one:IsCut())
	end)

	it("does not go to a new line in a title", function()
		local one = put(W.Text(UIParent, { variant = "heading", text = LONG, width = 80 }))
		local short = put(W.Text(UIParent, { variant = "heading", text = "A" }))
		eq(one:GetHeight(), short:GetHeight())
		truthy(one:IsCut())
	end)

	it("follows its anchors when they hold it from two sides", function()
		local box = CreateFrame("Frame", nil, UIParent)
		box:SetSize(120, 200)
		box:SetPoint("CENTER")
		local one = W.Text(box, { text = LONG })
		one:SetPoint("TOPLEFT")
		one:SetPoint("TOPRIGHT")
		Mock.NextFrame()
		Mock.NextFrame()
		local narrow = one:GetHeight()
		box:SetWidth(240)
		Mock.NextFrame()
		Mock.NextFrame()
		truthy(one:GetHeight() < narrow)
		eq(one.kit.text:GetWidth(), 240)
	end)

	it("is larger with a larger size of the text", function()
		local one = put(W.Text(UIParent, { text = LONG }))
		local width = one:GetWidth()
		choose("textSize", 130)
		truthy(one:GetWidth() > width)
	end)

	it("shows a text the game hides on one line, as wide as it is told, and never measures it", function()
		local one = put(W.Text(UIParent, { text = Mock.Secret(LONG), width = 90 }))
		eq(Mock.Reveal(one.kit.text:GetText()), LONG)
		eq(one:GetWidth(), 90)
		local plain = put(W.Text(UIParent, { text = "A" }))
		eq(one:GetHeight(), plain:GetHeight())
		eq(one:IsCut(), false)
		one:Set("width", nil)
		eq(one:GetWidth(), 120)
		one:Set({ variant = "title", text = Mock.Secret("Wwwrealm") })
		eq(Mock.Reveal(one.kit.text:GetText()), "Wwwrealm")
	end)

	it("inside another component gets the options of the same name, also those that are nil", function()
		local one = put(W.Text(UIParent, { text = "A", width = 90, token = "accent" }))
		local usual = put(W.Text(UIParent, { text = "Longer" })):GetWidth()
		Kit.Registry.Pass({ text = "Longer" }, one, "text", "width")
		eq(one:GetWidth(), usual)
		eq(one:Get("token"), "accent")
		raises(function() Kit.Registry.Pass({ width = "wide" }, one, "width") end, "test_family_base")
	end)

	it("puts its letters where `align` says", function()
		local one = W.Text(UIParent, { text = "A", width = 100, align = "end" })
		eq(Mock.Look(one.kit.text).justifyH, "RIGHT")
		one:Set("align", nil)
		eq(Mock.Look(one.kit.text).justifyH, "LEFT")
	end)
end)

describe("hung on a bar with a hidden value", function()
	local bar
	before_boot(function()
		load()
		bar = CreateFrame("StatusBar", nil, UIParent)
		bar:SetSize(200, 20)
		bar:SetPoint("CENTER")
		bar:SetStatusBarTexture("file")
		bar:SetMinMaxValues(0, Mock.Secret(4000))
		bar:SetValue(1000)
	end)

	-- Held from two sides by the fill, whose size is hidden; the size of the bar changes, and OnSizeChanged runs.
	local function hang(widget)
		widget:SetAllPoints(bar:GetStatusBarTexture())
		truthy(issecretvalue(widget:GetWidth()))
		for i = 1, 3 do
			widget:SetSize(50 + i, 20)
			Mock.NextFrame()
		end
		return widget
	end

	it("a text is as large as its letters, or as its width", function()
		local plain = put(W.Text(UIParent, { text = LONG }))
		local one = hang(W.Text(bar, { text = LONG }))
		one:Set("token", "accent")
		one:Set("text", LONG .. ".")
		one:Set("text", LONG)
		eq(one.kit.width, plain:GetWidth())
		eq(one.kit.height, plain:GetHeight())
		one:Set("width", 80)
		eq(one.kit.width, 80)
		one:Set("text", Mock.Secret("Name"))
		eq(one.kit.width, 80)
		deepEq(Mock.errors, {})
	end)

	it("a text whose measures stay hidden has one line", function()
		local one = put(W.Text(UIParent, { text = "A" }))
		for _, name in ipairs({ "GetStringWidth", "GetStringHeight", "IsTruncated" }) do
			one.kit.text[name] = function() return Mock.Secret(name ~= "IsTruncated" and 7) end
		end
		one:Set("text", "B")
		eq(one:GetWidth(), 120)
		truthy(one:GetHeight() > 0)
		eq(one:IsCut(), false)
	end)

	it("an icon with a text beside it is as large as both", function()
		local plain = put(W.Icon(UIParent, { icon = "info", text = "Ready" }))
		local one = W.Icon(bar, { icon = "info" })
		one:SetPoint("LEFT", bar:GetStatusBarTexture(), "RIGHT")
		one:Set("text", "Ready")
		eq(one.kit.width, plain:GetWidth())
	end)

	it("a layout has no room of its own, and what is in it has its own size", function()
		local function children(parent)
			local frame = CreateFrame("Frame", nil, parent)
			frame:SetSize(30, 10)
			return { frame, W.Text(parent, { text = "Ready" }), W.Icon(parent, { icon = "info", text = "Ready" }), W.Divider(parent) }
		end
		for _, variant in ipairs({ "row", "column", "flow", "grid" }) do
			local plain = put(W.Layout(UIParent, { variant = variant, children = children(UIParent) }))
			local one = hang(W.Layout(bar, { variant = variant }))
			one:Set("children", children(bar))
			eq(one.kit.width, plain:GetWidth(), variant)
			eq(one.kit.height, plain:GetHeight(), variant)
			local a, b = one:Get("children"), plain:Get("children")
			for i = 1, #a do
				local _, _, _, x, y = a[i][1]:GetPoint(1)
				local _, _, _, left, top = b[i][1]:GetPoint(1)
				deepEq({ x, y }, { left, top }, variant .. " " .. i)
			end
			one:Set("width", 300)
			one:Set("justify", "end")
		end
		deepEq(Mock.errors, {})
	end)

	it("a font string of the addon with a hidden text has a place of a fixed size", function()
		local words, frame = UIParent:CreateFontString(nil, "ARTWORK", "GameFontNormal"), CreateFrame("Frame", nil, UIParent)
		words:SetText(Mock.Secret("Name"))
		frame:SetSize(10, 10)
		local one = put(W.Layout(UIParent, { children = { words, frame } }))
		truthy(one:GetWidth() > 10)
		deepEq(Mock.errors, {})
	end)
end)

describe("an icon", function()
	before_boot(function() load() end)

	it("is the drawing of its name and form, in the size of its windows", function()
		local one = W.Icon(UIParent, { icon = "info" })
		eq(one:GetWidth(), 20)
		one:Set("size", "sm")
		eq(one:GetWidth(), 16)
		eq(one.kit.icon:GetWidth(), 16)
		local before = Mock.Look(one.kit.icon).texCoord
		one:Set("variant", "filled")
		ne(Mock.Look(one.kit.icon).texCoord[1] .. " " .. Mock.Look(one.kit.icon).texCoord[3], before[1] .. " " .. before[3])
		painted(Mock.Look(one.kit.icon).vertexColor, "text-2")
	end)

	it("has a text beside it, cut in its width, and gives the text back when there is none", function()
		local one = put(W.Icon(UIParent, { icon = "info", text = "Ready" }))
		local label = one.kit.label
		eq(one:GetWidth(), 20 + 8 + label:GetWidth())
		one:Set({ text = LONG, width = 100 })
		eq(one:GetWidth(), 100)
		truthy(label:IsCut())
		one:Set("text", nil)
		eq(one:GetWidth(), 20)
		falsy(label:IsShown())
		eq(W.Text(UIParent, { text = "x" }), label)
	end)
end)

describe("a line that divides", function()
	before_boot(function() load() end)

	it("is one real pixel, lying or upright, at every scale", function()
		local lying, upright = put(W.Divider(UIParent, { width = 200 })), put(W.Divider(UIParent, { variant = "vertical" }))
		near(lying.kit.line:GetHeight(), Kit.Client.Pixel(lying), 1e-6)
		near(upright.kit.line:GetWidth(), Kit.Client.Pixel(upright), 1e-6)
		eq(lying:GetWidth(), 200)
		eq(upright:GetHeight(), 24)
		painted(Mock.Look(lying.kit.line).vertexColor, "border-subtle")
		Mock.SetScreen(3840, 2160, 0.64)
		near(lying.kit.line:GetHeight(), Kit.Client.Pixel(lying), 1e-6)
		lying:Set("variant", "vertical")
		near(lying.kit.line:GetWidth(), Kit.Client.Pixel(lying), 1e-6)
	end)
end)

describe("what waits", function()
	before_boot(function() load() end)

	local function groups(region)
		local out, create = {}, region.CreateAnimationGroup
		region.CreateAnimationGroup = function(...)
			out[#out + 1] = create(...)
			return out[#out]
		end
		return out
	end

	it("pulses from the moment it is made, stops with the animations off, and leaves no opacity when it is released", function()
		local one = put(W.Placeholder(UIParent))
		one:Release()
		local ground = one.kit.ground
		eq(ground:GetAlpha(), 1)
		choose("animations", false)
		eq(ground:GetAlpha(), 1)
		put(W.Placeholder(UIParent, { variant = "block", width = 50 }))
		near(ground:GetAlpha(), .675)
		eq(one:GetWidth(), 50)
		eq(one:GetHeight(), 64)
		choose("theme", "aurora")
		near(ground:GetAlpha(), .675)
		painted(Mock.Look(ground).vertexColor, "surface-3")
	end)

	it("turns without an end, and not with the animations off or when it is released", function()
		local make, made = CreateFrame, nil
		CreateFrame = function(...)
			local frame = make(...)
			local texture = frame.CreateTexture
			frame.CreateTexture = function(...)
				local one = texture(...)
				made = groups(one)
				return one
			end
			return frame
		end
		local one = put(W.Spinner(UIParent))
		CreateFrame = make
		eq(one:GetWidth(), 24)
		local group = made[1]
		truthy(group:IsPlaying())
		Mock.Advance(5)
		truthy(group:IsPlaying())
		eq(Mock.Look(group).looping, "REPEAT")
		one:Hide()
		one:Show()
		truthy(group:IsPlaying())
		choose("animations", false)
		falsy(group:IsPlaying())
		choose("animations", true)
		truthy(group:IsPlaying())
		one:Release()
		falsy(group:IsPlaying())
		painted(Mock.Look(one.kit.icon).vertexColor, "control-active")
	end)
end)

describe("a layout", function()
	before_boot(function() load() end)

	local function box(width, height)
		local frame = CreateFrame("Frame", nil, UIParent)
		frame:SetSize(width, height)
		return frame
	end

	-- where a thing is in its layout, from the top left corner
	local function at(child)
		local _, _, _, x, y = child:GetPoint(1)
		eq(child:GetNumPoints(), 1)
		return x, -y
	end
	local function places(layout)
		local out = {}
		for i, item in ipairs(layout:Get("children")) do out[i] = { at(item[1]) } end
		return out
	end

	it("puts things in a row, in the middle of it, and is as large as they are", function()
		local one = W.Layout(UIParent, { children = { box(30, 10), box(50, 20), box(20, 20) } })
		deepEq(places(one), { { 0, 5 }, { 38, 0 }, { 96, 0 } })
		deepEq({ one:GetSize() }, { 116, 20 })
		one:Set({ gap = 2, padding = "xs", align = "end" })
		deepEq(places(one), { { 4, 14 }, { 36, 4 }, { 88, 4 } })
		deepEq({ one:GetSize() }, { 112, 28 })
	end)

	it("puts them in a column, and a line that divides is as wide as it", function()
		local line = W.Divider(UIParent)
		local one = W.Layout(UIParent, { variant = "column", children = { box(30, 10), line, box(80, 10) } })
		deepEq(places(one), { { 0, 0 }, { 0, 18 }, { 0, 27 } })
		eq(line:GetWidth(), 80)
		deepEq({ one:GetSize() }, { 80, 37 })
		one:Set("align", "center")
		deepEq(places(one), { { 25, 0 }, { 0, 18 }, { 0, 27 } })
		one:Remove(line)
		eq(line:GetWidth(), 120)
		eq(line:GetNumPoints(), 0)
	end)

	it("goes to a new line when there is no room, and follows the room its anchors give", function()
		local window = box(110, 200)
		window:SetPoint("CENTER")
		local one = W.Layout(window, { variant = "flow", children = { box(50, 10), box(50, 10), box(50, 10) } })
		eq(one:GetWidth(), 166)
		one:SetPoint("TOPLEFT")
		one:SetPoint("TOPRIGHT")
		Mock.NextFrame()
		Mock.NextFrame()
		deepEq(places(one), { { 0, 0 }, { 58, 0 }, { 0, 18 } })
		eq(one:GetHeight(), 28)
		window:SetWidth(60)
		Mock.NextFrame()
		Mock.NextFrame()
		deepEq(places(one), { { 0, 0 }, { 0, 18 }, { 0, 36 } })
		Mock.Advance(1)
		deepEq(Mock.errors, {})
	end)

	it("puts them in columns of the same width", function()
		local children = { box(10, 10), box(20, 30), box(10, 10), box(10, 10) }
		local one = W.Layout(UIParent, { variant = "grid", width = 316, children = children })
		deepEq(places(one), { { 0, 0 }, { 108, 0 }, { 216, 0 }, { 0, 38 } })
		eq(children[1]:GetWidth(), 100)
		eq(one:GetHeight(), 48)
		one:Set({ perRow = 2, align = "center" })
		eq(children[1]:GetWidth(), 10)
		deepEq(places(one)[2], { 162 + 67, 0 })
		one:Set("width", nil)
		eq(one:GetWidth(), 48)
	end)

	it("gives the room that is left to what grows, or puts it where `justify` says", function()
		local a, b = box(20, 10), box(30, 10)
		local one = W.Layout(UIParent, { width = 200, children = { a, b } })
		one:Set("justify", "end")
		deepEq(places(one), { { 142, 0 }, { 170, 0 } })
		one:Set("justify", "center")
		deepEq(places(one), { { 71, 0 }, { 99, 0 } })
		one:Set("justify", "between")
		deepEq(places(one), { { 0, 0 }, { 170, 0 } })
		one:Set("children", { { a, grow = true }, b })
		deepEq(places(one), { { 0, 0 }, { 170, 0 } })
		eq(a:GetWidth(), 162)
		one:Set("width", 100)
		eq(a:GetWidth(), 62)
		one:Set("children", { a, { b, align = "end" } })
		eq(a:GetWidth(), 20)
		local column = W.Layout(UIParent, { variant = "column", height = 100, children = { { a, grow = true }, b } })
		eq(a:GetHeight(), 82)
		column:Set("height", nil)
		eq(a:GetHeight(), 10)
	end)

	it("follows a text that changes, and what is hidden, shown or released", function()
		local first, text, last = box(10, 10), W.Text(UIParent, { text = "A" }), box(10, 10)
		local one = put(W.Layout(UIParent, { children = { first, text, last } }))
		local x = at(last)
		text:Set("text", "Much longer")
		truthy(at(last) > x + 20)
		text:Hide()
		eq(at(last), 18)
		text:Show()
		truthy(at(last) > x + 20)
		first:Hide()   -- a frame of the addon: it says so
		one:Arrange()
		eq(at(text), 0)
		text:Release()
		eq(at(last), 0)
		eq(#one:Get("children"), 2)
	end)

	it("follows a layout that is in it", function()
		local text = W.Text(UIParent, { text = "A" })
		local inner = W.Layout(UIParent, { children = { text } })
		local under = box(10, 10)
		local outer = put(W.Layout(UIParent, { variant = "column", width = 80, align = "stretch", children = { inner, under } }))
		eq(inner:GetWidth(), 80)
		local _, y = at(under)
		inner:Set("variant", "column")
		inner:Set("align", "stretch")
		text:Set("text", LONG)
		local _, lower = at(under)
		truthy(lower > y + 20)
		eq(outer:GetHeight(), lower + 10)
	end)

	it("takes one more, moves one from another layout, and releases what is in it", function()
		local text, frame = W.Text(UIParent, { text = "A" }), box(10, 10)
		local one, two = W.Layout(UIParent), W.Layout(UIParent)
		one:Add(text)
		one:Add(frame, { align = "end" })
		eq(text:GetParent(), one)
		two:Add(text)
		eq(#one:Get("children"), 1)
		eq(at(frame), 0)
		two:Release()
		truthy(text.kit.released)
		one:Release()
		eq(frame:GetNumPoints(), 0)
		raises(function() one:Add(frame) end, "released")
	end)

	it("does not keep the list it was given", function()
		local list = { box(10, 10) }
		local one = W.Layout(UIParent, { children = list })
		one:Add(box(10, 10))
		eq(#list, 1)
		eq(#one:Get("children"), 2)
	end)
end)

describe("a component used again", function()
	before_boot(function() load() end)

	-- One goes and another is made in its frame, between the same edges, before the client looks at the sizes: the size it told last is the
	-- one of now, so it tells nothing.
	it("takes the room between its edges also when that is the one it had in its life before", function()
		local room = CreateFrame("Frame", nil, UIParent)
		room:SetSize(300, 240)
		room:SetPoint("CENTER")
		local function make()
			local area = W.ScrollArea(room, { children = { W.Text(room, { text = LONG }) } })
			area:SetPoint("TOPLEFT")
			area:SetPoint("BOTTOMRIGHT")
			return area
		end
		local one = make()
		Mock.NextFrame()
		Mock.NextFrame()
		eq(one.kit.pane.high, 240)
		one:Release()
		local again = make()
		eq(again, one)
		Mock.NextFrame()
		Mock.NextFrame()
		eq(again.kit.pane.high, 240)
		eq(again.kit.pane.view:GetHeight(), 240)
		again:Release()
		Mock.NextFrame()
		deepEq(Mock.errors, {}, "and one that went away meanwhile is left alone")
	end)
end)

describe("a scroll area", function()
	before_boot(function() load(nil, "UI/Actions/Actions.xml") end)

	local function rows(n)
		local list = {}
		for i = 1, n do
			list[i] = CreateFrame("Frame", nil, UIParent)
			list[i]:SetSize(80, 20)
		end
		return list
	end

	local function area(n, options)
		options = options or {}
		options.children = rows(n)
		options.width, options.height = options.width or 200, options.height or 100
		local one = put(W.ScrollArea(UIParent, options))
		return one, one.kit.pane
	end

	-- The pointer at `y` points under the top of the bar.
	local function point(pane, y)
		local scale = pane.bar:GetEffectiveScale()
		Mock.MoveMouse((pane.bar:GetLeft() + 1) * scale, (pane.bar:GetTop() - y) * scale)
	end

	local function holder()
		local heard = {}
		local frame = CreateFrame("Frame", nil, UIParent)
		frame:SetSize(300, 300)
		frame:SetPoint("TOPLEFT")
		frame:EnableMouseWheel(true)
		frame:SetScript("OnMouseWheel", function(_, way) heard[#heard + 1] = way end)
		return frame, heard
	end

	it("has no bar when all is seen, and the wheel goes on to what holds it", function()
		local frame, heard = holder()
		local one, pane = area(2)
		one:SetParent(frame)
		falsy(pane.bar:IsShown())
		Mock.Wheel(pane.content, -1)
		deepEq(heard, { -1 })
		eq(one:Offset(), 0)
	end)

	it("scrolls with the wheel, and keeps the wheel at its ends", function()
		local frame, heard = holder()
		local one, pane = area(10)
		one:SetParent(frame)
		truthy(pane.bar:IsShown())
		Mock.Wheel(pane.content, 1)
		eq(one:Offset(), 0)
		Mock.Wheel(pane.content, -1)
		eq(one:Offset(), 48)
		eq(pane.view:GetVerticalScroll(), 48)
		for _ = 1, 20 do Mock.Wheel(pane.content, -1) end
		local most = pane.length - pane.high
		eq(one:Offset(), most)
		deepEq(heard, {}, "nothing reaches what is under it")
	end)

	it("goes a page at a click on the track, towards the pointer", function()
		local one, pane = area(30)
		point(pane, 95)
		Mock.MouseDown(pane.bar)
		Mock.MouseUp(pane.bar)
		eq(one:Offset(), 100)
		point(pane, 1)
		Mock.MouseDown(pane.bar)
		Mock.MouseUp(pane.bar)
		eq(one:Offset(), 0)
	end)

	it("follows the thumb while it is held, and lets it go when the button is up or it is hidden", function()
		local one, pane = area(30)
		point(pane, 2)
		Mock.MouseDown(pane.bar)
		painted(Mock.Look(pane.thumb).vertexColor, "control-active")
		point(pane, 40)
		Mock.NextFrame()
		local half = one:Offset()
		truthy(half > 0)
		point(pane, 500)
		Mock.NextFrame()
		eq(one:Offset(), pane.length - pane.high, "not past the end")
		Mock.MouseUp(pane.bar)
		point(pane, 2)
		Mock.NextFrame()
		eq(one:Offset(), pane.length - pane.high, "let go")
		point(pane, 98)
		Mock.MouseDown(pane.bar)
		one:Hide()
		one:Show()
		point(pane, 2)
		Mock.NextFrame()
		eq(one:Offset(), pane.length - pane.high, "hidden in the middle of a drag")
		falsy(Kit.Drag.Going(pane.bar))
		deepEq(Mock.errors, {})
	end)

	it("has a bar that is easy to take: it answers on 16 points, over what is beside it and past the edge, and draws 6", function()
		local one, pane = area(30)
		one:ClearAllPoints()
		one:SetPoint("CENTER")
		-- something of the page that takes the mouse up to the end of its line
		local beside = CreateFrame("Button", nil, pane.content)
		beside:SetAllPoints(pane.content)
		local scale, right, top = pane.bar:GetEffectiveScale(), pane.frame:GetRight(), pane.frame:GetTop()
		local function under(x, y) return Mock.Under((right + x) * scale, (top - y) * scale, "mouse") end
		eq(pane.thumb:GetWidth(), 6)
		eq(pane.view:GetWidth(), 190, "the room of the content is as it was")
		for _, x in ipairs({ 3.5, -0.5, -9, -11.5 }) do eq(under(x, 5), pane.bar, x .. " from the edge") end
		eq(under(-13, 5), beside)
		-- taken past the edge, and a little under the thumb
		local size = pane.thumb:GetHeight()
		eq(Mock.PressAt((right + 3) * scale, (top - size - 2) * scale), pane.bar)
		eq(one:Offset(), 0, "not a page")
		Mock.MoveMouse((right + 60) * scale, (top - size - 32) * scale)
		Mock.NextFrame()
		near(one:Offset(), 30 / (100 - size) * (pane.length - pane.high), 0.01)
		Mock.MouseUp(pane.bar)
	end)

	it("has its bar over the content also after what holds it goes to another level", function()
		local frame = holder()
		local one, pane = area(30)
		one:SetParent(frame)
		one:Arrange()
		local beside = CreateFrame("Button", nil, pane.content)
		beside:SetAllPoints(pane.content)
		local scale = pane.bar:GetEffectiveScale()
		local x, y = (pane.frame:GetRight() - 11.5) * scale, (pane.frame:GetTop() - 5) * scale
		for _, level in ipairs({ 500, 900, 3 }) do
			Kit.Client.SetLevel(frame, level)
			eq(Mock.Under(x, y, "mouse"), pane.bar, "level " .. level)
			eq(pane.bar:GetFrameLevel() - pane.frame:GetFrameLevel(), 10)
		end
	end)

	it("sets nothing of the mouse again while the thumb is held", function()
		local one, pane = area(30)
		local calls, frame = 0, pane.frame
		hooksecurefunc(frame, "EnableMouseWheel", function() calls = calls + 1 end)
		point(pane, 2)
		Mock.MouseDown(pane.bar)
		for y = 10, 60, 10 do
			point(pane, y)
			Mock.NextFrame()
		end
		truthy(one:Offset() > 0)
		eq(calls, 0)
		Mock.MouseUp(pane.bar)
	end)

	it("lives with a measure the game hides: what it knew stays, and it still scrolls", function()
		local one, pane = area(30)
		local length, wide = pane.length, pane.view:GetWidth()
		one:ScrollTo(50)
		pane:Length(Mock.Secret(900))
		eq(pane.length, length)
		eq(pane:Place(0, 0, Mock.Secret(300), Mock.Secret(80), true), wide)
		eq(pane.high, 100)
		pane:Reveal(Mock.Secret(1), Mock.Secret(2))
		pane:Reveal(500, Mock.Secret(2))
		falsy(pane:To(Mock.Secret(4)))
		falsy(pane:By(Mock.Secret(4)))
		eq(one:Offset(), 50)
		Mock.Wheel(pane.content, -1)
		eq(one:Offset(), 98)
		deepEq(Mock.errors, {})
	end)

	it("stays at a right place when what it holds becomes shorter or longer", function()
		local list = rows(20)
		local one = put(W.ScrollArea(UIParent, { width = 200, height = 100, children = list }))
		one:ScrollTo(10000)
		local far = one:Offset()
		truthy(far > 200)
		for i = 9, 20 do list[i]:Hide() end
		one:Arrange()
		truthy(one:Offset() < far)
		eq(one:Offset(), one.kit.pane.length - 100)
		for i = 3, 8 do list[i]:Hide() end
		one:Arrange()
		eq(one:Offset(), 0)
		falsy(one.kit.pane.bar:IsShown())
		for i = 3, 20 do list[i]:Show() end
		one:Arrange()
		eq(one:Offset(), 0)
		truthy(one.kit.pane.bar:IsShown())
	end)

	it("brings into sight what gets the keyboard in it", function()
		local list = {}
		for i = 1, 8 do list[i] = W.Button(UIParent, { text = "Button " .. i }) end
		local one = put(W.ScrollArea(UIParent, { width = 200, height = 100, children = list }))
		local form = Kit.Keys.Form(one)
		for i = 1, 8 do list[i]:Set("form", form) end
		form:Focus(list[1])
		eq(one:Offset(), 0)
		form:Focus(list[6])
		local top = one.kit.pane.view:GetTop()
		truthy(list[6]:GetTop() <= top and list[6]:GetBottom() >= top - 100, "it is seen")
		form:Focus(list[1])
		eq(one:Offset(), 0)
		one:Reveal(list[8])
		truthy(list[8]:GetBottom() >= top - 100)
	end)

	it("releases the components it holds, and is used again from the top", function()
		local child = W.Button(UIParent, { text = "In it" })
		local one = put(W.ScrollArea(UIParent, { height = 20, children = { child } }))
		one:ScrollTo(8)
		truthy(one:Offset() > 0)
		one:Release()
		truthy(child.kit.released)
		local again = put(W.ScrollArea(UIParent, { height = 20, children = rows(1) }))
		eq(again, one)
		eq(again:Offset(), 0)
		deepEq(Mock.errors, {})
	end)
end)
