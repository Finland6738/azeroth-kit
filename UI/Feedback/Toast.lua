-- Component: a notice in a corner of the screen, over the game (family Feedback). Lua 5.1. GPL-3.0. Written for the kit, from the toasts of Azeroth
-- Accord (UI/Toast.lua: three on the screen and the others wait, the time stops while the pointer is on one, the boxes do not move from
-- under the pointer, the newest farthest from the corner, above the chat), same owner, GPL-3.0. The look is that of the approved page.
--
--   Kit.Widgets.Toast(nil, { variant = "warning", text = L["EVENT"] .. "\n" .. when, actions = { { text = L["VIEW"], onClick = view } } })
--
-- Made on UIParent (no parent), it is in the pile at the bottom left of the screen: at most three are seen, the others wait their turn. It
-- goes away after `seconds` (6 without it; 0, only when it is closed), and then it is **released by the kit**, so the addon does not keep
-- it: also when its cross is clicked (`onClose`), when one of its words is clicked (`onClick(toast, "LeftButton")` of the action, unless
-- that gives false, then `onClose`), and when the addon hides it. The same text and variant said again is one toast, with its time again.
-- Made on another parent it lies there, as a part of the page: no time runs, and the cross only hides it.
--
-- The first of several lines of `text` is the title. No sound, and no word of the kit. It never takes the keyboard. Each addon has its own
-- copy of the kit, and so its own pile.
local _, ns = ...
local Kit = ns.Kit
local D, Behaviours, Client, Passing, Registry, Theme = Kit.ThemeData, Kit.Behaviours, Kit.Client, Kit.Passing, Kit.Registry, Kit.Theme

local PAD, GAP, TIGHT = D.space.lg, D.space.md, D.space.xs
local SECONDS, MOST = 6, 3
local LEFT, BOTTOM, BETWEEN = D.space.xxl, 300, D.space.md   -- the place of the pile: above the chat of the default screen
local HIDDEN = 14

local ICONS = { info = "notifications", success = "check_circle", warning = "warning", danger = "error" }

-- --- the pile ---------------------------------------------------------------------------------------------------------------

local shown, waiting = {}, {}
local holder, held, base

local function hovered()
	for _, toast in ipairs(shown) do
		if Client.Plain(toast:IsMouseOver(), false) then return true end
	end
	return false
end

-- One after the other from the corner. While the pointer is on one, those that are placed do not move from under it.
local function arrange()
	held = hovered()
	local y = 0
	for _, toast in ipairs(shown) do
		local kit = toast.kit
		local _, height = Registry.Size(toast)
		if not (held and kit.offset) then kit.offset = y end
		y = math.max(y, kit.offset + height + BETWEEN)
	end
	-- a pile higher than the screen has room for begins lower
	if not (held and base) then base = math.max(math.min(BOTTOM, UIParent:GetHeight() - y), D.space.lg) end
	for _, toast in ipairs(shown) do
		toast:ClearAllPoints()
		toast:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", LEFT, base + toast.kit.offset)
	end
end

local function watch()
	if held and not hovered() then arrange() end
end

local function host()
	if not holder then
		holder = CreateFrame("Frame", nil, UIParent)
		holder:SetFrameStrata("DIALOG")   -- over the windows, under the menus and the tooltips
		holder:SetScript("OnUpdate", watch)
	end
	return holder
end

local function seconds(self) return self.kit.options.seconds or SECONDS end

local function life(self, share)
	local kit = self.kit
	kit.share = share
	kit.life:SetShown(seconds(self) > 0)
	kit.life:SetWidth(math.max((kit.wide or 1) * share, 0.001))
end

local function over(self) self:Release() end

local function run(self)
	life(self, 1)
	Passing.Start(self, seconds(self), over, { tick = life })
end

-- What is said, to know the same one.
local function said(self)
	local text = self.kit.options.text
	if Client.IsSecret(text) then return end
	return self.kit.variant.id .. "\0" .. tostring(text)
end

local function wait(self)
	self.kit.waiting = true
	self:Hide()
end

