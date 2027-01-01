-- The base of the components: what a field that is written in does (TextBox, TextArea, and those that hold one). Lua 5.1. GPL-3.0.
-- Written for the kit, from the edit box of Azeroth Accord (UI/Widgets/Core.lua: the limit in bytes cut at a whole letter, UI-05, a
-- placeholder that goes while the player writes, Escape that leaves the field) and the read-only field of Azeroth Unspoken
-- (UI/Widgets/Fields.lua: what is typed is put back at once, and the text stays selected); same owner, GPL-3.0. After Behaviours.lua.
--
-- A component makes an edit box, calls Kit.Field.Build(widget, edit, hooks) once, copies Kit.Field.options into its own and Kit.Field.states
-- into its states, takes Kit.Field.scripts for its frame, and calls Fill, Under, Paint, Hint and Clear from its own `how`. `hooks`, one table
-- for all its objects, each only if it is needed:
--   read(widget, text)    the value that `text` is (the text itself without it)
--   write(widget, value)  the text of a value the addon gives (`tostring` without it)
--   accept(widget, text)  false: what the player typed is put back
--   after(widget)         the text changed: what follows it (a counter is followed here already)
--   lost(widget)          the player left the field
--   reached(widget)       the keyboard, not the mouse, brought the player into the field: the cursor is at its end
--
-- A field inside another component (the search of a menu) keeps the letters, and gives that one the keys it has no use for:
--   Kit.Field.Within(field, { ESCAPE = fn, UP = fn, DOWN = fn })   fn(field), after Escape left the field
--   Kit.Field.Focus(field)                                         the player writes in it now
--
-- onChange hears what the player types and nothing else, never a Set; a Set with the text the field has does not move the cursor. A text the
-- game hides is put in the box if the client takes it (it does not, docs/client-facts.md, I17: the box is then empty, with no placeholder
-- and no counter), and nothing is compared with it.
local _, ns = ...
local Kit = ns.Kit
local D, Client, States, Theme, Scroll = Kit.ThemeData, Kit.Client, Kit.States, Kit.Theme, Kit.Scroll

local Field = {}
Kit.Field = Field

local GAP = D.space.sm

Field.states = { "hover", "pressed", "focus", "disabled", "readonly", "error" }

Field.options = {
	value = { kind = "text" },
	placeholder = { kind = "text" },
	maxLetters = { kind = "number", least = 0 },
	maxBytes = { kind = "number", least = 0 },
	width = { kind = "number", least = 0 },
	fontSize = { kind = "number", least = 0 },
	form = { kind = "form" },
	onChange = { kind = "call" },
	onFocus = { kind = "call" },
}

-- What the states change in the look of a field: its line, and no layer.
Field.look = { hover = { layer = 0, line = "text-2" }, pressed = { layer = 0, line = "text-1" }, focus = { layer = 0 } }

-- --- the text ---------------------------------------------------------------------------------------------------------------

function Field.Letters(text) return (select(2, text:gsub("[^\128-\191]", ""))) end

-- `text` with at most `letters` letters and `bytes` bytes, never cut inside a letter. 0 or nothing is no limit.
function Field.Cut(text, letters, bytes)
	if letters and letters > 0 and #text > letters and Field.Letters(text) > letters then
		local at = 0
		for _ = 1, letters do
			local _, last = text:find("^[%z\1-\127\194-\244][\128-\191]*", at + 1)
			at = last or at + 1
		end
		text = text:sub(1, at)
	end
	if bytes and bytes > 0 and #text > bytes then
		local at = bytes
		while at > 0 and (text:byte(at + 1) or 0) >= 128 and text:byte(at + 1) < 192 do at = at - 1 end
		text = text:sub(1, at)
	end
	return text
end

local function same(a, b)
	if Client.IsSecret(a) or Client.IsSecret(b) then return false end
	return a == b
end

-- Writes into the box, without telling anybody.
function Field.Write(self, text)
	local kit = self.kit
	kit.writing = true
	if not pcall(kit.edit.SetText, kit.edit, text) then kit.edit:SetText("") end
	kit.writing = nil
	kit.text = text
