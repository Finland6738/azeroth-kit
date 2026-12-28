-- The family Choices: Checkbox, RadioGroup, Switch, Range and Select, what each does beside what every component does (test_components.lua).
local ns, Kit, W, choose, prefixes, words = nil, nil, nil, nil, 0, {}

local function load(style)
	prefixes = prefixes + 1
	local saved = {}
	words = {}
	ns = { KitSettings = { name = "Example Addon", prefix = "ExampleChoices" .. prefixes, style = style, path = "Interface\\AddOns\\ExampleAddon\\",
		get = function(key) return saved[key] end, set = function(key, value) saved[key] = value end, watch = function() end,
		text = function(key) return words[key] end } }
	Mock.LoadList("Kit.xml", "ExampleAddon", ns)
	Mock.LoadList("UI/Choices/Choices.xml", "ExampleAddon", ns)
	Kit = ns.Kit
	W, choose = Kit.Widgets, function(key, value) Kit.Settings.Set(key, value) end
end

local LONG = "The quick brown fox jumps over the lazy dog and comes back"

local function put(widget)
	widget:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 10, -10)
	return widget
end

local function box(width)
	local frame = CreateFrame("Frame", nil, UIParent)
	frame:SetSize(width or 300, 400)
	frame:SetPoint("CENTER")
	return frame
end

local function painted(have, token, alpha)
	local r, g, b = Kit.Theme.Colour(token)
	near(have[1], r, 1e-6, token)
	near(have[2], g, 1e-6, token)
	near(have[3], b, 1e-6, token)
	if alpha then near(have[4], alpha, 1e-6, token .. ": opacity") end
end

local function colour(region) return Mock.Look(region).vertexColor end

