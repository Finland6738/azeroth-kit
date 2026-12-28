-- Component: a list of rows, of which only those in sight are made (family Content). Lua 5.1. GPL-3.0. Written for the kit on UI/Rows.lua,
-- from the choice list of Azeroth Accord (UI/Widgets/Core.lua: the place and the choice kept when the list is given again, a drag of the
-- bar) and that of Azeroth Unspoken (UI/Widgets/Fields.lua: a row is one line, cut); same owner, GPL-3.0. The look is that of the approved
-- page of the looks.
--
--   Kit.Widgets.List(parent, { choices = { { id, text, icon, note, badge, disabled }, ... }, value = id, onChange = fn })
--   Kit.Widgets.List(parent, { rows = data, makeRow = fn, fillRow = fn, onRowClick = fn })
--
-- `rows` are the data of the addon, `choices` what can be chosen; with both, the rows. A row is drawn with the `text`, `note` (a second
-- line: then all rows are high for two), `badge` (at its end) and, in `with-icons`, `icon` of its data; a datum that is not a table is its
-- text. With `makeRow(list, row)`, called once for each row frame, and `fillRow(list, row, datum, index)`, the addon draws it: give the
-- same `makeRow` each time, or new frames are made. The kit keeps the scripts of the row; what the addon puts in it is its own.
--
-- A click on a row takes it: with `multiple`, each click adds or takes away. Rows of `choices` can always be taken; those of `rows` when
-- there is `onChange` or `multiple`. A choice is by the `id` of its datum, or its place without one: give ids, so that it stays with its
-- row when the data are given again. The place in the list stays too. `onRowClick(list, datum, button)` hears every press; the right
-- button does not take.
--
-- The keyboard: the list is one stop of Tab; up, down, Page Up, Page Down, Home and End move over the rows that can be taken, and Space or
-- Enter press the one it is on, as a click. It is as wide as `width` says or its anchors, else DEFAULT, and as high as its anchors, else
-- `visibleRows` rows (ROWS without it).
local _, ns = ...
local Kit = ns.Kit
local D, Behaviours, Client, Options, Registry = Kit.ThemeData, Kit.Behaviours, Kit.Client, Kit.Options, Kit.Registry
local Rows, Scroll, States, Theme, Widgets = Kit.Rows, Kit.Scroll, Kit.States, Kit.Theme, Kit.Widgets

local DEFAULT, ROWS, HIDDEN = 240, 6, 40
local GAP = D.space.sm
local RING = D.states.focus.ringGap + D.states.focus.ringWidth   -- the ring of a row is inside it
local TWO = 14   -- what a second line adds to a row of a size that says no height for two

local LOOK = { text = "text-1", look = { disabled = { fill = false } } }

local function isTable(item) return not Client.IsSecret(item) and type(item) == "table" end

local function idOf(item, index)
	if isTable(item) and item.id ~= nil and not Client.IsSecret(item.id) then return item.id end
	return index
end

local function free(self, index)
	local item = self.kit.data[index]
	return item ~= nil and not (isTable(item) and item.disabled)
end

local function selectable(self)
	local options = self.kit.options
	return options.rows == nil or options.onChange ~= nil or options.multiple
end

-- The value as a list of ids, whether it is one id or many.
local function ids(value)
	if type(value) == "table" then return value end
	if value == nil or Client.IsSecret(value) then return {} end
	return { value }
end

local function copy(list)
	local out = {}
	for i, one in ipairs(list) do out[i] = one end
	return out
end

-- --- a row ------------------------------------------------------------------------------------------------------------------

local function state(self, part, index)
	local kit = self.kit
	local flags = part.kit.flags
	flags.disabled = (not States.CanClick(self) or not free(self, index)) or nil
	flags.selected = kit.chosen[idOf(kit.data[index], index)] or nil
	flags.focus = (kit.flags.focus and index == kit.cursor) or nil
	States.Draw(part)
end

local function paintRow(part)
	local kit = part.kit
	local parts = kit.parts
	local shape = kit.flags.selected and "chosenRow" or "row"
	Theme.Shape(parts.ground, "fill", shape, parts.height)
	Theme.Shape(parts.layer, "fill", shape, parts.height)
	kit.line:SetShown((kit.index or 1) > 1)
	local text, by = States.Pick(part, "text")
	local faded = by == "disabled" and D.states.disabled.textOpacity or 1
	if kit.content then
		kit.content:SetAlpha(faded)
		return
	end
	Theme.Text(kit.label, text, faded)
	Theme.Text(kit.note, by and text or "text-3", faded)
	Theme.Text(kit.ending, text, faded)
	Theme.Tint(kit.icon, by and text or "text-2", faded)
