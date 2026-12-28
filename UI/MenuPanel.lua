-- The base of the components: the panel of a menu, a ground with the rows of its choices (Menu, Select, the menu of a button, the tabs that do
-- not fit). Lua 5.1. GPL-3.0. Written for the kit; the look is that of the approved page of the looks. From Azeroth Accord
-- (UI/Widgets/Controls.lua): as wide as its longest choice, labels that begin at one place when a choice has an icon, one line that is cut, a
-- list given again that keeps the place (issue 556). From Azeroth Unspoken (UI/Widgets/Fields.lua): the rows scroll, the keys, a choice that
-- cannot be taken, the search. From Azeroth Threatwarden (UI/Widgets/Controls.lua): why it cannot be taken. Same owner, GPL-3.0.
-- After Rows.lua, Behaviours.lua and Field.lua. It does not say where it is: Popup.lua and the component Menu do.
-- Over 500 lines: the rows, their titles, the search and the keyboard are one thing that one object keeps in step.
--
--   local panel = Kit.MenuPanel.New(parent, hooks)   a frame. `hooks`, functions of the panel, each only if it is needed:
--     pick(panel, choice, button)     a choice was pressed, with the mouse or a key
--     resized(panel)                  it needs another size: what is in it changed (a search)
--     escape(panel)                   Escape, in the field of the search
--   panel:Fill(of, again)             what it shows. With `again` the place in the list, the row of the keyboard and the search stay
--   panel:Natural()                   how wide and how high it would be, and how high it is at least: a few rows
--   panel:Lay(width, height)          as large as this: what does not fit scrolls
--   panel:Begin()                     the keyboard is on it: where it was, else on the chosen one, else on the first
--   panel:End()                       the keyboard left it
--   panel:Seen()                      the chosen one comes into sight, once it has its size
--   panel:Write()                     the player writes in the search
--   panel:Rest()                      nothing in it
-- `of`: { choices = checked by Options.Choices, chosen = { [id] = true }, size, ticks = more than one can be chosen, sort = the sign of the
-- chosen one is an arrow, visibleRows, width, least = the least width, disabled, field = Widgets.TextBox for a search }.
--
-- Of a choice it draws `icon`, `text`, `note` (a second line; for one with `disabled` it says why), `badge`, `new` (a dot) and, when it is
-- chosen, a check at the end. With `ticks` there is a box before the words and no check. `descending` = false turns the arrow of a sort up.
--
-- One with `header` (Options.Choices gives it only to a menu) is a title over those after it: small weak words in a row that neither the
-- pointer nor the keyboard reaches. A search that leaves nothing under it takes it away.
local _, ns = ...
local Kit = ns.Kit
local D, Behaviours, Class, Client, Field = Kit.ThemeData, Kit.Behaviours, Kit.Class, Kit.Client, Kit.Field
local Rows, Scroll, Settings, States, Theme = Kit.Rows, Kit.Scroll, Kit.Settings, Kit.States, Kit.Theme

local LEAST, MOST = 112, 320    -- how wide it is by itself
local ROWS, FEW = 8, 3         -- the rows seen without scrolling, and how many there are at least where the screen ends
local HIDDEN = 120              -- as wide as words the game hides
local EDGE, PAD, SIDE = 1, D.space.xs, D.space.sm
local RING = D.states.focus.ringGap + D.states.focus.ringWidth   -- the ring of a row is inside it

-- What says that a row is chosen is drawn here: the ground of a menu is a veil, not that of the state.
local LOOK = { text = "text-1", look = { disabled = { fill = false }, selected = { fill = false, text = false } } }

local Panel = Class.New("MenuPanel")

local function free(self, index)
	local choice = self.kit.shown[index]
	return choice ~= nil and not choice.header and not choice.disabled and not self.kit.of.disabled
end

-- The first row that says it is chosen and can be taken.
local function chosenRow(self)
	local kit = self.kit
	if next(kit.of.chosen) == nil then return end
	for i, choice in ipairs(kit.shown) do
		if kit.of.chosen[choice.id] and free(self, i) then return i end
	end
