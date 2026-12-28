-- Component: the parts of a page, one of them chosen (family Navigation). Lua 5.1. GPL-3.0. Written for the kit, from the tabs of Azeroth Accord
-- (UI/Widgets/Core.lua and Controls.lua: those that do not fit go in a menu at the end and the chosen one is always seen; the line under the
-- chosen one slides only from a place it had in the same layout, commit cc68d5b7); the lines of `wrap` are those of Azeroth Threatwarden; same
-- owner, GPL-3.0. The look is that of the approved page of the looks.
--
-- `text` shows the words, `icon` the icon and the words, or the icon alone of a choice without words; `second-level` is lower, for tabs inside a
-- page. `badge` of a choice is a number on it, `new` a dot. What does not fit the `width`, or the room the anchors give, goes in a menu that
-- opens from the last tab, whose words the addon gives (KIT_MORE; without them it has its arrow only); that tab has the dot when something in
-- its menu has a number or a dot. With `wrap` they go on another line instead.
--
-- It is one stop of Tab: the arrows, Home and End take the next one that can be chosen, also one that is in the menu, which then is seen.
-- The player's choice goes to onChange, never a Set.
local _, ns = ...
local Kit = ns.Kit
local D, Behaviours, Client, Motion, Options = Kit.ThemeData, Kit.Behaviours, Kit.Client, Kit.Motion, Kit.Options
local Popup, Registry, Settings, States, Theme = Kit.Popup, Kit.Registry, Kit.Settings, Kit.States, Kit.Theme
local Widgets = Kit.Widgets

local HIDDEN = 60   -- as wide as words the game hides
local LOOK = { text = "text-2", look = { disabled = { fill = false } } }

local function chosen(self)
	local value = self.kit.options.value
	if type(value) == "table" then return value[1] end
	return value
end

-- The number of the chosen one among the choices, if it is there.
local function at(self)
	local id = chosen(self)
	if id == nil then return end
	for i, choice in ipairs(self.kit.choices) do
		if choice.id == id then return i end
	end
end

local function take(self, choice)
	if not choice or choice.disabled or not States.CanClick(self) or choice.id == chosen(self) then return end
	local options = self.kit.options
	self.kit.slides = true
	self:Set("value", choice.id)
	self.kit.slides = nil
	if options.onChange then options.onChange(self, choice.id) end
end

