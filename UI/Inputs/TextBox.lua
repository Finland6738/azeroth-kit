-- Component: a box for one line of text (family Inputs): text, number, search, or with words before or after it. Lua 5.1. GPL-3.0. Written
-- for the kit on UI/Field.lua; the look is that of the approved page of the looks, and the cross that clears a search is that of Azeroth
-- Accord and Azeroth Unspoken (same owner, GPL-3.0).
--
-- Enter leaves the box, so that the keys are the game's again, then tells `onCommit`. Escape leaves it too; the window closes at the next
-- press. `search` has a glass, and a cross that clears it while there is something in it. A read-only box can be selected and copied, and
-- keeps nothing that is typed.
--
-- `number`: only the characters of a number are taken, a minus only when `min` is under 0 or not there, a point or a comma only when `step`
-- or `min` has decimals. Its value is a number, nil while there is none. `min` and `max` are applied when the player presses Enter or
-- leaves the box, and by the buttons; while he types, what he types is the value. The arrows up and down, and the two buttons of
-- `stepButtons`, go to the next value of the grid `min`, `min` + `step`, ... and tell onChange and onCommit.
--
-- It is as wide as `width` says or its anchors, else DEFAULT; `width` is that of the whole thing, the buttons too.
-- With `fontSize` what is written in it has a size of its own, and the box is as much higher as the letters are larger.
local _, ns = ...
-- This list may be in a folder of its own, with its own ns: it takes only the core of its version (ADR 0001, point 16).
if not (ns.Kit and ns.Kit.version == "1.1.0") then
	local found = not ns.Kit and "no core" or "the core of " .. tostring(ns.Kit.version or "an older kit")
	local function refuse() error("AzerothKit: this family is of 1.1.0 and this folder has " .. found
		.. " in ns.Kit. Set ns.Kit to the Kit of the core before its lists, with every external of the kit at one tag (ADR 0001, point 16)", 0) end
	ns.Kit = setmetatable({}, { __index = refuse, __newindex = refuse })
end
ns.Kit.Family("Inputs", ns)
local Kit = ns.Kit
local D, Behaviours, Client, Field, Registry = Kit.ThemeData, Kit.Behaviours, Kit.Client, Kit.Field, Kit.Registry
local States, Theme, Tip, Widgets = Kit.States, Kit.Theme, Kit.Tip, Kit.Widgets

local DEFAULT, NUMBER, HIDDEN = 200, 120, 40
local GAP = D.space.sm
local LEAST = 20   -- the room of the letters that the signs beside them never take

local function isNumber(self) return self.kit.variant.id == "number" end

local function decimals(number)
	local after = (string.format("%.6f", number):gsub("0+$", "")):match("%.(%d+)$")
	return after and #after or 0
end

local function rounded(options, number)
	local places = math.max(decimals(options.step), decimals(options.min or 0), decimals(options.max or 0))
	return tonumber(string.format("%." .. places .. "f", number))
end

local function within(options, number)
	if options.min then number = math.max(number, options.min) end
	if options.max then number = math.min(number, options.max) end
	return number
end

local function locked(self) return not States.CanClick(self) or self.kit.flags.readonly end

local hooks = {}

function hooks.read(self, text)
	if not isNumber(self) or Client.IsSecret(text) then return text end
	return tonumber((text:gsub(",", ".")))
end

function hooks.accept(self, text)
	if not isNumber(self) then return true end
	local options = self.kit.options
	local sign = not (options.min and options.min >= 0) and "%-?" or ""
	local point = (decimals(options.step) > 0 or decimals(options.min or 0) > 0) and "[%.,]?%d*" or ""
	return text:match("^" .. sign .. "%d*" .. point .. "$") ~= nil
end

-- A number that is left: inside its limits.
function hooks.lost(self)
	if not isNumber(self) or locked(self) then return end
	local kit = self.kit
	local text = kit.edit:GetText()
	if Client.IsSecret(text) or text == "" then return end
	local number = hooks.read(self, text)
	local inside = number and within(kit.options, number)
	if inside == number and number then return end
	Field.Write(self, inside and tostring(rounded(kit.options, inside)) or "")
	Field.Follow(self)
	Field.Take(self, inside and rounded(kit.options, inside))
end

-- What the cross and the two buttons can do now.
function hooks.after(self)
	local kit = self.kit
	local options = kit.options
	local text = kit.edit:GetText()
	if kit.cross then kit.cross:SetShown(kit.crossed and (Client.IsSecret(text) or text ~= "")) end
	if kit.less then
		local number = hooks.read(self, text)
		if Client.IsSecret(number) then number = nil end
		local off = locked(self)
		kit.less:Set("disabled", off or number ~= nil and options.min ~= nil and number <= options.min)
		kit.more:Set("disabled", off or number ~= nil and options.max ~= nil and number >= options.max)
	end
end

local function commit(self)
	local kit = self.kit
	if kit.released or locked(self) or not kit.options.onCommit then return end
	kit.options.onCommit(self, kit.options.value)
