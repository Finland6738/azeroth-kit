-- Component: fields in rows, some of which depend on others (family Inputs; a composition of ADR 0006). Lua 5.1. GPL-3.0. Written for the kit;
-- the look is that of the approved page of the looks.
--
--   local on = Kit.Widgets.Checkbox(parent, { text = L["..."] })
--   Kit.Widgets.Form(parent, { form = keys, children = { on, { seconds, needs = on }, { name, needs = kind, is = "custom", hide = true } } })
--
-- `children` are the rows, one under the other: a Field, a control, a Layout, or a frame of the addon. A row that depends on another is
-- `{ row, needs = control, is = what, hide = flag }`, indented under it. `needs` is a control with a `value`, or a Field (or anything else
-- that holds one): its first. The row is on while that value is `is` (a value, a list of values, or a function of the value that says yes); with
-- no `is`, while it is something: not false, not empty. A value the game hides leaves the row on. A row that is off is disabled, its controls
-- answering to nothing, or with `hide` not shown; one that depends on a row that is off is off too. The Form follows the value whoever changes
-- it, the player or the addon, at the next frame; it never changes a value and calls no `onChange`, and the values of a hidden row stay. What
-- the addon sets on `disabled` of a control of a row while it is off is not kept: it is enabled when the row is on again.
--
-- The labels of the rows that are a Field with `variant = "horizontal"` are in one column, as wide as the widest, counted from the left of the
-- form: the controls of the rows that depend on another one are under those of the others.
--
-- The keyboard passes through it: `form` goes to the rows that have none, in their order. The components in it are released with it, as with a
-- Layout. It is as wide as `width` says or its anchors, else DEFAULT; each row that takes a width is as wide, but for a button.
local _, ns = ...
local Kit = ns.Kit
local D, Client, Registry = Kit.ThemeData, Kit.Client, Kit.Registry

local DEFAULT = 340
local GAP, INDENT = D.space.md, D.space.xl

local Form = {}

local function isFrame(one) return type(one) == "table" and type(one.GetObjectType) == "function" end

-- A row that is still in the form: not released, and not used again elsewhere.
local function held(self, row)
	local kit = row.row.kit
	return row.row:GetParent() == self and not (kit and kit.released)
end

