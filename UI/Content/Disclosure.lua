-- Component: a title that opens and closes what is under it (family Content). Lua 5.1. GPL-3.0. Written for the kit: no addon has it as a widget,
-- they draw it by hand.
--
-- The whole line of the title is pressed, with the mouse or a key; the arrow turns and the things under it come with a fade, or at once with the
-- animations off. `accordion`: opening one closes the others that are under the same parent, and a line is between each and the next one seen
-- (in the order of the Layout that holds them, else in that in which they were made). It is as wide as its anchors say, else as its
-- content. A disclosure that is released releases the components in it.
local _, ns = ...
local Kit = ns.Kit
local D, Client, Motion, Registry, States, Theme, Widgets = Kit.ThemeData, Kit.Client, Kit.Motion, Kit.Registry, Kit.States, Kit.Theme, Kit.Widgets

local HIDDEN = 120
local PAD, GAP = D.space.sm, D.space.sm
local UNDER, AFTER, IN = D.space.xs, D.space.md, D.space.xxl
local DOWN = -math.pi / 2         -- a quarter of a turn, clockwise: the arrow that points right points down

-- The accordions under `parent`, in the order they are seen: that of the Layout that holds them, else that in which they were made.
local function accordions(parent, component)
	local all = {}
	if parent.kit and parent.kit.items then
		for i, item in ipairs(parent.kit.items) do all[i] = item[1] end
	else
		all = { parent:GetChildren() }
	end
	local out = {}
	for _, one in ipairs(all) do
		local kit = one.kit
		if kit and kit.component == component and not kit.released and kit.options.variant == "accordion" then out[#out + 1] = one end
	end
	return out
end

-- The line of an accordion is between it and the next one that is seen: never under the last one.
local function lines(self)
	self.kit.line:Hide()   -- and stays so for one that is not among them
	local parent = self:GetParent()
	if not parent then return end
	local after = false
	local list = accordions(parent, self.kit.component)
	for i = #list, 1, -1 do
		list[i].kit.line:SetShown(after)
		if list[i]:IsShown() then after = true end
	end
end

local function layout(self)
	local kit = self.kit
	if kit.busy then return end
	kit.busy = true
	local options = kit.options
	local measures = Theme.Size("menuRow")
	local head, points = measures.height, measures.icon
	local room = (Registry.Room(self))
	kit.room = room
	local body = kit.body
	local shown = body ~= nil and body:IsShown()

	Theme.SetText(kit.title, "")
	kit.title:SetWidth(0)
	local said = HIDDEN
	if not Client.IsSecret(options.title) then
		Theme.SetText(kit.title, options.title)
		said = math.ceil(Client.Plain(kit.title:GetStringWidth(), HIDDEN))
	end
	local before = PAD + points + GAP
	if body then body:Set("width", room and math.max(room - IN - PAD, 1) or nil) end
	local width = room or before + said + PAD
	local height = head
	if shown then
		local wide, high = Registry.Size(body)
		if not room then width = math.max(width, IN + wide + PAD) end
		height = head + UNDER + high + AFTER
	end
	local free = math.max(width - before - PAD, 1)
	if Client.IsSecret(options.title) or said > free then kit.title:SetWidth(free) end
	Theme.SetText(kit.title, options.title)

	kit.head:SetHeight(head)
	States.Height(self, head)
	Theme.Icon(kit.arrow, "chevron_right", points)
	kit.arrow:ClearAllPoints()
	kit.arrow:SetPoint("CENTER", kit.head, "LEFT", PAD + points / 2, 0)
	kit.title:ClearAllPoints()
	kit.title:SetPoint("LEFT", kit.head, "LEFT", before, 0)
	if body then
		body:ClearAllPoints()
		body:SetPoint("TOPLEFT", self, "TOPLEFT", IN, -head - UNDER)
	end
	self:SetHitRectInsets(0, 0, 0, height - head)
	Registry.Resize(self, width, height)
	kit.busy = nil
	lines(self)
end

-- The things under it have gone.
local function collapsed(body)
	local self = body:GetParent()
	if self.kit and self.kit.component and not self.kit.released then layout(self) end
end

-- The other disclosures of the same parent that an accordion closes: those open and of the same kind.
local function others(self)
	local out = {}
	local parent = self:GetParent()
	if self.kit.variant.id ~= "accordion" or not parent then return out end
	for _, one in ipairs({ parent:GetChildren() }) do
		local kit = one ~= self and one.kit
		if kit and kit.component == self.kit.component and not kit.released and kit.options.variant == "accordion" and kit.options.open then
			out[#out + 1] = one
		end
	end
	return out
end

-- Shows or hides what is under it, with its fade and its arrow; at once the first time.
local function open(self, first)
	local kit = self.kit
	local now = kit.options.open
	Motion.Rotate(kit.arrow, now and DOWN or 0)
	if first then Motion.Finish(kit.arrow) end
	local body = kit.body
	if not body then return end
	if first then
		body:SetShown(now)
	elseif now then
		Motion.FadeIn(body)
	else
		Motion.FadeOut(body, "base", collapsed)
	end
end

local function setChildren(self, options)
	local kit = self.kit
	local list = options.children
	if not (list and list[1]) then
		local body = kit.body
		if not body then return end
		kit.body = nil
		Motion.Finish(body)
		body:Set("children", {})   -- the addon's things are only taken out
		return body:Release()
	end
	list = Registry.Stretched(list)
	if kit.body then
		kit.body:Set("children", list)
	else
		kit.body = Widgets.Layout(self, { variant = "column", children = list })
		kit.body:SetShown(options.open)
		Registry.Hold(self, kit.body)
	end
end

local Disclosure = {
	name = "Disclosure", family = "Content", kind = "Button",
	variants = { { id = "one", text = "text-1", ink = "text-2" }, { id = "accordion", text = "text-1", ink = "text-2" } },
	behaviours = { "pressable", "focusable" },
	still = true,
	look = { disabled = { fill = false } },
	options = {
		title = { kind = "text", needed = true },
		children = { kind = "children" },
		open = { kind = "flag", usual = false },
		onOpen = { kind = "call" },
		onClose = { kind = "call" },
		onClick = false,   -- it opens and closes by itself, and tells onOpen and onClose
	},
}

Registry.Add(Disclosure, {}, {
	build = function(self)
		local kit = self.kit
		kit.head = self:CreateTexture(nil, "BACKGROUND")
		kit.head:SetPoint("TOPLEFT")
		kit.head:SetPoint("TOPRIGHT")
		States.Box(self, "row", Theme.Size("menuRow").height, kit.head)
		kit.arrow, kit.title = self:CreateTexture(nil, "ARTWORK"), self:CreateFontString(nil, "ARTWORK")
		kit.title:SetWordWrap(false)
		kit.title:SetMaxLines(1)
		kit.parts.texts, kit.parts.icons = { kit.title }, { kit.arrow }
		kit.line = self:CreateTexture(nil, "ARTWORK")
		kit.line:SetPoint("BOTTOMLEFT")
		kit.line:SetPoint("BOTTOMRIGHT")
		Theme.Line(kit.line)
	end,
	fill = function(self, options, changed)
		local kit = self.kit
		local first = not kit.drawn
		kit.drawn = true
		kit.busy = true
		if changed.variant then Theme.Font(kit.title, "title-small") end
		if changed.children then setChildren(self, options) end
		if changed.open or changed.children then
			open(self, first or changed.children and not changed.open)
		end
		if options.open and (changed.open or changed.variant) then
			for _, one in ipairs(others(self)) do one:Set("open", false) end
		end
		kit.busy = nil
		layout(self)
	end,
	click = function(self)
		local options = self.kit.options
		local now = not options.open
		local closed = now and others(self) or {}
		self:Set("open", now)
		for _, one in ipairs(closed) do
			local tell = one.kit.options.onClose
			if tell then tell(one) end
		end
		local tell = now and options.onOpen or not now and options.onClose
		if tell then tell(self) end
	end,
	paint = function(self) Theme.Fill(self.kit.line, "border-subtle") end,
	look = layout,
	arrange = layout,
	placed = lines,
	drop = function(self) self.kit.body = nil end,
	scripts = {
		OnSizeChanged = function(self)
			if Registry.Room(self) ~= self.kit.room then layout(self) end
		end,
		OnShow = function(self) lines(self) end,
		OnHide = function(self)
			if self.kit.body then Motion.Finish(self.kit.body) end
			lines(self)   -- the one before may be the last one seen now
		end,
	},
	clear = function(self)
		local kit = self.kit
		kit.busy = true
		local body = kit.body
		if body then
			kit.body = nil
			Motion.Finish(body)
			body:Release()
		end
		kit.busy, kit.drawn = nil, nil
		lines(self)
		Theme.SetText(kit.title, nil)
		self:SetHitRectInsets(0, 0, 0, 0)
	end,
})
