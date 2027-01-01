-- Component: the page of settings of the look, the same in every addon (family Inputs; a composition of ADR 0006). Lua 5.1. GPL-3.0. Written
-- for the kit; the look is that of the approved page of the looks, whose "Aspetto" it is.
--
--   Kit.Widgets.AppearanceForm(window:Content(), { form = window:Form() })
--
-- One row for each choice of the player (ThemeData.choices): theme, the colour of what is on, colours, high contrast, animations, glows, size of
-- the text, font, scale (with the limits the addon asks) and how what harms a unit is shown. It reads and writes only through Kit.Settings, so it
-- works with what the addon gave as `get` and `set`; a change is seen at once, and it follows one made elsewhere (another profile, a reset, a
-- second page). The themes, the palettes and the values come from the data: a new one appears by itself, a theme with its name. The scale is
-- applied when the player lets the slider go, not while he drags it, so that the
-- window under his hand does not change size on the way; a key, a notch of the wheel and a click apply it at once.
--
-- Its words are texts of the addon (docs/look.md, "The texts the kit asks"). Without one: no label or no note; a palette and a font by their
-- value in the data; yes and no by a tick and a cross.
--
-- It is as wide as `width` says or its anchors, else DEFAULT: the control is beside its words while both have room, else under them.
local _, ns = ...
local Kit = ns.Kit
local D, Client, Registry, Settings, Theme, Widgets = Kit.ThemeData, Kit.Client, Kit.Registry, Kit.Settings, Kit.Theme, Kit.Widgets

local DEFAULT, WORDS, SLIDER = 560, D.space.xxl * 4, 240
local ROWS, GAP, UNDER = D.space.md, D.space.lg, D.space.xs

-- The rows: the setting, the key of its words and of its note, in the order of the approved page.
local PAGE = {
	{ key = "theme", words = "KIT_THEME" },
	{ key = "activeColour", words = "KIT_ACTIVE_COLOUR", note = "KIT_ACTIVE_COLOUR_NOTE" },
	{ key = "palette", words = "KIT_PALETTE", note = "KIT_PALETTE_NOTE" },
	{ key = "highContrast", words = "KIT_CONTRAST", note = "KIT_CONTRAST_NOTE" },
	{ key = "animations", words = "KIT_ANIMATIONS" },
	{ key = "effects", words = "KIT_GLOWS" },
	{ key = "textSize", words = "KIT_TEXT_SIZE" },
	{ key = "font", words = "KIT_FONT" },
	{ key = "scale", words = "KIT_SCALE" },
	{ key = "harmIcons", words = "KIT_HARM_ICONS", note = "KIT_HARM_ICONS_NOTE" },
}

-- The key of the words of a value of these settings begins with this.
local PREFIXES = { palette = "KIT_PALETTE_", font = "KIT_FONT_", harmIcons = "KIT_HARM_ICONS_", activeColour = "KIT_ACTIVE_COLOUR_" }

-- The key of the words of a value: KIT_PALETTE_RED_GREEN, KIT_FONT_GAME.
local function wordOf(prefix, value) return Settings.Text(prefix .. value:upper():gsub("%-", "_")) or value end

-- The id of a choice for a value of a setting: a choice cannot be true or false.
local function idOf(value)
	if value == true then return "yes" elseif value == false then return "no" end
	return value
end