end

local take

local function setCursor(self, index)
	local kit = self.kit
	kit.cursor, kit.cursorId = index, idOf(kit.data[index], index)
end

local function repaint(self)
	if self.kit.rows then self.kit.rows:Each(function(part, index) state(self, part, index) end) end
end

local function rowClick(self, index, button)
	local onRowClick = self.kit.options.onRowClick
	local item = self.kit.data[index]
	if button == "LeftButton" then take(self, index) end
	if onRowClick and not self.kit.released then onRowClick(self, item, button) end
end

local function clickRow(part, button)
	local self = part.kit.list
	local index = part.kit.index
	if not (States.CanClick(self) and free(self, index)) then return end
	setCursor(self, index)
	repaint(self)
	rowClick(self, index, button or "LeftButton")
end

local function makeRow(self, parent)
	local part = Behaviours.Part(parent, LOOK, paintRow, clickRow)
	local kit = part.kit
	kit.list = self
	part:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	States.Box(part, "row", Theme.Size("row", "md").height)
	-- the ring of the keyboard inside the row, where the area does not cut it
	local inner = part:CreateTexture(nil, "BACKGROUND")
	inner:SetPoint("TOPLEFT", RING, -RING)
	inner:SetPoint("BOTTOMRIGHT", -RING, RING)
	kit.parts.area = inner
	kit.line = part:CreateTexture(nil, "ARTWORK")
	kit.line:SetPoint("TOPLEFT")
	kit.line:SetPoint("TOPRIGHT")
	Theme.Line(kit.line)
	Theme.Fill(kit.line, "border-subtle")
	local maker = self.kit.options.makeRow
	if maker then
		kit.content = CreateFrame("Frame", nil, part)
		kit.content:SetAllPoints(part)
		Client.Call(maker, self, kit.content)
		return part
	end
	kit.icon = part:CreateTexture(nil, "ARTWORK")
	kit.label, kit.note, kit.ending = part:CreateFontString(nil, "ARTWORK"), part:CreateFontString(nil, "ARTWORK"),
		part:CreateFontString(nil, "ARTWORK")
	for _, one in ipairs({ kit.label, kit.note, kit.ending }) do
		one:SetWordWrap(false)
		one:SetMaxLines(1)
	end
	kit.label:SetJustifyH("LEFT")
	kit.note:SetJustifyH("LEFT")
	kit.ending:SetJustifyH("RIGHT")
	return part
end

-- A word in a row: its width, at most `most`.
local function said(fontString, words, most)
	fontString:SetWidth(0)
	Theme.SetText(fontString, words)
	local width = HIDDEN
	if not Client.IsSecret(words) then width = math.ceil(Client.Plain(fontString:GetStringWidth(), HIDDEN)) end
	width = math.min(width, math.max(most, 1))
	fontString:SetWidth(width)
	return width
end

-- What a datum says, drawn by the kit.
local function draw(self, part, item, index)
	local options, kit = self.kit.options, part.kit
	local measures = Theme.Size("row", options.size)
	local pad = measures.padding
	local width = part:GetWidth()
	local text, note, ending, icon = item, nil, nil, nil
	if isTable(item) then text, note, ending, icon = item.text, item.note, item.badge, item.icon end
	for _, one in ipairs({ kit.label, kit.ending }) do Theme.Font(one, one == kit.ending and "number" or measures.font, options.size) end
	Theme.Font(kit.note, "body-small", options.size)

	local x = pad
	local signed = self.kit.variant.id == "with-icons"
	kit.icon:SetShown(signed and icon ~= nil and Kit.IconData.places[icon] ~= nil)
	if signed then
		if kit.icon:IsShown() then
			Theme.Icon(kit.icon, icon, measures.icon, self.kit.chosen[idOf(item, index)] or nil)
			kit.icon:ClearAllPoints()
			kit.icon:SetPoint("LEFT", part, "LEFT", x, 0)
		end
		x = x + measures.icon + GAP
	end
	local right = pad
	kit.ending:SetShown(ending ~= nil)
	if ending ~= nil then
		right = right + said(kit.ending, ending, (width - x - pad) / 2) + GAP
		kit.ending:ClearAllPoints()
		kit.ending:SetPoint("RIGHT", part, "RIGHT", -pad, 0)
	else
		Theme.SetText(kit.ending, nil)
	end
	local room = math.max(width - x - right, 1)
	kit.label:SetWidth(room)
	Theme.SetText(kit.label, text)
	kit.label:ClearAllPoints()
	kit.note:SetShown(note ~= nil)
	if note ~= nil then
		kit.label:SetPoint("BOTTOMLEFT", part, "LEFT", x, 0)
		kit.note:SetWidth(room)
		Theme.SetText(kit.note, note)
		kit.note:ClearAllPoints()
		kit.note:SetPoint("TOPLEFT", part, "LEFT", x, 0)
	else
		kit.label:SetPoint("LEFT", part, "LEFT", x, 0)
		Theme.SetText(kit.note, nil)
	end
