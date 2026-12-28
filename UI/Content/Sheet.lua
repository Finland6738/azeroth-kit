-- Component: a page of text that is read: paragraphs and headings, a list with a dot in front of each line, or names and their values (family
-- Content). Lua 5.1. GPL-3.0. Written for the kit, from the sheets of Azeroth Accord and Azeroth Unspoken (UI/Widgets/Sheet.lua: a page of
-- lines that scrolls, long lines that go to a new line); same owner, GPL-3.0. The look is that of the approved page of the looks. It is
-- not what a Dialog and a SidePanel draw (UI/Windows/Sheet.lua, Kit.Sheet).
--
--   Kit.Widgets.Sheet(parent, { variant = "name-and-value", text = L["..."], rows = { { title = L["..."] }, { text = name, value = v } } })
--
-- `text` comes first, a paragraph of its own; its new lines are kept. Then one block for each of `rows`: a text, or { text, token }, is a
-- paragraph, in the variant "list" a line of the list, in "name-and-value" a paragraph across both columns; { title } is a heading;
-- { text = name, value = value } is a pair of "name-and-value". `token` is the colour of the words. A text the game hides is shown on one
-- line and never read.
--
-- It is as wide as `width` says or its anchors, else DEFAULT. Where `height` or its anchors hold it, what does not fit scrolls; else it is
-- as high as what it says. With `wrap = false` a long line is cut with "…".
local _, ns = ...
local Kit = ns.Kit
local D, Client, Options, Registry, Scroll, Theme = Kit.ThemeData, Kit.Client, Kit.Options, Kit.Registry, Kit.Scroll, Kit.Theme

local DEFAULT = 280
local BLOCK, ITEM, ACROSS, UP = D.space.sm, D.space.xs, D.space.lg, D.space.xs
local DOT = D.space.sm

local function isTable(value) return not Client.IsSecret(value) and type(value) == "table" end

local function tokenOf(token)
	if token == nil or Options.Wrong({ kind = "token" }, token) then return end
	return token
end

