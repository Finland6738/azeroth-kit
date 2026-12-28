-- Component: the pages of a window, at its side, one of them chosen (family Navigation). Lua 5.1. GPL-3.0. Written for the kit, from the side menu
-- of Azeroth Accord (UI/Widgets/Core.lua: a dot for what is new unless a number takes its place, the number on the corner of the icon in the
-- narrow form, the chosen row brought into sight), same owner, GPL-3.0. The look is that of the approved page of the looks.
--
--   local pages = Kit.Widgets.Navigation(window:Content(), { choices = { { id = "bank", text = L["BANK"], icon = "account_balance", badge = 3 } },
--     value = "bank", width = 200, form = window:Form(), onChange = function(self, id) show(id) end })
--   pages:SetPoint("TOPLEFT")     pages:SetPoint("BOTTOMLEFT")
--
-- `side-menu` has the icon and the words, `icons-only` the icon, with the words in a tooltip. A choice: `badge` is a number on it, `new` a dot
-- (never taken away by the kit: the addon knows when it was seen), `note` a line in its tooltip (why it is disabled). Words that are cut are
-- whole in the tooltip.
--
-- `{ header = true, text = L["GROUP"] }` among the choices is a title over those after it: small weak words, which neither the pointer nor the
-- keyboard reaches. `icons-only` has no room for words: there it is a thin line, which still says where a group ends, and none over the first
-- row, where there is nothing to part.
--
-- It is as wide as `width` or its anchors, else 200, or the icons; as high as its anchors, else as its rows. Lower than its rows, it scrolls, and
-- the chosen one is brought into sight.
--
-- It is one stop of Tab: up, down, left, right, Home and End take the next page that can be chosen. The player's choice goes to onChange, never a
-- Set.
local _, ns = ...
local Kit = ns.Kit
local D, Behaviours, Client, Options, Registry = Kit.ThemeData, Kit.Behaviours, Kit.Client, Kit.Options, Kit.Registry
local Scroll, States, Theme, Tip, Widgets = Kit.Scroll, Kit.States, Kit.Theme, Kit.Tip, Kit.Widgets

local WIDTH, HIDDEN = 200, 60
local BETWEEN, GAP, PAD = D.space.xs, D.space.md, D.space.sm   -- PAD: beside an icon alone
local OVER, OUT = D.space.xs, D.space.md                       -- how much the number on an icon stands out of its row, above and beside
local AT = .6                                                  -- where it begins, across the row
local RULE = D.space.xs                                        -- the room of the line that stands for a title
local RING = D.states.focus.ringGap + D.states.focus.ringWidth -- the ring of a row is inside it

local LOOK = { text = "text-2", look = { disabled = { fill = false } } }

local function narrow(self) return self.kit.variant.id == "icons-only" end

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
	self:Set("value", choice.id)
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

-- --- a row ------------------------------------------------------------------------------------------------------------------

local function paintRow(part)
	local kit = part.kit
	local shape = kit.flags.selected and "chosenRow" or "row"
	Theme.Shape(kit.parts.ground, "fill", shape, kit.parts.height)
	Theme.Shape(kit.parts.layer, "fill", shape, kit.parts.height)
	local faded = kit.flags.disabled and D.states.disabled.textOpacity or 1
	Theme.Tint(kit.dot, "err", faded)
	if kit.badge then kit.badge:SetAlpha(faded) end
end

local function clickRow(part)
	local self = part.kit.menu
	take(self, self.kit.choices[part.kit.index])
end

local function make(self)
	local part = Behaviours.Part(self.kit.pane.content, LOOK, paintRow, clickRow)
	local kit = part.kit
	kit.menu = self
	States.Box(part, "row", Theme.Size("row", "md").height)
	-- the ring of the keyboard inside the row, where the area does not cut it
	local inner = part:CreateTexture(nil, "BACKGROUND")
	inner:SetPoint("TOPLEFT", RING, -RING)
	inner:SetPoint("BOTTOMRIGHT", -RING, RING)
	kit.parts.area = inner
	kit.label, kit.icon, kit.dot = part:CreateFontString(nil, "ARTWORK"), part:CreateTexture(nil, "ARTWORK"), part:CreateTexture(nil, "OVERLAY")
	kit.label:SetWordWrap(false)
	kit.label:SetMaxLines(1)
	kit.label:SetJustifyH("LEFT")
	kit.parts.texts, kit.parts.icons = { kit.label }, { kit.icon }
	Theme.Shape(kit.dot, "circle")
	return part
end

