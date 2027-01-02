-- Component: a table of the data of the addon, sorted, searched and chosen by the player, of which only the rows in sight are made (family
-- Data). Lua 5.1. GPL-3.0. Written for the kit on UI/Rows.lua, from the data table of Azeroth Accord (UI/Widgets/DataTable.lua: how it
-- sorts, what has no value last, the fixed columns that give way, the menu of a row) and that of Azeroth Unspoken (UI/Widgets/DataTable.lua:
-- the place kept when the data are given again); same owner, GPL-3.0. The look is that of the approved page of the looks.
--
-- Over 500 lines: the header, the rows, the sort, the search, the tree and the menu are one thing that one object keeps in step.
--
--   Kit.Widgets.Table(parent, { columns = { { id, title, width, align, sortable, value, text, minWidth }, ... }, rows = data,
--                              id = "members", sort = { column = id, descending = false }, onChange = fn })
--
-- A column shows `text(datum)`, else datum[id]: a text, a number, or a value the game hides. It sorts by `value(datum)`, else by what it
-- shows: numbers, and texts that are numbers, before the other texts; texts as the game orders them, whatever their case; true over false.
-- What has no value (nothing, "", not a number, hidden) is last both ways, and what is equal keeps the order the addon gives. `sortable =
-- false` takes the click of its header away. Without `width` it has its share of what is left, never under `minWidth`; when all is too
-- wide, the fixed columns give way, and what still does not fit is cut at the right. `align` (of the column, else of the table) is start,
-- center or end; the numbers of an `end` column are written in the font of numbers. Columns are shown or hidden by the ones given.
--
-- A click on a header sorts by it, another one turns the order; `onSort(table, column, descending)` hears it, and with `id` the order is
-- kept under the setting `table.<id>`, which comes before the `sort` given at the start. An open table reads it again when the settings
-- change under it (another profile, a reset), and goes back to the `sort` given when nothing is kept; `onSort` is not told then.
--
-- A click on a row takes it when there is `onChange`: `value` is then the `id` of its datum (without one, its place in `rows`, which
-- changes with the data). `onRowClick(table, datum, button)` hears every press; after it, the right button opens `menu` for that row, and
-- choice.onClick(table, choiceId, datum) hears the choice. The keyboard: the table is one stop of Tab; up, down, Page Up, Page Down, Home
-- and End move over the rows, Space or Enter press the one it is on, and in a tree right and left open and close it.
--
-- `search` adds a field over the header that keeps the rows that hold what is written; `tree` (variant "tree") gives the rows under a row,
-- closed until the player opens them; `makeRow(table, frame)` and `fillRow(table, frame, datum, index, places)` let the addon draw on a
-- row, over its cells: `places[columnId]` is { left, width } and `index` is the place of the row as shown. `makeRow` is called once for each row
-- frame: give the same one each time, or new frames are made.
--
-- It is as wide as `width` says or its anchors, else DEFAULT, and as high as `height` says or its anchors, else the header and
-- `visibleRows` rows (ROWS without it).
local _, ns = ...
-- This list may be in a folder of its own, with its own ns: it takes only the core of its version (ADR 0001, point 16).
if not (ns.Kit and ns.Kit.version == "1.2.0") then
	local found = not ns.Kit and "no core" or "the core of " .. tostring(ns.Kit.version or "an older kit")
	local function refuse() error("AzerothKit: this family is of 1.2.0 and this folder has " .. found
		.. " in ns.Kit. Set ns.Kit to the Kit of the core before its lists, with every external of the kit at one tag (ADR 0001, point 16)", 0) end
	ns.Kit = setmetatable({}, { __index = refuse, __newindex = refuse })
end
ns.Kit.Family("Data", ns)
local Kit = ns.Kit
local D, Behaviours, Client, Options, Popup = Kit.ThemeData, Kit.Behaviours, Kit.Client, Kit.Options, Kit.Popup
local Registry, Rows, Scroll, Settings, States = Kit.Registry, Kit.Rows, Kit.Scroll, Kit.Settings, Kit.States
local Theme, Widgets = Kit.Theme, Kit.Widgets