-- What the addon hears: the values, in order.
local function hearing()
	local heard = {}
	return heard, function(_, value) heard[#heard + 1] = value end
end

local function key(name)
	Mock.Key(name)
	Mock.NextFrame()
end

describe("a checkbox", function()
	before_boot(function() load() end)

	it("is turned by a click on its box or on its words, and tells the player's choice, never a Set", function()
		local heard, onChange = hearing()
		local one = put(W.Checkbox(UIParent, { text = "Show those away", onChange = onChange }))
		eq(one:Get("value"), false)
		Mock.Click(one)
		eq(one:Get("value"), true)
		Mock.Click(one)
		deepEq(heard, { true, false })
		one:Set("value", true)
		one:Set({ value = false, text = "Other" })
		deepEq(heard, { true, false }, "a Set")
	end)

	it("does not come back to who sets it from inside onChange", function()
		local told = 0
		local one = put(W.Checkbox(UIParent, { text = "Words" }))
		one:Set("onChange", function(self)
			told = told + 1
			self:Set("value", false)   -- the addon does not take it
		end)
		Mock.Click(one)
		eq(told, 1)
		eq(one:Get("value"), false)
		falsy(one.kit.mark:IsShown())
	end)

	it("goes to yes from half chosen", function()
		local heard, onChange = hearing()
		local one = put(W.Checkbox(UIParent, { text = "All", indeterminate = true, onChange = onChange }))
		eq(one.kit.mark:IsShown(), true)
		Mock.Click(one)
		eq(one:Get("indeterminate"), false)
		eq(one:Get("value"), true)
		deepEq(heard, { true })
	end)

	it("draws its box: an outline, full with a check or a dash, red with an error, weak when disabled", function()
		local one = put(W.Checkbox(UIParent, { text = "Words" }))
		falsy(one.kit.fill:IsShown())
		truthy(one.kit.edge:IsShown())
		one:Set("value", true)
		truthy(one.kit.fill:IsShown())
		painted(colour(one.kit.fill), "control-active")
		painted(colour(one.kit.mark), "surface-1")
		falsy(one.kit.edge:IsShown())
		local check = Mock.Look(one.kit.mark).texCoord
		one:Set("indeterminate", true)
		truthy(table.concat(Mock.Look(one.kit.mark).texCoord, " ") ~= table.concat(check, " "), "a dash, not the check")
		one:Set({ indeterminate = false, value = false, error = true })
		truthy(one.kit.edge:IsShown())
		eq(one.kit.edge.kit.pixels, 2)
		one:Set({ value = true })
		truthy(one.kit.edge:IsShown(), "an error keeps its line on a full box")
		one:Set({ error = false, disabled = true })
		painted(colour(one.kit.fill), "text-1", .55)
	end)

	it("has the words of an error under it, which are not pressed", function()
		local one = put(W.Checkbox(UIParent, { text = "I accept" }))
		local row = one:GetHeight()
		eq(row, 32)
		one:Set("error", "Your yes is needed to go on")
		truthy(one:GetHeight() > row + 10)
		eq(one.kit.parts.under.text:GetText(), "Your yes is needed to go on")
		truthy(one.kit.parts.under.text:IsShown())
		eq(Mock.Look(one).hitInsets[4], one:GetHeight() - row)
		one:Set("error", true)
		falsy(one.kit.parts.under.text:IsShown(), "an error without words")
		eq(one:GetHeight(), row)
		eq(Mock.Look(one).hitInsets[4], 0)
	end)

	it("is turned with Space and Enter, and a small one is small", function()
		local heard, onChange = hearing()
		local window = box()
		local form = Kit.Keys.Form(window)
		local one = put(W.Checkbox(window, { text = "Words", size = "sm", form = form, onChange = onChange }))
		eq(one:GetHeight(), 24)
		eq(one.kit.box:GetWidth(), 14)
		truthy(form:Focus())
		key("SPACE")
		key("ENTER")
		deepEq(heard, { true, false })
	end)

	it("cuts its words where its anchors end, and keeps a hidden text unread", function()
		local window = box(120)
		local one = W.Checkbox(window, { text = LONG })
		one:SetPoint("TOPLEFT")
		one:SetPoint("TOPRIGHT")
		Mock.NextFrame()
		eq(one:GetWidth(), 120)
		truthy(one.kit.label:GetWidth() < 120)
		one:Set("text", Mock.Secret(LONG))
		eq(one:GetWidth(), 120)
		deepEq(Mock.errors, {})
	end)
end)

describe("a group of radio buttons", function()
	before_boot(function() load() end)

	local CHOICES = { { id = "all", text = "The whole guild" }, { id = "officers", text = "Officers only", disabled = true },
		{ id = "none", text = "Nobody" } }

	local function group(more, parent)
		local options = { choices = CHOICES }
		for k, v in pairs(more or {}) do options[k] = v end
		return put(W.RadioGroup(parent or UIParent, options))
	end

	local function picked(one)
		local out = {}
		for i, part in ipairs(one.kit.choiceParts) do
			if part:IsShown() and part.kit.dot:IsShown() then out[#out + 1] = i end
		end
		return out
	end

	it("has one choice, taken by a click, and tells only another one", function()
		local heard, onChange = hearing()
		local one = group({ onChange = onChange })
		deepEq(picked(one), {})
		Mock.Click(one.kit.choiceParts[1])
		Mock.Click(one.kit.choiceParts[1])
		Mock.Click(one.kit.choiceParts[3])
		deepEq(heard, { "all", "none" })
		deepEq(picked(one), { 3 })
		Mock.Click(one.kit.choiceParts[2])
		eq(one:Get("value"), "none", "a disabled choice")
		one:Set("value", "all")
		deepEq(picked(one), { 1 })
		deepEq(heard, { "all", "none" }, "a Set")
	end)

	it("does not come back to who sets it from inside onChange", function()
		local told = 0
		local one = group()
		one:Set("onChange", function(self)
			told = told + 1
			self:Set("value", "all")
		end)
		Mock.Click(one.kit.choiceParts[3])
		eq(told, 1)
		deepEq(picked(one), { 1 })
	end)

	it("is one stop of Tab, and the arrows move and choose, over what cannot be chosen and round the end", function()
		local heard, onChange = hearing()
		local window = box()
		local form = Kit.Keys.Form(window)
		local before = W.Checkbox(window, { text = "Before", form = form })
		before:SetPoint("TOPLEFT")
		local one = group({ form = form, onChange = onChange }, window)
		local after = W.Checkbox(window, { text = "After", form = form })
		after:SetPoint("BOTTOMLEFT")
		form:Focus()
		key("TAB")
		truthy(one.kit.flags.focus)
		truthy(one.kit.choiceParts[1].kit.parts.ring:IsShown(), "the ring is on the first")
		key("DOWN")
		eq(one:Get("value"), "none", "the disabled one is passed over")
		truthy(one.kit.choiceParts[3].kit.parts.ring:IsShown())
		falsy(one.kit.choiceParts[1].kit.parts.ring:IsShown())
		key("DOWN")
		key("UP")
		key("LEFT")
		key("RIGHT")
		deepEq(heard, { "none", "all", "none", "all", "none" })
		key("TAB")
		truthy(after.kit.flags.focus, "one stop only")
		falsy(one.kit.choiceParts[3].kit.parts.ring:IsShown())
	end)

	it("takes with Space the one the keyboard is on when nothing is chosen, and leaves Enter to the window", function()
		local heard, onChange = hearing()
		local window, confirmed = box(), 0
		local form = Kit.Keys.Form(window, function() confirmed = confirmed + 1 end)
		local one = group({ form = form, onChange = onChange }, window)
		form:Focus()
		key("SPACE")
		key("ENTER")
		deepEq(heard, { "all" })
		eq(confirmed, 1)
	end)

	it("is no stop of Tab when it is disabled or nothing in it can be chosen", function()
		local window = box()
		local form = Kit.Keys.Form(window)
		local one = group({ form = form }, window)
		truthy(form:Focus(one))
		one:Set("disabled", true)
		falsy(form:Focus(one))
		local heard, onChange = hearing()
		one:Set("onChange", onChange)
		Mock.Click(one.kit.choiceParts[3])
		deepEq(heard, {})
		one:Set({ disabled = false, choices = { { id = 1, text = "One", disabled = true } } })
		falsy(form:Focus(one))
		eq(one:Get("disabled"), false, "nobody disabled it")
		one:Set("choices", CHOICES)
		truthy(form:Focus(one))
		one:Disable()
		eq(one:Get("disabled"), true)
		one:Enable()
		eq(one:Get("disabled"), false)
	end)

	it("says an error under it and in the circles", function()
		local one = group()
		local height = one:GetHeight()
		one:Set("error", "Choose one")
		truthy(one:GetHeight() > height + 10)
		for i = 1, 3 do eq(one.kit.choiceParts[i].kit.ring.kit.pixels, 2) end
		one:Set("error", nil)
		eq(one:GetHeight(), height)
	end)

	it("keeps its own copy of the choices, shows fewer of them, and refuses one without an id", function()
		local list = { { id = "a", text = "A" }, { id = "b", text = "B" }, { id = "c", text = "C" } }
		local one = put(W.RadioGroup(UIParent, { choices = list, value = "c" }))
		list[1].text = "changed"
		eq(one.kit.choiceParts[1].kit.label:GetText(), "A")
		one:Set("choices", { { id = "a", text = "Only" } })
		falsy(one.kit.choiceParts[2]:IsShown())
		eq(one:GetHeight(), 32)
		raises(function() one:Set("choices", { { text = "no id" } }) end, "no id")
	end)

	it("is as wide as its anchors say", function()
		local window = box(100)
		local one = W.RadioGroup(window, { choices = { { id = 1, text = LONG } } })
		one:SetPoint("TOPLEFT")
		one:SetPoint("TOPRIGHT")
		Mock.NextFrame()
		eq(one:GetWidth(), 100)
		eq(one.kit.choiceParts[1]:GetWidth(), 100)
		truthy(one.kit.choiceParts[1].kit.label:GetWidth() < 100)
	end)
end)

describe("a switch", function()
	before_boot(function() load() end)

	local function middle(one) return one.kit.handle:GetLeft() + one.kit.handle:GetWidth() / 2 - one.kit.track:GetLeft() end

	it("is turned by a click on it or on its words, and tells the player's choice, never a Set", function()
		local heard, onChange = hearing()
		local one = put(W.Switch(UIParent, { text = "Sounds", onChange = onChange }))
		truthy(one:GetWidth() > 48, "with its words")
		Mock.Click(one)
		eq(one:Get("value"), true)
		Mock.Click(one)
		one:Set("value", true)
		deepEq(heard, { true, false })
	end)

	it("has its handle small on the left when off, larger on the right when on, at once without animations", function()
		local one = put(W.Switch(UIParent, {}))
		near(middle(one), 10, 0.01)
		eq(one.kit.handle:GetWidth(), 12)
		painted(colour(one.kit.handle), "text-2")
		choose("animations", false)
		Mock.Click(one)
		near(middle(one), 30, 0.01)
		eq(one.kit.handle:GetWidth(), 14)
		painted(colour(one.kit.handle), "surface-1")
		painted(colour(one.kit.parts.ground), "control-active")
		one:Set("disabled", true)
		painted(colour(one.kit.handle), "text-1", .55)
		near(middle(one), 30, 0.01)
	end)

	it("is where it goes also while it slides", function()
		local one = put(W.Switch(UIParent, {}))
		Mock.Click(one)
		near(middle(one), 30, 0.01)
		Mock.Hover(one)
		Mock.Advance(1)
		near(middle(one), 30, 0.01)
	end)

	it("has its line and its ring around the track, not around its words", function()
		local window = box()
		local form = Kit.Keys.Form(window)
		local one = put(W.Switch(window, { text = LONG, form = form }))
		eq(one.kit.parts.edge:GetWidth(), 40)
		eq(one.kit.parts.edge:GetHeight(), 20)
		form:Focus()
		eq(one.kit.parts.ring:GetWidth(), 40 + 8)
		key("SPACE")
		eq(one:Get("value"), true)
		falsy(one.kit.parts.edge:IsShown(), "full when on, without a line")
	end)

	it("is smaller in a compact window", function()
		local one = put(W.Switch(UIParent, { size = "sm" }))
		eq(one:GetHeight(), 24)
		eq(one:GetWidth(), 32)
		eq(one.kit.track:GetWidth(), 28)
		near(middle(one), 8, 0.01)
	end)
end)

describe("a slider", function()
	before_boot(function() load() end)

	local window

	local function slider(more)
		window = box()
		local options = { width = 220 }
		for k, v in pairs(more or {}) do options[k] = v end
		local one = W.Range(window, options)
		one:SetPoint("TOPLEFT", 10, -10)
		return one
	end

	-- Puts the pointer on the line, `share` of the way from its beginning.
	local function point(one, share)
		local area = one.kit.area
		local scale = area:GetEffectiveScale()
		local x = area:GetLeft() + Kit.Theme.Size("range", one:Get("size")).handle / 2 + share * one.kit.length
		Mock.MoveMouse(x * scale, (area:GetBottom() + area:GetHeight() / 2) * scale)
	end

	local function listening(one)
		local heard = { change = {}, commit = {} }
		one:Set({ onChange = function(_, v) heard.change[#heard.change + 1] = v end,
			onCommit = function(_, v) heard.commit[#heard.commit + 1] = v end })
		return heard
	end

	it("shows its value with what the addon writes of it", function()
		local one = slider({ value = 40, suffix = " %" })
		eq(one.kit.number:GetText(), "40")
		eq(one.kit.unit:GetText(), " %")
		one:Set("format", function(v) return "level " .. v end)
		one:Set("suffix", nil)
		eq(one.kit.number:GetText(), "level 40")
		falsy(one.kit.unit:IsShown())
		one:Set("format", nil)
		one:Set({ step = 0.25, value = 1.5 })
		eq(one.kit.number:GetText(), "1.50")
		truthy(one.kit.area:GetRight() < one.kit.number:GetRight(), "beside the line")
		eq(one:GetWidth(), 220)
		one:Set("width", nil)
		eq(one:GetWidth(), 200)
	end)

	it("follows a press and a drag, also beyond its ends, and tells once when the player lets go", function()
		local one = slider()
		local heard = listening(one)
		point(one, 0.5)
		Mock.MouseDown(one.kit.area)
		eq(one:Get("value"), 50)
		truthy(one.kit.flags.pressed)
		point(one, 0.75)
		Mock.NextFrame()
		Mock.NextFrame()
		truthy(one.kit.flags.dragged)
		truthy(one.kit.halo:IsShown())
		Mock.MoveMouse(5000, 5000)   -- far outside
		Mock.NextFrame()
		eq(one:Get("value"), 100)
		deepEq(heard.change, { 50, 75, 100 })
		deepEq(heard.commit, {})
		Mock.MouseUp(one.kit.area)
		deepEq(heard.commit, { 100 })
		falsy(one.kit.flags.pressed or one.kit.flags.dragged)
		point(one, 0.1)
		Mock.NextFrame()
		eq(one:Get("value"), 100, "it follows no more")
	end)

	it("tells nothing of a press that changes nothing", function()
		local one = slider({ value = 50 })
		local heard = listening(one)
		point(one, 0.5)
		Mock.MouseDown(one.kit.area)
		Mock.MouseUp(one.kit.area)
		deepEq(heard, { change = {}, commit = {} })
	end)

	it("ends a drag when it is hidden or disabled, and tells nothing when it is released", function()
		local one = slider()
		local heard = listening(one)
		point(one, 0.2)
		Mock.MouseDown(one.kit.area)
		window:Hide()
		deepEq(heard.commit, { 20 })
		window:Show()
		point(one, 0.9)
		Mock.NextFrame()
		eq(one:Get("value"), 20)
		Mock.MouseUp(one.kit.area)

		point(one, 0.4)
		Mock.MouseDown(one.kit.area)
		one:Set("disabled", true)
		deepEq(heard.commit, { 20, 40 })
		point(one, 0.9)
		Mock.NextFrame()
		eq(one:Get("value"), 40)
		Mock.MouseUp(one.kit.area)
		one:Set("disabled", false)

		point(one, 0.6)
		Mock.MouseDown(one.kit.area)
		one:Release()
		deepEq(heard.commit, { 20, 40 })
		deepEq(Mock.errors, {})
	end)

	it("never tells of a Set: of a value, of limits that leave it outside, or from inside onChange", function()
		local one = slider({ value = 80 })
		local heard = listening(one)
		one:Set("value", 30)
		one:Set({ max = 20 })
		eq(one.kit.number:GetText(), "20", "shown at the limit")
		eq(one:Get("value"), 30, "and kept")
		one:Set({ max = 100, min = 50 })
		eq(one.kit.number:GetText(), "50")
		one:Set({ min = 0, step = 7, value = 3 })
		deepEq(heard, { change = {}, commit = {} })

		one:Set({ step = 1, value = 0 })
		local told = 0
		one:Set("onChange", function(self)
			told = told + 1
			self:Set("value", 10)   -- the addon takes only tens
		end)
		point(one, 0.14)
		Mock.MouseDown(one.kit.area)
		Mock.NextFrame()
		Mock.NextFrame()
		eq(told, 1, "not again while the pointer does not move")
		eq(one:Get("value"), 10)
		Mock.MouseUp(one.kit.area)
		deepEq(heard.commit, { 10 })
	end)

	it("commits once when the addon disables it at a new value of a drag, and not again at the next press", function()
		local one = slider()
		local commits = {}
		one:Set({ onChange = function(self) self:Set("disabled", true) end, onCommit = function(_, v) commits[#commits + 1] = v end })
		point(one, 0.5)
		Mock.MouseDown(one.kit.area)
		Mock.MouseUp(one.kit.area)
		deepEq(commits, { 50 })
		one:Set("disabled", false)
		Mock.MouseDown(one.kit.area)
		Mock.MouseUp(one.kit.area)
		deepEq(commits, { 50 }, "a press that changes nothing")
	end)

	it("may be released by the addon at a new value", function()
		local one = slider()
		local commits = 0
		one:Set({ onChange = function(self) self:Release() end, onCommit = function() commits = commits + 1 end })
		point(one, 0.5)
		Mock.MouseDown(one.kit.area)
		Mock.NextFrame()
		eq(commits, 0)
		deepEq(Mock.errors, {})
	end)

	it("goes a step with a notch of the wheel, and stops at its ends", function()
		local one = slider({ value = 99, step = 1 })
		local heard = listening(one)
		Mock.Wheel(one, 1)
		Mock.Wheel(one, 1)
		Mock.Wheel(one, -1)
		deepEq(heard.change, { 100, 99 })
		deepEq(heard.commit, { 100, 99 })
		one:Set("disabled", true)
		raises(function() Mock.Wheel(one, 1) end, "wheel")
	end)

	it("goes with the arrows, Home and End, and is a stop of Tab only when it can be changed", function()
		local window_ = box()
		local form = Kit.Keys.Form(window_)
		local one = W.Range(window_, { value = 5, min = 0, max = 10, step = 3, form = form, width = 200 })
		one:SetPoint("TOPLEFT")
		local heard = listening(one)
		truthy(form:Focus())
		truthy(one.kit.parts.ring:IsShown())
		key("RIGHT")
		key("UP")
		key("END")
		key("END")
		key("LEFT")
		key("DOWN")
		key("HOME")
		deepEq(heard.change, { 6, 9, 10, 9, 6, 0 }, "the steps, and the greatest")
		one:Set("disabled", true)
		falsy(form:Focus(one))
		falsy(one.kit.parts.ring:IsShown())
	end)

	it("counts with decimals", function()
		local one = slider({ min = 0, max = 1, step = 0.1 })
		local heard = listening(one)
		point(one, 0.3)
		Mock.MouseDown(one.kit.area)
		Mock.MouseUp(one.kit.area)
		Mock.Wheel(one, 1)
		Mock.Wheel(one, 1)
		deepEq(heard.change, { 0.3, 0.4, 0.5 })
		eq(one.kit.number:GetText(), "0.5")
	end)

	it("reaches a greatest value that is not on its steps", function()
		local one = slider({ min = 0, max = 10, step = 4 })
		point(one, 1)
		Mock.MouseDown(one.kit.area)
		Mock.MouseUp(one.kit.area)
		eq(one:Get("value"), 10)
	end)

	it("has a mark at each step, but not when they would be one line", function()
		local function marks(one)
			local n = 0
			for _, mark in ipairs(one.kit.marks) do
				if mark:IsShown() then n = n + 1 end
			end
			return n
		end
		local one = slider({ variant = "with-steps", min = 0, max = 100, step = 25 })
		eq(marks(one), 5)
		one:Set("step", 30)
		eq(marks(one), 5, "0, 30, 60, 90 and the greatest")
		one:Set("step", 1)
		eq(marks(one), 0)
		one:Set({ step = 25, variant = "free" })
		eq(marks(one), 0)
	end)

	it("has two buttons for a step less and more, which stop at the ends", function()
		local one = slider({ stepButtons = true, value = 1, step = 1, max = 2 })
		local heard = listening(one)
		truthy(one.kit.less:IsShown() and one.kit.more:IsShown())
		Mock.Click(one.kit.less)
		eq(one.kit.less:Get("disabled"), true)
		Mock.Click(one.kit.more)
		Mock.Click(one.kit.more)
		eq(one.kit.more:Get("disabled"), true)
		deepEq(heard.change, { 0, 1, 2 })
		deepEq(heard.commit, { 0, 1, 2 })
		truthy(one.kit.number:GetRight() <= one:GetRight() + 0.01)
		truthy(one.kit.area:GetLeft() >= one.kit.less:GetRight())
		truthy(one.kit.more:GetLeft() >= one.kit.area:GetRight())
		one:Set("disabled", true)
		eq(one.kit.less:Get("disabled"), true)
		one:Set("stepButtons", false)
		isNil(one.kit.less)
	end)

	it("keeps its width with a long suffix and a hidden one", function()
		local one = slider({ suffix = LONG, width = 100 })
		eq(one:GetWidth(), 100)
		truthy(one.kit.unit:GetRight() <= one:GetRight() + 0.01)
		one:Set("suffix", Mock.Secret("% of the gold"))
		eq(one:GetWidth(), 100)
		truthy(one.kit.unit:GetRight() <= one:GetRight() + 0.01)
		deepEq(Mock.errors, {})
	end)
end)

describe("a select", function()
	before_boot(function() load() end)

	local GRADES = { { id = "officer", text = "Officer" }, { id = "member", text = "Member" }, { id = "guest", text = "Guest" } }
	local function select_(options, parent)
		local out = { choices = GRADES }
		for key, value in pairs(options or {}) do out[key] = value end
		return put(W.Select(parent or UIParent, out))
	end
	local function panel()
		for _, child in ipairs({ UIParent:GetChildren() }) do
			if child.kit and child.kit.rows and child:IsShown() then return child end
		end
	end
	local function row(i) return panel().kit.rows:Of(i) end

	it("closes its menu at a press on its words of error, which are not its box", function()
		local one = select_({ error = "Choose one of them", width = 200 })
		one:ClearAllPoints()
		one:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 10, 10)   -- no room under it: the menu opens upwards
		Mock.Click(one)
		truthy(panel())
		local left, bottom = one:GetRect()
		local _, box = one.kit.box:GetRect()
		truthy(bottom < box, "the words are under the box")
		truthy(select(2, panel():GetRect()) > box, "the menu is over the box")
		Mock.MoveMouse(left + 5, bottom + 2)
		Mock.Fire("GLOBAL_MOUSE_DOWN", "LeftButton")
		falsy(panel())
		eq(one:Get("open"), false)
		one:Release()
	end)
	local function written(one) return one.kit.label:GetText() end
	local function edgeOf(one) return colour(one.kit.parts.edge.kit.sides[1]) end
	local function press(key)
		Mock.Key(key)
		Mock.NextFrame()
	end

	it("opens under itself, as wide as it is, and gives what the player takes, once", function()
		local heard = {}
		local one = select_({ placeholder = "Pick one", onChange = function(who, value) heard[#heard + 1] = value eq(who:Get("open"), false) end,
			onOpen = function() heard[#heard + 1] = "open" end, onClose = function() heard[#heard + 1] = "close" end })
		eq(one:GetWidth(), 200)
		eq(written(one), "Pick one")
		painted(Mock.Look(one.kit.label).textColor, "text-3")
		painted(edgeOf(one), "outline")
		Mock.Click(one)
		eq(one:Get("open"), true)
		eq(panel():GetWidth(), 200)
		near(panel():GetTop(), one:GetBottom() - 4, 0.01)
		painted(edgeOf(one), "control-active")
		near(Mock.Look(one.kit.arrow).rotation, math.pi, 1e-6)
		Mock.Click(row(2))
		isNil(panel())
		eq(written(one), "Member")
		painted(Mock.Look(one.kit.label).textColor, "text-1")
		painted(edgeOf(one), "text-2")   -- the pointer is still on it, for the mock
		deepEq(heard, { "open", "close", "member" })
		Mock.Click(one)
		truthy(row(2).kit.sign:IsShown())
		Mock.Click(row(2))
		deepEq(heard, { "open", "close", "member", "open", "close" }, "the same one is no change")
	end)

	it("is opened and closed by a Set too, which tells nobody", function()
		local function heard() fail("it was told") end
		local one = select_({ onOpen = heard, onClose = heard, onChange = heard })
		one:Set("open", true)
		notNil(panel())
		one:Set("value", "guest")
		eq(written(one), "Guest")
		truthy(row(3).kit.flags.selected)
		one:Set("open", false)
		isNil(panel())
		one:Set("open", true)
		one:Set("disabled", true)
		isNil(panel())
		eq(one:Get("open"), false)
		one:Set({ disabled = false, choices = {}, open = true })
		eq(one:Get("open"), false, "without choices it does not open")
	end)

	it("with more than one stays open, and writes how many", function()
		local heard = {}
		words.KIT_CHOSEN = "%d chosen"
		local one = select_({ variant = "more-than-one", value = { "guest" }, onChange = function(_, value) heard[#heard + 1] = value end })
		eq(written(one), "Guest")
		Mock.Click(one)
		truthy(row(3).kit.box.mark:IsShown())
		falsy(row(1).kit.box.mark:IsShown())
		falsy(row(3).kit.sign:IsShown() or row(3).kit.parts.ground:IsShown())
		Mock.Click(row(1))
		notNil(panel())
		eq(written(one), "2 chosen")
		truthy(row(1).kit.box.mark:IsShown())
		Mock.Click(row(3))
		Mock.Click(row(1))
		deepEq(heard, { { "officer", "guest" }, { "officer" }, {} })
		words.KIT_CHOSEN = nil
		one:Set("value", { "officer", "guest" })
		eq(written(one), "Officer, Guest", "no word of the kit")
		-- one chosen by the option `multiple` is the same
		local two = select_({ multiple = true, value = "guest" })
		eq(written(two), "Guest")
	end)

	it("writes a value that is not among the choices as it is, and keeps it", function()
		local heard
		local one = select_({ value = "bard" })
		eq(written(one), "bard")
		painted(Mock.Look(one.kit.label).textColor, "text-2")
		Mock.Click(one)
		notNil(panel())
		Mock.Click(one)
		one:Set({ multiple = true, value = { "bard", "guest" }, onChange = function(_, value) heard = value end })
		Mock.Click(one)
		Mock.Click(row(1))
		deepEq(heard, { "officer", "guest", "bard" })
	end)

	it("choices given again while it is open leave it open", function()
		local many = {}
		for i = 1, 30 do many[i] = { id = i, text = "Grade " .. i } end
		local one = select_({ choices = many, value = 25, visibleRows = 5 })
		Mock.Click(one)
		eq(panel():GetHeight(), 5 * 32 + 8)
		notNil(row(25), "it opens on the chosen one")
		local offset = panel().kit.pane:Offset()
		many[25] = { id = 25, text = "Another" }
		one:Set("choices", many)
		eq(panel().kit.pane:Offset(), offset)
		eq(written(one), "Another")
		eq(one:Get("open"), true)
	end)

	it("searches in its choices", function()
		local one = select_({ variant = "with-search", form = Kit.Keys.Form(UIParent) })
		one:Get("form"):Focus()
		press("ENTER")
		truthy(panel().kit.field.kit.edit:HasFocus())
		Mock.Type("gue")
		eq(#panel().kit.shown, 1)
		press("ENTER")
		eq(one:Get("value"), "guest")
		isNil(panel())
		truthy(one.kit.flags.focus, "the keyboard is on it again")
		-- with more than one the player goes on writing
		one:Set({ multiple = true, value = {} })
		press("ENTER")
		Mock.Type("mem")
		press("ENTER")
		notNil(panel())
		truthy(panel().kit.field.kit.edit:HasFocus())
		deepEq(one:Get("value"), { "member" })
		press("ESCAPE")
		isNil(panel())
	end)

	it("says what is wrong under it, where it is not pressed, and the menu is under the box", function()
		local one = select_({ error = "The grade is missing" })
		painted(edgeOf(one), "danger")
		truthy(one:GetHeight() > 40)
		eq(Mock.Look(one).hitInsets and Mock.Look(one).hitInsets[4] or one:GetHeight() - 32, one:GetHeight() - 32)
		Mock.Click(one)
		near(panel():GetTop(), one:GetTop() - 36, 0.01)
		painted(edgeOf(one), "danger")
		one:Set("error", false)
		eq(one:GetHeight(), 32)
		painted(edgeOf(one), "control-active")
	end)

	it("does not raise for words the game hides, and cuts long ones", function()
		local list = { { id = 1, text = Mock.Secret("Hidden") }, { id = 2, text = LONG } }
		local one = select_({ choices = list, value = 1, width = 120 })
		Mock.Click(one)
		one:Set({ multiple = true, value = { 1, 2 } })
		eq(written(one), "2")
		one:Set("value", { 2 })
		truthy(one.kit.label:GetRight() <= one.kit.arrow:GetLeft())
		truthy(panel():GetWidth() > 120, "the menu is as wide as its words")
		deepEq(Mock.errors, {})
	end)

	it("let go of while it is open, from its own onChange or onClose, ends well", function()
		for _, name in ipairs({ "onChange", "onClose" }) do
			local one = select_({ [name] = function(who) who:Release() end })
			Mock.Click(one)
			Mock.Click(row(1))
			isNil(panel())
			truthy(one.kit.released)
		end
		local one = select_({ multiple = true, onChange = function(who) who:Release() end })
		Mock.Click(one)
		Mock.Click(row(1))
		isNil(panel())
		one = select_({ onChange = function() fail("it is another one") end })
		Mock.Click(one)
		one:Release()
		isNil(panel())
		local again = select_()
		eq(again, one)
		eq(again:Get("open"), false)
		deepEq(Mock.errors, {})
	end)
end)
