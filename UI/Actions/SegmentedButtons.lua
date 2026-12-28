-- Component: a few choices side by side in one rounded line, one of them chosen or more (family Actions). Lua 5.1. GPL-3.0. Written for the
-- kit, from the segmented control of Azeroth Accord (UI/Widgets/Core.lua: the check on the chosen one); more rows where they do not fit is
-- what Azeroth Threatwarden has, and a choice that cannot be taken what Azeroth Unspoken has; same owner, GPL-3.0. The look is that of the
-- approved page of the looks.
--
-- `text` shows words, with a check before those of a chosen one; `icon` shows the icon of each choice, filled when chosen. Where the line does
-- not fit the room its anchors give, or `perRow` is reached, the next one begins a new line, unless `wrap` is false: then the words are cut.
-- With `multiple` the value is a list of ids. The group is one stop of Tab: the arrows move along the choices, and take the one they reach
-- when only one can be chosen; Space takes, or with `multiple` turns, the one they are on. Of a choice it draws `text` and `icon`; `note`,
-- `badge` and `new` are not drawn here. The player's choice goes to onChange, never a Set.
local _, ns = ...
local Kit = ns.Kit
local D, Behaviours, Client, Motion, Options = Kit.ThemeData, Kit.Behaviours, Kit.Client, Kit.Motion, Kit.Options
local Registry, States, Theme, Tip = Kit.Registry, Kit.States, Kit.Theme, Kit.Tip

local BETWEEN = D.space.md   -- between two lines of them
local HIDDEN = 60

local LOOK = { text = "text-2", look = { on = { fill = false, text = "surface-1" }, disabled = { fill = false } } }

local function isChosen(value, id)
	if Client.IsSecret(value) then return false end
	if type(value) ~= "table" then return value == id end
	for _, one in ipairs(value) do
		if one == id then return true end
	end
	return false
end

local function canChoose(group, choice) return States.CanClick(group) and not choice.disabled end

-- Where the keyboard is: where it moved to, else on the first chosen one, else on the first that can be chosen.
local function current(self)
	local kit = self.kit
	local moved = kit.at and kit.choices[kit.at]
	if moved and not moved.disabled and kit.options.multiple then return kit.at end
	local first
	for i, choice in ipairs(kit.choices) do
		if not choice.disabled then
			if isChosen(kit.options.value, choice.id) then return i end
			first = first or i
		end
	end
	return first
end