-- The next one that can be chosen, `step` from `from`, going round.
local function move(self, step, from)
	local choices = self.kit.choices
	from = from or at(self) or step > 0 and 0 or #choices + 1
	for k = 1, #choices do
		local choice = choices[(from - 1 + step * k) % #choices + 1]
		if not choice.disabled then return take(self, choice) end
	end
end

-- --- one tab ----------------------------------------------------------------------------------------------------------------

local function paintTab(part)
	local kit = part.kit
	local faded = kit.flags.disabled and D.states.disabled.textOpacity or 1
	Theme.Tint(kit.dot, "danger", faded)
	if kit.badge then kit.badge:SetAlpha(faded) end
end

local function clickTab(part)
	local self = part:GetParent()
	take(self, self.kit.choices[part.kit.index])
end

local function make(self, onClick)
	local part = Behaviours.Part(self, LOOK, paintTab, onClick)
	local kit = part.kit
	States.Box(part, "row", Theme.Size("tab", "md").height)
	kit.label, kit.icon, kit.dot = part:CreateFontString(nil, "ARTWORK"), part:CreateTexture(nil, "ARTWORK"), part:CreateTexture(nil, "ARTWORK")
	kit.label:SetWordWrap(false)
	kit.label:SetMaxLines(1)
	kit.label:SetJustifyH("LEFT")
	kit.parts.texts, kit.parts.icons = { kit.label }, { kit.icon }
	Theme.Shape(kit.dot, "circle")
	return part
end

-- What a tab shows, and how wide it is: `its.fixed`, all but the words, and `its.said`, the words.
local function measure(self, part, words, icon, filled, badge, dot)
	local its, options = part.kit, self.kit.options
	local measures = Theme.Size("tab", options.size)
	local gap = Theme.Size("control", options.size).gap
	its.words, its.gap, its.pad = words, gap, measures.padding
	Theme.Font(its.label, measures.font, options.size)
	its.label:SetWidth(0)
	Theme.SetText(its.label, words)
	its.said = 0
	if words ~= nil then
		its.said = Client.IsSecret(words) and HIDDEN or math.ceil(Client.Plain(its.label:GetStringWidth(), HIDDEN))
	end
	its.fixed = 2 * measures.padding
	its.icon:SetShown(icon ~= nil)
	its.iconWide = icon and measures.icon or 0
	if icon then
		Theme.Icon(its.icon, icon, measures.icon, filled or nil)
		its.fixed = its.fixed + measures.icon + (words ~= nil and gap or 0)
	end
	if badge ~= nil and not its.badge then its.badge = Widgets.Badge(part, { variant = "number" }) end
	if its.badge then its.badge:SetShown(badge ~= nil) end
	its.ending = nil
	if badge ~= nil then
		local count = type(badge) == "number" and not Client.IsSecret(badge) and badge >= 0 and badge or nil
		its.badge:Set({ size = options.size })
		its.badge:Set("count", count)
		its.badge:Set("text", not count and badge or nil)
		its.ending = its.badge
	elseif dot then
		local side = Theme.Size("badge", options.size).dot
		its.dot:SetSize(side, side)
		its.ending = its.dot
	end
	its.dot:SetShown(its.ending == its.dot)
	if its.ending then its.fixed = its.fixed + gap + (Registry.Size(its.ending)) end
	return its.fixed + its.said
end

-- Puts a tab at its place, `width` wide: what it shows one after the other from the left; the words are cut when there is no room.
local function put(part, x, y, width, high)
	local its = part.kit
	part:SetSize(width, high)
	part:ClearAllPoints()
	part:SetPoint("TOPLEFT", x, -y)
	States.Height(part, high)
	local left = its.pad
	local function set(thing, wide)
		thing:ClearAllPoints()
		thing:SetPoint("LEFT", left, 0)
		left = left + wide + its.gap
	end
	if not its.arrow and its.iconWide > 0 then set(its.icon, its.iconWide) end
	its.label:SetShown(its.words ~= nil)
	if its.words ~= nil then
		local said = math.max(math.min(its.said, width - its.fixed), 1)
		if Client.IsSecret(its.words) or said < its.said then its.label:SetWidth(said) end
		set(its.label, said)
	end
	if its.arrow then set(its.icon, its.iconWide) end
	if its.ending then set(its.ending, (Registry.Size(its.ending))) end
	part:Show()
end

-- --- the tab of those that do not fit ---------------------------------------------------------------------------------------

local function turned(self, on)
	self.kit.opened = on or nil
	Motion.Rotate(self.kit.more.kit.icon, on and math.pi or 0)
end

local function menuOf(self)
	local kit = self.kit
	return { choices = kit.away, chosen = {}, size = kit.options.size, at = kit.more, by = kit.more, pick = take, turned = turned }
end

local function clickMore(part)
	local self = part:GetParent()
	if Popup.Of(self) then Popup.Shut(self, true) else Popup.Show(self, menuOf(self)) end
end

local function measureMore(self)
	local kit = self.kit
	if not kit.more then
		kit.more = make(self, clickMore)
		kit.more.kit.arrow = true
	end
	return measure(self, kit.more, Settings.Text("KIT_MORE"), "expand_more", false, nil, true)
end

-- Which ones are on the line when not all fit: the first ones, and the chosen one in any case. The widths are those of `wide`; `free` is the
-- room without the last tab.
local function fitting(self, wide, free)
	local must = at(self) or 1
	local used, on = math.min(wide[must], free), { [must] = true }
	for i = 1, #wide do
		if i ~= must then
			if used + wide[i] > free then break end
			used, on[i] = used + wide[i], true
		end
	end
	return on
end

-- --- the line ---------------------------------------------------------------------------------------------------------------

local function base(self, row)
	local line = self.kit.bases[row]
	if not line then
		line = self:CreateTexture(nil, "BACKGROUND")
		Theme.Line(line, D.line.edge)
		Theme.Fill(line, "border")
		self.kit.bases[row] = line
	end
	return line
end

-- The line under the chosen one. It slides when the player chose, and the one it was under is still where it was.
local function mark(self, spot)
	local kit = self.kit
	local bar, was = kit.bar, kit.spot
	kit.spot = spot
	bar:SetShown(spot ~= nil)
	if not spot then return Motion.Finish(bar) end
	bar:SetSize(spot.width, Theme.Size("tab", kit.options.size).indicator)
	local function place()
		bar:ClearAllPoints()
		bar:SetPoint("BOTTOMLEFT", kit.over, "TOPLEFT", spot.x, -spot.y)
	end
	local before = was and kit.places[was.id]
	if was and was.id == spot.id and was.x == spot.x and was.y == spot.y then return place() end
	if kit.slides and before and before.x == was.x and before.y == was.y and before.width == was.width then
		Motion.Slide(bar, spot.x - was.x, was.y - spot.y, place)
	else
		Motion.Finish(bar)
		place()
	end
end

local function layout(self)
	local kit = self.kit
	local options, choices = kit.options, kit.choices
	local measures = Theme.Size("tab", options.size)
	local high = kit.variant.id == "second-level" and measures.secondLevel or measures.height
	kit.room = (Registry.Room(self))
	local room = options.width or kit.room
	local now = at(self)

	local wide, total = {}, 0
	for i, choice in ipairs(choices) do
		kit.tabs[i] = kit.tabs[i] or make(self, clickTab)
		kit.tabs[i].kit.index = i
		local icon = (kit.variant.id == "icon" or choice.text == nil) and choice.icon or nil
		wide[i] = measure(self, kit.tabs[i], choice.text, icon, i == now, choice.badge, choice.new)
		total = total + wide[i]
	end

	local on, last = nil, 0
	kit.away = {}
	if room and total > room and not options.wrap and choices[2] then
		last = math.min(measureMore(self), room / 2)
		on = fitting(self, wide, room - last)
		local told = false
		for i, choice in ipairs(choices) do
			if not on[i] then
				kit.away[#kit.away + 1] = choice
				told = told or choice.new or choice.badge ~= nil
			end
		end
		measure(self, kit.more, kit.more.kit.words, "expand_more", false, nil, told)
	end

	kit.places = {}
	local x, y, row, widest, spot = 0, 0, 1, 0, nil
	for i, choice in ipairs(choices) do
		if on and not on[i] then
			Behaviours.Rest(kit.tabs[i])
		else
			local width = room and math.min(wide[i], math.max(room - last, 1)) or wide[i]
			if options.wrap and room and x > 0 and x + width > room then x, y, row = 0, y + high, row + 1 end
			put(kit.tabs[i], x, y, width, high)
			kit.places[choice.id] = { x = x, y = y + high, width = width }
			if i == now then spot = { id = choice.id, x = x, y = y + high, width = width } end
			x = x + width
			widest = math.max(widest, x)
		end
	end
	if kit.away[1] then
		put(kit.more, x, y, last, high)
		widest = math.max(widest, x + last)
	elseif kit.more then
		Behaviours.Rest(kit.more)
	end
	for i = #choices + 1, #kit.tabs do Behaviours.Rest(kit.tabs[i]) end

	local width = room or math.max(widest, 1)
	for r = 1, math.max(row, #kit.bases) do
		local line = base(self, r)
		line:SetShown(r <= row)
		line:ClearAllPoints()
		line:SetPoint("BOTTOMLEFT", self, "TOPLEFT", 0, -r * high)
		line:SetPoint("BOTTOMRIGHT", self, "TOPLEFT", width, -r * high)
	end
	kit.over:SetFrameLevel(self:GetFrameLevel() + 3)
	mark(self, spot)
	Registry.Resize(self, width, row * high)
	if Popup.Of(self) then
		if kit.away[1] and States.CanClick(self) then Popup.Show(self, menuOf(self)) else Popup.Shut(self) end
	end
end

local function paint(self)
	local kit = self.kit
	local can, now = States.CanClick(self), at(self)
	local first
	for i, choice in ipairs(kit.choices) do
		local flags = kit.tabs[i].kit.flags
		first = first or not choice.disabled and kit.tabs[i]:IsShown() and i or nil
		flags.disabled = not can or choice.disabled or nil
		flags.selected = i == now or nil
	end
	-- the ring is on the chosen one, or on the first when none is
	local ringed = kit.flags.focus and (now or first)
	for i in ipairs(kit.choices) do
		kit.tabs[i].kit.flags.focus = i == ringed or nil
		if kit.tabs[i]:IsShown() then States.Draw(kit.tabs[i]) end
	end
	if kit.more then
		kit.more.kit.flags.disabled = not can or nil
		if kit.more:IsShown() then States.Draw(kit.more) end
	end
	Theme.Tint(kit.bar, can and "control-active" or "text-1", can and 1 or D.states.disabled.textOpacity)
end

Registry.Add({
	name = "Tabs", family = "Navigation", kind = "Button",
	variants = { { id = "text" }, { id = "icon" }, { id = "second-level" } },
	sizes = { "sm", "md" },
	behaviours = { "disableable", "focusable" },
	options = {
		choices = { kind = "list", needed = true },
		value = { kind = "ids" },
		wrap = { kind = "flag", usual = false },
		width = { kind = "number", least = 0 },
		onChange = { kind = "call" },
	},
}, {}, {
	build = function(self)
		self:EnableMouse(false)   -- the tabs are pressed, not the room beside them
		local kit = self.kit
		kit.tabs, kit.bases, kit.choices, kit.away, kit.places = {}, {}, {}, {}, {}
		kit.over = CreateFrame("Frame", nil, self)
		kit.over:SetAllPoints()
		kit.bar = kit.over:CreateTexture(nil, "ARTWORK")
		Theme.Fill(kit.bar, "control-active")
	end,
	fill = function(self, options, changed)
		local kit = self.kit
		if changed.choices then
			options.choices = Options.Choices(options.choices, "Tabs")
			kit.choices = options.choices
		end
		local any = false
		for _, choice in ipairs(kit.choices) do any = any or not choice.disabled end
		Behaviours.Enable(self, any and States.CanClick(self))
		layout(self)
	end,
	paint = paint,
	look = function(self)
		layout(self)
		paint(self)
	end,
	keys = {
		LEFT = function(self) move(self, -1) end,
		UP = function(self) move(self, -1) end,
		RIGHT = function(self) move(self, 1) end,
		DOWN = function(self) move(self, 1) end,
		HOME = function(self) move(self, 1, 0) end,
		END = function(self) move(self, -1, #self.kit.choices + 1) end,
		SPACE = function(self)
			if not at(self) then move(self, 1, 0) end
		end,
	},
	scripts = {
		OnSizeChanged = function(self)
			if not self.kit.options.width and Registry.Room(self) ~= self.kit.room then
				layout(self)
				paint(self)
			end
		end,
	},
	clear = function(self)
		local kit = self.kit
		for _, part in ipairs(kit.tabs) do
			Behaviours.Rest(part)
			Theme.SetText(part.kit.label, nil)
		end
		if kit.more then
			Behaviours.Rest(kit.more)
			Motion.Rotate(kit.more.kit.icon, 0)
			Motion.Finish(kit.more.kit.icon)
		end
		Motion.Finish(kit.bar)
		kit.choices, kit.away, kit.places, kit.spot, kit.opened = {}, {}, {}, nil, nil
		Behaviours.Enable(self, true)
	end,
})
