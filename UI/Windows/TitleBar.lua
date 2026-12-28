-- Component: the top of a window (family Windows): the logo, the title, a note beside it, and its buttons at the end. Lua 5.1. GPL-3.0. Written
-- for the kit, from the title bar of Azeroth Accord (UI/Window.lua) and of Azeroth Unspoken (UI/MainWindow.lua), same owner, GPL-3.0. The look
-- is that of the approved page of the looks.
--
--   local bar = Kit.Widgets.TitleBar(frame, { title = L["TITLE"], note = L["ONLINE"], icon = "hub" })
--   bar:Add(button)     bar:Remove(button)     bar:Arrange()
--
-- A Window has one of its own (`window:TitleBar()`), which moves it and has its cross. Without `title` it says the name of the addon, without
-- `icon` it has the logo of the addon, if there is one (KitSettings). `full` is of the size `md`, or of the one of the addon; `compact` is `sm`.
--
-- When there is no room the note is cut first, then the title. What is cut, or left out, is whole in a tooltip. The buttons are never cut: `Add`
-- puts one after those that are there, before the cross. Those of the kit are released with it. It is as wide as its anchors, else as what
-- it says.
local _, ns = ...
local Kit = ns.Kit
local D, Client, Motion, Registry, Settings = Kit.ThemeData, Kit.Client, Kit.Motion, Kit.Registry, Kit.Settings
local States, Theme, Tip = Kit.States, Kit.Theme, Kit.Tip

local GAP = D.space.sm
local WIDEST = { full = 520, compact = 260 }
local SHRINKS = 4     -- how many times more the note gives way than the title
local LEAST = 24      -- a note narrower than this is left out
local HIDDEN = 120    -- as wide as words the game hides

local TitleBar = {}

local function sizeOf(self)
	local options = self.kit.options
	return rawget(options, "size") or self.kit.variant.id == "compact" and "sm" or options.size
end

-- How wide the words are on one line: 0 without any.
local function said(fontString, words)
	fontString:SetWidth(0)
	Theme.SetText(fontString, words)
	if words == nil then return 0 end
	return Client.IsSecret(words) and HIDDEN or math.ceil(Client.Plain(fontString:GetStringWidth(), HIDDEN))
end

-- The room of the title and that of the note, in `room`.
local function share(title, note, room)
	local over = title + (note > 0 and GAP + note or 0) - room
	if over <= 0 then return title, note end
	if note > 0 then
		local cut = math.min(over * SHRINKS * note / (SHRINKS * note + title), note)
		if note - cut >= LEAST then return math.max(title - over + cut, 1), note - cut end
	end
	return math.max(math.min(title, room), 1), 0
end

-- The icon, or else the logo of the addon, `pad` from the edge. Gives how much room it takes.
local function logo(self, measures, pad)
	local kit = self.kit
	local icon, picture = kit.options.icon, Settings.logo
	kit.icon:SetShown(icon ~= nil)
	kit.logo:SetShown(icon == nil and picture ~= nil)
	if icon then Theme.Icon(kit.icon, icon, measures.logo, true) end
	if picture then
		kit.logo:SetTexture(picture)
		kit.logo:SetSize(measures.logo, measures.logo)
	end
	for _, one in ipairs({ kit.icon, kit.logo }) do
		one:ClearAllPoints()
		one:SetPoint("LEFT", kit.face, "LEFT", pad, 0)
	end
	return (icon or picture) and measures.logo + GAP or 0
end

local function layout(self)
	local kit = self.kit
	if kit.busy or kit.released then return end
	kit.busy = true
	local options, size = kit.options, sizeOf(self)
	local measures = Theme.Size("titleBar", size)
	local pad = Theme.Size("window", size).padding
	kit.room = kit.wide or (Registry.Room(self))
	kit.under:SetFrameLevel(self:GetFrameLevel())
	kit.face:SetFrameLevel(self:GetFrameLevel() + 1)

	local buttons = 0
	for _, item in ipairs(kit.items) do
		if item[1]:IsShown() then buttons = buttons + GAP + (Registry.Size(item[1])) end
	end
	local left = pad + logo(self, measures, pad)
	Theme.Font(kit.title, measures.font, size)
	Theme.Font(kit.note, "number-small", size)
	local words = options.title
	if words == nil then words = Settings.name end
	local title, note = said(kit.title, words), said(kit.note, options.note)
	local around = left + buttons + pad
	local width = kit.room or math.min(around + title + (note > 0 and GAP + note or 0), WIDEST[kit.variant.id])
	local room = math.max(width - around, 1)
	if Client.IsSecret(words) then title = math.max(room - (note > 0 and GAP + note or 0), room / 2) end   -- nobody knows how long it is
	local titleRoom, noteRoom = share(title, note, room)
	local height = math.max(measures.height, math.ceil(Client.Plain(kit.title:GetStringHeight(), 0)) + D.space.xs)

	kit.title:SetWidth(titleRoom)
	kit.title:ClearAllPoints()
	kit.title:SetPoint("LEFT", kit.face, "LEFT", left, 0)
	kit.note:SetShown(noteRoom > 0)
	if noteRoom > 0 then
		kit.note:SetWidth(noteRoom)
		kit.note:ClearAllPoints()
		kit.note:SetPoint("LEFT", kit.face, "LEFT", left + titleRoom + GAP, 0)
	end
	local right = pad
	for i = #kit.items, 1, -1 do
		local item = kit.items[i][1]
		if item:IsShown() then
			item:ClearAllPoints()
			item:SetPoint("RIGHT", self, "RIGHT", -right, 0)
			right = right + (Registry.Size(item)) + GAP
		end
	end

	local whole = {}
	if titleRoom < title or Client.IsSecret(words) then whole.title = words end
	if note > noteRoom or note > 0 and Client.IsSecret(options.note) then whole[1] = options.note end
	Tip.Attach(self, (whole.title ~= nil or whole[1] ~= nil) and whole or nil)

	local radius = Theme.Radius(kit.variant.id == "compact" and "compactWindow" or "window")
	Theme.Shape(kit.layer, "fill", kit.variant.id == "compact" and "compactWindow" or "window")
	kit.layer:ClearAllPoints()
	kit.layer:SetPoint("TOPLEFT")
	kit.layer:SetPoint("BOTTOMRIGHT", 0, -radius)   -- its lower corners are out of the bar, and are not seen
	kit.busy = nil
	Registry.Resize(self, width, height)