-- The number or the dot of a row: the region that is shown, or nothing.
local function news(part, choice)
	local its, badge = part.kit, choice.badge
	if badge ~= nil and not its.badge then its.badge = Widgets.Badge(part, { variant = "number", size = "md" }) end
	if its.badge then its.badge:SetShown(badge ~= nil) end
	its.dot:SetShown(badge == nil and choice.new and true or false)
	if badge ~= nil then
		local count = type(badge) == "number" and not Client.IsSecret(badge) and badge >= 0 and badge or nil
		its.badge:Set("count", count)
		its.badge:Set("text", not count and badge or nil)
		return its.badge
	end
	local side = Theme.Size("badge", "md").dot
	its.dot:SetSize(side, side)
	return its.dot:IsShown() and its.dot or nil
end

-- What a row shows, `width` wide.
local function draw(self, part, choice, filled, width)
	local its, measures = part.kit, Theme.Size("row", "md")
	local alone = narrow(self) and choice.icon ~= nil
	local pad = narrow(self) and PAD or measures.padding
	its.icon:SetShown(choice.icon ~= nil)
	local left = pad
	if choice.icon then
		Theme.Icon(its.icon, choice.icon, measures.icon, filled or nil)
		its.icon:ClearAllPoints()
		if alone then its.icon:SetPoint("CENTER") else its.icon:SetPoint("LEFT", left, 0) end
		left = left + measures.icon + GAP
	end
	local ending, right = news(part, choice), pad
	if ending then
		ending:ClearAllPoints()
		if narrow(self) then
			ending:SetPoint("TOPLEFT", width * AT, OVER)
		else
			ending:SetPoint("RIGHT", -pad, 0)
			right = right + (Registry.Size(ending)) + GAP
		end
	end

	local words = choice.text
	local cut = alone and words ~= nil
	its.label:SetShown(not alone)
	Theme.Font(its.label, "label-large", "md")
	its.label:SetWidth(0)
	Theme.SetText(its.label, not alone and words or nil)
	if not alone and words ~= nil then
		local said = Client.IsSecret(words) and HIDDEN or math.ceil(Client.Plain(its.label:GetStringWidth(), HIDDEN))
		local room = math.max(width - left - right, 1)
		cut = said > room or Client.IsSecret(words)
		its.label:SetWidth(room)
		its.label:ClearAllPoints()
		its.label:SetPoint("LEFT", left, 0)
	end
	local tip = (cut or choice.note ~= nil) and { title = cut and words or nil, choice.note } or nil
	Tip.Attach(part, tip, "right")
end

-- --- the titles -------------------------------------------------------------------------------------------------------------

-- Where each row begins under the first thing, where each title that is drawn does, and how long it all is.
local function places(self, measures)
	local kit, small = self.kit, narrow(self)
	local y, rows, heads = 0, {}, {}
	for i in ipairs(kit.choices) do
		local high = kit.titles[i] and (not small and measures.height or i > 1 and RULE)
		if high then
			heads[i] = y
			y = y + high + BETWEEN
		end
		rows[i] = y
		y = y + measures.height + BETWEEN
	end
	return rows, heads, math.max(y - BETWEEN, 1)
end

-- The title before the row `i`, `top` points down the scrolled content: words, or a line.
local function headline(self, i, top, width, measures)
	local kit, content = self.kit, self.kit.pane.content
	local head = kit.heads[i]
	if not head then
		head = { words = content:CreateFontString(nil, "ARTWORK"), line = content:CreateTexture(nil, "ARTWORK") }
		head.words:SetWordWrap(false)
		head.words:SetMaxLines(1)
		head.words:SetJustifyH("LEFT")
		kit.heads[i] = head
	end
	local small = narrow(self)
	head.words:SetShown(not small)
	head.line:SetShown(small)
	if small then
		Theme.Fill(head.line, "border-subtle")
		Theme.Line(head.line, nil, false)
		head.line:SetWidth(math.max(width - 2 * PAD, 1))
		head.line:ClearAllPoints()
		head.line:SetPoint("LEFT", content, "TOPLEFT", PAD, -(top + RULE / 2))
	else
		Theme.Font(head.words, "label-small", "md")
		head.words:SetWidth(math.max(width - 2 * measures.padding, 1))
		Theme.SetText(head.words, kit.titles[i].text)
		head.words:ClearAllPoints()
		head.words:SetPoint("LEFT", content, "TOPLEFT", measures.padding, -(top + measures.height / 2))
	end
end

local function hideHead(head)
	head.words:Hide()
	head.line:Hide()
end

-- --- all of them ------------------------------------------------------------------------------------------------------------