local DEFAULT, ROWS = 400, 6
local GAP = D.space.xs
local RING = D.states.focus.ringGap + D.states.focus.ringWidth   -- the ring of a row is inside it
local LEAST, FLOOR = 48, 32   -- the narrowest a column without `width` is, and one that gives way
local INDENT = D.space.xl
local DEEPEST = 32            -- of a tree: a row that is under itself does not go round for ever
local JUSTIFY = { start = "LEFT", center = "CENTER", ["end"] = "RIGHT" }

local LOOK = { text = "text-1", look = { disabled = { fill = false } } }
local HEAD = { look = { disabled = { fill = false } } }
-- a header that does not sort
local STILL = { look = { disabled = { fill = false }, hover = { layer = 0 }, pressed = { layer = 0 } } }
local TWIST = {}

local function isTable(value) return not Client.IsSecret(value) and type(value) == "table" end

local function readable(value) return not Client.IsSecret(value) and (type(value) == "string" or type(value) == "number") end

local function positive(value)
	if not Client.IsSecret(value) and type(value) == "number" and value > 0 and value < math.huge then return value end
end

local function idOf(datum, place)
	if isTable(datum) and readable(datum.id) then return datum.id end
	return place
end

-- What a cell says: a text, a number or a hidden value, else nothing.
local function said(datum, column)
	local value
	if column.text then
		value = column.text(datum)
	elseif isTable(datum) then
		value = datum[column.id]
	end
	if Client.IsSecret(value) then return value end
	if type(value) == "string" or type(value) == "number" then return value end
end