local function take(self, i)
	local options, choice = self.kit.options, self.kit.choices[i]
	if not (choice and canChoose(self, choice)) then return end
	self.kit.at = i
	local value
	if not options.multiple then
		if isChosen(options.value, choice.id) then return end
		value = choice.id
	else
		local was = isChosen(options.value, choice.id)
		value = {}
		for _, one in ipairs(self.kit.choices) do
			if one.id == choice.id then
				if not was then value[#value + 1] = one.id end
			elseif isChosen(options.value, one.id) then
				value[#value + 1] = one.id
			end
		end
	end
	self:Set("value", value)
	if options.onChange then options.onChange(self, value) end
end

local function move(self, step)
	local choices, at = self.kit.choices, current(self)
	if not at then return end
	for k = 1, #choices - 1 do
		local i = (at - 1 + step * k) % #choices + 1
		if not choices[i].disabled then
			if not self.kit.options.multiple then return take(self, i) end
			self.kit.at = i
			return States.Draw(self)
		end
	end
end

-- --- one choice -------------------------------------------------------------------------------------------------------------

-- The ground of a segment, or its layer: a middle, and the round end where the segment is the first or the last of its line.
local function pieces(part, layer)
	local out = {}
	for i = 1, 3 do out[i] = part:CreateTexture(nil, layer) end
	Theme.Fill(out[2], "text-1")
	Theme.Shape(out[1], "circle")
	Theme.Shape(out[3], "circle")
	out[1]:SetTexCoord(0, .5, 0, 1)
	out[3]:SetTexCoord(.5, 1, 0, 1)
	return out
end

local function spread(three, first, last, high)
	local half = high / 2
	local left, middle, right = unpack(three)
	left:ClearAllPoints()
	left:SetPoint("TOPLEFT")
	left:SetSize(half, high)
	right:ClearAllPoints()
	right:SetPoint("TOPRIGHT")
	right:SetSize(half, high)
	middle:ClearAllPoints()
	middle:SetPoint("TOPLEFT", first and half or 0, 0)
	middle:SetPoint("BOTTOMRIGHT", last and -half or 0, 0)
end

local function inLine(part, i) return i == 2 or i == 1 and part.kit.first or i == 3 and part.kit.last or false end

local function paintSegment(part)
	local kit = part.kit
	local token, opacity = "control-active", 1
	if not States.CanClick(part) then token, opacity = "text-1", D.states.disabled.fillOpacity end
	for i, texture in ipairs(kit.fill) do
		local shown = kit.flags.on and inLine(part, i) or false
		texture:SetShown(shown)
		if shown then Theme.Tint(texture, token, opacity) end
	end
	local layer = States.Pick(part, "layer") or 0
	for i, texture in ipairs(kit.layer) do
		texture:SetShown(inLine(part, i))
		if layer ~= kit.opacity then Motion.Fade(texture, layer, "fast") end
	end
	kit.opacity = layer
	Theme.Tint(kit.divider, "outline")
end

local function clickSegment(part) take(part:GetParent(), part.kit.index) end

local function make(self, i)
	local part = Behaviours.Part(self, LOOK, paintSegment, clickSegment)
	Tip.Part(self, part)
	local kit = part.kit
	kit.index = i
	kit.fill, kit.layer, kit.opacity = pieces(part, "BACKGROUND"), pieces(part, "BORDER"), 0
	for _, texture in ipairs(kit.layer) do
		Theme.Ink(texture, "text-1")
		texture:SetAlpha(0)
	end
	-- the ring of the keyboard: rounded, around this segment
	kit.parts.shape, kit.parts.height = "segment", Theme.Size("control", "md").height
	kit.divider = part:CreateTexture(nil, "ARTWORK")
	Theme.Fill(kit.divider, "outline")
	kit.label, kit.icon = part:CreateFontString(nil, "ARTWORK"), part:CreateTexture(nil, "ARTWORK")
	kit.label:SetWordWrap(false)
	kit.label:SetMaxLines(1)
	kit.parts.texts, kit.parts.icons = { kit.label }, { kit.icon }
	return part
end

-- The line around one row of segments: a frame over them.
local function outline(self, row)
	local frame = self.kit.lineFrames[row]
	if not frame then
		frame = CreateFrame("Frame", nil, self)
		frame.edge = Theme.Edge(frame, "segment", "outline", D.line.edge, Theme.Size("control", "md").height)
		self.kit.lineFrames[row] = frame
	end
	frame:SetFrameLevel(self:GetFrameLevel() + 3)
	return frame
end

-- --- the group --------------------------------------------------------------------------------------------------------------

-- How the choices go in lines: the numbers of those of each. A line has room for the check of what may be chosen in it, so that it does not
-- break in another place at each choice.
local function lines(self, room, sign)
	local options, parts = self.kit.options, self.kit.segments
	local out, line, used = {}, {}, 0
	for i = 1, #self.kit.choices do
		local plain = parts[i].kit.plain
		local check = parts[i].kit.words and sign or 0
		local width = plain + (options.multiple and check or 0)
		local spare = not options.multiple and check or 0
		if line[1] and (options.perRow and #line >= options.perRow
			or options.wrap and room and used + width + spare > room) then
			out[#out + 1], line, used = line, {}, 0
		end
		line[#line + 1], used = i, used + width
	end
	if line[1] then out[#out + 1] = line end
	return out
end

local function layout(self)
	local kit = self.kit
	local options, choices = kit.options, kit.choices
	local measures = Theme.Size("control", options.size)
	local high, pad, gap, points = measures.height, measures.paddingIcon, measures.gap, measures.icon
	local room = (Registry.Room(self))
	kit.room = room
	local sign = points + gap

	for i, choice in ipairs(choices) do
		local part = kit.segments[i]
		if not part then
			part = make(self, i)
			kit.segments[i] = part
		end
		local its = part.kit
		its.words = not (kit.variant.id == "icon" and choice.icon)
		local said = 0
		Theme.Font(its.label, measures.font, options.size)
		Theme.SetText(its.label, "")
		its.label:SetWidth(0)
		if its.words then
			said = HIDDEN
			if not Client.IsSecret(choice.text) then
				Theme.SetText(its.label, choice.text)
				said = math.ceil(Client.Plain(its.label:GetStringWidth(), HIDDEN))
			end
		end
		its.said = said
		its.plain = 2 * pad + (its.words and said or points)
	end

	local rows = lines(self, room, sign)
	local widest, y = 1, 0
	for r, line in ipairs(rows) do
		local total = 0
		for _, i in ipairs(line) do
			local its = kit.segments[i].kit
			its.checked = its.words and isChosen(options.value, choices[i].id) or false
			its.wide = its.plain + (its.checked and sign or 0)
			total = total + its.wide
		end
		local shrink = room and total > room and room / total or 1
		local x = 0
		for k, i in ipairs(line) do
			local part, choice = kit.segments[i], choices[i]
			local its = part.kit
			local width = math.floor(its.wide * shrink)
			its.first, its.last = k == 1, k == #line
			part:SetSize(width, high)
			part:ClearAllPoints()
			part:SetPoint("TOPLEFT", x, -y)
			spread(its.fill, its.first, its.last, high)
			spread(its.layer, its.first, its.last, high)
			States.Height(part, high)
			its.divider:SetShown(not its.first)
			if not its.first then
				Theme.Line(its.divider, D.line.edge, true)
				its.divider:ClearAllPoints()
				its.divider:SetPoint("TOPLEFT")
				its.divider:SetPoint("BOTTOMLEFT")
			end

			local before = its.checked and sign or 0
			local said = its.words and math.max(math.min(its.said, width - 2 * pad - before), 1) or 0
			local content = before + (its.words and said or points)
			local left = math.max((width - content) / 2, 0)
			local icon = its.checked and "check" or not its.words and choice.icon or nil
			its.icon:SetShown(icon ~= nil)
			if icon then
				local filled = not its.words and isChosen(options.value, choice.id) or nil
				Theme.Icon(its.icon, icon, points, filled)
				its.icon:ClearAllPoints()
				its.icon:SetPoint("LEFT", left, 0)
			end
			its.label:SetShown(its.words)
			if its.words then
				if Client.IsSecret(choice.text) or said < its.said then its.label:SetWidth(said) end
				Theme.SetText(its.label, choice.text)
				its.label:ClearAllPoints()
				its.label:SetPoint("LEFT", left + before, 0)
			end
			part:Show()
			x = x + width
		end
		local around = outline(self, r)
		around:SetSize(math.max(x, 1), high)
		around:ClearAllPoints()
		around:SetPoint("TOPLEFT", 0, -y)
		around.edge:SetRound(high)
		around.line = line
		around:Show()
		widest = math.max(widest, x)
		y = y + high + BETWEEN
	end
	for i = #choices + 1, #kit.segments do Behaviours.Rest(kit.segments[i]) end
	for r = #rows + 1, #kit.lineFrames do kit.lineFrames[r]:Hide() end
	kit.lines = #rows
	Registry.Resize(self, room or widest, math.max(y - BETWEEN, high))
end

local function paint(self)
	local kit = self.kit
	local at = current(self)
	for i, choice in ipairs(kit.choices) do
		local part = kit.segments[i]
		local flags = part.kit.flags
		flags.disabled = not canChoose(self, choice) or nil
		flags.on = isChosen(kit.options.value, choice.id) or nil
		flags.focus = kit.flags.focus and i == at or nil
		States.Draw(part)
	end
	-- a line with something that cannot be chosen is weaker
	for r = 1, kit.lines do
		local frame, weak = kit.lineFrames[r], false
		for _, i in ipairs(frame.line) do weak = weak or not canChoose(self, kit.choices[i]) end
		Theme.Tint(frame.edge, weak and "border" or "outline")
	end
end

Registry.Add({
	name = "SegmentedButtons", family = "Actions", kind = "Button",
	variants = { { id = "text" }, { id = "icon" } },
	sizes = { "sm", "md" },
	behaviours = { "disableable", "focusable", "tooltip" },
	options = {
		choices = { kind = "list", needed = true },
		value = { kind = "ids" },
		multiple = { kind = "flag", usual = false },
		perRow = { kind = "number", least = 1 },
		wrap = { kind = "flag", usual = true },
		onChange = { kind = "call" },
	},
}, {}, {
	build = function(self)
		self:EnableMouse(false)   -- the choices are pressed, not the room beside them
		local kit = self.kit
		kit.segments, kit.lineFrames, kit.choices, kit.lines = {}, {}, {}, 0
	end,
	fill = function(self, options, changed)
		local kit = self.kit
		if changed.choices then
			options.choices = Options.Choices(options.choices, "SegmentedButtons")
			kit.choices, kit.at = options.choices, nil
		end
		if changed.value and type(options.value) == "table" then
			local copy = {}
			for i, id in ipairs(options.value) do copy[i] = id end
			options.value = copy
		end
		local any = false
		for _, choice in ipairs(kit.choices) do any = any or not choice.disabled end
		Behaviours.Enable(self, any and States.CanClick(self))
		layout(self)
	end,
	paint = paint,
	look = layout,
	keys = {
		LEFT = function(self) move(self, -1) end,
		UP = function(self) move(self, -1) end,
		RIGHT = function(self) move(self, 1) end,
		DOWN = function(self) move(self, 1) end,
		SPACE = function(self)
			local at = current(self)
			if at then take(self, at) end
		end,
	},
	scripts = {
		OnSizeChanged = function(self)
			if Registry.Room(self) ~= self.kit.room then
				layout(self)
				paint(self)
			end
		end,
	},
	clear = function(self)
		local kit = self.kit
		for _, part in ipairs(kit.segments) do
			Behaviours.Rest(part)
			Theme.SetText(part.kit.label, nil)
		end
		for _, frame in ipairs(kit.lineFrames) do frame:Hide() end
		kit.choices, kit.lines, kit.at = {}, 0, nil
		Behaviours.Enable(self, true)
	end,
})
