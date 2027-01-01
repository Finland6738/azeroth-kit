-- Component: a number chosen along a line, with the number beside it (family Choices). Lua 5.1. GPL-3.0. Written for the kit, from the slider of
-- Azeroth Unspoken (UI/Widgets/Controls.lua: drawn by itself, a press that follows the pointer, a drag that ends when it is hidden, the
-- buttons for less and more); same owner, GPL-3.0. The look is that of the approved page of the looks.
--
-- The player changes it with a press or a drag on the line, the wheel, the arrows, Home and End, and the two buttons of `stepButtons`. The
-- values he reaches are `min`, then one every `step`, and `max`. onChange hears every new one, never a Set; onCommit hears the last one when
-- he lets go, and after each key, notch of the wheel or button. A drag ends when the button is let go anywhere, and when the slider is
-- hidden or disabled; a slider that is released tells nothing. A value of the addon outside the limits is shown at the limit, and stays.
-- It is as wide as `width` says or its anchors, else DEFAULT.
local _, ns = ...
-- This list may be in a folder of its own, with its own ns: it takes only the core of its version (ADR 0001, point 16).
if not (ns.Kit and ns.Kit.version == "1.0.0") then
	local found = not ns.Kit and "no core" or "the core of " .. tostring(ns.Kit.version or "an older kit")
	local function refuse() error("AzerothKit: this family is of 1.0.0 and this folder has " .. found
		.. " in ns.Kit. Set ns.Kit to the Kit of the core before its lists, with every external of the kit at one tag (ADR 0001, point 16)", 0) end
	ns.Kit = setmetatable({}, { __index = refuse, __newindex = refuse })
end
ns.Kit.Family("Choices/Range", ns)
local Kit = ns.Kit
local D, Behaviours, Client, Drag, Registry = Kit.ThemeData, Kit.Behaviours, Kit.Client, Kit.Drag, Kit.Registry
local States, Theme, Tip, Widgets = Kit.States, Kit.Theme, Kit.Tip, Kit.Widgets

local DEFAULT, HIDDEN = 200, 40
local MARKS = 50                 -- more marks than this would be one thick line
local GAP = D.space.sm
local HALO = D.space.xs * 3      -- how much wider than the handle the halo under the pointer is

local function range(options)
	return options.min, math.max(options.max, options.min)
end

local function decimals(number)
	local said = (string.format("%.6f", number):gsub("0+$", ""))
	local after = said:match("%.(%d+)$")
	return after and #after or 0
end

local function rounded(options, number)
	local places = math.max(decimals(options.step), decimals(options.min), decimals(options.max))
	return tonumber(string.format("%." .. places .. "f", number))
end

-- The value that is drawn: that of the addon, within the limits; the least without one.
local function shown(self)
	local options = self.kit.options
	local least, most = range(options)
	return math.min(math.max(options.value or least, least), most)
end

-- The value of the grid nearest to `number`, or `max` when that is nearer.
local function snap(options, number)
	local least, most = range(options)
	local step = options.step
	local at = least + math.floor((number - least) / step + .5) * step
	if at > most or math.abs(number - most) < math.abs(number - at) then at = most end
	return rounded(options, math.max(at, least))
end

-- The next one of the grid over the drawn value (`way` 1) or under it (-1).
local function beside(self, way)
	local options = self.kit.options
	local least, most = range(options)
	local along = (shown(self) - least) / options.step
	local k = way > 0 and math.floor(along + 1e-6) + 1 or math.ceil(along - 1e-6) - 1
	return rounded(options, math.min(math.max(least + k * options.step, least), most))
end

-- The number as it is written.
local function words(self, number)
	local options = self.kit.options
	if options.format then
		local said
		Client.Call(function() said = options.format(number) end)
		if said ~= nil then return said end
	end
	return string.format("%." .. math.max(decimals(options.step), decimals(options.min)) .. "f", number)
end

-- --- the player ---------------------------------------------------------------------------------------------------------------

local function tell(self, name)
	local fn = self.kit.options[name]
	if fn and not self.kit.released then fn(self, self.kit.options.value) end
end