-- A text without the codes of the game for a colour or a picture, as it is sorted and searched.
local function plain(text)
	return (tostring(text):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|[rR]", ""):gsub("|T.-|t", ""):gsub("|A.-|a", ""))
end

-- --- the order --------------------------------------------------------------------------------------------------------------

-- What a row is sorted by in a column: a number, a text, or nothing.
local function keyOf(datum, column)
	local value
	if column.value then
		value = column.value(datum)
	else
		value = said(datum, column)
		if value == nil and isTable(datum) and not column.text then value = datum[column.id] end
	end
	if Client.IsSecret(value) then return nil end
	local kind = type(value)
	if kind == "number" then
		if value == value then return value end
		return nil
	end
	if kind == "boolean" then return value and 1 or 0 end
	if kind ~= "string" then return nil end
	value = plain(value)
	if value == "" then return nil end
	-- "nan" and "inf" are names, not numbers
	local number = tonumber(value)
	if number and number == number and number < math.huge and number > -math.huge then return number end
	return value
end

-- The places of `list`, in the order of the column.
local function ordered(list, column, descending)
	local out = {}
	for i = 1, #list do out[i] = i end
	if not column then return out end
	local keys = {}
	for i = 1, #list do keys[i] = keyOf(list[i], column) end
	table.sort(out, function(a, b)
		local x, y = keys[a], keys[b]
		if x == nil or y == nil then
			if x == nil and y == nil then return a < b end
			return x ~= nil
		end
		local order
		local tx, ty = type(x), type(y)
		if tx ~= ty then
			order = tx == "number" and -1 or 1
		elseif tx == "number" then
			order = x < y and -1 or x > y and 1 or 0
		else
			order = Client.Compare(x, y)
		end
		if order == 0 then return a < b end
		if descending then return order > 0 end
		return order < 0
	end)
	return out
end

local function sortedBy(self)
	local sort = self.kit.options.sort
	if not (isTable(sort) and readable(sort.column)) then return end
	for _, column in ipairs(self.kit.columns) do
		if column.id == sort.column and column.sortable then return column, sort.descending == true end
	end
end

-- --- what is shown ----------------------------------------------------------------------------------------------------------

local function holds(self, datum, needle)
	for _, column in ipairs(self.kit.columns) do
		local words = said(datum, column)
		if words ~= nil and not Client.IsSecret(words) and Theme.Capitals(plain(words)):find(needle, 1, true) then return true end
	end
	return false
end

-- The rows as they are shown, one under the other: of a tree, those under an open one, or under one that holds what was searched.
local function view(self)
	local kit = self.kit
	local column, descending = sortedBy(self)
	local tree = kit.variant.id == "tree" and kit.options.tree or nil
	local needle = kit.needle

	local function walk(list, level, under, out)
		for _, i in ipairs(ordered(list, column, descending)) do
			local datum = list[i]
			local id = idOf(datum, under and (under .. "/" .. i) or i)
			local below
			if tree and level < DEEPEST then
				below = tree(self, datum)
				if not isTable(below) or below[1] == nil then below = nil end
			end
			local kept = not needle or holds(self, datum, needle)
			local kids
			if below and (needle or kit.open[id]) then
				kids = {}
				walk(below, level + 1, tostring(id), kids)
			end
			if kept or kids and kids[1] then
				local open = below and (needle and kids[1] ~= nil or not needle and kit.open[id])
				out[#out + 1] = { datum = datum, id = id, level = level, parent = below ~= nil, open = open and true or nil }
				if open and kids then
					for _, one in ipairs(kids) do out[#out + 1] = one end
				end
			end
		end
	end

	local out = {}
	walk(kit.data, 0, nil, out)
	return out
end

local function placeOf(self, id)
	if id == nil then return end
	for i, entry in ipairs(self.kit.view) do
		if entry.id == id then return i, entry end
	end
end

local function setCursor(self, index)
	local kit = self.kit
	kit.cursor, kit.cursorId = index, kit.view[index].id
end

-- The rows made again from the data, and the keyboard on the row it was on.
local function read(self)
	local kit = self.kit
	kit.view = view(self)
	local found = placeOf(self, kit.cursorId)
	kit.cursor = found or kit.cursor and math.min(kit.cursor, #kit.view)
	if kit.cursor and kit.cursor < 1 then kit.cursor = nil end
	if kit.cursor then setCursor(self, kit.cursor) end
	if kit.menuFor ~= nil and Popup.Of(self) and not placeOf(self, kit.menuFor) then Popup.Shut(self) end
end

local function columnsOf(options)
	local out, seen = {}, {}
	for i, one in ipairs(options.columns or {}) do
		if isTable(one) and readable(one.id) and not seen[one.id] then
			seen[one.id] = true
			out[#out + 1] = { id = one.id, title = one.title, width = positive(one.width), minWidth = positive(one.minWidth),
				align = JUSTIFY[one.align] and one.align or options.align, sortable = one.sortable ~= false,
				value = type(one.value) == "function" and one.value or nil, text = type(one.text) == "function" and one.text or nil }
		else
			Client.Wrong(("Table: the column %d has no id of its own"):format(i), 3)
		end
	end
	return out
end

-- Where each column is in `room` points: { column, left, width }, cut at the right where they do not all fit.
local function placesOf(columns, room)
	local width, fixed, open = {}, 0, {}
	for i, column in ipairs(columns) do
		if column.width then
			width[i], fixed = column.width, fixed + column.width
		else
			open[#open + 1] = i
		end
	end
	local left = room - fixed
	while open[1] do
		local share = math.max(left, 0) / #open
		local rest, held = {}, false
		for _, i in ipairs(open) do
			local least = columns[i].minWidth or LEAST
			if least > share then
				width[i], left, held = least, left - least, true
			else
				rest[#rest + 1] = i
			end
		end
		if not held then
			for _, i in ipairs(open) do width[i] = share end
			break
		end
		open = rest
	end
	local total = 0
	for i in ipairs(columns) do total = total + width[i] end
	if total > room and fixed > 0 then
		local give = math.max(fixed - (total - room), 0)
		for i, column in ipairs(columns) do
			if column.width then
				width[i] = math.max(column.width * give / fixed, math.min(column.width, column.minWidth or FLOOR))
			end
		end
	end
	local out, x = {}, 0
	for i, column in ipairs(columns) do
		if x >= room then break end
		local wide = math.floor(width[i] + 1e-6)
		if i == #columns and not column.width then wide = math.floor(room - x + 1e-6) end   -- the rounding goes to the last
		wide = math.min(wide, math.floor(room - x))
		if wide < 1 then break end
		out[#out + 1] = { column = column, left = x, width = wide }
		x = x + wide
	end
	return out
end

-- --- the chosen row ---------------------------------------------------------------------------------------------------------

local function selectable(self) return self.kit.options.onChange ~= nil end

local function state(self, part, index)
	local kit = self.kit
	local entry = kit.view[index]
	local flags = part.kit.flags
	flags.disabled = not States.CanClick(self) or nil
	flags.selected = entry and kit.chosen[entry.id] or nil
	flags.focus = (kit.flags.focus and index == kit.cursor) or nil
	States.Draw(part)
end

local function repaint(self)
	if self.kit.rows then self.kit.rows:Each(function(part, index) state(self, part, index) end) end
end

local function take(self, index)
	local kit = self.kit
	local options, entry = kit.options, kit.view[index]
	if not (entry and selectable(self)) then return end
	local id = entry.id
	local first = next(kit.chosen)
	if first == id and next(kit.chosen, first) == nil then return end   -- it is the only chosen one
	self:Set("value", id)
	if kit.options == options and options.onChange then options.onChange(self, id) end
end

-- The menu of a row, where the pointer is. What the choice hears is the row as the data are then.
local function openMenu(self, id)
	local kit = self.kit
	if not (kit.menu and States.CanClick(self) and placeOf(self, id)) then return end
	kit.menuFor = id
	Popup.Show(self, { choices = kit.menu, chosen = Popup.Chosen(kit.menu), size = kit.options.size, pointer = true,
		turned = function() end,
		pick = function(owner, choice)
			local _, entry = placeOf(owner, id)
			if entry and choice.onClick then choice.onClick(owner, choice.id, entry.datum) end
		end })
end

local function rowClick(self, index, button)
	local kit = self.kit
	local options, entry = kit.options, kit.view[index]
	if not entry then return end
	local id, datum = entry.id, entry.datum
	if button == "LeftButton" then take(self, index) end
	if kit.options == options and options.onRowClick then options.onRowClick(self, datum, button) end
	if kit.options == options and button == "RightButton" then openMenu(self, id) end
end

local function clickRow(part, button)
	local self = part.kit.table
	local index = part.kit.index
	if not (States.CanClick(self) and self.kit.view[index]) then return end
	setCursor(self, index)
	repaint(self)
	rowClick(self, index, button or "LeftButton")
end

-- --- a row ------------------------------------------------------------------------------------------------------------------

local function paintRow(part)
	local kit = part.kit
	local parts = kit.parts
	local shape = kit.flags.selected and "chosenRow" or "row"
	Theme.Shape(parts.ground, "fill", shape, parts.height)
	Theme.Shape(parts.layer, "fill", shape, parts.height)
	kit.line:SetShown((kit.index or 1) > 1)
	local text, by = States.Pick(part, "text")
	local faded = by == "disabled" and D.states.disabled.textOpacity or 1
	if kit.content then kit.content:SetAlpha(faded) end
	for _, cell in ipairs(kit.cells) do Theme.Text(cell, text, faded) end
	if kit.twist then Theme.Tint(kit.twist.kit.picture, by and text or "text-2", faded) end
end

local layout

local function toggle(self, id, on)
	local kit = self.kit
	if (kit.open[id] and true or false) == on then return end
	kit.open[id] = on or nil
	read(self)
	layout(self)
	repaint(self)
end

local function clickTwist(part)
	local row = part:GetParent()
	local self = row.kit.table
	local entry = self.kit.view[row.kit.index]
	if not (entry and entry.parent and States.CanClick(self)) then return end
	setCursor(self, row.kit.index)
	toggle(self, entry.id, not entry.open)
end

local function makeRow(self, parent)
	local part = Behaviours.Part(parent, LOOK, paintRow, clickRow)
	local kit = part.kit
	kit.table, kit.cells = self, {}
	part:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	States.Box(part, "row", Theme.Size("row", "md").height)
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
	end
	return part
end

local function twistOf(part)
	local kit = part.kit
	if not kit.twist then
		kit.twist = Behaviours.Part(part, TWIST, nil, clickTwist)
		kit.twist.kit.picture = kit.twist:CreateTexture(nil, "ARTWORK")
		kit.twist.kit.picture:SetPoint("CENTER")
	end
	return kit.twist
end

-- The cells of a row, and the sign of a tree in front of the first.
local function draw(self, part, entry)
	local options, kit = self.kit.options, part.kit
	local measures = Theme.Size("row", options.size)
	local pad, icon = measures.padding, measures.icon
	local tree = self.kit.variant.id == "tree"
	local shown = 0
	for i, place in ipairs(self.kit.places) do
		local column = place.column
		local x, wide = place.left + pad, place.width - 2 * pad
		if i == 1 and tree then
			local step = entry.level * INDENT
			if entry.parent then
				local twist = twistOf(part)
				twist:SetSize(icon + GAP, self.kit.rows.height)
				twist:ClearAllPoints()
				twist:SetPoint("LEFT", part, "LEFT", x + step - GAP / 2, 0)
				Theme.Icon(twist.kit.picture, entry.open and "expand_more" or "chevron_right", icon, false)
				twist:Show()
			end
			x, wide = x + step + icon + GAP, wide - step - icon - GAP
		end
		local cell = kit.cells[i]
		if not cell then
			cell = part:CreateFontString(nil, "ARTWORK")
			cell:SetWordWrap(false)
			cell:SetMaxLines(1)
			kit.cells[i] = cell
		end
		shown = i
		cell:SetShown(wide >= 1)
		if wide >= 1 then
			Theme.Font(cell, column.align == "end" and "number" or measures.font, options.size, true)
			cell:SetJustifyH(JUSTIFY[column.align])
			cell:SetWidth(wide)
			Theme.SetText(cell, said(entry.datum, column))
			cell:ClearAllPoints()
			cell:SetPoint("LEFT", part, "LEFT", x, 0)
		else
			Theme.SetText(cell, nil)
		end
	end
	for i = shown + 1, #kit.cells do
		kit.cells[i]:Hide()
		Theme.SetText(kit.cells[i], nil)
	end
	if kit.twist and not (tree and entry.parent and shown > 0) then Behaviours.Rest(kit.twist) end
end

local function fillRow(self, part, index)
	part.kit.index = index
	local entry = self.kit.view[index]
	part.kit.parts.height = self.kit.rows.height
	draw(self, part, entry)
	local fill = self.kit.options.fillRow
	if part.kit.content and fill then
		local places = {}
		for _, place in ipairs(self.kit.places) do places[place.column.id] = { left = place.left, width = place.width } end
		Client.Call(fill, self, part.kit.content, entry.datum, index, places)
	end
	state(self, part, index)
end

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

-- --- the header -------------------------------------------------------------------------------------------------------------

local function savedUnder(self)
	local id = self.kit.options.id
	if readable(id) then return "table." .. id end
end

-- The order kept under `key`, when it is one of a column that can be sorted.
local function keptOrder(self, key)
	local kept = Settings.Get(key)
	if not (isTable(kept) and readable(kept.column)) then return end
	for _, column in ipairs(self.kit.columns) do
		if column.id == kept.column and column.sortable then return { column = column.id, descending = kept.descending == true } end
	end
end

-- Sets an order that is the player's, kept or clicked: not the one the addon gave, which a reset goes back to.
local function order(self, sort)
	local kit = self.kit
	kit.ownSort = true
	self:Set("sort", sort)
	kit.ownSort = nil
end

local function sameOrder(a, b)
	if a == nil or b == nil then return a == b end
	return isTable(a) and isTable(b) and readable(a.column) and readable(b.column) and a.column == b.column
		and (a.descending == true) == (b.descending == true)
end

-- What is kept changed under the table: another profile, a reset, a second table of the same id. `onSort` is not told.
local function followKept(self, key)
	local kit = self.kit
	local saved = savedUnder(self)
	if kit.released or not saved or key ~= nil and key ~= saved then return end
	if not kit.columns[1] then   -- read when the columns are there
		kit.restored = nil
		return
	end
	local sort = keptOrder(self, saved) or kit.given
	if not sameOrder(sort, kit.options.sort) then order(self, sort) end
end

local function clickHead(part)
	local self = part.kit.table
	local column = part.kit.column
	local kit = self.kit
	local options = kit.options
	if not (column.sortable and States.CanClick(self)) then return end
	local sort = options.sort
	local descending = false
	if isTable(sort) and readable(sort.column) and sort.column == column.id then descending = not sort.descending end
	order(self, { column = column.id, descending = descending })
	if kit.options ~= options then return end
	local key = savedUnder(self)
	if key then Settings.Set(key, { column = column.id, descending = descending }) end
	if kit.options == options and options.onSort then options.onSort(self, column.id, descending) end
end

local function paintHead(part)
	local kit = part.kit
	local faded = kit.flags.disabled and D.states.disabled.textOpacity or 1
	local token = kit.sorted and "accent-text" or "text-3"
	Theme.Text(kit.label, token, faded)
	Theme.Tint(kit.arrow, token, faded)
end

local function headOf(self, i)
	local kit = self.kit
	local part = kit.heads[i]
	if not part then
		part = Behaviours.Part(kit.head, HEAD, paintHead, clickHead)
		part.kit.table = self
		States.Box(part, "tableHeader", Theme.Size("tableHeader", "md").height)
		part.kit.label = part:CreateFontString(nil, "ARTWORK")
		part.kit.label:SetWordWrap(false)
		part.kit.label:SetMaxLines(1)
		part.kit.arrow = part:CreateTexture(nil, "ARTWORK")
		kit.heads[i] = part
	end
	return part
end

local function drawHead(self, high, pad)
	local kit = self.kit
	local options = kit.options
	local measures = Theme.Size("tableHeader", options.size)
	local side = Theme.Size("row", options.size).icon
	local column, descending = sortedBy(self)
	local shown = 0
	for i, place in ipairs(kit.places) do
		local one = place.column
		local part = headOf(self, i)
		shown = i
		part.kit.column = one
		part.kit.variant = one.sortable and HEAD or STILL
		part.kit.sorted = column == one or nil
		part.kit.flags.disabled = not States.CanClick(self) or nil
		part:SetSize(place.width, high)
		part:ClearAllPoints()
		part:SetPoint("TOPLEFT", kit.head, "TOPLEFT", place.left, 0)
		States.Height(part, high)

		local arrow, label = part.kit.arrow, part.kit.label
		local extra = part.kit.sorted and side + GAP or 0
		local room = math.max(place.width - 2 * pad - extra, 1)
		Theme.Font(label, measures.font, options.size, true)
		label:SetWidth(0)
		Theme.SetText(label, one.title)
		local wide = room
		if not Client.IsSecret(one.title) then wide = math.min(math.ceil(Client.Plain(label:GetStringWidth(), room)), room) end
		label:SetWidth(math.max(wide, 1))
		label:SetJustifyH("LEFT")
		local x = pad
		if one.align == "end" then
			x = math.max(place.width - pad - wide - extra, pad)
		elseif one.align == "center" then
			x = math.max((place.width - wide - extra) / 2, pad)
		end
		label:ClearAllPoints()
		label:SetPoint("LEFT", part, "LEFT", x, 0)
		arrow:SetShown(part.kit.sorted == true)
		if part.kit.sorted then
			Theme.Icon(arrow, descending and "arrow_downward" or "arrow_upward", side, false)
			arrow:ClearAllPoints()
			arrow:SetPoint("LEFT", part, "LEFT", x + wide + GAP, 0)
		end
		part:Show()
		States.Draw(part)
	end
	for i = shown + 1, #kit.heads do Behaviours.Rest(kit.heads[i]) end
end

-- --- the search -------------------------------------------------------------------------------------------------------------

local function searched(field, text)
	local self = field:GetParent()
	local kit = self.kit
	local needle = ""
	if not Client.IsSecret(text) and type(text) == "string" then needle = text:gsub("^%s+", ""):gsub("%s+$", "") end
	kit.needle = needle ~= "" and Theme.Capitals(needle) or nil
	kit.cursorId = nil
	read(self)
	kit.pane:To(0)
	layout(self)
	repaint(self)
end

local function search(self, width)
	local kit = self.kit
	local options = kit.options
	if not options.search then
		if kit.field then
			kit.field:Release()
			kit.field, kit.needle = nil, nil
		end
		return 0
	end
	kit.field = kit.field or Widgets.TextBox(self, { variant = "search", onChange = searched })
	kit.field:Set({ size = options.size, width = width, disabled = not States.CanClick(self) })
	kit.field:Set("placeholder", Settings.Text("KIT_SEARCH"))
	if kit.field:Get("form") ~= options.form then
		kit.field:Set("form", options.form)
		Behaviours.Again(self)   -- Tab goes to the field before the rows
	end
	kit.field:ClearAllPoints()
	kit.field:SetPoint("TOPLEFT", self, "TOPLEFT")
	return kit.field:GetHeight() + GAP
end

-- --- the table --------------------------------------------------------------------------------------------------------------

local function waiting(self, on, body)
	local kit = self.kit
	if not on then
		if kit.spinner then kit.spinner:Release() end
		kit.spinner = nil
		return
	end
	kit.spinner = kit.spinner or Widgets.Spinner(self)
	kit.spinner:Set("size", kit.options.size)
	kit.spinner:ClearAllPoints()
	kit.spinner:SetPoint("CENTER", body, "CENTER")
end

layout = function(self)
	local kit = self.kit
	if kit.busy then return end
	kit.busy = true
	local options, pane = kit.options, kit.pane
	local measures = Theme.Size("row", options.size)
	local headHigh = Theme.Size("tableHeader", options.size).height
	local high = options.rowHeight or measures.height
	local wide, tall = Registry.Room(self)
	kit.roomWidth, kit.roomHeight = wide, tall
	local width = options.width or wide or DEFAULT
	local above = search(self, width)
	local top = above + headHigh + GAP
	local height = options.height or tall or top + (options.visibleRows or ROWS) * high
	Registry.Resize(self, width, height)

	local loading = kit.flags.loading
	local body = math.max(height - top, 1)
	local count = #kit.view
	pane.frame:SetShown(not loading)
	local inner = pane:Place(0, top, width, body, count * high > body)
	kit.places = placesOf(kit.columns, inner)

	kit.head:ClearAllPoints()
	kit.head:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -above)
	kit.head:SetSize(width, headHigh)
	Theme.Shape(kit.headGround, "fill", "tableHeader", headHigh)
	drawHead(self, headHigh, measures.padding)

	rowsOf(self):Set(count, high)
	pane:Answer(not kit.flags.disabled and not loading)
	waiting(self, loading, pane.frame)

	local nothing = count == 0 and not loading
	local words = nothing and (kit.needle and kit.data[1] ~= nil and Settings.Text("KIT_NOTHING_FOUND") or options.empty) or nil
	local empty = kit.empty
	empty:SetShown(words ~= nil)
	Theme.Font(empty, "body-small", options.size)
	empty:SetWidth(math.max(width - 2 * measures.padding, 1))
	Theme.SetText(empty, words)
	empty:ClearAllPoints()
	empty:SetPoint("CENTER", pane.frame, "CENTER")

	Behaviours.Enable(self, States.CanClick(self) and count > 0)
	kit.busy = nil
end

local function cursorNow(self)
	local kit = self.kit
	if kit.cursor and kit.view[kit.cursor] then return kit.cursor end
	local index
	if next(kit.chosen) ~= nil then
		for i, entry in ipairs(kit.view) do
			if kit.chosen[entry.id] then
				index = i
				break
			end
		end
	end
	index = index or kit.view[1] and 1
	if index then setCursor(self, index) end
	return index
end

local function paint(self)
	local kit = self.kit
	local focus = kit.flags.focus
	if focus and not kit.hadFocus and kit.rows then
		kit.hadFocus = true
		local index = cursorNow(self)
		if index then kit.rows:Show(index) end
	end
	kit.hadFocus = focus
	local faded = kit.flags.disabled and D.states.disabled.textOpacity or 1
	Theme.Text(kit.empty, kit.flags.disabled and "text-1" or "text-3", faded)
	Theme.Tint(kit.headGround, "surface-2", faded)
	repaint(self)
end

local function free() return true end

local function move(self, by, from)
	local kit = self.kit
	local index = Rows.Next(#kit.view, from or cursorNow(self) or 0, by, free)
	if not index then return end
	setCursor(self, index)
	kit.rows:Show(index)
	repaint(self)
end

local function page(self) return math.max(math.floor(self.kit.pane.high / self.kit.rows.height) - 1, 1) end

local function press(self)
	local index = cursorNow(self)
	if index and States.CanClick(self) then rowClick(self, index, "LeftButton") end
end

-- Right opens a row of a tree; left closes it, or goes to the row it is under.
local function branch(self, on)
	local kit = self.kit
	local index = cursorNow(self)
	local entry = index and kit.view[index]
	if not (entry and kit.variant.id == "tree" and States.CanClick(self)) then return end
	if entry.parent and (entry.open and true or false) ~= on then
		toggle(self, entry.id, on)
	elseif not on then
		for i = index - 1, 1, -1 do
			if kit.view[i].level < entry.level then
				setCursor(self, i)
				kit.rows:Show(i)
				return repaint(self)
			end
		end
	end
end

Registry.Add({
	name = "Table", family = "Data", kind = "Button",
	variants = { { id = "plain" }, { id = "tree" } },
	sizes = { "sm", "md" },
	states = { "loading" },
	behaviours = { "disableable", "focusable" },
	options = {
		width = { kind = "number", least = 0 },
		height = { kind = "number", least = 0 },
		align = { kind = "choice", values = { "start", "center", "end" }, usual = "start" },
		value = { kind = "ids" },
		search = { kind = "flag", usual = false },
		menu = { kind = "list" },
		visibleRows = { kind = "number", least = 1 },
		id = { kind = "id" },
		rows = { kind = "list" },
		columns = { kind = "list" },
		rowHeight = { kind = "number", least = 1 },
		sort = { kind = "list" },
		tree = { kind = "call" },
		makeRow = { kind = "call" },
		fillRow = { kind = "call" },
		empty = { kind = "text" },
		onChange = { kind = "call" },
		onRowClick = { kind = "call" },
		onSort = { kind = "call" },
	},
}, {}, {
	build = function(self)
		local kit = self.kit
		self:EnableMouse(false)   -- the rows and the headers are pressed, not the room around them
		kit.head = CreateFrame("Frame", nil, self)
		kit.headGround = kit.head:CreateTexture(nil, "BACKGROUND")
		kit.headGround:SetAllPoints()
		kit.pane = Scroll.New(self, function(table) table.kit.rows:Place() end)
		kit.heads, kit.sets, kit.data, kit.view, kit.columns, kit.places = {}, {}, {}, {}, {}, {}
		kit.chosen, kit.open = {}, {}
		kit.empty = self:CreateFontString(nil, "ARTWORK")
		kit.empty:SetJustifyH("CENTER")
		kit.empty:SetWordWrap(true)
	end,
	fill = function(self, options, changed)
		local kit = self.kit
		if changed.columns or changed.align then kit.columns = columnsOf(options) end
		if changed.sort and not kit.ownSort then kit.given = options.sort end
		-- the order the player chose comes before the one given at the start
		local key = savedUnder(self)
		if key ~= kit.restored and kit.columns[1] then
			local another = kit.restored ~= nil   -- another id has its own order, not that of the last one
			kit.restored = key
			if key then
				local sort = keptOrder(self, key) or another and kit.given or nil
				if sort or another then options.sort, changed.sort = sort, true end
				if not kit.listening then
					kit.listening = true
					Settings.Listen(self, followKept)
				end
			end
		end
		if changed.value then
			kit.chosen = {}
			local value = options.value
			if type(value) == "table" then
				for _, id in ipairs(value) do kit.chosen[id] = true end
			elseif value ~= nil then
				kit.chosen[value] = true
			end
		end
		if changed.rows then
			local data = {}
			for i, one in ipairs(options.rows or {}) do data[i] = one end
			kit.data = data
		end
		if changed.rows or changed.columns or changed.align or changed.sort or changed.tree or changed.variant or changed.search then
			if changed.search and not options.search then kit.needle = nil end
			read(self)
		end
		if changed.menu then kit.menu = options.menu and Options.Choices(options.menu, "Table", true) end
		layout(self)
		if Popup.Of(self) then
			if not (kit.menu and States.CanClick(self)) then
				Popup.Shut(self)
			elseif changed.menu or changed.size then
				openMenu(self, kit.menuFor)
			end
		end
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
		END = function(self) move(self, -1, #self.kit.view + 1) end,
		SPACE = press,
		ENTER = press,
		RIGHT = function(self) branch(self, true) end,
		LEFT = function(self) branch(self, false) end,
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
		Popup.Shut(self)
		if kit.rows then kit.rows:Rest() end
		kit.rows = nil
		for _, part in ipairs(kit.heads) do Behaviours.Rest(part) end
		kit.pane:Rest()
		waiting(self, false)
		if kit.field then kit.field:Release() end
		if kit.listening then Settings.Changed:Leave(self) end
		kit.field, kit.needle, kit.restored, kit.menu, kit.menuFor = nil, nil, nil, nil, nil
		kit.listening, kit.given, kit.ownSort = nil, nil, nil
		kit.data, kit.view, kit.columns, kit.places, kit.chosen, kit.open = {}, {}, {}, {}, {}, {}
		kit.cursor, kit.cursorId, kit.hadFocus, kit.busy = nil, nil, nil, nil
		Theme.SetText(kit.empty, nil)
		Behaviours.Enable(self, true)
	end,
})