end

-- One value of the grid over (`way` 1) or under (-1) the one in the box.
local function step(self, way)
	local kit = self.kit
	if kit.released or locked(self) or not isNumber(self) then return end
	local options = kit.options
	local base = hooks.read(self, kit.edit:GetText())
	if Client.IsSecret(kit.text) or Client.IsSecret(base) then return end   -- a hidden value is not written over by a step
	local from = options.min or 0
	local number = from
	if base then
		local along = (base - from) / options.step
		number = from + (way > 0 and math.floor(along + 1e-6) + 1 or math.ceil(along - 1e-6) - 1) * options.step
	end
	number = rounded(options, within(options, number))
	Field.Write(self, tostring(number))
	Field.Follow(self)
	if Field.Take(self, number) then commit(self) end
end

local function entered(edit)
	local self = edit.kitOwner
	hooks.lost(self)
	edit:ClearFocus()
	commit(self)
end

local function arrow(edit, key)
	if Field.Give(edit.kitOwner, key) then return end
	if key == "UP" then step(edit.kitOwner, 1) elseif key == "DOWN" then step(edit.kitOwner, -1) end
end

local function less(button) step(button:GetParent(), -1) end
local function more(button) step(button:GetParent(), 1) end

-- --- the cross --------------------------------------------------------------------------------------------------------------

local CROSS = { ink = "text-2", look = { hover = { text = "text-1" } } }

local function clear(part)
	local self = part:GetParent()
	if locked(self) then return end
	Field.Write(self, "")
	Field.Follow(self)
	Field.Take(self, hooks.read(self, ""))
end

local function paintCross(part)
	local points = Theme.Size("checkbox", part:GetParent().kit.options.size).icon
	Theme.Icon(part.kit.icon, "close", points)
end

local function cross(self)
	local kit = self.kit
	if not kit.cross then
		local part = Behaviours.Part(self, CROSS, paintCross, clear)
		part.kit.icon = part:CreateTexture(nil, "ARTWORK")
		part.kit.icon:SetPoint("CENTER")
		part.kit.parts.icons = { part.kit.icon }
		Tip.Part(self, part)
		part:SetFrameLevel(kit.edit:GetFrameLevel() + 1)
		kit.cross = part
	end
	return kit.cross
end

-- --- drawn --------------------------------------------------------------------------------------------------------------------

local function buttons(self)
	local kit = self.kit
	local options = kit.options
	if not (options.stepButtons and isNumber(self)) then
		if kit.less then
			kit.less:Release()
			kit.more:Release()
			kit.less, kit.more = nil, nil
		end
		return 0
	end
	if not kit.less then
		kit.less = Widgets.IconButton(self, { icon = "remove", onClick = less })
		kit.more = Widgets.IconButton(self, { icon = "add", onClick = more })
	end
	kit.less:Set("size", options.size)
	kit.more:Set("size", options.size)
	return Theme.Size("iconButton", options.size).height
end

-- A word before or after what is written: at most a third of the box. Gives its width, 0 without it.
local function word(fontString, words, most)
	fontString:SetShown(words ~= nil)
	if words == nil then
		Theme.SetText(fontString, nil)
		return 0
	end
	fontString:SetWidth(0)
	local width = HIDDEN
	Theme.SetText(fontString, words)
	if not Client.IsSecret(words) then width = math.ceil(Client.Plain(fontString:GetStringWidth(), HIDDEN)) end
	width = math.min(width, most)
	fontString:SetWidth(width)
	return width
end