-- A new value the player chose. `ended` when nothing more comes of this choice (a key). Gives whether it was another one.
local function change(self, number, ended)
	if self.kit.released or not States.CanClick(self) or number == shown(self) then return false end
	self:Set("value", number)
	tell(self, "onChange")
	if ended then tell(self, "onCommit") end
	return true
end

-- The value under the pointer, from where the line begins to where it ends.
local function follow(self)
	local kit = self.kit
	local left = Client.Plain(kit.area:GetLeft())
	if not (left and kit.length and kit.length > 0) then return end
	local measures = Theme.Size("range", kit.options.size)
	local along = (Client.CursorX(kit.area) - left - measures.handle / 2) / kit.length
	local least, most = range(kit.options)
	local number = snap(kit.options, least + math.min(math.max(along, 0), 1) * (most - least))
	if number == kit.told then return end
	kit.told = number
	if number == shown(self) then return end
	kit.moved = true   -- before the addon hears: what it does there may end the drag
	change(self, number)
end

-- The drag ends: the last value is told, once, when it was another one.
local function ended(area)
	local self = area:GetParent()
	local kit = self.kit
	kit.flags.pressed, kit.flags.dragged = nil, nil
	local moved = kit.moved
	kit.moved, kit.told = nil, nil
	if kit.released then return end
	States.Draw(self)
	if moved then tell(self, "onCommit") end
end

local function finish(self) Drag.Stop(self.kit.area) end

local function ticking(area)
	local self = area:GetParent()
	local before = self.kit.told
	follow(self)
	if Drag.Going(area) and self.kit.told ~= before then States.Put(self, "dragged", true) end
end

local function press(area, button)
	local self = area:GetParent()
	if button ~= "LeftButton" or not States.CanClick(self) then return end
	self.kit.moved, self.kit.told = nil, nil
	States.Put(self, "pressed", true)
	Drag.Start(area, ticking, ended)
	follow(self)
end

local function enter(area) States.Put(area:GetParent(), "hover", true) end
local function leave(area) States.Put(area:GetParent(), "hover", false) end
local function release(area) finish(area:GetParent()) end

local function hidden(area)
	local self = area:GetParent()
	self.kit.flags.hover = nil
	finish(self)
	if not self.kit.released then States.Draw(self) end
end

local function less(button) change(button:GetParent(), beside(button:GetParent(), -1), true) end
local function more(button) change(button:GetParent(), beside(button:GetParent(), 1), true) end

-- --- drawn --------------------------------------------------------------------------------------------------------------------

-- The handle, what is filled and the marks, where the value and the limits say.
local function place(self)
	local kit = self.kit
	local options = kit.options
	local measures = Theme.Size("range", options.size)
	local half, length = measures.handle / 2, kit.length or 1
	local least, most = range(options)
	local share = most > least and (shown(self) - least) / (most - least) or 0

	kit.fill:SetShown(share > 0)
	kit.fill:SetSize(math.max(share * length, 0.01), measures.filled)
	kit.handle:ClearAllPoints()
	kit.handle:SetPoint("CENTER", kit.area, "LEFT", half + share * length, 0)

	local steps = kit.variant.id == "with-steps" and (most - least) / options.step or 0
	local whole = math.ceil(steps - 1e-6)
	local count = steps > 0 and whole <= MARKS and whole + 1 or 0
	for i = 1, count do
		local mark = kit.marks[i]
		if not mark then
			mark = kit.area:CreateTexture(nil, "ARTWORK")
			Theme.Fill(mark, "outline")
			kit.marks[i] = mark
		end
		local at = math.min((i - 1) * options.step / (most - least), 1)
		mark:SetSize(D.line.chosen, D.space.sm)
		mark:ClearAllPoints()
		mark:SetPoint("CENTER", kit.area, "LEFT", half + at * length, 0)
		mark:Show()
	end
	for i = count + 1, #kit.marks do kit.marks[i]:Hide() end
end

-- How wide a text is; HIDDEN when the game hides it.
local function wide(fontString, text)
	fontString:SetWidth(0)
	if Client.IsSecret(text) then return HIDDEN end
	Theme.SetText(fontString, text)
	return math.ceil(Client.Plain(fontString:GetStringWidth(), HIDDEN))
