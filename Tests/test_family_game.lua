-- The family Game: StatusBar and IconSlot, what each does beside what every component does (test_components.lua).
local ns, Kit, W, choose, prefixes = nil, nil, nil, nil, 0

local function load(style)
	prefixes = prefixes + 1
	local saved = {}
	ns = { KitSettings = { name = "Example Addon", prefix = "ExampleGame" .. prefixes, style = style, path = "Interface\\AddOns\\ExampleAddon\\",
		get = function(key) return saved[key] end, set = function(key, value) saved[key] = value end, watch = function() end,
		text = function() end } }
	Mock.LoadList("Kit.xml", "ExampleAddon", ns)
	Mock.LoadFamily("UI/Game/Game.xml", "ExampleAddon", ns)
	Kit = ns.Kit
	W, choose = Kit.Widgets, function(key, value) Kit.Settings.Set(key, value) end
end

local function put(widget)
	widget:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 10, -10)
	return widget
end

local function colour(token) return { Kit.Theme.Colour(token) } end

local function same(have, token, note)
	local want = colour(token)
	for i = 1, 3 do near(have[i], want[i], 1e-6, note or token) end
end

local function fill(bar) return Mock.Look(bar.kit.bar:GetStatusBarTexture()).vertexColor end
local function ground(bar) return Mock.Look(bar.kit.ground).vertexColor or Mock.Look(bar.kit.ground).color end
local function line(edge) return { edge.kit.r, edge.kit.g, edge.kit.b } end
local function value(bar) return bar.kit.bar:GetValue() end
local function limits(bar) return Mock.Look(bar.kit.bar).limits end
local function shownNumber(bar) return bar.kit.number:IsShown() and bar.kit.number:GetText() or nil end
local function plain(amount) return issecretvalue(amount) and Mock.Reveal(amount) or amount end
local function values(bar, low, high)
	local has = Mock.Look(bar).limits
	return plain(has[1]) == low and plain(has[2]) == high and plain(bar:GetValue()) or "other limits"
end

-- What a shield covers on `bar`: how much of the health, or nil when nothing can be seen. The client draws nothing of a 0.
local function white(bar, high)
	local absorb = bar.kit.absorb
	if not (absorb and absorb.frame and absorb.frame:IsVisible()) then return nil end
	local amount = values(absorb.white, 0, high)
	eq(values(absorb.line, 0, high), amount, "the line goes with the white")
	return amount ~= 0 and amount or nil
end

local function words(v, max) return v .. " / " .. max end