local function frames(self)
	local out = {}
	for _, row in ipairs(self.kit.rows) do
		if held(self, row) then out[#out + 1] = row.row end
	end
	return out
end

-- --- what a row depends on ------------------------------------------------------------------------------------------------

local function withValue(one, component)
	if component.options.value then return one end
end

local function something(value)
	if value == nil or value == false or value == "" then return false end
	if type(value) == "table" then return value[1] ~= nil end
	return true
end

local function among(value, list)
	for _, one in ipairs(list) do
		if value == one then return true end
	end
	return false
end

local function holds(value, is)
	if is == nil then return something(value) end
	if type(is) == "function" then
		local said
		Client.Call(function() said = is(value) end)
		return said and true or false
	end
	if type(is) ~= "table" then return value == is end
	if type(value) ~= "table" then return among(value, is) end
	for _, one in ipairs(value) do
		if among(one, is) then return true end
	end
	return false
end

-- Whether what this row needs is there, asked again only when the value is another one.
local function met(row)
	local needs = row.needs
	local component = needs.kit and needs.kit.component
	if not component or needs.kit.released then return true end
	local source = component.options.value and needs or component.options.children and Registry.Walk(needs.kit.options.children, withValue)
	if not source then return true end
	local value = source:Get("value")
	if Client.IsSecret(value) then return true end
	if not row.asked or value ~= row.seen then
		row.asked, row.seen, row.yes = true, value, holds(value, row.is)
	end
	return row.yes
end

-- The row of this form that holds `widget`.
local function rowOf(self, widget)
	while widget and widget:GetParent() ~= self do widget = widget:GetParent() end
	return widget and self.kit.byRow[widget]
end

-- On while what it needs is there, and the row that holds that is on, and so on up. `start` is the row asked about: a row on the way that
-- needs it (two that need each other) does not count against it, or the player could never turn it on again.
local function on(self, row, pass, start)
	if not row.needs or row.pass == pass then return true end
	row.pass = pass
	local above = rowOf(self, row.needs)
	if above == start and row ~= start then return true end
	if not met(row) then return false end
	return not above or on(self, above, pass, start)
end

local dimmed   -- the row being dimmed, for the one function below

local function dim(one, component)
	if component.options.disabled and not one:Get("disabled") then
		dimmed.off[one] = one.kit.options
		one:Set("disabled", true)
		dimmed.did = true
	end
end

local function lightUp(row)
	local did = false
	for one, options in pairs(row.off) do
		row.off[one] = nil
		if one.kit.options == options and not one.kit.released then
			one:Set("disabled", nil)
			did = true
		end
	end
	return did
end

-- Puts a row as it has to be. Gives whether something changed.
local function apply(self, row, isOn)
	local one = row.row
	if row.hide then
		if not isOn and one:IsShown() then
			row.hid = true
			one:Hide()
			return true
		elseif isOn and row.hid then
			row.hid = nil
			one:Show()
			return true
		end
		return false
	end
	if isOn then return lightUp(row) end
	dimmed, row.did = row, false
	self.kit.one[1] = one
	Registry.Walk(self.kit.one, dim)
	self.kit.one[1], dimmed = nil, nil
	return row.did
end

-- Every row that needs something, as it is now. Gives whether something changed.
local function follow(self)
	local kit = self.kit
	if kit.released or kit.busy then return false end
	if Client.Locked(self) then return false end   -- at the first frame after the fight
	kit.busy = true
	local changed = false
	for _, row in ipairs(kit.rows) do
		if row.needs and held(self, row) then
			kit.pass = kit.pass + 1
			changed = apply(self, row, on(self, row, kit.pass, row)) or changed
		end
	end
	kit.busy = nil
	return changed
end

-- --- placed -----------------------------------------------------------------------------------------------------------------

local function isField(one)
	local component = one.kit and one.kit.component
	return component and component.name == "Field" or false
end

-- One column for the labels of the fields that have them at the left.
local function align(self)
	local column = 0
	for _, row in ipairs(self.kit.rows) do
		if held(self, row) and isField(row.row) then
			local need = row.row:LabelWidth()
			if need > 0 then column = math.max(column, (row.needs and INDENT or 0) + need) end
		end
	end
	for _, row in ipairs(self.kit.rows) do
		if held(self, row) and isField(row.row) then
			row.row:AlignLabel(column > 0 and column - (row.needs and INDENT or 0) or nil)
		end
	end
end

local function layout(self)
	local kit = self.kit
	if kit.busy or kit.released then return end
	if Client.Locked(self) then return Client.AfterFight(self, layout) end
	kit.busy = true
	local room = (Registry.Room(self))
	kit.room = room
	local width = kit.options.width or room or DEFAULT
	align(self)
	local y = 0
	for _, row in ipairs(kit.rows) do
		local one = row.row
		if held(self, row) and one:IsShown() then
			local indent = row.needs and INDENT or 0
			local component = one.kit and one.kit.component
			if component and component.options.width and not component.widthIsLeast then
				row.width = row.width or { one:Get("width") }
				one:Set("width", math.max(width - indent, 1))
			end
			one:ClearAllPoints()
			one:SetPoint("TOPLEFT", self, "TOPLEFT", indent, -y)
			y = y + select(2, Registry.Size(one)) + GAP
		end
	end
	kit.busy = nil
	Registry.Resize(self, width, math.max(y - GAP, 1))
end

local function refresh(self)
	follow(self)
	layout(self)
end

-- --- the rows ----------------------------------------------------------------------------------------------------------------

-- As it came: shown, enabled, as wide as before, without a place.
local function giveBack(self, row)
	local one = row.row
	lightUp(row)
	if not held(self, row) then return end
	if row.hid then one:Show() end
	if row.width then one:Set("width", row.width[1]) end
	if isField(one) then one:AlignLabel(nil) end
	Registry.Let(one)
	one:ClearAllPoints()
end

local function setRows(self, list)
	local kit = self.kit
	local old, rows, byRow = kit.byRow, {}, {}
	for _, entry in ipairs(list or {}) do
		local more = not entry.GetObjectType and entry or nil
		local one = more and more[1] or entry
		local row = old[one] or { row = one, off = {} }
		row.needs, row.is, row.hide, row.asked = more and more.needs, more and more.is, more and more.hide, nil
		if row.needs ~= nil and not isFrame(row.needs) then
			Client.Wrong("Form: `needs` is the control a row depends on", 3)
			row.needs = nil
		end
		rows[#rows + 1], byRow[one] = row, row
	end
	local before = kit.rows
	kit.rows, kit.byRow, kit.watching = rows, byRow, false   -- first: a row that goes is then not one of the form
	for _, row in ipairs(before) do
		if not byRow[row.row] then giveBack(self, row) end
	end
	for _, row in ipairs(rows) do
		local one = row.row
		if one:GetParent() ~= self then one:SetParent(self) end
		Registry.Hold(self, one)
		kit.watching = kit.watching or row.needs ~= nil
		-- what it no longer does is undone: dimmed when it is now hidden or needs nothing, hidden when it is now dimmed or needs nothing
		if row.hide or not row.needs then lightUp(row) end
		if row.hid and not (row.hide and row.needs) then
			row.hid = nil
			one:Show()
		end
	end
end

-- Places the rows again: a frame of the addon that is one of them has another size.
function Form:Arrange()
	if Registry.Gone(self) then return end
	refresh(self)
end

Registry.Add({
	name = "Form", family = "Inputs",
	variants = { { id = "plain" } },
	options = {
		children = { kind = "children", needed = true },
		width = { kind = "number", least = 0 },
		form = { kind = "form" },
	},
}, Form, {
	build = function(self)
		local kit = self.kit
		kit.rows, kit.byRow, kit.given, kit.one, kit.pass = {}, {}, {}, {}, 0
	end,
	fill = function(self, options, changed)
		local kit = self.kit
		kit.busy = true
		if changed.children then
			Registry.TakeForm(kit.given, kit.form)
			setRows(self, options.children)
		end
		if changed.children or changed.form then
			Registry.TakeForm(kit.given, kit.form)
			kit.form = options.form
			Registry.GiveForm(frames(self), kit.form, kit.given)
		end
		kit.busy = nil
		refresh(self)
	end,
	arrange = layout,
	drop = function(self, child)
		local row = self.kit.byRow[child]
		if not row then return end
		self.kit.byRow[child] = nil
		for i, one in ipairs(self.kit.rows) do
			if one == row then table.remove(self.kit.rows, i) break end
		end
		layout(self)
	end,
	look = layout,
	scripts = {
		OnUpdate = function(self)
			if self.kit.watching and follow(self) then layout(self) end
		end,
		OnShow = function(self)
			if self.kit.watching then refresh(self) end
		end,
		OnSizeChanged = function(self)
			if not self.kit.options.width and Registry.Room(self) ~= self.kit.room then layout(self) end
		end,
	},
	clear = function(self)
		local kit = self.kit
		kit.busy = true
		Registry.TakeForm(kit.given, kit.form)
		for i = #kit.rows, 1, -1 do   -- a released row leaves the list
			local row = kit.rows[i]
			local one = row.row
			if held(self, row) then
				if one.kit and one.kit.component then one:Release() else giveBack(self, row) end
			end
		end
		kit.rows, kit.byRow, kit.form, kit.watching, kit.busy = {}, {}, nil, nil, nil
	end,
})
