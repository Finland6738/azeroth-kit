-- Component: a short confirmation, in the page (family Feedback): the snackbar. Lua 5.1. GPL-3.0. Written for the kit, from the snackbar of Azeroth
-- Unspoken (UI/Widgets/Controls.lua: 4 seconds, 6 for a long line, it waits under the pointer, issue 507) and the tone of that of Azeroth
-- Accord (UI/Widgets/Controls.lua); same owner, GPL-3.0. The look is that of the approved page of the looks.
--
--   Kit.Widgets.Message(window, { variant = "success", text = L["SENT"], actions = { { text = L["UNDO"], onClick = undo } } }):SetPoint("BOTTOM", 0, 16)
--
-- One line, cut. It goes away by itself (hidden, not released) after `seconds`: 4 without it, 6 from 60 characters; 0, never. The time runs
-- while it is seen, and begins again when the pointer leaves it or it is shown again. A click on one of its words calls `onClick(message,
-- "LeftButton")` of the action, and then hides it, unless that gives false. As wide as its anchors, else as its content up to the width of a
-- toast.
local _, ns = ...
local Kit = ns.Kit
local D, Client, Passing, Registry, Theme = Kit.ThemeData, Kit.Client, Kit.Passing, Kit.Registry, Kit.Theme

local PAD_X, PAD_Y, GAP = D.space.lg, D.space.md, D.space.md
local SHORT, LONG, CHARS = 4, 6, 60
local HIDDEN = 120

local ICONS = { info = "info", success = "check_circle", warning = "warning", danger = "error" }

local function seconds(self)
	local options = self.kit.options
	if options.seconds then return options.seconds end
	local text = options.text
	return not Client.IsSecret(text) and #tostring(text) >= CHARS and LONG or SHORT
end

local function gone(self) self:Hide() end

local function restart(self)
	if self.kit.released then return end
	Passing.Start(self, seconds(self), gone, { again = true })
end

local function press(self, action)
	local options = self.kit.options
	local stay
	if action.onClick then stay = action.onClick(self, "LeftButton") == false end
	if self.kit.options == options and not stay then self:Hide() end
end

local function layout(self)
	local kit = self.kit
	local options = kit.options
	local icon = Theme.Size("control").icon
	local room = (Registry.Room(self))
	kit.room = room

	local parts, wide, high = Passing.Actions(self, options.actions, "inverse-on-surface", press)
	local after = parts[1] and GAP + wide or 0

	local label = kit.label
	Theme.SetText(label, "")
	label:SetWidth(0)
	local said = HIDDEN
	if not Client.IsSecret(options.text) then
		Theme.SetText(label, options.text)
		said = math.ceil(Client.Plain(label:GetStringWidth(), HIDDEN))
	end
	local before = PAD_X + icon + GAP
	local width = room or math.min(before + said + after + PAD_X, D.measures.toastWidth)
	local free = math.max(width - before - after - PAD_X, 1)
	if Client.IsSecret(options.text) or said > free then label:SetWidth(free) end
	Theme.SetText(label, options.text)
	local height = math.max(icon, math.ceil(Client.Plain(label:GetStringHeight(), 14)), high) + 2 * PAD_Y

	Theme.Icon(kit.icon, ICONS[kit.variant.id], icon, true)
	kit.icon:ClearAllPoints()
	kit.icon:SetPoint("LEFT", PAD_X, 0)
	label:ClearAllPoints()
	label:SetPoint("LEFT", before, 0)
	local x = PAD_X
	for i = #parts, 1, -1 do
		parts[i]:ClearAllPoints()
		parts[i]:SetPoint("RIGHT", self, "RIGHT", -x, 0)
		x = x + parts[i]:GetWidth() + GAP
	end
	Registry.Resize(self, width, height)
end

local function variant(id) return { id = id } end

Registry.Add({
	name = "Message", family = "Feedback",
	variants = { variant("info"), variant("success"), variant("warning"), variant("danger") },
	options = {
		text = { kind = "text", needed = true },
		actions = { kind = "list" },
		seconds = { kind = "number", least = 0 },
	},
}, {}, {
	build = function(self)
		local kit = self.kit
		self:EnableMouse(true)   -- what is under it is not pressed through it
		kit.ground = self:CreateTexture(nil, "BACKGROUND")
		kit.ground:SetAllPoints()
		Theme.Shape(kit.ground, "fill", "snackbar")
		Theme.Tint(kit.ground, "inverse-surface")
		kit.icon = self:CreateTexture(nil, "ARTWORK")
		Theme.Tint(kit.icon, "inverse-on-surface")
		kit.label = self:CreateFontString(nil, "ARTWORK")
		kit.label:SetWordWrap(false)
		kit.label:SetMaxLines(1)
		kit.label:SetJustifyH("LEFT")
		Theme.Font(kit.label, "body-medium")
		Theme.Text(kit.label, "inverse-on-surface")
	end,
	fill = function(self, options, changed)
		layout(self)
		-- something new is said: its time begins
		if changed.text or changed.seconds or changed.variant or changed.actions then restart(self) end
	end,
	look = layout,
	scripts = {
		OnShow = restart,
		OnHide = function(self) Passing.Stop(self) end,
		OnSizeChanged = function(self)
			if Registry.Room(self) ~= self.kit.room then layout(self) end
		end,
	},
	clear = function(self)
		Passing.Rest(self)
		Theme.SetText(self.kit.label, nil)
	end,
})