end

-- --- a row ------------------------------------------------------------------------------------------------------------------

local function paintRow(part)
	local kit = part.kit
	local parts, of = kit.parts, kit.panel.kit.of
	if kit.header then
		parts.ground:Hide()
		return Theme.Text(kit.label, "text-3", of.disabled and D.states.disabled.textOpacity or 1)
	end
	local chosen = kit.flags.selected
	parts.ground:SetShown(chosen and not of.ticks or false)
	Theme.Tint(parts.ground, "control-active", D.veils.menuChosen)
	local text, by = States.Pick(part, "text")
	local off = by == "disabled"
	local faded = off and D.states.disabled.textOpacity or 1
	Theme.Text(kit.label, text, faded)
	Theme.Text(kit.ending, text, faded)
	Theme.Text(kit.note, off and "text-2" or "text-3")   -- why it cannot be taken is read as well as the rest
	Theme.Tint(kit.icon, off and text or "text-2", faded)
	Theme.Tint(kit.sign, "control-active", faded)
	Theme.Tint(kit.dot, "danger", faded)
	if kit.box then
		kit.box:SetShown(of.ticks or false)
		kit.box.edge:SetShown(not chosen)
		kit.box.fill:SetShown(chosen or false)
		kit.box.mark:SetShown(chosen or false)
		Theme.Tint(kit.box.edge, off and "text-1" or kit.flags.hover and "text-2" or "outline", faded)
		Theme.Tint(kit.box.fill, off and "text-1" or "control-active", faded)
		Theme.Tint(kit.box.mark, "surface-1")
	end
end

local function clickRow(part, button)
	local panel = part.kit.panel
	if free(panel, part.kit.index) then panel.kit.hooks.pick(panel, panel.kit.shown[part.kit.index], button) end
end

local function makeRow(self, parent)
	local part = Behaviours.Part(parent, LOOK, paintRow, clickRow)
	local kit = part.kit
	kit.panel = self
	States.Box(part, "row", Theme.Size("menuRow", "md").height)
	-- the ring of the keyboard inside the row, where the pane does not cut it
	local inner = part:CreateTexture(nil, "BACKGROUND")
	inner:SetPoint("TOPLEFT", RING, -RING)
	inner:SetPoint("BOTTOMRIGHT", -RING, RING)
	kit.parts.area = inner
	kit.icon, kit.sign, kit.dot = part:CreateTexture(nil, "ARTWORK"), part:CreateTexture(nil, "ARTWORK"), part:CreateTexture(nil, "ARTWORK")
	Theme.Shape(kit.dot, "circle")
	kit.label, kit.note, kit.ending = part:CreateFontString(nil, "ARTWORK"), part:CreateFontString(nil, "ARTWORK"),
		part:CreateFontString(nil, "ARTWORK")
	for _, one in ipairs({ kit.label, kit.note, kit.ending }) do
		one:SetWordWrap(false)
		one:SetMaxLines(1)
		one:SetJustifyH("LEFT")
	end
	return part
end

-- The box of a choice of which more than one can be taken: that of a checkbox.
local function boxOf(part)
	local box = part.kit.box
	if not box then
		box = CreateFrame("Frame", nil, part)
		box.fill = box:CreateTexture(nil, "ARTWORK")
		box.fill:SetAllPoints()
		box.edge = Theme.Edge(box, "checkbox", "outline")
		box.mark = box:CreateTexture(nil, "OVERLAY")
		box.mark:SetPoint("CENTER")
		Theme.Shape(box.fill, "fill", "checkbox")
		part.kit.box = box
	end
	return box
end

-- How wide `words` are in this text: HIDDEN for those the game hides.
local function said(fontString, words)
	fontString:SetWidth(0)
	Theme.SetText(fontString, words)
	if Client.IsSecret(words) then return HIDDEN end
	return math.ceil(Client.Plain(fontString:GetStringWidth(), HIDDEN))
end