end

local function fillRow(self, part, index)
	part.kit.index = index
	local item = self.kit.data[index]
	part.kit.parts.height = self.kit.rows.height
	if part.kit.content then
		local fill = self.kit.options.fillRow
		if fill then Client.Call(fill, self, part.kit.content, item, index) end
	else
		draw(self, part, item, index)
	end
	state(self, part, index)
end

-- --- the list ---------------------------------------------------------------------------------------------------------------

-- The rows made for that `makeRow`: rows made by another are not used for it.
local function rowsOf(self)
	local kit = self.kit
	local key = kit.options.makeRow or false
	local rows = kit.sets[key]
	if not rows then
		rows = Rows.New(self, kit.pane, makeRow, fillRow)
		kit.sets[key] = rows
	end
	if kit.rows ~= rows then
		if kit.rows then kit.rows:Rest() end
		kit.rows = rows
	end
	return rows
end

take = function(self, index)
	local kit = self.kit
	local options = kit.options
	if not (selectable(self) and free(self, index)) then return end
	local id = idOf(kit.data[index], index)
	local value = id
	if options.multiple then
		local had
		value = {}
		for _, one in ipairs(ids(options.value)) do
			if one == id then had = true else value[#value + 1] = one end
		end
		if not had then value[#value + 1] = id end
	elseif kit.chosen[id] then
		return
	end
	self:Set("value", value)
	if options.onChange and not kit.released then options.onChange(self, options.multiple and copy(value) or value) end
end

-- Where the keyboard is: where it was, else on the first chosen one, else on the first that can be taken.
local function cursorNow(self)
	local kit = self.kit
	if kit.cursor and free(self, kit.cursor) then return kit.cursor end
	local index
	if next(kit.chosen) ~= nil then
		for i = 1, #kit.data do
			if kit.chosen[idOf(kit.data[i], i)] and free(self, i) then
				index = i
				break
			end
		end
	end
	index = index or Rows.Next(#kit.data, 0, 1, function(i) return free(self, i) end)
	if index then setCursor(self, index) end
	return index
end

-- The data as the addon gives them now, and the keyboard on the row it was on.
local function read(self)
	local kit = self.kit
	local options = kit.options
	local data, tall = {}, false
	if options.rows then
		for i, one in ipairs(options.rows) do data[i] = one end
	elseif options.choices then
		data = Options.Choices(options.choices, "List")
	end
	local found
	for i, one in ipairs(data) do
		if isTable(one) then
			tall = tall or one.note ~= nil
			if kit.cursorId ~= nil and not found and idOf(one, i) == kit.cursorId then found = i end
		end
	end
	kit.data, kit.tall = data, tall
	kit.cursor = found or kit.cursor and math.min(kit.cursor, #data)
	if kit.cursor and kit.cursor < 1 then kit.cursor = nil end
	if kit.cursor then setCursor(self, kit.cursor) end
end

local function waiting(self, on)
	local kit = self.kit
	if not on then
		if kit.spinner then kit.spinner:Release() end
		kit.spinner = nil
		return
	end
	kit.spinner = kit.spinner or Widgets.Spinner(self)
	kit.spinner:Set("size", kit.options.size)
	kit.spinner:ClearAllPoints()
	kit.spinner:SetPoint("CENTER", self, "CENTER")
end

local function layout(self)
	local kit = self.kit
	if kit.busy then return end
	kit.busy = true
	local options, pane = kit.options, kit.pane
	local measures = Theme.Size("row", options.size)
	local high = options.rowHeight or (kit.tall and (measures.twoLines or measures.height + TWO) or measures.height)
	local wide, tall = Registry.Room(self)
	kit.roomWidth, kit.roomHeight = wide, tall
	local width = options.width or wide or DEFAULT
	local height = tall or (options.visibleRows or ROWS) * high
	Registry.Resize(self, width, height)

	-- while it waits, what it showed is only hidden: its place stays
	local loading = kit.flags.loading
	pane.frame:SetShown(not loading)
	local count = #kit.data
	pane:Place(0, 0, width, height, count * high > height)
	rowsOf(self):Set(count, high)
	pane:Answer(not kit.flags.disabled and not loading)
	waiting(self, loading)

	local empty = kit.empty
	empty:SetShown(count == 0 and not loading and options.empty ~= nil)
	Theme.Font(empty, "body-small", options.size)
	empty:SetWidth(math.max(width - 2 * measures.padding, 1))
	Theme.SetText(empty, options.empty)
	empty:ClearAllPoints()
	empty:SetPoint("CENTER", self, "CENTER")

	Behaviours.Enable(self, States.CanClick(self) and count > 0)
	kit.busy = nil
end

local function paint(self)
	local kit = self.kit
	local focus = kit.flags.focus
	if focus and not kit.hadFocus then
		kit.hadFocus = true
		local index = cursorNow(self)
		if index then kit.rows:Show(index) end
	end
	kit.hadFocus = focus
	local faded = kit.flags.disabled and D.states.disabled.textOpacity or 1
	Theme.Text(kit.empty, kit.flags.disabled and "text-1" or "text-3", faded)
	repaint(self)
end

local function move(self, by, from)
	local kit = self.kit
	local index = Rows.Next(#kit.data, from or cursorNow(self) or 0, by, function(i) return free(self, i) end)
	if not index then return end
	setCursor(self, index)
	kit.rows:Show(index)
	repaint(self)
end

local function page(self) return math.max(math.floor(self.kit.pane.high / self.kit.rows.height) - 1, 1) end

local function press(self)
	local index = cursorNow(self)
	if index and free(self, index) and States.CanClick(self) then rowClick(self, index, "LeftButton") end
end

Registry.Add({
	name = "List", family = "Content", kind = "Button",
	variants = { { id = "plain" }, { id = "with-icons" } },
	sizes = { "sm", "md" },
	states = { "loading" },
	behaviours = { "disableable", "focusable" },
	options = {
		width = { kind = "number", least = 0 },
		value = { kind = "ids" },
		choices = { kind = "list" },
		multiple = { kind = "flag", usual = false },
		rows = { kind = "list" },
		rowHeight = { kind = "number", least = 1 },
		makeRow = { kind = "call" },
		fillRow = { kind = "call" },
		empty = { kind = "text" },
		visibleRows = { kind = "number", least = 1 },
		onChange = { kind = "call" },
		onRowClick = { kind = "call" },
	},
}, {}, {
	build = function(self)
		local kit = self.kit
		self:EnableMouse(false)   -- the rows are pressed, not the room around them
		kit.pane = Scroll.New(self, function(list) list.kit.rows:Place() end)
		kit.sets, kit.data, kit.chosen = {}, {}, {}
		kit.empty = self:CreateFontString(nil, "ARTWORK")
		kit.empty:SetJustifyH("CENTER")
		kit.empty:SetWordWrap(true)
	end,
	fill = function(self, options, changed)
		local kit = self.kit
		if changed.rows or changed.choices then read(self) end
		if changed.value then
			if type(options.value) == "table" then options.value = copy(options.value) end
			kit.chosen = {}
			for _, id in ipairs(ids(options.value)) do kit.chosen[id] = true end
		end
		layout(self)
	end,
	paint = paint,
	look = function(self)
		layout(self)
		paint(self)
	end,
	keys = {
		UP = function(self) move(self, -1) end,
		DOWN = function(self) move(self, 1) end,
		PAGEUP = function(self) move(self, -page(self)) end,
		PAGEDOWN = function(self) move(self, page(self)) end,
		HOME = function(self) move(self, 1, 0) end,
		END = function(self) move(self, -1, #self.kit.data + 1) end,
		SPACE = press,
		ENTER = press,
	},
	scripts = {
		OnSizeChanged = function(self)
			local width, height = Registry.Room(self)
			if width ~= self.kit.roomWidth or height ~= self.kit.roomHeight then
				layout(self)
				paint(self)
			end
		end,
	},
	clear = function(self)
		local kit = self.kit
		kit.busy = true
		if kit.rows then kit.rows:Rest() end
		kit.rows = nil
		kit.pane:Rest()
		waiting(self, false)
		kit.data, kit.chosen, kit.cursor, kit.cursorId, kit.hadFocus, kit.busy = {}, {}, nil, nil, nil, nil
		Theme.SetText(kit.empty, nil)
		Behaviours.Enable(self, true)
	end,
})