describe("a status bar", function()
	before_boot(function()
		load()
		choose("animations", false)   -- what moves is in the test of the movement
	end)

	it("draws the value between its limits, and is empty without a value or without something to measure against", function()
		local one = put(W.StatusBar(UIParent, { value = 30, format = words }))
		deepEq(limits(one), { 0, 100 })
		eq(value(one), 30)
		eq(shownNumber(one), "30 / 100")
		one:Set("value", 400)
		eq(value(one), 100)
		one:Set("value", -3)
		eq(value(one), 0)
		one:Set({ value = 60, min = 50, max = 90 })
		deepEq(limits(one), { 50, 90 })
		eq(value(one), 60)
		one:Set("max", 0)
		eq(value(one), 50, "empty")
		deepEq(limits(one), { 50, 51 })
		one:Set({ min = 0, max = math.huge })
		eq(value(one), 0, "a max that is no number")
		one:Set({ value = 0 / 1, max = 10 })
		eq(value(one), 0)
		one:Set("value", nil)
		eq(value(one), 0)
		isNil(shownNumber(one), "no value, no number")
		deepEq(Mock.errors, {})
	end)

	it("shows a value the game keeps secret without reading it", function()
		local health, most = Mock.Secret(3120), Mock.Secret(9096)
		local one = put(W.StatusBar(UIParent, { value = health, max = most, width = 200 }))
		truthy(issecretvalue(value(one)))
		eq(Mock.Reveal(value(one)), 3120)
		truthy(issecretvalue(limits(one)[2]))
		isNil(shownNumber(one), "without format or text there is no number")
		-- a function that computes with them gives no number, and no error
		one:Set("format", function(v, max) return math.floor(v / max * 100) .. " %" end)
		isNil(shownNumber(one))
		-- one that only writes them shows it, on its ground
		one:Set("format", function(v) return v end)
		truthy(issecretvalue(one.kit.number:GetText()))
		truthy(one.kit.number:IsShown())
		one:Set("min", Mock.Secret(0))
		one:Set({ max = 100, value = Mock.Secret(5) })
		one:Set({ max = Mock.Secret(100), value = 5 })
		one:Set({ min = 0, value = 0 / 1 })
		deepEq(Mock.errors, {})
	end)

	it("has the colours of who it is and what it measures, on their ground, and changes them all at once", function()
		local one = put(W.StatusBar(UIParent, { value = 50 }))
		same(fill(one), "health-self")
		same(ground(one), "vital-back")
		same(line(one.kit.edge), "health-edge")
		for power, token in pairs({ ally = "health-ally", neutral = "plate-neutral", hostile = "plate-hostile", boss = "plate-boss",
			tapped = "plate-tapped", unknown = "plate-unknown" }) do
			one:Set("power", power)
			same(fill(one), token, power)
			same(ground(one), "vital-back", power)
		end
		one:Set("power", "mana")
		same(fill(one), "health-self", "a resource is no health")
		one:Set({ variant = "resource", power = "rage" })
		same(fill(one), "vital-rage")
		one:Set("power", "energy")
		same(fill(one), "vital-energy")
		one:Set("power", "hostile")
		same(fill(one), "vital-mana", "nor a relation a resource")
		one:Set({ variant = "experience", power = nil })
		same(fill(one), "vital-experience")
		one:Set("variant", "shield")
		same(fill(one), "vital-shield")
		one:Set("variant", "plain")
		same(fill(one), "control-active")
		same(ground(one), "surface-3")
		same(line(one.kit.edge), "border-strong")
		one:Set("power", "boss")
		same(fill(one), "control-active", "nor a boss a resource")
		one:Set({ variant = "health", power = "hostile" })
		for _, palette in ipairs(Kit.ThemeData.palettes) do
			choose("palette", palette)
			for _, theme in ipairs(Kit.ThemeData.themes) do
				choose("theme", theme.id)
				one:Set("power", "hostile")
				same(fill(one), "plate-hostile", theme.id .. " " .. palette)
				one:Set("power", "boss")
				same(fill(one), "plate-boss", theme.id .. " " .. palette)
				same(ground(one), "vital-back")
			end
		end
	end)

	it("writes the number at its end in md, beside it when longer, and beside it in sm", function()
		local one = put(W.StatusBar(UIParent, { value = 30, format = words, width = 200 }))
		truthy(one.kit.back:IsShown(), "on a ground of its own")
		truthy(one.kit.over:GetFrameLevel() > one.kit.bar:GetFrameLevel() + 1, "over the bar and its line")
		eq(one.kit.bar:GetWidth(), 200)
		local point, to = one.kit.number:GetPoint(1)
		eq(point, "RIGHT")
		eq(to, one.kit.bar)
		one:Set("text", "3.120")
		eq(shownNumber(one), "3.120", "`text` before `format`")
		one:Set("width", 60)
		one:Set("text", "12.345.678 / 15.000.000")
		falsy(one.kit.back:IsShown())
		truthy(one.kit.bar:GetWidth() >= 24, "the bar is still seen")
		truthy(one.kit.bar:GetWidth() + one.kit.number:GetWidth() <= 60)
		one:Set({ width = 200, size = "sm", text = "45 %" })
		falsy(one.kit.back:IsShown())
		truthy(one.kit.bar:GetWidth() < 200)
		one:Set("text", "")
		falsy(one.kit.number:IsShown() or one.kit.back:IsShown(), "no words, no ground")
		one:Set("text", nil)
		one:Set("format", nil)
		falsy(one.kit.number:IsShown())
		eq(one.kit.bar:GetWidth(), 200)
	end)

	it("covers with white what a shield can still take, from the end of the health and never out of it", function()
		local one = put(W.StatusBar(UIParent, { value = 3000, max = 4500, width = 200, height = 16, marks = true, format = words }))
		isNil(one.kit.absorb, "nothing is made before there is a shield")
		one:Set("absorb", 0)
		isNil(one.kit.absorb.frame, "nor for one of nothing")
		local wide, high = one:GetWidth(), one:GetHeight()
		one:Set("absorb", 900)
		local absorb, health = one.kit.absorb, one.kit.bar:GetStatusBarTexture()
		eq(white(one, 4500), 900)
		eq(shownNumber(one), "3000 / 4500", "the number does not change")
		deepEq({ one:GetWidth(), one:GetHeight() }, { wide, high })
		same(Mock.Look(absorb.white:GetStatusBarTexture()).vertexColor, "health-absorb")
		same(Mock.Look(absorb.line:GetStatusBarTexture()).vertexColor, "vital-back")
		-- as long as the bar, so in the same measure, and filled from the right end, which hangs on the end of the health
		for bar, left in pairs({ [absorb.white] = 0, [absorb.line] = -1 }) do
			eq(bar:GetWidth(), one.kit.bar:GetWidth())
			truthy(Mock.Look(bar).reverseFill)
			deepEq({ bar:GetPoint(1) }, { "TOPRIGHT", health, "TOPRIGHT", left, 0 })
			deepEq({ bar:GetPoint(2) }, { "BOTTOMRIGHT", health, "BOTTOMRIGHT", left, 0 })
		end
		-- what goes over the left end of the bar is cut
		truthy(Mock.Look(absorb.frame).clipsChildren)
		deepEq({ absorb.frame:GetSize() }, { one.kit.bar:GetSize() })
		-- the health, the line, the white; then the marks and the number
		local layers = {}
		for i, texture in ipairs({ health, absorb.line:GetStatusBarTexture(), absorb.white:GetStatusBarTexture() }) do
			local look = Mock.Look(texture)
			eq(look.layer, "ARTWORK")
			layers[i] = look.sublevel
		end
		deepEq(layers, { -8, -7, -6 })
		eq(absorb.white:GetFrameLevel(), one.kit.bar:GetFrameLevel())
		truthy(one.kit.marks.frame:GetFrameLevel() > absorb.white:GetFrameLevel(), "the marks stay over it")
		truthy(one.kit.over:GetFrameLevel() > absorb.white:GetFrameLevel())
		-- as much as the health, and larger: the client cuts it at the start of the bar
		for _, amount in ipairs({ 3000, 4500 }) do
			one:Set("absorb", amount)
			eq(white(one, 4500), amount)
		end
		one:Set("absorb", 99999)
		eq(white(one, 4500), 4500, "no longer than the bar")
		for _, amount in ipairs({ 0, -5, math.huge }) do
			one:Set("absorb", amount)
			isNil(white(one, 4500), amount)
		end
		one:Set("absorb", 900)
		one:Set("absorb", nil)
		isNil(white(one, 4500), "none")
		one:Set({ absorb = 900, max = 6000 })
		eq(white(one, 6000), 900, "with the limits of the health")
		one:Set("width", 300)
		eq(absorb.white:GetWidth(), one.kit.bar:GetWidth())
		one:Set("min", 10)
		isNil(white(one, 6000), "not of a bar that starts from another value")
		one:Set("min", 0)
		for _, variant in ipairs({ "resource", "experience", "shield", "plain" }) do
			one:Set("variant", variant)
			isNil(white(one, 6000), variant)
		end
		one:Set("variant", "health")
		eq(white(one, 6000), 900)
		deepEq(Mock.errors, {})
	end)

	it("covers it with nothing read when health, greatest health and shield are hidden", function()
		local hide = Mock.Secret
		local one = put(W.StatusBar(UIParent, { power = "boss", marks = true, large = true, value = hide(30000), max = hide(45000), width = 200 }))
		for _, amount in ipairs({ 9000, 30000, 44000, 0 }) do   -- a part, as much as the health, larger, none
			one:Set("absorb", hide(amount))
			eq(white(one, 45000), amount ~= 0 and amount or nil)
			truthy(issecretvalue(one.kit.absorb.white:GetValue()))
		end
		one:Set("absorb", nil)
		isNil(white(one, 45000), "a client that answers nil")
		-- one alone is hidden, as yours: the shield is always so, your health may be read
		one:Set({ value = 100, max = 340, absorb = hide(50) })
		eq(white(one, 340), 50)
		deepEq(Mock.errors, {})
	end)

	it("keeps the white and its line in the colours of every theme, palette and contrast", function()
		local one = put(W.StatusBar(UIParent, { value = 60, absorb = 20, height = 16 }))
		local function painted(what)
			same(Mock.Look(one.kit.absorb.white:GetStatusBarTexture()).vertexColor, "health-absorb", what)
			same(Mock.Look(one.kit.absorb.line:GetStatusBarTexture()).vertexColor, "vital-back", what)
			eq(white(one, 100), 20, what)
			eq(one.kit.absorb.frame:GetHeight(), one.kit.bar:GetHeight(), what)
		end
		for _, contrast in ipairs({ true, false }) do
			choose("highContrast", contrast)
			for _, palette in ipairs(Kit.ThemeData.palettes) do
				choose("palette", palette)
				for _, theme in ipairs(Kit.ThemeData.themes) do
					choose("theme", theme.id)
					painted(theme.id .. " " .. palette)
				end
			end
		end
		deepEq(Mock.errors, {})
	end)

	it("keeps no violet and no white when it is used again for somebody else", function()
		local one = put(W.StatusBar(UIParent, { power = "boss", value = Mock.Secret(50), max = Mock.Secret(90), absorb = Mock.Secret(20) }))
		eq(white(one, 90), 20)
		one:Release()
		local again = put(W.StatusBar(UIParent, { power = "hostile", value = 50 }))
		eq(again, one)
		same(fill(again), "plate-hostile")
		isNil(white(again, 100))
		again:Set("absorb", 10)
		eq(white(again, 100), 10)
		again:Release()
		isNil(white(put(W.StatusBar(UIParent, {})), 100))
		deepEq(Mock.errors, {})
	end)

	it("is empty when it is used again without a value", function()
		local one = put(W.StatusBar(UIParent, { value = 30, max = 60, power = "hostile", text = "half" }))
		one:Release()
		isNil(one.kit.number:GetText(), "no text stays in what is put away")
		local again = put(W.StatusBar(UIParent, {}))
		eq(again, one)
		deepEq(limits(again), { 0, 100 })
		eq(value(again), 0)
		isNil(shownNumber(again))
		same(fill(again), "health-self")
		again:Release()
		-- and with a value and the same limits it shows it at once, not moving from the last one
		choose("animations", true)
		local first = put(W.StatusBar(UIParent, { value = 90 }))
		first:Release()
		local second = put(W.StatusBar(UIParent, { value = 10 }))
		eq(second, first)
		eq(value(second), 10)
		second:Release()
		choose("animations", false)
	end)

	it("is as high as its size says, two points more with high contrast, or as `height`", function()
		local one = put(W.StatusBar(UIParent, {}))
		eq(one.kit.bar:GetHeight(), 16)
		one:Set("size", "sm")
		eq(one.kit.bar:GetHeight(), 10)
		choose("highContrast", true)
		eq(one.kit.bar:GetHeight(), 12)
		one:Set("height", 24)
		eq(one.kit.bar:GetHeight(), 24)
		eq(one:GetHeight(), 24)
		choose("highContrast", false)
		-- held from two sides it follows them
		local held = W.StatusBar(UIParent, { value = 1 })
		held:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 0, -100)
		held:SetPoint("TOPRIGHT", UIParent, "TOPLEFT", 300, -100)
		Mock.NextFrame()
		eq(held.kit.bar:GetWidth(), 300)
	end)

	it("moves to a new value while it is seen, and at once when the animations are off or the value is hidden", function()
		choose("animations", true)
		local one = put(W.StatusBar(UIParent, { value = 100 }))
		one:Set("value", 20)
		eq(value(one), 100, "not yet")
		Mock.Advance(0.1)
		truthy(value(one) < 100 and value(one) > 20, "on the way: " .. value(one))
		Mock.Advance(0.2)
		eq(value(one), 20)
		-- a new value on the way starts from where it is
		one:Set("value", 80)
		Mock.Advance(0.1)
		local at = value(one)
		one:Set("value", 0)
		eq(value(one), at)
		Mock.Advance(0.3)
		eq(value(one), 0)
		-- a new limit is taken at once
		one:Set({ max = 200, value = 40 })
		eq(value(one), 40)
		-- hidden, or hidden on the way
		one:Set("value", 60)
		one:Hide()
		eq(value(one), 60)
		one:Set("value", 10)
		eq(value(one), 10)
		one:Show()
		one:Set("value", Mock.Secret(30))
		eq(Mock.Reveal(value(one)), 30)
		one:Set("value", 70)
		eq(value(one), 70, "after a hidden one there is nowhere to start from")
		-- turned off on the way
		one:Set("value", 90)
		choose("animations", false)
		eq(value(one), 90)
		one:Set("value", 5)
		eq(value(one), 5)
		choose("animations", true)
		-- released on the way, and made again
		one:Set("value", 100)
		one:Release()
		local again = put(W.StatusBar(UIParent, { value = 7 }))
		eq(again, one)
		eq(value(again), 7)
		Mock.Advance(0.5)
		eq(value(again), 7)
		deepEq(Mock.errors, {})
	end)