local function enter(self)
	local kit = self.kit
	kit.piled = true
	self:SetParent(host())
	local mine = said(self)
	for _, list in ipairs({ shown, waiting }) do
		for i, other in ipairs(list) do
			if mine and said(other) == mine then   -- said again: it takes the place of the first
				list[i] = self
				kit.offset = other.kit.offset
				other.kit.piled = nil
				other:Release()
				if list == waiting then return wait(self) end
				run(self)
				return arrange()
			end
		end
	end
	if #shown >= MOST then
		waiting[#waiting + 1] = self
		return wait(self)
	end
	shown[#shown + 1] = self
	run(self)
	arrange()
end

local function leave(self)
	local kit = self.kit
	if not kit.piled then return end
	kit.piled, kit.waiting, kit.offset = nil, nil, nil
	Passing.Stop(self)
	for _, list in ipairs({ shown, waiting }) do
		for i = #list, 1, -1 do
			if list[i] == self then table.remove(list, i) end
		end
	end
	while #shown < MOST and waiting[1] do
		local next_ = table.remove(waiting, 1)
		next_.kit.waiting = nil
		shown[#shown + 1] = next_
		next_:Show()
		run(next_)
	end
	arrange()
end

-- --- the player -----------------------------------------------------------------------------------------------------------------

-- The player closes it: the cross, or one of its words.
local function close(self)
	local kit = self.kit
	local options, piled = kit.options, kit.piled
	leave(self)
	self:Hide()
	if options.onClose then options.onClose(self) end
	if piled and kit.options == options and not kit.released then self:Release() end
end

local function press(self, action)
	local options = self.kit.options
	local stay
	if action.onClick then stay = action.onClick(self, "LeftButton") == false end
	if self.kit.options == options and not stay then close(self) end
end

local function paintCross(part)
	local kit = part.kit
	Theme.Icon(kit.icon, "close", Theme.Size("iconButton").icon)
	Theme.Tint(kit.icon, "alert-text")
	kit.layer:SetAlpha(kit.flags.pressed and D.states.pressed.layer or kit.flags.hover and D.states.hover.layer or 0)
end

local function clickCross(part) close(part:GetParent()) end

local function cross(self)
	local kit = self.kit
	if not kit.cross then
		local part = Behaviours.Part(self, {}, paintCross, clickCross)
		part.kit.layer = part:CreateTexture(nil, "BACKGROUND")
		part.kit.layer:SetAllPoints()
		Theme.Shape(part.kit.layer, "circle")
		Theme.Ink(part.kit.layer, "alert-text")
		part.kit.icon = part:CreateTexture(nil, "ARTWORK")
		part.kit.icon:SetPoint("CENTER")
		kit.cross = part
	end
	return kit.cross
end

-- --- drawn --------------------------------------------------------------------------------------------------------------------

local function write(fontString, words, width, y, x, self)
	fontString:SetShown(words ~= nil)
	if words == nil then
		Theme.SetText(fontString, nil)
		return 0
	end
	fontString:ClearAllPoints()
	fontString:SetPoint("TOPLEFT", self, "TOPLEFT", x, -y)
	fontString:SetWidth(width)
	Theme.SetText(fontString, words)
	return math.ceil(Client.Plain(fontString:GetStringHeight(), HIDDEN))
end

local function layout(self)
	local kit = self.kit
	local options = kit.options
	local icon = Theme.Size("iconButton").icon
	local room = (Registry.Room(self))
	kit.room = room
	local width = room or D.measures.toastWidth

	local title, body = nil, options.text
	if not Client.IsSecret(body) and body ~= nil then
		local first, rest = tostring(body):match("^([^\n]*)\n(.*)$")
		if first then title, body = first, rest end
	end

	local closable = options.closable
	local side = icon + D.space.sm
	local x = PAD + icon + GAP
	local free = math.max(width - x - PAD - (closable and side + GAP or 0), 1)
	kit.wide = free

	local y = PAD
	if title then y = y + write(kit.title, title, free, y, x, self) + TIGHT else write(kit.title, nil) end
	y = y + write(kit.text, body, free, y, x, self)

	local parts, _, high = Passing.Actions(self, options.actions, "alert-text", press)
	if parts[1] then
		y = y + D.space.sm
		local at = x
		for _, part in ipairs(parts) do
			part:ClearAllPoints()
			part:SetPoint("TOPLEFT", self, "TOPLEFT", at, -y)
			at = at + part:GetWidth() + GAP
		end
		y = y + high
	end

	local thick = Theme.Size("progress").height + Theme.ThickerBar()
	y = y + 2 * TIGHT
	kit.life:ClearAllPoints()
	kit.life:SetPoint("TOPLEFT", self, "TOPLEFT", x, -y)
	kit.life:SetHeight(thick)
	life(self, kit.piled and kit.share or 1)
	y = y + thick

	Theme.Icon(kit.icon, ICONS[kit.variant.id], icon, true)
	kit.icon:ClearAllPoints()
	kit.icon:SetPoint("TOPLEFT", PAD, -PAD)
	if closable then
		local part = cross(self)
		part:SetSize(side, side)
		part:ClearAllPoints()
		part:SetPoint("TOPRIGHT", self, "TOPRIGHT", -(PAD - D.space.xs), -(PAD - D.space.xs))
		part:Show()
		paintCross(part)
	elseif kit.cross then
		Behaviours.Rest(kit.cross)
	end
	Registry.Resize(self, width, math.max(y, PAD + icon) + PAD)
end

Registry.Add({
	name = "Toast", family = "Feedback",
	variants = { { id = "info" }, { id = "success" }, { id = "warning" }, { id = "danger" } },
	options = {
		text = { kind = "text", needed = true },
		actions = { kind = "list" },
		seconds = { kind = "number", least = 0 },
		closable = { kind = "flag", usual = true },
		onClose = { kind = "call" },
	},
}, {}, {
	build = function(self)
		local kit = self.kit
		self:EnableMouse(true)
		kit.ground = self:CreateTexture(nil, "BACKGROUND")
		kit.ground:SetAllPoints()
		Theme.Shape(kit.ground, "fill", "toast")
		Theme.Tint(kit.ground, "alert-surface")
		Theme.Shadow(self)
		Theme.Edge(self, "toast", "alert-accent", D.line.chosen)
		kit.icon = self:CreateTexture(nil, "ARTWORK")
		Theme.Tint(kit.icon, "alert-accent")
		kit.life = self:CreateTexture(nil, "ARTWORK")
		Theme.Fill(kit.life, "alert-accent")
		kit.title, kit.text = self:CreateFontString(nil, "ARTWORK"), self:CreateFontString(nil, "ARTWORK")
		for _, one in ipairs({ kit.title, kit.text }) do
			one:SetWordWrap(true)
			one:SetJustifyH("LEFT")
			one:SetJustifyV("TOP")
			Theme.Text(one, "alert-text")
		end
		Theme.Font(kit.title, "title-small")
		Theme.Font(kit.text, "body-medium")
	end,
	fill = function(self, options, changed)
		local kit = self.kit
		layout(self)
		if not kit.piled and self:GetParent() == UIParent then
			enter(self)
		elseif kit.piled and not kit.waiting then
			if changed.text or changed.seconds or changed.variant then run(self) end
			arrange()
		end
	end,
	look = function(self)
		layout(self)
		if self.kit.piled then arrange() end
	end,
	scripts = {
		OnHide = function(self)
			local kit = self.kit
			-- the addon hid it: it leaves the pile. Not what hides the whole interface, and not one that waits
			if kit.released or not kit.piled or kit.waiting or self:IsShown() then return end
			local options = kit.options
			leave(self)
			Client.NextFrame(function()
				if kit.options == options and not kit.released then self:Release() end
			end)
		end,
		OnSizeChanged = function(self)
			if Registry.Room(self) ~= self.kit.room then layout(self) end
		end,
	},
	clear = function(self)
		local kit = self.kit
		leave(self)
		Passing.Rest(self)
		if kit.cross then Behaviours.Rest(kit.cross) end
		kit.share, kit.wide, kit.piled, kit.waiting, kit.offset = nil, nil, nil, nil, nil
		Theme.SetText(kit.title, nil)
		Theme.SetText(kit.text, nil)
	end,
})
