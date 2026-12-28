-- What a Dialog and a SidePanel draw (family Windows): a title with a cross, a text and the things in it, which scroll where they are higher than
-- the room there is, and the buttons, which stay in sight. Lua 5.1. GPL-3.0. Written for the kit; the look is that of the approved page.
--
--   Kit.Sheet.New(owner, kind, token, hooks)   a frame in the shape of `kind`, in the colour `token`, with an edge and a shadow. hooks,
--                                              one table for all: action(owner, action, button) a click on a button; cross(owner)
--   Kit.Sheet.Fill(sheet, options, changed, form, way)   title, text, children, actions, closable; `way` of the buttons: "flow", at the
--                                              end of a line, or "column", each as wide as the sheet. What takes the keyboard enters `form`:
--                                              the things in it first, then the buttons, then the cross
--   Kit.Sheet.Natural(sheet)                   how wide the title and the buttons are on one line
--   Kit.Sheet.Lay(sheet, width, pad, gap, most, fixed)   lays it all `width` wide, at most `most` high, or `fixed` high; gives its height
--   Kit.Sheet.Release(sheet)                   releases what it holds
--   Kit.Sheet.Children(part, list, form), Kit.Sheet.Empty(part)   only the things in it, for what has a pane of its own (Window.lua)
--
-- `sheet.kitSheet`: { buttons, fields, cross, body, row }. Children that are released with their sheet are released, as a Card does; a
-- component among them that takes the keyboard and has no `form` of its own is in that of the sheet while it is in it.
local _, ns = ...
local Kit = ns.Kit
local Client, Registry, Scroll, Theme, Widgets = Kit.Client, Kit.Registry, Kit.Scroll, Kit.Theme, Kit.Widgets

local Sheet = {}
Kit.Sheet = Sheet

local GAP = Kit.ThemeData.space.sm
local HIDDEN = 120

local function press(button)
	local sheet = button.kit.sheet
	if sheet then sheet.kitSheet.hooks.action(sheet.kitSheet.owner, button.kit.action, button) end
end

local function cross(button)
	local sheet = button.kit.sheet
	if sheet then sheet.kitSheet.hooks.cross(sheet.kitSheet.owner) end
end

function Sheet.New(owner, kind, token, hooks)
	local sheet = CreateFrame("Frame", nil, owner)
	local part = { owner = owner, hooks = hooks, fields = {}, buttons = {} }
	sheet.kitSheet = part
	local ground = sheet:CreateTexture(nil, "BACKGROUND")
	ground:SetAllPoints()
	Theme.Shape(ground, "fill", kind)
	Theme.Tint(ground, token)
	Theme.Shadow(sheet)
	Theme.Edge(sheet, kind, "border")
	part.title = sheet:CreateFontString(nil, "ARTWORK")
	part.pane = Scroll.New(sheet)
	part.text = part.pane.content:CreateFontString(nil, "ARTWORK")
	for _, one in ipairs({ part.title, part.text }) do
		one:SetWordWrap(true)
		one:SetJustifyH("LEFT")
		one:SetJustifyV("TOP")
	end
	Theme.Font(part.title, "title-large")
	Theme.Font(part.text, "body-medium")
	Theme.Text(part.title, "text-1")
	Theme.Text(part.text, "text-2")
	sheet:SetScript("OnMouseWheel", function() end)
	return sheet
end

-- --- what is in it -----------------------------------------------------------------------------------------------------------

