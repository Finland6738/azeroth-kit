-- Component: a box for a text of many lines (family Inputs). Lua 5.1. GPL-3.0. Written for the kit on UI/Field.lua and UI/Scroll.lua, from
-- the text area of Azeroth Unspoken (UI/Widgets/Fields.lua: it is as high as what is written, the line with the cursor comes into sight, a
-- read-only one keeps nothing that is typed); same owner, GPL-3.0. The look is that of the approved page of the looks.
--
-- Enter is a new line; Tab goes to the next of its form; Escape leaves it. The variant `read-only`, as the option `readonly`, keeps nothing
-- that is typed and can be selected and copied. A value the addon gives is shown from its start. It is as wide as `width` says or its
-- anchors, else DEFAULT, and as high as `height` or its anchors, else three times a control.
local _, ns = ...
local Kit = ns.Kit
local D, Client, Field, Registry, States, Theme, Scroll = Kit.ThemeData, Kit.Client, Kit.Field, Kit.Registry, Kit.States, Kit.Theme, Kit.Scroll

local DEFAULT = 260
local TALL = 3   -- usual height, in controls

-- The cursor is seen, when the box has the keyboard.
local function show(self)
	local kit = self.kit
	if kit.flags.focus and kit.top then kit.pane:Reveal(kit.top, kit.bottom) end
end

-- The box is as high as what is written, at least as high as the view.
local function fit(self)
	local kit = self.kit
	local pane, edit = kit.pane, kit.edit
	local text = edit:GetText()
	local high = pane.high
	if not Client.IsSecret(text) then
		-- a text that ends with a new line has one line more, which the client does not count without a letter in it
		kit.measure:SetText(text:sub(-1) == "\n" and text .. " " or text)
		high = math.ceil(Client.Plain(kit.measure:GetStringHeight(), high))
	end
	edit:SetHeight(math.max(high, pane.high, 1))
	pane:Length(high)
	if Client.IsSecret(text) or text == kit.fitted then return end   -- another size or look: the player stays where he scrolled
	kit.fitted = text
	show(self)
end

local hooks = { after = fit, reached = show }

-- The box follows the cursor when it is at another place of the text, and only then: a client that tells it again after the wheel or the bar
-- (not known, docs/client-facts.md, I22) would undo what the player scrolled. While he selects with the mouse the client moves the cursor by
-- itself: the box follows at the next frame, not inside its work.
local function cursor(edit, _, y, _, height)
	local self = edit.kitOwner
	local kit = self.kit
	kit.top, kit.bottom = -y, -y + height
	local at = Client.Plain(edit:GetCursorPosition())
	if at == kit.at then return end
	kit.at = at
	if not Client.MouseHeld("LeftButton") then return show(self) end
	if kit.follows then return end
	kit.follows = true
	Client.NextFrame(function()
		kit.follows = nil
		if not kit.released then show(self) end
	end)
end

local function layout(self)
	local kit = self.kit
	if kit.busy then return end
	kit.busy = true
	local options, edit, pane = kit.options, kit.edit, kit.pane
	local measures = Theme.Size("control", options.size)
	local side, pad = measures.paddingIcon, D.space.sm
	local wide, tall = Registry.Room(self)
	kit.roomWidth, kit.roomHeight = wide, tall
	local width = options.width or wide or DEFAULT
	local height = options.height or tall or TALL * measures.height

	kit.box:ClearAllPoints()
	kit.box:SetPoint("TOPLEFT", self, "TOPLEFT", 0, 0)
	kit.box:SetSize(width, height)
	for _, one in ipairs({ edit, kit.measure, kit.hint }) do Theme.Font(one, "body-medium", options.size) end
	local inner = pane:Place(side, pad, width - side - D.space.xs, math.max(height - 2 * pad, 1), true)
	edit:SetWidth(inner)
	kit.measure:SetWidth(inner)
	kit.hint:ClearAllPoints()
	kit.hint:SetPoint("TOPLEFT", self, "TOPLEFT", side, -pad)
	kit.hint:SetWidth(inner)

	local under = Field.Under(self, height, width)
	States.Height(self, height)
	Registry.Resize(self, width, height + under)
	kit.busy = nil
	Field.Follow(self)
end

local options = { height = { kind = "number", least = 0 } }
for name, spec in pairs(Field.options) do options[name] = spec end

Registry.Add({
	name = "TextArea", family = "Inputs",
	variants = { { id = "text", fill = "surface-1", line = "outline" }, { id = "read-only", fill = "surface-1", line = "outline" } },
	sizes = { "md" },
	states = Field.states,
	look = Field.look,
	options = options,
}, {}, {
	build = function(self)
		local kit = self.kit
		kit.box = CreateFrame("Frame", nil, self)
		States.Box(self, "field", nil, kit.box)
		kit.pane = Scroll.New(self)
		local edit = CreateFrame("EditBox", nil, kit.pane.content)
		edit:SetMultiLine(true)   -- before the box enters a form: there Enter is a new line
		edit:SetPoint("TOPLEFT", kit.pane.content, "TOPLEFT", 0, 0)
		Field.Build(self, edit, hooks)
		edit:SetScript("OnCursorChanged", cursor)
		kit.measure = self:CreateFontString(nil, "ARTWORK")
		kit.measure:SetJustifyH("LEFT")
		kit.measure:SetWordWrap(true)
		kit.measure:Hide()
		kit.hint:SetWordWrap(true)
		kit.hint:SetMaxLines(0)
		kit.hint:SetJustifyV("TOP")
	end,
	fill = function(self, options, changed)
		local kit = self.kit
		kit.flags.readonly = (options.readonly or kit.variant.id == "read-only") and true or nil
		Field.Fill(self, options, changed)
		kit.pane:Answer(not kit.flags.disabled)
		layout(self)
		if changed.value and not kit.edit:HasFocus() then kit.pane:To(0) end
	end,
	paint = Field.Paint,
	look = function(self)
		layout(self)
		Field.Paint(self)
	end,
	scripts = {
		OnEnter = Field.scripts.OnEnter,
		OnLeave = Field.scripts.OnLeave,
		OnMouseDown = Field.scripts.OnMouseDown,
		OnMouseUp = Field.scripts.OnMouseUp,
		OnHide = Field.scripts.OnHide,
		OnSizeChanged = function(self)
			local width, height = Registry.Room(self)
			if width ~= self.kit.roomWidth or height ~= self.kit.roomHeight then
				layout(self)
				Field.Paint(self)
			end
		end,
	},
	clear = function(self)
		local kit = self.kit
		kit.busy = true
		Field.Clear(self)
		kit.pane:Rest()
		kit.measure:SetText("")
		kit.top, kit.bottom, kit.at, kit.fitted, kit.busy = nil, nil, nil, nil, nil
	end,
})