end

local function buttons(self)
	local kit = self.kit
	local options = kit.options
	if not options.stepButtons then
		if kit.less then
			kit.less:Release()
			kit.more:Release()
			kit.less, kit.more = nil, nil
		end
		return 0
	end
	if not kit.less then
		kit.less = Widgets.IconButton(self, { icon = "remove", onClick = less })
		kit.more = Widgets.IconButton(self, { icon = "add", onClick = more })
	end
	local least, most = range(options)
	local can, value = States.CanClick(self), shown(self)
	kit.less:Set({ size = options.size, disabled = not can or value <= least })
	kit.more:Set({ size = options.size, disabled = not can or value >= most })
	return Theme.Size("iconButton", options.size).height
end

local function layout(self)
	local kit = self.kit
	local options = kit.options
	local measures = Theme.Size("range", options.size)
	local room = (Registry.Room(self))
	kit.room = room
	local width = options.width or room or DEFAULT
	local side = buttons(self)
	local around = side > 0 and side + GAP or 0

	-- as wide as the widest number it can show, so that the line does not move while it is dragged
	local least, most = range(options)
	local number = math.max(wide(kit.number, words(self, least)), wide(kit.number, words(self, most)),
		wide(kit.number, words(self, shown(self))))
	local unit = options.suffix ~= nil and wide(kit.unit, options.suffix) or 0
	local shortest = measures.handle * 2
	local free = width - 2 * around - GAP
	local said = math.min(number + unit, math.max(free - shortest, 0))
	local track = math.max(free - said, shortest)

	kit.area:SetSize(track, measures.height)
	kit.area:ClearAllPoints()
	kit.area:SetPoint("TOPLEFT", around, 0)
	kit.length = track - measures.handle
	kit.rail:SetSize(kit.length, measures.track)
	kit.rail:ClearAllPoints()
	kit.rail:SetPoint("LEFT", measures.handle / 2, 0)
	kit.fill:ClearAllPoints()
	kit.fill:SetPoint("LEFT", measures.handle / 2, 0)
	kit.handle:SetSize(measures.handle, measures.handle)
	kit.halo:SetSize(measures.handle + HALO, measures.handle + HALO)
	kit.halo:ClearAllPoints()
	kit.halo:SetPoint("CENTER", kit.handle, "CENTER")

	if kit.less then
		kit.less:ClearAllPoints()
		kit.less:SetPoint("LEFT", self, "LEFT", 0, 0)
		kit.more:ClearAllPoints()
		kit.more:SetPoint("LEFT", self, "LEFT", around + track + GAP, 0)
	end
	local x = 2 * around + track + GAP
	local first = math.max(math.min(number, said), 1)
	kit.number:SetWidth(first)
	Theme.SetText(kit.number, words(self, shown(self)))
	kit.number:ClearAllPoints()
	kit.number:SetPoint("LEFT", self, "LEFT", x, 0)
	kit.unit:SetShown(options.suffix ~= nil and said > first)
	if options.suffix ~= nil then
		if Client.IsSecret(options.suffix) or said - first < unit then kit.unit:SetWidth(math.max(said - first, 1)) end
		Theme.SetText(kit.unit, options.suffix)
		kit.unit:ClearAllPoints()
		kit.unit:SetPoint("LEFT", self, "LEFT", x + first, 0)
	end

	kit.parts.height = measures.handle
	if kit.parts.ring then kit.parts.ring:SetRound(measures.handle + 2 * kit.parts.out) end
	Registry.Resize(self, width, measures.height)
	place(self)
end

local function paint(self)
	local kit = self.kit
	local flags = kit.flags
	local off = not States.CanClick(self)
	local weak, strong = D.states.disabled.fillOpacity, D.states.disabled.textOpacity
	local line, lineAt = off and "text-1" or "outline", off and weak or 1
	local full, fullAt = off and "text-1" or "control-active", off and strong or 1
	Theme.Tint(kit.rail, line, lineAt)
	for _, mark in ipairs(kit.marks) do Theme.Tint(mark, line, lineAt) end
	Theme.Tint(kit.fill, full, fullAt)
	Theme.Tint(kit.handle, full, fullAt)
	kit.halo:SetShown(not off and (flags.hover or flags.pressed or flags.dragged) and true or false)
	Theme.Tint(kit.halo, "control-active", D.veils.handle)
