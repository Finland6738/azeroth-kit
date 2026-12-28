-- Component: places other things, one beside the other, one under the other, or in lines (family Base; the composite of ADR 0006). Lua 5.1.
-- GPL-3.0. Written for the kit.
--
--   Kit.Widgets.Layout(parent, { variant = "column", gap = "md", children = { title, { list, grow = true }, buttons } })
--
-- It is as large as what is in it. With `width` or `height`, or held by its anchors from two sides, that is the room there is: then what has `grow`
-- takes what the others leave, `justify` says where the rest goes, and "flow" goes to a new line.
-- `align` is the place of each across the line, and { child, align = ... } that of one only; "stretch" makes it as large as the line.
-- What is hidden takes no room. A component of the kit that changes size, or is shown or hidden, is followed by itself; for a frame of the addon,
-- call Arrange. Things that are released leave it, and a Layout that is released releases the components in it.
local _, ns = ...
local Kit = ns.Kit
local Client, Options, Registry = Kit.Client, Kit.Options, Kit.Registry

local Layout = {}

-- --- the size of what is in it ----------------------------------------------------------------------------------------------

-- A component of the kit takes a size with its option, any other thing with the call of the client.
local function resize(child, side, value)
	local component = child.kit and child.kit.component
	if component and component.options[side] then
		child:Set(side, value)
	elseif side == "width" then
		child:SetWidth(value)
	else
		child:SetHeight(value)
	end
end

local function sizeOf(item, side)
	local width, height = Registry.Size(item[1])
	return side == "width" and width or height
end

-- Gives an item a size, and remembers the one it had: that is what counts the next time.
local function give(item, side, value)
	local child, component = item[1], item[1].kit and item[1].kit.component
	if not item.given then item.given = {} end
	if not item.given[side] then
		local own
		if component and component.options[side] then own = child:Get(side) else own = sizeOf(item, side) end
		item.given[side] = { own }
	end
	resize(child, side, value)
end

local function giveBack(item)
	local given = item.given
	if not given then return end
	item.given = nil
	for side, own in pairs(given) do resize(item[1], side, own[1]) end
end

-- --- places -----------------------------------------------------------------------------------------------------------------

local function alignOf(item, upright, usual)
	if item.align then return item.align end
	local kit = item[1].kit
	if upright and kit and kit.variant and kit.variant.stretch then return "stretch" end
	return usual
end

-- The largest across the line. What will be stretched counts only when there is nothing else.
local function largest(items, first, last, side, upright, usual)
	local most, any = 0, 0
	for i = first, last do
		local size = sizeOf(items[i], side)
		any = math.max(any, size)
		if alignOf(items[i], upright, usual) ~= "stretch" then most = math.max(most, size) end
	end
	return most > 0 and most or any
end

-- Places the items from `first` to `last` one after the other, downwards when `upright`: writes their `along` and `across`. `room` is what there is
-- along the line and `wide` across it, when they are known. Gives how long and how wide the line is.
local function line(items, first, last, upright, gap, room, wide, usual, justify)
	local side, other = upright and "height" or "width", upright and "width" or "height"
	local function stretch()
		wide = wide or largest(items, first, last, other, upright, usual)
		for i = first, last do
			if alignOf(items[i], upright, usual) == "stretch" then give(items[i], other, wide) end
		end
	end
	-- the widths before the heights: a text that gets a width changes its height
	if upright then stretch() end
	local used, growing = gap * (last - first), 0
	for i = first, last do
		if room and items[i].grow then growing = growing + 1 else used = used + sizeOf(items[i], side) end
	end
	if growing > 0 then
		local share = math.max((room - used) / growing, 1)
		for i = first, last do
			if items[i].grow then give(items[i], side, share) end
		end
		used = used + share * growing
	end
	if not upright then stretch() end

	local spare = room and math.max(room - used, 0) or 0
	local at, step = 0, gap
	if justify == "center" then at = spare / 2 elseif justify == "end" then at = spare end
	if justify == "between" and last > first then step = gap + spare / (last - first) end
	for i = first, last do
		local item = items[i]
		local align, free = alignOf(item, upright, usual), wide - sizeOf(item, other)
		item.along = at
		item.across = align == "center" and free / 2 or align == "end" and free or 0
		at = at + sizeOf(item, side) + step
	end
	return used, wide
end

-- One way for each variant: writes x and y of each item, and gives how wide and how high they are together.
local ways = {}