-- The choices of a setting, with the value each stands for.
local function choicesOf(key)
	local out, values, variant = {}, D.choices[key].values, "text"
	if values == "themes" then
		for _, theme in ipairs(D.themes) do out[#out + 1] = { id = theme.id, text = theme.name, value = theme.id } end
		return out, variant
	end
	if values == "palettes" then values = D.palettes end
	local yes, no = Settings.Text("KIT_YES"), Settings.Text("KIT_NO")
	for _, value in ipairs(values) do
		local choice = { id = idOf(value), value = value }
		if type(value) == "boolean" then
			if yes and no then
				choice.text = value and yes or no
			else
				choice.icon, variant = value and "check" or "close", "icon"
			end
		elseif type(value) == "number" then
			choice.text = value .. " %"
		else
			choice.text = wordOf(PREFIXES[key], value)
		end
		out[#out + 1] = choice
	end
	return out, variant
end

local function percent(value) return value .. " %" end

-- --- the player -------------------------------------------------------------------------------------------------------------

local function chosen(control, id)
	for _, choice in ipairs(control.kit.kitChoices) do
		if choice.id == id then return Settings.Set(control.kit.kitKey, choice.value) end
	end
end

local function committed(slider, value) Settings.Set(slider.kit.kitKey, value) end

-- --- what it shows -------------------------------------------------------------------------------------------------------------

local function refresh(self)
	for _, row in ipairs(self.kit.rows) do
		local value = Settings.Get(row.key)
		row.control:Set("value", row.key == "scale" and value or idOf(value))
	end
end

local function told(self, key)
	for _, row in ipairs(self.kit.rows) do
		if key == nil or key == row.key then return refresh(self) end
	end
end

-- --- drawn -----------------------------------------------------------------------------------------------------------------

local function high(part) return select(2, Registry.Size(part)) end

-- How wide the choices are on one line: laid with one anchor, they take what they need. Laid again by their own option, which is changed and
-- put back.
local function natural(self, control)
	control:ClearAllPoints()
	control:SetPoint("TOPLEFT", self, "TOPLEFT")
	control:Set("wrap", false)
	control:Set("wrap", true)
	return (Registry.Size(control))
end

local function place(part, self, x, y)
	part:ClearAllPoints()
	part:SetPoint("TOPLEFT", self, "TOPLEFT", x, -y)
end

local function arrange(self, row, width, y)
	local control, label, note = row.control, row.label, row.note
	local wide
	if row.key == "scale" then
		wide = math.min(width, SLIDER)
		control:Set("width", wide)
	else
		wide = natural(self, control)
	end
	local beside = (label or note) and wide + GAP + WORDS <= width
	local room = beside and width - wide - GAP or width
	if label then label:Set("width", room) end
	if note then note:Set("width", room) end
	local words = (label and high(label) or 0) + (note and high(note) or 0)

	local top = not beside and words > 0 and y + words + UNDER or y
	if not beside and wide > width then   -- narrow: between two anchors the choices go to more lines
		control:ClearAllPoints()
		control:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -top)
		control:SetPoint("TOPRIGHT", self, "TOPLEFT", width, -top)
		control:Set("wrap", false)
		control:Set("wrap", true)
	end
	local tall = high(control)
	local height = beside and math.max(Theme.Size("row", self.kit.options.size).withButton, words, tall) or top - y + tall

	local at = beside and y + (height - words) / 2 or y
	if label then
		place(label, self, 0, at)
		at = at + high(label)
	end
	if note then place(note, self, 0, at) end
	if beside then
		place(control, self, width - wide, y + (height - tall) / 2)
	elseif wide <= width then
		place(control, self, 0, top)
	end
	return height
end

local function layout(self)
	local kit = self.kit
	if kit.busy or kit.released then return end
	if Client.Locked(self) then return Client.AfterFight(self, layout) end
	kit.busy = true
	local room = (Registry.Room(self))
	kit.room = room
	local width = kit.options.width or room or DEFAULT
	local y = 0
	for i, row in ipairs(kit.rows) do
		y = y + (i > 1 and ROWS or 0)
		y = y + arrange(self, row, width, y)
	end
	Registry.Resize(self, width, math.max(y, 1))
	kit.busy = nil
end

-- --- made and released ----------------------------------------------------------------------------------------------------------

local function text(self, variant, words)
	if not words then return end
	local one = Widgets.Text(self, { variant = variant, text = words, size = self.kit.options.size })
	Registry.Hold(self, one)
	return one
end

local function build(self)
	local kit = self.kit
	for _, page in ipairs(PAGE) do
		local row = { key = page.key }
		row.label = text(self, "body", Settings.Text(page.words))
		row.note = text(self, "caption", page.note and Settings.Text(page.note))
		if page.key == "scale" then
			local scale = D.choices.scale
			row.control = Widgets.Range(self, { min = scale.least, max = scale.most, step = scale.step, format = percent, onCommit = committed })
		else
			local choices, variant = choicesOf(page.key)
			row.control = Widgets.ButtonGroup(self, { variant = variant, choices = choices, onChange = chosen })
			row.control.kit.kitChoices = choices
		end
		row.control.kit.kitKey = page.key
		Registry.Hold(self, row.control)
		kit.rows[#kit.rows + 1] = row
	end
end

local function release(self)
	local rows = self.kit.rows
	self.kit.rows = {}
	for _, row in ipairs(rows) do
		row.control.kit.kitKey, row.control.kit.kitChoices = nil, nil
		for _, name in ipairs({ "label", "note", "control" }) do
			local one = row[name]
			if one and not one.kit.released then one:Release() end
		end
	end
end

Registry.Add({
	name = "AppearanceForm", family = "Inputs",
	variants = { { id = "plain" } },
	sizes = { "md" },
	options = {
		width = { kind = "number", least = 0 },
		form = { kind = "form" },
	},
}, {}, {
	build = function(self) self.kit.rows = {} end,
	fill = function(self, options, changed)
		local kit = self.kit
		kit.busy = true
		if not kit.rows[1] then
			build(self)
			Settings.Listen(self, told)
			refresh(self)
			changed.form = true
		end
		if changed.form then
			for _, row in ipairs(kit.rows) do row.control:Set("form", options.form) end
		end
		kit.busy = nil
		layout(self)
	end,
	arrange = layout,
	look = layout,
	scripts = {
		OnSizeChanged = function(self)
			if not self.kit.options.width and Registry.Room(self) ~= self.kit.room then layout(self) end
		end,
	},
	clear = function(self)
		local kit = self.kit
		kit.busy = true
		Settings.Changed:Leave(self)
		release(self)
		kit.busy = nil
	end,
})
