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
		for power, token in pairs({ ally = "health-ally", neutral = "plate-neutral", hostile = "plate-hostile", tapped = "plate-tapped",
			unknown = "plate-unknown" }) do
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
		one:Set({ variant = "health", power = "hostile" })
		for _, palette in ipairs(Kit.ThemeData.palettes) do
			choose("palette", palette)
			for _, theme in ipairs(Kit.ThemeData.themes) do
				choose("theme", theme.id)
				same(fill(one), "plate-hostile", theme.id .. " " .. palette)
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