end

-- --- its buttons ------------------------------------------------------------------------------------------------------------

local function drop(self, child)
	local items = self.kit.items
	for i = #items, 1, -1 do
		if items[i][1] == child then
			table.remove(items, i)
			child:ClearAllPoints()
			layout(self)
		end
	end
end

-- One more at the end, before what was added with `more.last` (the cross).
function TitleBar:Add(child, more)
	if Registry.Gone(self) then return end
	local items = self.kit.items
	if child:GetParent() ~= self then child:SetParent(self) end
	local at = #items + 1
	if not (more and more.last) then
		while items[at - 1] and items[at - 1].last do at = at - 1 end
	end
	table.insert(items, at, { child, last = more and more.last })
	Registry.Hold(self, child)
	layout(self)
end

-- Takes one out: it has no place on the screen until somebody gives it one.
function TitleBar:Remove(child)
	if child.kit and child.kit.holder == self then Registry.Let(child) else drop(self, child) end
end

-- Places everything again: a frame of the addon that is in it has another size, or was shown or hidden.
function TitleBar:Arrange() layout(self) end

-- --- the component ----------------------------------------------------------------------------------------------------------

Registry.Add({
	name = "TitleBar", family = "Windows",
	variants = { { id = "full" }, { id = "compact" } },
	sizes = { "sm", "md" },
	states = { "dragged" },
	options = {
		title = { kind = "text" },
		note = { kind = "text" },
		icon = { kind = "icon" },
	},
}, TitleBar, {
	build = function(self)
		local kit = self.kit
		kit.items = {}
		self:EnableMouse(true)
		kit.under, kit.face = CreateFrame("Frame", nil, self), CreateFrame("Frame", nil, self)
		kit.under:SetAllPoints()
		kit.under:SetClipsChildren(true)
		kit.face:SetAllPoints()
		kit.layer = kit.under:CreateTexture(nil, "BACKGROUND")
		Theme.Ink(kit.layer, "text-1")
		kit.layer:SetAlpha(0)
		kit.opacity = 0
		kit.icon, kit.logo = kit.face:CreateTexture(nil, "ARTWORK"), kit.face:CreateTexture(nil, "ARTWORK")
		kit.title, kit.note = kit.face:CreateFontString(nil, "ARTWORK"), kit.face:CreateFontString(nil, "ARTWORK")
		for _, one in ipairs({ kit.title, kit.note }) do
			one:SetWordWrap(false)
			one:SetMaxLines(1)
			one:SetJustifyH("LEFT")
		end
		Theme.Text(kit.title, "text-1")
		Theme.Text(kit.note, "text-3")
		Theme.Tint(kit.icon, "accent-text")
		kit.line = self:CreateTexture(nil, "ARTWORK")
		kit.line:SetPoint("BOTTOMLEFT")
		kit.line:SetPoint("BOTTOMRIGHT")
		Theme.Line(kit.line)
		Theme.Fill(kit.line, "border-subtle")
	end,
	fill = layout,
	paint = function(self)
		local kit = self.kit
		local opacity = States.Pick(self, "layer") or 0
		if opacity == kit.opacity then return end
		kit.opacity = opacity
		Motion.Fade(kit.layer, opacity, "fast")
	end,
	look = layout,
	arrange = layout,
	drop = drop,
	-- the Window it is on says how wide it is, `kit.wide`, and what a press does: `kit.grab(bar)`, `kit.let(bar)`
	scripts = {
		OnMouseDown = function(self, button)
			if button == "LeftButton" and self.kit.grab then self.kit.grab(self) end
		end,
		OnMouseUp = function(self)
			if self.kit.let then self.kit.let(self) end
		end,
		OnSizeChanged = function(self)
			if not self.kit.wide and Registry.Room(self) ~= self.kit.room then layout(self) end
		end,
	},
	clear = function(self)
		local kit = self.kit
		kit.busy = true
		for i = #kit.items, 1, -1 do
			local child = kit.items[i][1]
			local component = child.kit and child.kit.component
			if component and not child.kit.released then child:Release() else child:ClearAllPoints() end
		end
		kit.items, kit.grab, kit.let, kit.busy, kit.room, kit.wide = {}, nil, nil, nil, nil, nil
		Motion.Finish(kit.layer)
		kit.layer:SetAlpha(0)
		kit.opacity = 0
		Theme.SetText(kit.title, nil)
		Theme.SetText(kit.note, nil)
		Tip.Attach(self, nil)
	end,
})