local function font(self, label, note, ending)
	local size = self.kit.of.size
	Theme.Font(label, Theme.Size("menuRow", size).font, size)
	Theme.Font(note, "label-small", size)
	Theme.Font(ending, "number", size)
end

local function signOf(self, choice)
	if not self.kit.of.sort then return "check" end
	return choice.descending == false and "arrow_upward" or "arrow_downward"
end

-- A title has its words and nothing else: what a row used for a choice before shows is hidden, and what the pointer left on it goes.
local function fillHeader(self, part, choice)
	local kit = part.kit
	local measures, flags = Theme.Size("menuRow", self.kit.of.size), kit.flags
	for _, one in ipairs({ kit.icon, kit.sign, kit.dot, kit.ending, kit.note }) do one:Hide() end
	if kit.box then kit.box:Hide() end
	flags.hover, flags.pressed, flags.selected, flags.focus = nil, nil, nil, nil
	flags.disabled = self.kit.of.disabled or nil
	Theme.Font(kit.label, "label-small", self.kit.of.size)
	kit.label:SetWidth(math.max(part:GetWidth() - 2 * measures.padding, 1))
	Theme.SetText(kit.label, choice.text)
	kit.label:ClearAllPoints()
	kit.label:SetPoint("LEFT", measures.padding, 0)
	States.Draw(part)
end

-- What a choice shows, from its two ends towards the words, which have what is left.
local function fillRow(self, part, index)
	local kit, of = part.kit, self.kit.of
	local choice = self.kit.shown[index]
	local measures = Theme.Size("menuRow", of.size)
	local gap = Theme.Size("control", of.size).gap
	local chosen = of.chosen[choice.id] or nil
	local wide = part:GetWidth()
	kit.index = index
	kit.parts.height = part:GetHeight()
	kit.header = choice.header
	part:EnableMouse(not choice.header)
	if choice.header then return fillHeader(self, part, choice) end
	font(self, kit.label, kit.note, kit.ending)

	local left, right = measures.padding, measures.padding
	if of.ticks then
		local box, sizes = boxOf(part), Theme.Size("checkbox", of.size)
		box:SetSize(sizes.height, sizes.height)
		box:ClearAllPoints()
		box:SetPoint("LEFT", left, 0)
		Theme.Icon(box.mark, "check", sizes.icon)
		left = left + sizes.height + gap
	end
	kit.icon:SetShown(choice.icon ~= nil)
	if choice.icon then
		Theme.Icon(kit.icon, choice.icon, measures.icon)
		kit.icon:ClearAllPoints()
		kit.icon:SetPoint("LEFT", left, 0)
	end
	if self.kit.icons then left = left + measures.icon + gap end

	local signed = chosen and not of.ticks
	kit.sign:SetShown(signed or false)
	if signed then
		Theme.Icon(kit.sign, signOf(self, choice), measures.icon)
		kit.sign:ClearAllPoints()
		kit.sign:SetPoint("RIGHT", -right, 0)
		right = right + measures.icon + gap
	end
	kit.ending:SetShown(choice.badge ~= nil)
	if choice.badge ~= nil then
		local width = math.min(said(kit.ending, choice.badge), math.max((wide - left - right) / 2, 1))
		kit.ending:SetWidth(width)
		kit.ending:ClearAllPoints()
		kit.ending:SetPoint("RIGHT", -right, 0)
		right = right + width + gap
	else
		Theme.SetText(kit.ending, nil)
	end
	kit.dot:SetShown(choice.new and true or false)
	if choice.new then
		local dot = Theme.Size("badge", of.size).dot
		kit.dot:SetSize(dot, dot)
		kit.dot:ClearAllPoints()
		kit.dot:SetPoint("RIGHT", -right, 0)
		right = right + dot + gap
	end

	local room = math.max(wide - left - right, 1)
	local note = choice.note
	kit.label:SetWidth(room)
	Theme.SetText(kit.label, choice.text)
	kit.label:ClearAllPoints()
	kit.note:SetShown(note ~= nil)
	Theme.SetText(kit.note, note)
	if note ~= nil then
		kit.label:SetPoint("TOPLEFT", left, -PAD)
		kit.note:SetWidth(room)
		kit.note:ClearAllPoints()
		kit.note:SetPoint("BOTTOMLEFT", left, PAD)
	else
		kit.label:SetPoint("LEFT", left, 0)
	end

	local flags = kit.flags
	flags.disabled = not free(self, index) or nil
	flags.selected = chosen
	flags.focus = self.kit.ring and index == self.kit.cursor or nil
	States.Draw(part)