end

-- The value of the addon into the box.
function Field.Apply(self)
	local kit = self.kit
	local options, edit, hooks = kit.options, kit.edit, kit.hooks
	local value = options.value
	local text = value
	if value == nil then
		text = ""
	elseif not Client.IsSecret(value) then
		text = hooks.write and hooks.write(self, value) or tostring(value)
		local cut = Field.Cut(text, options.maxLetters, options.maxBytes)
		if cut ~= text then
			text = cut
			options.value = hooks.read and hooks.read(self, cut) or cut
		end
	end
	if not same(edit:GetText(), text) then
		Field.Write(self, text)
		if not edit:HasFocus() then edit:SetCursorPosition(0) end   -- the start of a long text is seen
	end
	kit.text = text
end

-- A value the player chose: kept, then `onChange`.
function Field.Take(self, value)
	local options = self.kit.options
	if same(options.value, value) then return false end
	options.value = value
	if options.onChange then options.onChange(self, value) end
	return true
end

-- What follows a change of the text: the placeholder, the counter, what the component adds.
local function follow(self)
	Field.Hint(self)
	Field.Count(self)
	if self.kit.hooks.after then self.kit.hooks.after(self) end
end
Field.Follow = follow

-- What the player just wrote is taken back, and the cursor is where he wrote it.
local function refuse(self, text)
	local kit = self.kit
	local old = kit.text or ""
	local at = kit.edit:GetCursorPosition()
	Field.Write(self, old)
	local had = Client.IsSecret(old) and 0 or #old   -- of a hidden text the box holds nothing
	kit.edit:SetCursorPosition(math.max(at - math.max(#text - had, 0), 0))
end

local function typed(edit, byUser)
	local self = edit.kitOwner
	local kit = self.kit
	if kit.writing or kit.released then return end
	if not byUser then return follow(self) end
	local text = edit:GetText()
	if kit.flags.disabled or kit.flags.readonly then   -- nothing typed stays
		Field.Write(self, kit.text or "")
		if kit.flags.readonly then edit:HighlightText() end
		return follow(self)
	end
	if Client.IsSecret(text) then
		kit.text = text
		return follow(self)
	end
	local hooks, options = kit.hooks, kit.options
	if hooks.accept and not hooks.accept(self, text) then
		refuse(self, text)
		return follow(self)
	end
	local cut = Field.Cut(text, nil, options.maxBytes)   -- the letters are the client's
	if cut ~= text then
		local at = edit:GetCursorPosition()
		if at < #text then   -- written inside the text: what was written goes, not the end of what was there
			refuse(self, text)
			return follow(self)
		end
		Field.Write(self, cut)
		text = cut
	end
	kit.text = text
	follow(self)
	local value = text
	if hooks.read then value = hooks.read(self, text) end
	Field.Take(self, value)
end

-- --- the keyboard and the pointer ---------------------------------------------------------------------------------------

local function gained(edit)
	local self = edit.kitOwner
	local kit = self.kit
	if kit.released then return end
	if kit.flags.disabled then return edit:ClearFocus() end
	kit.flags.focus = true
	-- the keyboard, not the pointer, brought the player here: he goes on from the end
	local text = edit:GetText()
	local byMouse = kit.over.edit or Client.MouseHeld("LeftButton") and Client.Plain(edit:IsMouseOver(), false)
	if not byMouse and not Client.IsSecret(text) then
		edit:SetCursorPosition(#text)
		if kit.hooks.reached then kit.hooks.reached(self) end
	end
	if kit.flags.readonly then edit:HighlightText() end
	Field.Hint(self)
	States.Draw(self)
	-- a page that moves under a press would choose other words than those pressed: after it
	if byMouse and Client.MouseHeld("LeftButton") then kit.reveal = true else Scroll.Reveal(self) end
	if kit.focusTold then kit.focusTold(self, true) end
	if kit.options.onFocus then kit.options.onFocus(self, true) end
end

local function lost(edit)
	local self = edit.kitOwner
	local kit = self.kit
	if not kit.flags.focus then return end
	kit.flags.focus = nil
	edit:HighlightText(0, 0)
	if kit.released then return end
	if kit.hooks.lost then kit.hooks.lost(self) end
	Field.Hint(self)
	States.Draw(self)
	if kit.focusTold then kit.focusTold(self, false) end
	if kit.options.onFocus then kit.options.onFocus(self, false) end
end

local function over(self, part, on)
	local kit = self.kit
	kit.over[part] = on or nil
	States.Put(self, "hover", next(kit.over) ~= nil)
end

function Field.Within(self, keys) self.kit.within = keys end
function Field.Focus(self) self.kit.edit:SetFocus() end

-- Gives a key to what holds the field. Whether it took it.
function Field.Give(self, key)
	local fn = self.kit.within and self.kit.within[key]
	if fn then fn(self) end
	return fn ~= nil
end

local function escape(edit)
	edit:ClearFocus()
	Field.Give(edit.kitOwner, "ESCAPE")
end
local function editEnter(edit) over(edit.kitOwner, "edit", true) end
local function editLeave(edit) over(edit.kitOwner, "edit", false) end

local function press(self, button)
	if button == "LeftButton" and States.CanClick(self) then States.Put(self, "pressed", true) end
end
local function editDown(edit, button) press(edit.kitOwner, button) end
-- `kit.whole`: a click leaves the whole text chosen, not a place of the cursor (a box to copy).
local function editUp(edit)
	local self = edit.kitOwner
	if self.kit.whole then edit:HighlightText() end
	States.Put(self, "pressed", false)
	if self.kit.reveal then
		self.kit.reveal = nil
		Scroll.Reveal(self)
	end
end

-- The scripts of the frame around the box: a press on the room around it goes into it.
Field.scripts = {
	OnEnter = function(self) over(self, "frame", true) end,
	OnLeave = function(self) over(self, "frame", false) end,
	OnMouseDown = function(self, button)
		press(self, button)
		if button == "LeftButton" and States.CanClick(self) then self.kit.edit:SetFocus() end
	end,
	OnMouseUp = function(self) States.Put(self, "pressed", false) end,
	OnHide = function(self)
		local kit = self.kit
		kit.over = {}
		kit.flags.hover, kit.flags.pressed = nil, nil
		States.Draw(self)
	end,
}

-- --- built, filled, drawn -------------------------------------------------------------------------------------------------

function Field.Build(self, edit, hooks)
	local kit = self.kit
	kit.edit, kit.hooks, kit.over = edit, hooks, {}
	edit.kitOwner = self
	edit:SetAutoFocus(false)
	edit:SetAltArrowKeyMode(false)
	edit:HighlightText(0, 0)
	edit:SetScript("OnTextChanged", typed)
	edit:SetScript("OnEditFocusGained", gained)
	edit:SetScript("OnEditFocusLost", lost)
	edit:SetScript("OnEscapePressed", escape)
	edit:SetScript("OnEnter", editEnter)
	edit:SetScript("OnLeave", editLeave)
	edit:SetScript("OnMouseDown", editDown)
	edit:SetScript("OnMouseUp", editUp)
	kit.hint = self:CreateFontString(nil, "OVERLAY")
	kit.hint:SetJustifyH("LEFT")
	kit.hint:SetWordWrap(false)
	kit.hint:SetMaxLines(1)
	kit.counter = self:CreateFontString(nil, "ARTWORK")
	kit.counter:SetJustifyH("RIGHT")
	-- a font before the first words: the component gives them theirs at each layout
	Theme.Font(kit.hint, "body-medium")
	Theme.Font(kit.counter, "number-small")
	self:EnableMouse(true)
end

-- The options of a field, after what the component set of its own.
function Field.Fill(self, options, changed)
	local kit = self.kit
	local edit = kit.edit
	if changed.maxLetters then edit:SetMaxLetters(options.maxLetters or 0) end
	if changed.value or changed.maxLetters or changed.maxBytes then Field.Apply(self) end
	if changed.placeholder then Theme.SetText(kit.hint, options.placeholder) end
	local can = not kit.flags.disabled
	edit:SetEnabled(can)
	if not can and edit:HasFocus() then edit:ClearFocus() end
	if changed.form and kit.form ~= options.form then
		if kit.form then kit.form:Remove(edit) end
		kit.form = options.form
		if kit.form then kit.form:Add(edit) end
	end
end

function Field.Hint(self)
	local kit = self.kit
	local text = kit.edit:GetText()
	local empty = not Client.IsSecret(self.kit.text) and not Client.IsSecret(text) and text == ""
	kit.hint:SetShown(empty and not kit.flags.focus and kit.options.placeholder ~= nil)
end

-- How many letters of how many, or bytes: nothing without a limit, and nothing of a text the game hides.
local function counted(self)
	local options = self.kit.options
	local text = self.kit.edit:GetText()
	local most = (options.maxLetters or 0) > 0 and options.maxLetters
	local bytes = not most and (options.maxBytes or 0) > 0 and options.maxBytes
	if Client.IsSecret(self.kit.text) or Client.IsSecret(text) or not (most or bytes) then return end
	return most and Field.Letters(text) or #text, most or bytes
end

function Field.Count(self)
	local count, most = counted(self)
	local counter = self.kit.counter
	counter:SetShown(count ~= nil)
	Theme.SetText(counter, count and count .. "/" .. most or "")
end

-- What is under the box, `top` points down, in `width`: the words of an error and the counter. Gives how high it all is, with the room
-- over it; 0 without anything.
function Field.Under(self, top, width)
	local kit = self.kit
	local options, counter = kit.options, kit.counter
	local count, most = counted(self)
	local wide, high = 0, 0
	Theme.Font(counter, "number-small", States.SmallSize(options))
	if count then
		counter:SetWidth(0)
		Theme.SetText(counter, most .. "/" .. most)
		wide = math.ceil(Client.Plain(counter:GetStringWidth(), 40))
		high = math.ceil(Client.Plain(counter:GetStringHeight(), 12))
		counter:SetWidth(wide)
		counter:ClearAllPoints()
		counter:SetPoint("TOPRIGHT", self, "TOPRIGHT", 0, -top - D.space.xs)
	end
	Field.Count(self)
	local words = type(options.error) == "string" and options.error or nil
	local room = math.max(width - (count and wide + GAP or 0), 1)
	local _, tall = States.Under(self, words, top + D.space.xs, room)
	high = math.max(high, tall)
	return high > 0 and high + D.space.xs or 0
end

-- The colours of the box: the text, the placeholder, the counter, what is selected. Those of the edit box are set only when they are others:
-- this runs at each press and each movement of the pointer, while the client selects with the mouse.
function Field.Paint(self)
	local kit = self.kit
	local off = kit.flags.disabled
	local faded = off and D.states.disabled.textOpacity or 1
	if kit.faded ~= faded then
		kit.faded = faded
		Theme.Text(kit.edit, "text-1", faded)
	end
	Theme.Text(kit.hint, off and "text-1" or "text-3", faded)
	Theme.Text(kit.counter, off and "text-1" or "text-3", faded)
	local r, g, b = Theme.Colour("control-active")
	local chosen = kit.chosenInk
	if not chosen or chosen[1] ~= r or chosen[2] ~= g or chosen[3] ~= b then
		kit.chosenInk = { r, g, b }
		kit.edit:SetHighlightColor(r, g, b, D.veils.textSelected)
	end
end

function Field.Clear(self)
	local kit = self.kit
	if kit.form then kit.form:Remove(kit.edit) end
	kit.form = nil
	kit.edit:ClearFocus()
	Field.Write(self, "")
	kit.edit:SetMaxLetters(0)
	kit.edit:SetEnabled(true)
	kit.text, kit.over, kit.within, kit.whole, kit.reveal = nil, {}, nil, nil, nil
	Theme.SetText(kit.hint, nil)
	Theme.SetText(kit.counter, nil)
end