function ways.row(items, options, gap, width, height, align)
	local w, h = line(items, 1, #items, false, gap, width, height, align, options.justify)
	for _, item in ipairs(items) do item.x, item.y = item.along, item.across end
	return w, h
end

function ways.column(items, options, gap, width, height, align)
	local h, w = line(items, 1, #items, true, gap, height, width, align, options.justify)
	for _, item in ipairs(items) do item.x, item.y = item.across, item.along end
	return w, h
end

function ways.flow(items, options, gap, width, _, align)
	local most, y, first = 0, 0, 1
	while first <= #items do
		local last, used = first, sizeOf(items[first], "width")
		while items[last + 1] do
			local more = used + gap + sizeOf(items[last + 1], "width")
			if width and more > width then break end
			last, used = last + 1, more
		end
		local w, h = line(items, first, last, false, gap, width, nil, align, options.justify)
		for i = first, last do items[i].x, items[i].y = items[i].along, y + items[i].across end
		most, y, first = math.max(most, w), y + h + gap, last + 1
	end
	return most, math.max(y - gap, 0)
end

-- Columns of the same width, `perRow` of them; each line is as high as what is highest in it.
function ways.grid(items, options, gap, width, _, align)
	local columns = options.perRow
	local cell = width and math.max((width - gap * (columns - 1)) / columns, 1) or largest(items, 1, #items, "width", true, align)
	local y = 0
	for first = 1, #items, columns do
		local high = 0
		for i = first, math.min(first + columns - 1, #items) do
			line(items, i, i, true, gap, nil, cell, align)
			items[i].x, items[i].y = (i - first) * (cell + gap) + items[i].across, y
			high = math.max(high, sizeOf(items[i], "height"))
		end
		y = y + high + gap
	end
	return cell * columns + gap * (columns - 1), math.max(y - gap, 0)
end

local arrange
arrange = function(self)
	local kit = self.kit
	if kit.busy or kit.released then return end   -- busy: it is this that changes the size of what it holds
	if Client.Locked(self) then return Client.AfterFight(self, arrange) end   -- something protected in it: the client moves nothing now
	kit.busy = true
	local options = kit.options
	local gap, padding = Options.Space(options.gap), Options.Space(options.padding)
	local width, height = Registry.Room(self)
	kit.roomWidth, kit.roomHeight = width, height
	width, height = options.width or width, options.height or height

	local items = {}
	for _, item in ipairs(kit.items) do
		if item[1]:IsShown() then
			items[#items + 1] = item
			item[1]:ClearAllPoints()
			item[1]:SetPoint("TOPLEFT", self, "TOPLEFT")   -- free: with its own size
			-- hung with this on what the game hides, it says its size only without a place
			if Client.IsSecret(item[1]:GetWidth()) then item[1]:ClearAllPoints() end
			giveBack(item)
		end
	end
	local w, h = 0, 0
	if items[1] then
		w, h = ways[kit.variant.id](items, options, gap, width and math.max(width - 2 * padding, 1),
			height and math.max(height - 2 * padding, 1), options.align or kit.variant.align)
	end
	for _, item in ipairs(items) do item[1]:SetPoint("TOPLEFT", self, "TOPLEFT", padding + item.x, -padding - item.y) end
	kit.busy = nil
	-- what looks at its neighbours (the lines of an accordion) knows now which they are, and in which order
	for _, item in ipairs(items) do
		local component = item[1].kit and item[1].kit.component
		if component and component.how.placed then component.how.placed(item[1]) end
	end
	Registry.Resize(self, width or w + 2 * padding, height or h + 2 * padding)
end

-- --- what is in it ----------------------------------------------------------------------------------------------------------

-- An item is { child, grow = true, align = "end" }: `child` alone when it has no more to say.
local function enter(self, child, more)
	local item = { child, grow = more and more.grow, align = more and more.align }
	if child:GetParent() ~= self then child:SetParent(self) end
	table.insert(self.kit.items, item)
	Registry.Hold(self, child)
end

local function drop(self, child)
	local items = self.kit.items
	for i = #items, 1, -1 do
		if items[i][1] == child then
			giveBack(items[i])
			table.remove(items, i)
			child:ClearAllPoints()
			arrange(self)
		end
	end
end

local function leave(self, child)
	if child.kit and child.kit.holder == self then Registry.Let(child) else drop(self, child) end
end

-- One more, at the end. `more`: { grow = true, align = "end" }.
function Layout:Add(child, more)
	if Registry.Gone(self) then return end
	enter(self, child, more)
	arrange(self)
end

-- Takes one out: it has no place on the screen until somebody gives it one.
function Layout:Remove(child) leave(self, child) end

-- Places everything again: a frame of the addon that is in it has another size, or was shown or hidden.
function Layout:Arrange() arrange(self) end

local function setChildren(self, options)
	local kit = self.kit
	local before, now = kit.items or {}, {}
	kit.busy, kit.items = true, {}
	for _, one in ipairs(options.children or {}) do
		local child = one.GetObjectType and one or one[1]
		now[child] = true
		for _, item in ipairs(before) do
			if item[1] == child then giveBack(item) end
		end
		enter(self, child, child ~= one and one or nil)
	end
	local stay = kit.items
	kit.items = before
	for i = #before, 1, -1 do
		if not now[before[i][1]] then leave(self, before[i][1]) end
	end
	kit.busy, kit.items = nil, stay
	options.children = stay
end

local ALIGN = { "start", "center", "end", "stretch" }

Registry.Add({
	name = "Layout", family = "Base",
	variants = {   -- `align`: the usual one of each
		{ id = "row", align = "center" }, { id = "column", align = "start" }, { id = "flow", align = "center" },
		{ id = "grid", align = "stretch" },
	},
	options = {
		children = { kind = "children", needed = true },
		gap = { kind = "space", usual = "sm" },
		padding = { kind = "space", usual = 0 },
		align = { kind = "choice", values = ALIGN },
		justify = { kind = "choice", values = { "start", "center", "end", "between" }, usual = "start" },
		perRow = { kind = "number", least = 1, usual = 3 },
		width = { kind = "number", least = 0 },
		height = { kind = "number", least = 0 },
	},
}, Layout, {
	fill = function(self, options, changed)
		if changed.children then setChildren(self, options) end
		arrange(self)
	end,
	arrange = arrange,
	drop = drop,
	scripts = {
		OnSizeChanged = function(self)
			local width, height = Registry.Room(self)
			if width ~= self.kit.roomWidth or height ~= self.kit.roomHeight then arrange(self) end
		end,
	},
	clear = function(self)
		local kit = self.kit
		kit.busy = true
		for i = #kit.items, 1, -1 do
			local child = kit.items[i][1]
			local component = child.kit and child.kit.component
			if component and not child.kit.released then child:Release() else drop(self, child) end
		end
		kit.busy = nil
	end,
})