end)

-- The text of the tooltip of the kit, when it is seen.
local function tooltip()
	for _, child in ipairs({ UIParent:GetChildren() }) do
		if child.kitTip and child:IsShown() then return child.kitTip.texts[1]:GetText() end
	end
end

local function icon(slot) return Mock.Look(slot.kit.icon).texture end
local function shows(slot) return slot.kit.icon:IsShown() end
local VARIANTS = { "item", "ability", "buff", "debuff" }
local QUESTION = "Interface\\Icons\\INV_Misc_QuestionMark"
local NONE = "Interface\\Icons\\None"   -- a picture the client does not have, once a test says so

local function empty(slot, note)
	falsy(shows(slot), note)
	truthy(slot.kit.sign:IsShown(), note)
end

local function question(slot, note)
	truthy(shows(slot), note)
	eq(icon(slot), QUESTION, note)
	falsy(slot.kit.sign:IsShown(), note)
end

describe("an icon slot", function()
	before_boot(function() load() end)

	it("shows the picture of the game, or the sign of its variant where there is none", function()
		local one = put(W.IconSlot(UIParent, { texture = "Interface\\Icons\\INV_Misc_Bag_07" }))
		truthy(shows(one))
		eq(icon(one), "Interface\\Icons\\INV_Misc_Bag_07")
		falsy(one.kit.sign:IsShown())
		eq(one:GetWidth(), 36)
		eq(one:GetHeight(), 36)
		eq(one.kit.icon:GetWidth(), 34, "inside the line")
		one:Set("texture", 134400)
		eq(icon(one), 134400)
		one:Set("texture", "")
		empty(one, "an empty text")
		one:Set("texture", nil)
		empty(one, "nothing")
		local signs = {}
		for _, variant in ipairs(VARIANTS) do
			one:Set("variant", variant)
			local look = Mock.Look(one.kit.sign)
			signs[tostring(look.texture) .. table.concat(look.texCoord or {}, " ")] = true
		end
		local count = 0
		for _ in pairs(signs) do count = count + 1 end
		eq(count, 4, "a sign for each")
		one:Set("size", "sm")
		eq(one:GetWidth(), 24)
		one:Set({ variant = "item", texture = 1 })
		eq(one.kit.icon:GetWidth(), 22)
	end)

	it("shows the question mark of the game for a picture the client does not have, and the sign when empty", function()
		Mock.MissingFile(NONE)
		local one = put(W.IconSlot(UIParent, {}))
		for _, variant in ipairs(VARIANTS) do
			one:Set({ variant = variant, texture = NONE })
			question(one, variant)
			local lined = (variant == "buff" or variant == "debuff") and 2 or 1
			eq(one.kit.icon:GetWidth(), 36 - 2 * lined, variant)
			deepEq(Mock.Look(one.kit.icon).texCoord, { 0.08, 0.92, 0.08, 0.92 })
			one:Set("texture", "")
			empty(one, variant .. ", an empty text")
			one:Set("texture", nil)
			empty(one, variant .. ", nothing")
		end
		one:Set({ texture = NONE, count = 3, disabled = true })
		question(one, "disabled")
		truthy(Mock.Look(one.kit.icon).desaturated)
		eq(one.kit.count:GetText(), "3")
		one:Set({ texture = "Interface\\Icons\\INV_Misc_Bag_07", disabled = false })
		eq(icon(one), "Interface\\Icons\\INV_Misc_Bag_07", "a picture that is there, after one that was not")
		truthy(shows(one))
		falsy(one.kit.sign:IsShown())
	end)

	it("says the right thing of a picture when it is used again", function()
		Mock.MissingFile(NONE)
		local one = put(W.IconSlot(UIParent, { texture = NONE }))
		one:Release()
		isNil(icon(one))
		local again = put(W.IconSlot(UIParent, {}))
		eq(again, one)
		empty(again, "empty after a missing picture")
		again:Release()
		local third = put(W.IconSlot(UIParent, { texture = NONE }))
		eq(third, one)
		question(third, "a missing picture after an empty slot")
	end)

	it("draws a picture and a count the game hides without reading them", function()
		local one = put(W.IconSlot(UIParent, { texture = Mock.Secret(134400), count = Mock.Secret(20) }))
		truthy(shows(one))
		truthy(issecretvalue(one.kit.count:GetText()))
		truthy(one.kit.count:IsShown())
		-- a path made with a secret text is refused by the client: the sign, and no error
		one:Set("texture", Mock.Secret("Interface\\Icons\\INV_Misc_Bag_07"))
		empty(one, "a hidden path the client refuses")
		deepEq(Mock.errors, {})
	end)

	it("says how many when there is a count, however long", function()
		local one = put(W.IconSlot(UIParent, {}))
		falsy(one.kit.count:IsShown())
		falsy(one.kit.under:IsShown())
		one:Set("count", 3)
		eq(one.kit.count:GetText(), "3")
		truthy(one.kit.under:IsShown())
		one:Set("count", 1)
		eq(one.kit.count:GetText(), "1", "what is said is said")
		one:Set("count", 12345678)
		truthy(one.kit.count:GetWidth() <= 32)
		one:Set("count", 4)
		truthy(one.kit.count:GetWidth() < 20, "narrow again")
		one:Set("count", nil)
		falsy(one.kit.count:IsShown())
	end)

	it("keeps no picture when it is released", function()
		local one = put(W.IconSlot(UIParent, { texture = "Interface\\Icons\\INV_Misc_Bag_07" }))
		one:Release()
		isNil(icon(one))
	end)

	it("has the line of a buff and of a debuff, and is grey and faded when disabled", function()
		local one = put(W.IconSlot(UIParent, { variant = "buff", texture = 1 }))
		same(line(one.kit.parts.edge), "success")
		eq(one.kit.parts.edge.kit.pixels, 2)
		eq(one.kit.icon:GetWidth(), 32)
		one:Set("variant", "debuff")
		same(line(one.kit.parts.edge), "danger")
		one:Set("variant", "item")
		same(line(one.kit.parts.edge), "outline")
		eq(one.kit.parts.edge.kit.pixels, 1)
		falsy(Mock.Look(one.kit.icon).desaturated)
		one:Set("disabled", true)
		truthy(Mock.Look(one.kit.icon).desaturated)
		near(one.kit.icon:GetAlpha(), Kit.ThemeData.states.disabled.textOpacity, 1e-6)
		one:Set("disabled", false)
		falsy(Mock.Look(one.kit.icon).desaturated)
		eq(one.kit.icon:GetAlpha(), 1)
	end)

	it("is clicked with the mouse and with the keyboard, and says its tooltip", function()
		local clicks = {}
		local form = Kit.Keys.Form(CreateFrame("Frame", nil, UIParent))
		local one = put(W.IconSlot(UIParent, { texture = 1, form = form, tooltip = "Torio", onClick = function(self, button) clicks[#clicks + 1] = button end }))
		Mock.Click(one)
		form:Focus(one)
		Mock.Key("ENTER")
		Mock.NextFrame()
		deepEq(clicks, { "LeftButton", "LeftButton" })
		Mock.Unhover(one)
		-- released from what it does, and used again
		local gone = put(W.IconSlot(UIParent, { texture = 1, onClick = function(self) self:Release() end }))
		Mock.Click(gone)
		truthy(gone.kit.released)
		local again = put(W.IconSlot(UIParent, {}))
		eq(again, gone)
		falsy(shows(again))
		again:Release()
		Mock.Hover(one)
		Mock.Advance(1)
		eq(tooltip(), "Torio")
	end)

	it("draws the sign when the client has no question mark either, so that it is never blank", function()
		Mock.MissingFile(NONE, QUESTION)
		local one = put(W.IconSlot(UIParent, {}))
		for _, variant in ipairs(VARIANTS) do
			one:Set({ variant = variant, texture = NONE })
			empty(one, variant)
		end
		deepEq(Mock.errors, {})
	end)
end)