local function layout(self)
	local kit = self.kit
	if kit.busy then return end
	kit.busy = true
	local options, choices, pane = kit.options, kit.choices, kit.pane
	local measures = Theme.Size("row", "md")
	local wide, tall = Registry.Room(self)
	kit.roomWidth, kit.roomHeight = wide, tall
	local rows, heads, length = places(self, measures)
	local height = tall or length
	local lane = length > height + 0.5
	local width = options.width or wide or narrow(self) and measures.icon + 2 * PAD + (lane and Scroll.LANE or 0) or WIDTH
	Registry.Resize(self, width, height)

	local above, beside = narrow(self) and OVER or 0, narrow(self) and not lane and OUT or 0
	local row = pane:Place(0, -above, width + beside, height + above, lane) - beside
	local now = at(self)
	for i, choice in ipairs(choices) do
		local part = kit.rows[i] or make(self)
		kit.rows[i], part.kit.index = part, i
		part:SetSize(row, measures.height)
		part:ClearAllPoints()
		part:SetPoint("TOPLEFT", pane.content, "TOPLEFT", 0, -(above + rows[i]))
		States.Height(part, measures.height)
		draw(self, part, choice, i == now, row)
		part:Show()
	end
	for i = #choices + 1, #kit.rows do Behaviours.Rest(kit.rows[i]) end
	for _, head in pairs(kit.heads) do hideHead(head) end
	for i, top in pairs(heads) do headline(self, i, above + top, row, measures) end
	pane:Length(above + length)
	pane:Answer(not kit.flags.disabled)

	-- the chosen one comes into sight when it is another, or the room is
	local seen = now and choices[now].id
	if seen ~= kit.seen or height ~= kit.high then
		kit.seen, kit.high = seen, height
		if now then pane:Reveal(heads[now] or rows[now], above + rows[now] + measures.height) end
	end
	kit.busy = nil
end

-- The keyboard is on a row: an icon alone says its words.
local function tell(self, index)
	local kit = self.kit
	if kit.told == index then return end
	local before, part = kit.rows[kit.told], kit.rows[index]
	kit.told = index
	if before and before.kit.focusTold then before.kit.focusTold(before, false) end
	if part and part.kit.focusTold then part.kit.focusTold(part, true) end
end

local function paint(self)
	local kit = self.kit
	local can, now = States.CanClick(self), at(self)
	local first
	for i, choice in ipairs(kit.choices) do
		local flags = kit.rows[i].kit.flags
		first = first or not choice.disabled and i or nil
		flags.disabled = not can or choice.disabled or nil
		flags.selected = i == now or nil
	end
	-- the ring is on the chosen one, or on the first when none is
	local ringed = kit.flags.focus and can and (now or first) or nil
	for i in ipairs(kit.choices) do
		kit.rows[i].kit.flags.focus = i == ringed or nil
		States.Draw(kit.rows[i])
	end
	for _, head in pairs(kit.heads) do
		Theme.Text(head.words, "text-3", can and 1 or D.states.disabled.textOpacity)
	end
	tell(self, ringed)
end

Registry.Add({
	name = "Navigation", family = "Navigation", kind = "Button",
	variants = { { id = "side-menu" }, { id = "icons-only" } },
	sizes = { "md" },
	behaviours = { "disableable", "focusable" },
	options = {
		choices = { kind = "list", needed = true },
		value = { kind = "ids" },
		width = { kind = "number", least = 0 },
		onChange = { kind = "call" },
	},
}, {}, {
	build = function(self)
		self:EnableMouse(false)   -- the rows are pressed, not the room under them
		local kit = self.kit
		kit.rows, kit.choices, kit.titles, kit.heads = {}, {}, {}, {}
		kit.pane = Scroll.New(self)
	end,
	fill = function(self, options, changed)
		local kit = self.kit
		if changed.choices then
			options.choices = Options.Choices(options.choices, "Navigation", true)
			-- apart, so that the keys and the chosen one count only the pages: `titles[i]` is the one over the page `i`
			kit.choices, kit.titles = {}, {}
			for _, one in ipairs(options.choices) do
				if one.header then
					kit.titles[#kit.choices + 1] = one
				else
					kit.choices[#kit.choices + 1] = one
				end
			end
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
		UP = function(self) move(self, -1) end,
		LEFT = function(self) move(self, -1) end,
		DOWN = function(self) move(self, 1) end,
		RIGHT = function(self) move(self, 1) end,
		HOME = function(self) move(self, 1, 0) end,
		END = function(self) move(self, -1, #self.kit.choices + 1) end,
		SPACE = function(self)
			if not at(self) then move(self, 1, 0) end
		end,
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
		tell(self, nil)
		for _, part in ipairs(kit.rows) do
			Behaviours.Rest(part)
			Tip.Attach(part, nil)
			Theme.SetText(part.kit.label, nil)
		end
		for _, head in pairs(kit.heads) do
			hideHead(head)
			Theme.SetText(head.words, nil)
		end
		kit.pane:Rest()
		kit.titles = {}
		kit.choices, kit.seen, kit.high, kit.told, kit.busy = {}, nil, nil, nil, nil
		Behaviours.Enable(self, true)
	end,
})