end

Registry.Add({
	name = "Range", family = "Choices", kind = "Button",
	variants = { { id = "free", text = "text-1" }, { id = "with-steps", text = "text-1" } },
	sizes = { "sm", "md" },
	states = { "hover", "pressed", "dragged" },
	behaviours = { "disableable", "focusable", "tooltip" },
	options = {
		width = { kind = "number", least = 0 },
		min = { kind = "number", usual = 0 },
		max = { kind = "number", usual = 100 },
		step = { kind = "number", least = 0.001, usual = 1 },
		value = { kind = "number" },
		suffix = { kind = "text" },
		format = { kind = "call" },
		stepButtons = { kind = "flag", usual = false },
		onChange = { kind = "call" },
		onCommit = { kind = "call" },
	},
}, {}, {
	build = function(self)
		local kit = self.kit
		kit.area = CreateFrame("Button", nil, self)
		kit.rail = kit.area:CreateTexture(nil, "BACKGROUND")
		kit.fill = kit.area:CreateTexture(nil, "BORDER")
		kit.halo = kit.area:CreateTexture(nil, "ARTWORK")
		kit.handle = kit.area:CreateTexture(nil, "OVERLAY")
		Theme.Fill(kit.rail, "outline")
		Theme.Fill(kit.fill, "control-active")
		Theme.Shape(kit.halo, "circle")
		Theme.Shape(kit.handle, "circle")
		kit.marks = {}
		kit.number, kit.unit = self:CreateFontString(nil, "ARTWORK"), self:CreateFontString(nil, "ARTWORK")
		kit.number:SetJustifyH("RIGHT")
		kit.unit:SetJustifyH("LEFT")
		for _, one in ipairs({ kit.number, kit.unit }) do
			one:SetWordWrap(false)
			one:SetMaxLines(1)
		end
		kit.parts.texts = { kit.number, kit.unit }
		-- the ring of the keyboard goes around the handle
		kit.parts.shape, kit.parts.area = "switch", kit.handle
		kit.parts.height = Theme.Size("range", "md").handle

		kit.area:SetScript("OnEnter", enter)
		kit.area:SetScript("OnLeave", leave)
		kit.area:SetScript("OnMouseDown", press)
		kit.area:SetScript("OnMouseUp", release)
		kit.area:SetScript("OnHide", hidden)
		Tip.Part(self, kit.area)
	end,
	fill = function(self, options, changed)
		local kit = self.kit
		if changed.size or changed.variant then
			Theme.Font(kit.number, "number", options.size)
			Theme.Font(kit.unit, "number", options.size)
		end
		local can = States.CanClick(self)
		Behaviours.Enable(self, can)
		self:EnableMouseWheel(can)
		layout(self)
		if not can then finish(self) end
	end,
	paint = paint,
	look = layout,
	keys = {
		LEFT = function(self) change(self, beside(self, -1), true) end,
		DOWN = function(self) change(self, beside(self, -1), true) end,
		RIGHT = function(self) change(self, beside(self, 1), true) end,
		UP = function(self) change(self, beside(self, 1), true) end,
		HOME = function(self) change(self, (range(self.kit.options)), true) end,
		END = function(self) change(self, select(2, range(self.kit.options)), true) end,
	},
	scripts = {
		OnMouseWheel = function(self, way) change(self, beside(self, way > 0 and 1 or -1), true) end,
		OnSizeChanged = function(self)
			if not self.kit.options.width and Registry.Room(self) ~= self.kit.room then
				layout(self)
				paint(self)
			end
		end,
	},
	clear = function(self)
		local kit = self.kit
		finish(self)
		if kit.less then
			kit.less:Release()
			kit.more:Release()
			kit.less, kit.more = nil, nil
		end
		Theme.SetText(kit.number, nil)
		Theme.SetText(kit.unit, nil)
		Behaviours.Enable(self, true)
	end,
})