end

local function repaint(self)
	self.kit.rows:Each(function(part, index)
		part.kit.flags.focus = self.kit.ring and index == self.kit.cursor or nil
		States.Draw(part)
	end)
end

-- The row comes into sight, with the title over it: the keyboard cannot go on the title to see it.
local function reveal(self, index)
	local above = self.kit.shown[index - 1]
	if above and above.header then self.kit.rows:Show(index - 1) end
	self.kit.rows:Show(index)
end

-- --- what is in it ----------------------------------------------------------------------------------------------------------

-- A text as the search compares it: without the codes of the game for a colour or a picture, and whatever its case.
local function plain(text)
	text = tostring(text):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|[rR]", ""):gsub("|T.-|t", ""):gsub("|A.-|a", "")
	return Theme.Capitals(text)
end

-- The choices that hold what was searched. One whose words the game hides stays: nobody can say that it does not.
local function sift(self)
	local kit = self.kit
	local cursor, title
	kit.shown = {}
	for _, choice in ipairs(kit.of.choices) do
		local text = choice.text
		if choice.header then
			title = choice   -- it comes with the first choice under it that stays
		elseif not kit.needle or Client.IsSecret(text) or text ~= nil and plain(text):find(kit.needle, 1, true) then
			if title then
				kit.shown[#kit.shown + 1], title = title, nil
			end
			kit.shown[#kit.shown + 1] = choice
			if choice.id == kit.cursorId then cursor = #kit.shown end
		end
	end
	kit.cursor = cursor
	if not cursor then kit.ring, kit.cursorId = nil, nil end
end

-- Measures the choices: how high each row is, and how wide the longest.
local function measure(self)
	local kit = self.kit
	local of = kit.of
	local measures, gap = Theme.Size("menuRow", of.size), Theme.Size("control", of.size).gap
	local label, note, ending = unpack(kit.probes)
	font(self, label, note, ending)
	kit.icons, kit.low = false, measures.height
	for _, choice in ipairs(of.choices) do kit.icons = kit.icons or choice.icon ~= nil end
	Theme.SetText(label, "X")
	Theme.SetText(note, "X")
	kit.tall = math.max(measures.height, 2 * PAD + math.ceil(label:GetStringHeight() + note:GetStringHeight()))

	local around = 2 * EDGE + 2 * measures.padding   -- all that is beside the words of a title
	local fixed = around + (kit.icons and measures.icon + gap or 0)
	if of.ticks then
		fixed = fixed + Theme.Size("checkbox", of.size).height + gap
	elseif next(of.chosen) ~= nil then
		fixed = fixed + measures.icon + gap
	end
	if #of.choices > (of.visibleRows or ROWS) then around, fixed = around + Scroll.LANE, fixed + Scroll.LANE end
	local most = math.max(MOST, of.least or 0)
	local wide = math.max(LEAST, of.least or 0)
	for _, choice in ipairs(of.choices) do
		if wide >= most then break end
		if choice.header then
			wide = math.max(wide, around + said(note, choice.text))   -- a title is in the letters of a note
		else
			local words = said(label, choice.text)
			if choice.note ~= nil then words = math.max(words, said(note, choice.note)) end
			if choice.badge ~= nil then words = words + gap + said(ending, choice.badge) end
			if choice.new then words = words + gap + Theme.Size("badge", of.size).dot end
			wide = math.max(wide, fixed + words)
		end
	end
	kit.wide = of.width or math.min(wide, most)
	for _, one in ipairs(kit.probes) do Theme.SetText(one, nil) end
end

-- How high the rows that are shown are: all of them, and those seen without scrolling. The list of the heights only when they differ.
local function heights(self)
	local kit = self.kit
	local list, all, seen, differ = {}, 0, 0, false
	for i, choice in ipairs(kit.shown) do
		list[i] = choice.note ~= nil and kit.tall or kit.low
		differ = differ or list[i] ~= kit.low
		all = all + list[i]
		if i <= (kit.of.visibleRows or ROWS) then seen = all end
	end
	return all, seen, differ and list or nil
end

local function head(self) return self.kit.of.field and self.kit.field:GetHeight() + 2 * PAD or 0 end

function Panel:Natural()
	local _, seen = heights(self)
	local low, around = self.kit.low, 2 * PAD + head(self)
	local high = around + math.max(seen, low)
	return self.kit.wide, high, math.min(high, around + FEW * low)
end

function Panel:Lay(width, height)
	local kit = self.kit
	local top = PAD + head(self)
	self:SetSize(width, height)
	if kit.of.field then
		kit.field:Set("width", math.max(width - 2 * SIDE, 1))
		kit.field:ClearAllPoints()
		kit.field:SetPoint("TOPLEFT", SIDE, -2 * PAD)
	end
	local all, _, list = heights(self)
	local high = math.max(height - top - PAD, 1)
	kit.pane:Place(EDGE, top, width - 2 * EDGE, high, all > high)
	kit.rows:Set(#kit.shown, kit.low, list)
	kit.pane:Answer(not kit.of.disabled)

	-- a search that finds nothing says so, with the words of the addon
	local none = kit.needle and #kit.shown == 0 and Settings.Text("KIT_NOTHING_FOUND") or nil
	kit.none:SetShown(none ~= nil)
	Theme.Font(kit.none, "body-small", kit.of.size)
	Theme.Text(kit.none, "text-3")
	kit.none:SetWidth(math.max(width - 2 * SIDE, 1))
	Theme.SetText(kit.none, none)
	kit.none:ClearAllPoints()
	kit.none:SetPoint("TOP", 0, -top - (kit.low - Client.Plain(kit.none:GetStringHeight(), 0)) / 2)
end

-- --- the search -------------------------------------------------------------------------------------------------------------

local function typed(field, text)
	local self = field:GetParent()
	local kit = self.kit
	text = not Client.IsSecret(text) and text ~= nil and plain(text):gsub("^%s+", ""):gsub("%s+$", "") or ""
	kit.needle = text ~= "" and text or nil
	kit.cursorId = nil
	sift(self)
	kit.pane:To(0)
	kit.hooks.resized(self)
end

-- Enter takes the row the keyboard is on, else the first that was found. When the menu stays, the player goes on writing.
local function entered(field)
	field:GetParent():Press()
	if field:IsVisible() then Field.Focus(field) end
end

local WITHIN = {
	UP = function(field) field:GetParent():Move(-1) end,
	DOWN = function(field) field:GetParent():Move(1) end,
	ESCAPE = function(field)
		local self = field:GetParent()
		if self.kit.hooks.escape then self.kit.hooks.escape(self) end
	end,
}

local function setField(self, again)
	local kit = self.kit
	local make = kit.of.field
	if make and not kit.field then
		kit.field = make(self, { variant = "search", onChange = typed, onCommit = entered })
		Field.Within(kit.field, WITHIN)
	end
	if not kit.field then return end
	kit.field:SetShown(make ~= nil)
	kit.field:Set({ size = kit.of.size, disabled = kit.of.disabled or false })
	kit.field:Set("placeholder", Settings.Text("KIT_SEARCH"))
	if not again then kit.field:Set("value", nil) end
end

function Panel:Write()
	if self.kit.of.field then Field.Focus(self.kit.field) end
end

-- --- the keyboard -----------------------------------------------------------------------------------------------------------

local function go(self, index)
	local kit = self.kit
	if not index then return end
	kit.cursor, kit.cursorId, kit.ring = index, kit.shown[index].id, true
	reveal(self, index)
	repaint(self)
end

local function next_(self, from, by)
	return Rows.Next(#self.kit.shown, from, by, function(index) return free(self, index) end)
end

function Panel:Begin()
	local at = self.kit.cursor
	go(self, at and free(self, at) and at or chosenRow(self) or next_(self, 0, 1))
end

-- The keyboard left it: no row has the ring.
function Panel:End()
	self.kit.ring = nil
	repaint(self)
end

-- `by` rows from where the keyboard is, else from the chosen one; or from `from`.
function Panel:Move(by, from)
	go(self, next_(self, from or self.kit.cursor or chosenRow(self) or by > 0 and 0 or #self.kit.shown + 1, by))
end

-- Presses the row the keyboard is on, or the first that was found; with neither, it only shows where the keyboard is.
function Panel:Press()
	local kit = self.kit
	local index = kit.ring and kit.cursor or kit.needle and next_(self, 0, 1)
	if not index then return self:Begin() end
	if free(self, index) then kit.hooks.pick(self, kit.shown[index], "LeftButton") end
end

local function page(self) return math.max(math.floor(self.kit.pane.high / self.kit.low) - 1, 1) end
local function press(self) self:Press() end

-- The keys of a menu: fn(panel).
local KEYS = {
	UP = function(self) self:Move(-1) end,
	DOWN = function(self) self:Move(1) end,
	PAGEUP = function(self) self:Move(-page(self)) end,
	PAGEDOWN = function(self) self:Move(page(self)) end,
	HOME = function(self) self:Move(1, 0) end,
	END = function(self) self:Move(-1, #self.kit.shown + 1) end,
	SPACE = press,
	ENTER = press,
}

-- --- made and filled --------------------------------------------------------------------------------------------------------

function Panel:Fill(of, again)
	local kit = self.kit
	kit.of = of
	if not again then
		kit.needle, kit.cursorId, kit.ring = nil, nil, nil
		kit.pane:Rest()
	end
	setField(self, again)
	if not of.field then kit.needle = nil end
	measure(self)
	sift(self)
end

function Panel:Seen()
	local index = chosenRow(self)
	if index then reveal(self, index) end
end

local EMPTY = { choices = {}, chosen = {} }

function Panel:Rest()
	local kit = self.kit
	kit.rows:Rest()
	kit.pane:Rest()
	if kit.field then
		kit.field.kit.edit:ClearFocus()
		kit.field:Hide()
	end
	kit.of, kit.shown, kit.needle, kit.cursor, kit.cursorId, kit.ring = EMPTY, {}, nil, nil, nil, nil
	kit.none:Hide()
end

local MenuPanel = { KEYS = KEYS }
Kit.MenuPanel = MenuPanel

function MenuPanel.New(parent, hooks)
	local self = Class.Put(CreateFrame("Frame", nil, parent), Panel)
	local kit = self.kit
	kit.hooks, kit.of, kit.shown = hooks, EMPTY, {}
	kit.ground = self:CreateTexture(nil, "BACKGROUND")
	kit.ground:SetAllPoints()
	Theme.Shape(kit.ground, "fill", "menu")
	Theme.Tint(kit.ground, "surface-3")
	kit.edge = Theme.Edge(self, "menu", "outline")
	kit.none = self:CreateFontString(nil, "ARTWORK")
	kit.none:SetWordWrap(true)
	kit.probes = {}
	for i = 1, 3 do
		kit.probes[i] = self:CreateFontString(nil, "ARTWORK")
		kit.probes[i]:SetWordWrap(false)
		kit.probes[i]:Hide()
	end
	kit.pane = Scroll.New(self, function(panel) panel.kit.rows:Place() end)
	kit.rows = Rows.New(self, kit.pane, makeRow, fillRow)
	self:EnableMouse(true)   -- a press between two rows stays here
	return self
end