-- The things that take the keyboard, in the order they are in, into `form`.
local function enter(list, form, out)
	for _, entry in ipairs(list or {}) do
		local one = entry.GetObjectType and entry or entry[1]
		local kit = one.kit
		local component = kit and kit.component
		if component then
			if component.options.form and not kit.options.form then
				one:Set("form", form)
				out[#out + 1] = one
			end
			if component.options.children then enter(kit.options.children, form, out) end
		end
	end
end

local function leave(part, form)
	for _, one in ipairs(part.fields) do
		if not one.kit.released and one.kit.options.form == form then one:Set("form", nil) end
	end
	part.fields = {}
end

local function release(part, key, keep)
	local one = part[key]
	if not one then return end
	part[key] = nil
	if keep then one:Set("children", {}) end   -- the addon's things are only taken out
	one:Release()
end

-- Releases the column and what is in it.
function Sheet.Empty(part)
	release(part, "body")
	part.fields = {}   -- they are released with the body, and their forms with them
	part.pane:Rest()
end

local function releaseButtons(part)
	for _, button in ipairs(part.buttons) do button.kit.action, button.kit.sheet, button.kit.heldUntil = nil, nil, nil end
	part.buttons = {}
	release(part, "row")
end

-- Puts a list of things in a column on `part.pane`, for `part.owner`; `part.fields` are those that take the keyboard. For a Window too.
function Sheet.Children(part, list, form)
	leave(part, form)
	if not (list and list[1]) then return release(part, "body", true) end
	enter(list, form, part.fields)
	list = Registry.Stretched(list)
	if part.body then
		part.body:Set("children", list)
	else
		part.body = Widgets.Layout(part.pane.content, { variant = "column", children = list })
		Registry.Hold(part.owner, part.body)
	end
end

local function setActions(sheet, options, form, way)
	local part = sheet.kitSheet
	releaseButtons(part)
	local list = options.actions
	if not (list and list[1]) then return end
	part.row = Widgets.Layout(sheet, { variant = way, justify = way == "flow" and "end" or nil, children = {} })
	Registry.Hold(part.owner, part.row)
	for i, action in ipairs(list) do
		local button = Widgets.Button(part.row, { text = action.text, variant = action.variant, onClick = press, form = form })
		button.kit.action, button.kit.sheet = action, sheet
		part.buttons[i] = button
		part.row:Add(button, way == "column" and { align = "stretch" } or nil)
	end
end

local function setCross(sheet, options, form, again)
	local part = sheet.kitSheet
	if not options.closable then
		if part.cross then
			part.cross.kit.sheet = nil
			part.cross:Release()
			part.cross = nil
		end
		return
	end
	if not part.cross then
		part.cross = Widgets.IconButton(sheet, { icon = "close", variant = "close", size = "sm", onClick = cross, form = form })
		part.cross.kit.sheet = sheet
	elseif again then   -- it is the last one Tab goes to
		part.cross:Set("form", nil)
		part.cross:Set("form", form)
	end
end

function Sheet.Fill(sheet, options, changed, form, way)
	local part = sheet.kitSheet
	if changed.title then Theme.SetText(part.title, options.title) end
	if changed.text then Theme.SetText(part.text, options.text) end
	part.hasTitle, part.hasText = options.title ~= nil, options.text ~= nil
	part.words, part.said = options.title, options.text
	local again = changed.children
	if changed.children then Sheet.Children(part, options.children, form) end
	if changed.actions or changed.children then
		setActions(sheet, options, form, way)
		again = true
	end
	if changed.closable or again then setCross(sheet, options, form, again) end
end

-- --- laid out -------------------------------------------------------------------------------------------------------------------

-- How high a text is, `width` wide.
local function measure(fontString, words, width)
	fontString:SetWidth(width)
	Theme.SetText(fontString, words)
	return math.ceil(Client.Plain(fontString:GetStringHeight(), 14))
end

function Sheet.Natural(sheet)
	local part = sheet.kitSheet
	local widest = 0
	if part.hasTitle and not Client.IsSecret(part.words) then
		part.title:SetWidth(0)
		Theme.SetText(part.title, part.words)
		widest = math.ceil(Client.Plain(part.title:GetStringWidth(), HIDDEN))
		if part.cross then widest = widest + Registry.Size(part.cross) + GAP end
	end
	local buttons = 0
	for i, button in ipairs(part.buttons) do buttons = buttons + Registry.Size(button) + (i > 1 and GAP or 0) end
	return math.max(widest, buttons)
end

-- The text and the things in it, `width` wide, on the scrolled content: how high they are.
local function middle(part, width, gap)
	local y = 0
	part.text:SetShown(part.hasText)
	if part.hasText then
		part.text:ClearAllPoints()
		part.text:SetPoint("TOPLEFT", part.pane.content, "TOPLEFT", 0, 0)
		y = measure(part.text, part.said, width)
	end
	if part.body then
		if y > 0 then y = y + gap end
		part.body:Set("width", width)
		part.body:ClearAllPoints()
		part.body:SetPoint("TOPLEFT", part.pane.content, "TOPLEFT", 0, -y)
		y = y + select(2, Registry.Size(part.body))
	end
	return y
end

function Sheet.Lay(sheet, width, pad, gap, most, fixed)
	local part = sheet.kitSheet
	local inner = math.max(width - 2 * pad, 1)

	local side, high = 0, 0
	if part.cross then side, high = Registry.Size(part.cross) end
	part.title:SetShown(part.hasTitle)
	local head = high
	if part.hasTitle then
		local tall = measure(part.title, part.words, math.max(inner - (part.cross and side + GAP or 0), 1))
		head = math.max(tall, high)
		part.title:ClearAllPoints()
		part.title:SetPoint("TOPLEFT", sheet, "TOPLEFT", pad, -(pad + (head - tall) / 2))
	end
	if part.cross then
		part.cross:ClearAllPoints()
		part.cross:SetPoint("TOPRIGHT", sheet, "TOPRIGHT", -pad, -(pad + (head - high) / 2))
	end

	local foot = 0
	if part.row then
		part.row:Set("width", inner)
		foot = select(2, Registry.Size(part.row))
	end

	local mid = middle(part, inner, gap)
	local above = head > 0 and head + (mid > 0 and gap or 0) or 0
	local below = foot > 0 and foot + ((mid > 0 or head > 0) and gap or 0) or 0
	local around = 2 * pad + above + below
	local limit, view, lane = fixed or most, mid, false
	if limit and around + mid > limit then
		view, lane = math.max(limit - around, 1), true
		mid = middle(part, math.max(inner - Scroll.LANE, 1), gap)
	end
	local height = fixed or around + view

	part.pane.frame:SetShown(mid > 0)
	part.pane:Place(pad, pad + above, inner, view, lane)
	part.pane:Length(mid)
	if part.row then
		part.row:ClearAllPoints()
		part.row:SetPoint("TOPLEFT", sheet, "TOPLEFT", pad, -(height - pad - foot))
	end
	return height
end

function Sheet.Release(sheet)
	local part = sheet.kitSheet
	releaseButtons(part)
	Sheet.Empty(part)
	if part.cross then
		part.cross.kit.sheet = nil
		part.cross:Release()
		part.cross = nil
	end
	Theme.SetText(part.title, nil)
	Theme.SetText(part.text, nil)
	part.words, part.said, part.hasTitle, part.hasText = nil, nil, false, false
end