local function layout(self)
	local kit = self.kit
	if kit.busy then return end
	kit.busy = true
	local options, edit = kit.options, kit.edit
	local measures = Theme.Size("control", options.size)
	local number = isNumber(self)
	local font = number and "number" or "body-medium"
	for _, one in ipairs({ edit, kit.hint, kit.before, kit.after }) do Theme.Font(one, font, options.fontSize or options.size) end
	local high, pad, gap, icon = measures.height, measures.paddingIcon, measures.gap, measures.icon
	if options.fontSize then high = Theme.Grown(edit, font, options.size, high) end
	local room = (Registry.Room(self))
	kit.room = room
	local width = options.width or room or (number and NUMBER or DEFAULT)

	local side = buttons(self)
	local around = side > 0 and side + GAP or 0
	local box = math.max(width - 2 * around, 1)
	edit:ClearAllPoints()
	edit:SetPoint("TOPLEFT", self, "TOPLEFT", around, 0)
	edit:SetSize(box, high)

	local left, right = pad, pad
	local lead = options.icon or kit.variant.icon
	kit.icon:SetShown(lead ~= nil)
	if lead then
		Theme.Icon(kit.icon, lead, icon)
		kit.icon:ClearAllPoints()
		kit.icon:SetPoint("LEFT", edit, "LEFT", left, 0)
		left = left + icon + gap
	end
	local wide = word(kit.before, options.prefix, box / 3)
	if wide > 0 then
		kit.before:ClearAllPoints()
		kit.before:SetPoint("LEFT", edit, "LEFT", left, 0)
		left = left + wide + gap
	end
	kit.crossed = kit.variant.id == "search" and not locked(self)
	if kit.crossed then
		local part = cross(self)
		local points = Theme.Size("checkbox", options.size).icon
		part:SetSize(points + gap, high)
		part:ClearAllPoints()
		part:SetPoint("RIGHT", edit, "RIGHT", -(pad - gap / 2), 0)
		right = right + points + gap
		States.Draw(part)
	end
	wide = word(kit.after, options.suffix, box / 3)
	if wide > 0 then
		kit.after:ClearAllPoints()
		kit.after:SetPoint("RIGHT", edit, "RIGHT", -right, 0)
		right = right + wide + gap
	end
	-- the letters keep some room however narrow the box is
	local most = math.max(box - LEAST, 0)
	if left + right > most then
		local share = most / (left + right)
		left, right = left * share, right * share
	end
	edit:SetTextInsets(left, right, 0, 0)
	kit.hint:ClearAllPoints()
	kit.hint:SetPoint("LEFT", edit, "LEFT", left, 0)
	kit.hint:SetPoint("RIGHT", edit, "RIGHT", -right, 0)

	local under = Field.Under(self, high, width)
	States.Height(self, high)
	Registry.Resize(self, width, high + under)
	if kit.less then
		kit.less:ClearAllPoints()
		kit.less:SetPoint("LEFT", edit, "LEFT", -around, 0)
		kit.more:ClearAllPoints()
		kit.more:SetPoint("RIGHT", edit, "RIGHT", around, 0)
	end
	kit.busy = nil
	Field.Follow(self)
end

local function paint(self)
	local kit = self.kit
	Field.Paint(self)
	local off = kit.flags.disabled
	local faded = off and D.states.disabled.textOpacity or 1
	for _, one in ipairs({ kit.before, kit.after }) do Theme.Text(one, off and "text-1" or "text-3", faded) end
	Theme.Tint(kit.icon, off and "text-1" or "text-2", faded)
	if kit.cross then
		kit.cross.kit.flags.disabled = off
		States.Draw(kit.cross)
	end
end

local options = {
	icon = { kind = "icon" },
	prefix = { kind = "text" },
	suffix = { kind = "text" },
	min = { kind = "number" },
	max = { kind = "number" },
	step = { kind = "number", least = 0.000001, usual = 1 },
	stepButtons = { kind = "flag", usual = false },
	onCommit = { kind = "call" },
}
for name, spec in pairs(Field.options) do options[name] = spec end

Registry.Add({
	name = "TextBox", family = "Inputs",
	variants = {
		{ id = "text", fill = "surface-1", line = "outline" },
		{ id = "number", fill = "surface-1", line = "outline", font = "number" },
		{ id = "search", fill = "surface-1", line = "outline", icon = "search" },
		{ id = "with-prefix-or-suffix", fill = "surface-1", line = "outline" },
	},
	sizes = { "sm", "md" },
	behaviours = { "tooltip" },
	states = Field.states,
	look = Field.look,
	options = options,
}, {}, {
	build = function(self)
		local kit = self.kit
		local edit = CreateFrame("EditBox", nil, self)
		Field.Build(self, edit, hooks)
		edit:SetScript("OnEnterPressed", entered)
		edit:SetScript("OnArrowPressed", arrow)
		Tip.Part(self, edit)
		States.Box(self, "field", Theme.Size("control", "md").height, edit)
		kit.icon = self:CreateTexture(nil, "ARTWORK")
		kit.before, kit.after = self:CreateFontString(nil, "ARTWORK"), self:CreateFontString(nil, "ARTWORK")
		for _, one in ipairs({ kit.before, kit.after }) do
			one:SetWordWrap(false)
			one:SetMaxLines(1)
		end
		kit.before:SetJustifyH("LEFT")
		kit.after:SetJustifyH("RIGHT")
	end,
	fill = function(self, options, changed)
		Field.Fill(self, options, changed)
		layout(self)
	end,
	paint = paint,
	look = function(self)
		layout(self)
		paint(self)
	end,
	scripts = {
		OnEnter = Field.scripts.OnEnter,
		OnLeave = Field.scripts.OnLeave,
		OnMouseDown = Field.scripts.OnMouseDown,
		OnMouseUp = Field.scripts.OnMouseUp,
		OnHide = Field.scripts.OnHide,
		OnSizeChanged = function(self)
			if not self.kit.options.width and Registry.Room(self) ~= self.kit.room then
				layout(self)
				paint(self)
			end
		end,
	},
	clear = function(self)
		local kit = self.kit
		kit.busy = true
		if kit.less then
			kit.less:Release()
			kit.more:Release()
			kit.less, kit.more = nil, nil
		end
		if kit.cross then Behaviours.Rest(kit.cross) end
		Field.Clear(self)
		Theme.SetText(kit.before, nil)
		Theme.SetText(kit.after, nil)
		kit.busy, kit.crossed = nil, nil
	end,
})
