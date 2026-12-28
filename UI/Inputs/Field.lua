-- Component: a control with its label, the help under it and what is wrong with it (family Inputs). Lua 5.1. GPL-3.0. Written for the kit; the
-- look is that of the approved page of the looks.
--
--   Kit.Widgets.Field(parent, { text = L["Name"], required = true, hint = L["..."], children = { box } })
-- Not `ns.Kit.Field` of UI/Field.lua, what a field where the player writes does: this is `ns.Kit.Widgets.Field`.
--
-- The label `text` is over the control, with the word of a field that cannot stay empty after it when `required` (the text of the addon
-- KIT_REQUIRED, else an asterisk). `children` is the control, or more than one thing under it: what takes a width is as wide as the field, but
-- for a button, which keeps its own. Under them is `hint`, and `error` when it is words takes its place. `error` also puts the controls that
-- have the state in it (their lines turn red), and takes it back when it goes. A press on the label goes to the first control: the player
-- writes in a box, turns a checkbox or a switch, and for the others the keyboard goes on it when it is in a form.
--
-- `horizontal` has the label at the left of the control, in a column, and the hint and the error under the control. Where there is no room for
-- both, the label goes over, as in `plain`. The column is as wide as the label, or as what AlignLabel says: a Form gives the same one to its
-- horizontal fields, so that their controls are one under the other.
--
-- The keyboard passes through it: `form` goes to the controls that have none of their own. The controls are released with the field, as with a
-- Layout. It is as wide as `width` says or its anchors, else DEFAULT, and as high as what is in it, more lines for long words and larger texts.
local _, ns = ...
local Kit = ns.Kit
local D, Behaviours, Client, Field, Registry = Kit.ThemeData, Kit.Behaviours, Kit.Client, Kit.Field, Kit.Registry
local Settings, States, Theme, Widgets = Kit.Settings, Kit.States, Kit.Theme, Kit.Widgets

local DEFAULT, HIDDEN = 240, 16
local GAP = D.space.xs
local BESIDE = D.space.md              -- between the column of the label and the control
local LEAST = D.space.xxl * 4          -- the least a control beside its label has