-- What each row is: { kind, text, value, token }.
local function blocksOf(options, variant)
	local out = {}
	if options.text ~= nil then out[1] = { kind = "paragraph", text = options.text } end
	for _, one in ipairs(options.rows or {}) do
		if not isTable(one) then
			out[#out + 1] = { kind = variant == "list" and "item" or "paragraph", text = one }
		elseif one.title ~= nil then
			out[#out + 1] = { kind = "heading", text = one.title, token = tokenOf(one.token) }
		elseif variant == "name-and-value" and one.value ~= nil then
			out[#out + 1] = { kind = "pair", text = one.text, value = one.value, token = tokenOf(one.token) }
		else
			out[#out + 1] = { kind = variant == "list" and "item" or "paragraph", text = one.text, token = tokenOf(one.token) }
		end
	end
	return out
end

-- The next font string and dot of the page, made when there are not enough.
local function word(self)
	local kit = self.kit
	kit.used = kit.used + 1
	local one = kit.words[kit.used]
	if not one then
		one = kit.pane.content:CreateFontString(nil, "ARTWORK")
		one:SetJustifyH("LEFT")
		one:SetJustifyV("TOP")
		kit.words[kit.used] = one
	end
	one:Show()
	return one
end

local function dot(self)
	local kit = self.kit
	kit.dotted = kit.dotted + 1
	local one = kit.dots[kit.dotted]
	if not one then
		one = kit.pane.content:CreateTexture(nil, "ARTWORK")
		kit.dots[kit.dotted] = one
	end
	one:Show()
	return one
end

-- Puts `text` at x, y in `wide` points, and says how high it is. A hidden text is one line: nobody can measure it.
local function write(self, one, text, font, token, x, y, wide)
	local options = self.kit.options
	Theme.Font(one, font, options.size)
	Theme.Text(one, token)
	local wraps = options.wrap and not Client.IsSecret(text)
	one:SetWordWrap(wraps)
	one:SetMaxLines(wraps and 0 or 1)
	one:SetWidth(math.max(wide, 1))
	Theme.SetText(one, text)
	one:ClearAllPoints()
	one:SetPoint("TOPLEFT", self.kit.pane.content, "TOPLEFT", x, -y)
	local _, size = one:GetFont()
	if not wraps then return size end
	return math.ceil(Client.Plain(one:GetStringHeight(), size))
end

-- The widest name, at most half the page.
local function namesOf(self, blocks, width)
	local most = math.floor((width - ACROSS) / 2)
	local wide = 0
	local probe = self.kit.probe
	for _, block in ipairs(blocks) do
		if block.kind == "pair" then
			if Client.IsSecret(block.text) then   -- nor given to the probe: its measures could stay hidden
				wide = most
			else
				Theme.Font(probe, "body-medium", self.kit.options.size)
				Theme.SetText(probe, block.text)
				wide = math.max(wide, math.ceil(Client.Plain(probe:GetStringWidth(), most)))
				Theme.SetText(probe, nil)
			end
		end
	end
	return math.min(wide, most)
end

-- Writes all the blocks in `width` points, and says how high they are.
local function writeAll(self, blocks, width)
	local kit = self.kit
	kit.used, kit.dotted = 0, 0
	local names = namesOf(self, blocks, width)
	local y, before = 0, nil
	for _, block in ipairs(blocks) do
		local kind = block.kind
		if before then
			local close = kind == "item" and before == "item" or kind == "pair" and before == "pair"
			y = y + (close and ITEM or BLOCK)
		end
		before = kind
		if kind == "heading" then
			y = y + write(self, word(self), block.text, "title-small", block.token or "text-1", 0, y, width)
		elseif kind == "item" then
			local mark = dot(self)
			Theme.Icon(mark, "fiber_manual_record", DOT, true)
			Theme.Tint(mark, "text-3")
			mark:ClearAllPoints()
			mark:SetPoint("TOPLEFT", kit.pane.content, "TOPLEFT", 0, -y - UP)
			y = y + write(self, word(self), block.text, "body-medium", block.token or "text-1", DOT + ITEM, y, width - DOT - ITEM)
		elseif kind == "pair" then
			local name = write(self, word(self), block.text, "body-medium", "text-3", 0, y, names)
			local value = write(self, word(self), block.value, "body-medium", block.token or "text-1", names + ACROSS, y,
				width - names - ACROSS)
			y = y + math.max(name, value)
		else
			y = y + write(self, word(self), block.text, "body-medium", block.token or "text-1", 0, y, width)
		end
	end
	for i = kit.used + 1, #kit.words do
		kit.words[i]:Hide()
		Theme.SetText(kit.words[i], nil)
	end
	for i = kit.dotted + 1, #kit.dots do kit.dots[i]:Hide() end
	return y
end

local function layout(self)
	local kit = self.kit
	if kit.busy then return end
	kit.busy = true
	local options, pane = kit.options, kit.pane
	local wide, tall = Registry.Room(self)
	kit.roomWidth, kit.roomHeight = wide, tall
	local width = options.width or wide or DEFAULT
	local held = options.height or tall
	local high = writeAll(self, kit.blocks, width)
	local lane = held ~= nil and high > held
	if lane then high = writeAll(self, kit.blocks, width - Scroll.LANE) end
	local height = held or math.max(high, 1)
	Registry.Resize(self, width, height)
	pane:Place(0, 0, width, height, lane)
	pane:Length(high)
	kit.busy = nil
end

Registry.Add({
	name = "Sheet", family = "Content",
	variants = { { id = "text" }, { id = "list" }, { id = "name-and-value" } },
	sizes = { "md" },
	options = {
		width = { kind = "number", least = 0 },
		height = { kind = "number", least = 0 },
		text = { kind = "text" },
		wrap = { kind = "flag", usual = true },
		rows = { kind = "list" },
	},
}, {}, {
	build = function(self)
		local kit = self.kit
		kit.pane = Scroll.New(self)
		kit.words, kit.dots, kit.blocks = {}, {}, {}
		kit.probe = self:CreateFontString(nil, "ARTWORK")
		kit.probe:SetWordWrap(false)
		kit.probe:SetAlpha(0)
		kit.probe:SetPoint("TOPLEFT")
	end,
	fill = function(self, options, changed)
		local kit = self.kit
		if changed.rows or changed.text or changed.variant then kit.blocks = blocksOf(options, kit.variant.id) end
		layout(self)
	end,
	look = layout,
	scripts = {
		OnSizeChanged = function(self)
			local width, height = Registry.Room(self)
			if width ~= self.kit.roomWidth or height ~= self.kit.roomHeight then layout(self) end
		end,
	},
	clear = function(self)
		local kit = self.kit
		kit.busy = true
		kit.pane:Rest()
		for _, one in ipairs(kit.words) do
			one:Hide()
			Theme.SetText(one, nil)
		end
		for _, one in ipairs(kit.dots) do one:Hide() end
		kit.blocks, kit.used, kit.dotted, kit.busy = {}, 0, 0, nil
	end,
})