-- Those of `list` that are still in the field: a released one is left, and one used again elsewhere has another parent.
local function held(self, list, out)
	for _, entry in ipairs(list or {}) do
		local one = entry.GetObjectType and entry or entry[1]
		local kit = one.kit
		if one:GetParent() == self.kit.body and not (kit and kit.released) then out[#out + 1] = one end
	end
	return out
end

local function controls(self) return held(self, self.kit.options.children, {}) end

-- The first control: what takes the keyboard and holds nothing.
local function firstControl(self)
	return Registry.Walk(controls(self), function(one, component)
		if component.options.form and not component.options.children then return one end
	end)
end

local function press(button)
	local self = button:GetParent()
	local control = firstControl(self)
	if not (control and States.CanClick(control)) then return end
	local spec = control.kit.component.options.value
	if control.kit.edit then
		Field.Focus(control)
	elseif spec and spec.kind == "flag" then
		Behaviours.Click(control, "LeftButton")
	elseif control.kit.form then
		control.kit.form:Focus(control)
	end
end

-- --- the error ------------------------------------------------------------------------------------------------------------

-- Takes back the state from the controls the field gave it to, those that are still as it left them.
local function unflag(self)
	for one, options in pairs(self.kit.flagged) do
		self.kit.flagged[one] = nil
		if one.kit.options == options and not one.kit.released and options.error == true then one:Set("error", nil) end
	end
end

local function flag(self)
	if not self.kit.options.error then return unflag(self) end
	Registry.Walk(controls(self), function(one, component)
		if component.options.error and not one.kit.options.error then
			self.kit.flagged[one] = one.kit.options
			one:Set("error", true)
		end
	end)
end

-- --- drawn ----------------------------------------------------------------------------------------------------------------

local function place(part, self, x, y)
	part:ClearAllPoints()
	part:SetPoint("TOPLEFT", self, "TOPLEFT", x, -y)
end

local function high(part) return select(2, Registry.Size(part)) end

-- The label and the word of a required field, `top` points under the top, in at most `width`: the word beside it while both have room, else
-- under it. `together` when the column was made for the two of them. Gives how high they are.
local function head(self, width, words, top, together)
	local kit = self.kit
	local options = kit.options
	local label, mark = kit.label, kit.mark
	mark:SetShown(words ~= nil)
	mark:Set("width", nil)   -- apart: a table carries no nil
	mark:Set("text", words)
	local wide = words and (Registry.Size(mark)) or 0
	if words and wide > width then
		mark:Set("width", width)
		wide = width
	end

	label:SetShown(options.text ~= nil)
	label:Set("width", nil)
	label:Set("text", options.text)
	local said, beside = 0, false
	if options.text ~= nil then
		said = Client.IsSecret(options.text) and width or (Registry.Size(label))
		beside = words ~= nil and (wide <= width / 2 or together and said + GAP + wide <= width)
		local room = beside and width - wide - GAP or width
		if said > room then
			said = math.max(room, 1)
			label:Set("width", said)
		end
		place(label, self, 0, top)
	end
	local y = options.text ~= nil and high(label) or 0
	if words then
		if beside then
			place(mark, self, said + GAP, top + math.max((y - high(mark)) / 2, 0))
			y = math.max(y, high(mark))
		else
			place(mark, self, 0, top + y)
			y = y + high(mark)
		end
	end
	return y
end

-- What the label needs on one line, with the word of a required field beside it: nothing without them, or when the game hides it.
local function need(self, words)
	local kit, text = self.kit, self.kit.options.text
	if Client.IsSecret(text) then return 0 end
	local out = 0
	if text ~= nil then
		kit.label:Set("width", nil)
		kit.label:Set("text", text)
		out = (Registry.Size(kit.label))
	end
	if words then
		kit.mark:Set("width", nil)
		kit.mark:Set("text", words)
		out = out + (out > 0 and GAP or 0) + (Registry.Size(kit.mark))
	end
	return out
end

-- The least the controls need beside the label: a button or a checkbox keeps its own width.
local function least(self)
	local out = LEAST
	for _, one in ipairs(controls(self)) do
		local component = one.kit and one.kit.component
		if not (component and component.options.width) or component.widthIsLeast then out = math.max(out, (Registry.Size(one))) end
	end
	return out
end

local function layout(self)
	local kit = self.kit
	if kit.busy or kit.released then return end
	if Client.Locked(self) then return Client.AfterFight(self, layout) end
	kit.busy = true
	local options = kit.options
	local room = (Registry.Room(self))
	kit.room = room
	local width = options.width or room or DEFAULT
	local words = options.required and (Settings.Text("KIT_REQUIRED") or "*") or nil

	-- where the control begins: at the left, under the label, or after the column of the label
	local column, left = 0, 0
	local horizontal = kit.variant.id == "horizontal"
	kit.need = horizontal and need(self, words) or 0
	if horizontal then
		column = math.max(kit.need, kit.column or 0)
		if column > 0 and column + BESIDE + least(self) <= width then left = column + BESIDE end
	end

	local y = 0
	if left == 0 then y = head(self, width, words, 0) end
	local over = y

	if kit.body then
		kit.body:Set("width", width - left)
		local tall = high(kit.body)
		if y > 0 and tall > 0 then y = y + GAP end
		place(kit.body, self, left, y)
		y = y + tall
	end

	-- beside: the label in the middle of the first line of the control
	local bottom = 0
	if left > 0 then
		local line = Theme.Size("control", "md").height
		if kit.body and high(kit.body) > 0 then line = math.min(line, high(kit.body)) end
		local tall = head(self, column, words, 0, true)
		local top = math.max((line - tall) / 2, 0)
		if top > 0 then head(self, column, words, top, true) end
		over, bottom = math.max(line, tall), top + tall
	end
	kit.press:ClearAllPoints()
	kit.press:SetPoint("TOPLEFT")
	kit.press:SetSize(left > 0 and column or width, math.max(over, 1))
	kit.press:SetShown(over > 0)

	local wrong = type(options.error) == "string" and options.error ~= "" and options.error or nil
	local hint = not wrong and options.hint or nil
	kit.hint:SetShown(hint ~= nil)
	if hint ~= nil then
		kit.hint:Set({ text = hint, width = width - left })
		if y > 0 then y = y + GAP end
		place(kit.hint, self, left, y)
		y = y + high(kit.hint)
	else
		kit.hint:Set("text", nil)
	end
	local _, under = States.Under(self, wrong, y > 0 and y + GAP or 0, width - left, left)
	if under > 0 then y = y + (y > 0 and GAP or 0) + under end
	y = math.max(y, bottom)

	-- not busy any more: who holds it may lay it again, with another column
	kit.busy = nil
	Registry.Resize(self, width, y > 0 and y or HIDDEN)
	if kit.need ~= (kit.told or 0) then
		kit.told = kit.need
		Registry.Retell(self)
	end
end

-- --- what is in it --------------------------------------------------------------------------------------------------------

-- What takes a width fills the field, but a button; an entry that says its own place stays as it is.
local function stretched(list)
	local out = {}
	for i, one in ipairs(list) do
		local component = one.kit and one.kit.component
		if component and component.options.width and not component.widthIsLeast then out[i] = { one, align = "stretch" } else out[i] = one end
	end
	return out
end

local function fillBody(self)
	local kit = self.kit
	local list = kit.options.children
	Registry.TakeForm(kit.given, kit.form)
	unflag(self)
	if list and list[1] then
		if kit.body then
			kit.body:Set("children", stretched(list))
		else
			kit.body = Widgets.Layout(self, { variant = "column", gap = "xs", children = stretched(list) })
			Registry.Hold(self, kit.body)
		end
	elseif kit.body then
		kit.body:Set("children", {})   -- the addon's things are only taken out
		kit.body:Release()
		kit.body = nil
	end
end

local function text(self, variant, font)
	local one = Widgets.Text(self, { variant = variant, font = font, wrap = true })
	Registry.Hold(self, one)
	return one
end

-- The texts are components: made with the field, and released with it.
local function parts(self)
	local kit = self.kit
	if kit.label then return end
	kit.label, kit.mark, kit.hint = text(self, "label", "label-medium"), text(self, "caption", "label-small"), text(self, "caption")
end

local function release(self)
	local kit = self.kit
	for _, name in ipairs({ "label", "mark", "hint", "body" }) do
		local one = kit[name]
		kit[name] = nil
		if one and not one.kit.released then one:Release() end
	end
end

-- What the label of a `horizontal` field needs of the column, nothing in `plain`: who aligns more than one asks it.
local Methods = {}

function Methods:LabelWidth()
	return self.kit.need or 0
end

-- The column of the label, at least this wide, also when the label needs less; nothing for its own.
function Methods:AlignLabel(width)
	if Registry.Gone(self) then return end
	if width == self.kit.column then return end
	self.kit.column = width
	layout(self)
end

Registry.Add({
	name = "Field", family = "Inputs",
	variants = { { id = "plain" }, { id = "horizontal" } },
	states = { "error" },
	options = {
		text = { kind = "text" },
		hint = { kind = "text" },
		required = { kind = "flag", usual = false },
		children = { kind = "children", needed = true },
		width = { kind = "number", least = 0 },
		form = { kind = "form" },
	},
}, Methods, {
	build = function(self)
		local kit = self.kit
		kit.given, kit.flagged = {}, {}
		kit.press = CreateFrame("Button", nil, self)
		kit.press:SetScript("OnClick", press)
	end,
	fill = function(self, options, changed)
		local kit = self.kit
		parts(self)
		kit.press:SetFrameLevel(self:GetFrameLevel() + 3)
		kit.busy = true
		if changed.children then fillBody(self) end
		if changed.form or changed.children then
			Registry.TakeForm(kit.given, kit.form)
			kit.form = options.form
			if kit.body then Registry.GiveForm(controls(self), kit.form, kit.given) end
		end
		if changed.error or changed.children then flag(self) end
		kit.busy = nil
		layout(self)
	end,
	arrange = layout,
	drop = function(self, child)
		local kit = self.kit
		for _, name in ipairs({ "label", "mark", "hint", "body" }) do
			if kit[name] == child then kit[name] = nil end
		end
	end,
	look = layout,
	scripts = {
		OnSizeChanged = function(self)
			if not self.kit.options.width and Registry.Room(self) ~= self.kit.room then layout(self) end
		end,
	},
	clear = function(self)
		local kit = self.kit
		kit.busy = true
		unflag(self)
		Registry.TakeForm(kit.given, kit.form)
		kit.form = nil
		release(self)
		States.Under(self, nil)
		kit.busy, kit.column, kit.need, kit.told = nil, nil, nil, nil
	end,
})
