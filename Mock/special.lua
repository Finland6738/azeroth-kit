-- Part 14: the frames that hold text or time of their own: SimpleHTML, ScrollingMessageFrame, Cooldown, GameTooltip.
--
-- Imitates what the interfaces use of each: a SimpleHTML (Azeroth Accord), a message frame (Azeroth Unspoken), a cooldown
-- (Azeroth Threatwarden) and the game's tooltip. Facts X5, I11, I13 and W19 of docs/client-facts.md. The line of an item is made
-- by the domain "items" (domains/items.lua).
local Mock, G, H = ...
local lua = H.lua
local type, error, ipairs, tostring, floor, max, min = lua.type, lua.error, lua.ipairs, lua.tostring, lua.math.floor,
	lua.math.max, lua.math.min
local gsub, gmatch, lower = lua.string.gsub, lua.string.gmatch, lua.string.lower

local ui = Mock.ui
local records = ui.records

local function type_(name, setup)
	local kind = ui.kind(name, { ui.Frame }, { name })
	ui.types[name] = { kind = kind, setup = setup }
	return kind, kind.methods
end

-- SimpleHTML --------------------------------------------------------------------------------------------------------------

local html, h = type_("SimpleHTML", function(record) record.styles = {} end)
ui.scripts(html, "OnHyperlinkClick", "OnHyperlinkEnter OnHyperlinkLeave")

local TAGS = { p = true, h1 = true, h2 = true, h3 = true }
local function style(self, method, tag)
	local record = ui.rec(self, method)
	if not TAGS[tag] then error(method .. ": the first argument is p, h1, h2 or h3", 3) end
	record.styles[tag] = record.styles[tag] or { look = {} }
	return record.styles[tag]
end
function h.SetFontObject(self, tag, font)
	local one = style(self, "SetFontObject", tag)
	if not ui.is(font, "Font") then error("SetFontObject: a font object expected", 2) end
	one.fontObject = font
end
function h.SetTextColor(self, tag, red, green, blue, alpha)
	style(self, "SetTextColor", tag).look.textColor = ui.colour("SetTextColor", red, green, blue, alpha)
end
function h.SetText(self, value) ui.rec(self, "SetText").text = ui.text(value, "SetText") end

-- The blocks of the text, one under the other, each with the font of its tag.
function h.GetContentHeight(self)
	local record = ui.rec(self, "GetContentHeight")
	local text = record.text or ""
	local width = self:GetWidth()
	local height = 0
	local body = gsub(gsub(text, "<[%s/]*[hH][tT][mM][lL][^>]*>", ""), "<[%s/]*[bB][oO][dD][yY][^>]*>", "")
	body = gsub(body, "<br%s*/?>", "\n")
	for tag, inside in gmatch(body, "<(%w+)[^>]*>(.-)</%1>") do
		local one = record.styles[lower(tag)] or record.styles.p
		local set = one and ui.fontValue(one, "font")
		local size = set and set[2] or 0
		inside = gsub(inside, "<[^>]*>", "")
		height = height + #ui.wrap(inside, size, width > 0 and width or nil, true) * size
	end
	return height
end

-- ScrollingMessageFrame ---------------------------------------------------------------------------------------------------

local messages, s = type_("ScrollingMessageFrame", function(record)
	record.mouse, record.messages, record.offset, record.mostLines = false, {}, 0, 120
	record.look.messages = record.messages
end)
ui.fontMethods(messages)
ui.scripts(messages, "OnHyperlinkClick", "OnHyperlinkEnter OnHyperlinkLeave OnMessageScrollChanged")

local function range(record) return max(#record.messages - 1, 0) end
local function scrollTo(record, offset)
	record.offset = max(0, min(range(record), offset))
	record.look.scrollOffset = record.offset
end
local function trim(record)
	while #record.messages > record.mostLines do lua.table.remove(record.messages, 1) end
end
function s.AddMessage(self, value, red, green, blue)
	local record = ui.rec(self, "AddMessage")
	record.messages[#record.messages + 1] = ui.text(value, "AddMessage")
	trim(record)
end
function s.Clear(self)
	local record = ui.rec(self, "Clear")
	for i = #record.messages, 1, -1 do record.messages[i] = nil end
	scrollTo(record, 0)
end
function s.SetMaxLines(self, most)
	local record = ui.rec(self, "SetMaxLines")
	record.mostLines = ui.number(most, "SetMaxLines")
	trim(record)
end
ui.keep(messages, "SetFading", "fading", ui.check.flag)

function s.GetMaxScrollRange(self) return range(ui.rec(self, "GetMaxScrollRange")) end
function s.GetScrollOffset(self) return ui.rec(self, "GetScrollOffset").offset end
function s.SetScrollOffset(self, offset)
	scrollTo(ui.rec(self, "SetScrollOffset"), ui.number(offset, "SetScrollOffset"))
end
function s.ScrollUp(self) local record = ui.rec(self, "ScrollUp") scrollTo(record, record.offset + 1) end
function s.ScrollDown(self) local record = ui.rec(self, "ScrollDown") scrollTo(record, record.offset - 1) end
function s.ScrollToBottom(self) scrollTo(ui.rec(self, "ScrollToBottom"), 0) end

-- Cooldown ----------------------------------------------------------------------------------------------------------------

local cooldown, cd = type_("Cooldown")
ui.scripts(cooldown, "", "OnCooldownDone")
-- W18: the template covers the parent and starts hidden.
ui.templates.CooldownFrameTemplate = {
	type = "Cooldown",
	setup = function(record)
		record.shown, record.reported = false, false
		if record.parent then record.object:SetAllPoints() end
	end,
}

ui.keep(cooldown, "SetReverse", "reverse", ui.check.flag)
ui.keep(cooldown, "SetDrawEdge", "drawEdge", ui.check.flag)
ui.keep(cooldown, "SetDrawBling", "drawBling", ui.check.flag)
ui.keep(cooldown, "SetHideCountdownNumbers", "hideNumbers", ui.check.flag)
ui.keep(cooldown, "SetSwipeColor", "swipeColor", ui.check.numbers(4))
function cd.Clear(self)
	local record = ui.rec(self, "Clear")
	if ui.blocked(record, "Clear") then return end
	record.look.duration = nil
end
function cd.SetCooldownFromDurationObject(self, duration, clearIfZero)
	local record = ui.rec(self, "SetCooldownFromDurationObject")
	if ui.blocked(record, "SetCooldownFromDurationObject") then return end
	if duration == nil then error("SetCooldownFromDurationObject: a duration expected", 2) end
	record.look.duration, record.look.clearIfZero = duration, ui.boolean(clearIfZero)
end

-- GameTooltip -------------------------------------------------------------------------------------------------------------

local tooltip = ui.kind("GameTooltip", { ui.Frame }, { "GameTooltip" })
local own   -- the GameTooltip of the game, made below
local t = tooltip.methods
ui.scripts(tooltip, "OnTooltipCleared")

local function clear(record)
	record.lines, record.ofGame, record.left = {}, nil, nil
	record.look.lines = record.lines
	ui.run(record.object, "OnTooltipCleared")
end
function t.SetOwner(self, owner, anchor, x, y)
	local record = ui.rec(self, "SetOwner")
	ui.widget(owner, "ScriptRegion", "SetOwner")
	clear(record)   -- I11: a tooltip that was shown stays shown
	record.look.owner, record.look.anchor = owner, anchor or "ANCHOR_LEFT"
end
local function line(record, left, right)
	local one = { left = left, right = right }
	record.lines[#record.lines + 1] = one
	return one
end
function t.AddLine(self, value, red, green, blue)
	local one = line(ui.rec(self, "AddLine"), ui.text(value, "AddLine"))
	if red ~= nil then one.colour = ui.colour("AddLine", red, green, blue) end
end
function t.AddDoubleLine(self, left, right, red, green, blue, rightRed, rightGreen, rightBlue)
	local one = line(ui.rec(self, "AddDoubleLine"), ui.text(left, "AddDoubleLine"), ui.text(right, "AddDoubleLine"))
	if red ~= nil then one.colour = ui.colour("AddDoubleLine", red, green, blue) end
	if rightRed ~= nil then one.rightColour = ui.colour("AddDoubleLine", rightRed, rightGreen, rightBlue) end
end
function t.SetText(self, value)
	local record = ui.rec(self, "SetText")
	clear(record)
	line(record, ui.text(value, "SetText"))
end

-- I13: the core has no data of items and spells. What was asked is kept and no line is made, unless the domain of items makes
-- the line of an item (ui.tooltipData); a test adds the lines it needs.
-- W19: no script of the tooltip speaks of an item or a unit.
local function asked(method, field, check)
	t[method] = function(self, value)
		local record = ui.rec(self, method)
		clear(record)
		record.look.item, record.look.spell, record.look.link = nil, nil, nil
		record.look[field] = check(value, method)
		record.ofGame = true
		if ui.tooltipData then ui.tooltipData(self, field, record.look[field]) end
	end
end
asked("SetItemByID", "item", ui.number)
asked("SetSpellByID", "spell", ui.number)
asked("SetHyperlink", "link", ui.text)
function t.GetUnit(self) ui.rec(self, "GetUnit") end

-- I29: who adds lines of its own asks to be called when a tooltip shows something: those for every type first, then those of its
-- type, each with the tooltip and its data, after the lines of the game (Blizzard's TooltipDataHandler.lua).
local calls = {}
Mock.Into("Enum", { TooltipDataType = Mock.Namespace("Enum.TooltipDataType", { Item = 0, Spell = 1, Unit = 2 }) })
G.TooltipDataProcessor = Mock.Namespace("TooltipDataProcessor", {
	AllTypes = "ALL",
	AddTooltipPostCall = function(kind, fn)
		if type(fn) ~= "function" then error("TooltipDataProcessor.AddTooltipPostCall: a function expected", 2) end
		if kind == nil then return end   -- as the client's own code
		calls[kind] = calls[kind] or {}
		calls[kind][#calls[kind] + 1] = fn
	end,
})
local function show(widget, data)
	for _, kind in ipairs({ "ALL", data.type }) do
		for _, fn in ipairs({ lua.unpack(calls[kind] or {}) }) do Mock.Run(fn, widget, data) end
	end
end

-- What the mock client itself knows of what a tooltip shows: its type and its id. The rest is the game's data.
function ui.showTooltipData(widget, kind, id)
	show(widget, lua.setmetatable({ type = kind, id = id }, { __index = function(_, key)
		error("the mock client does not have '" .. tostring(key) .. "' of the data of a tooltip: Mock.ShowTooltipData takes what "
			.. "the test says (I29)", 2)
	end }))
end

function Mock.ShowTooltipData(widget, data)
	local record = records[widget]
	if not record or record.kind ~= tooltip then error("Mock.ShowTooltipData: a tooltip", 2) end
	if type(data) ~= "table" or type(data.type) ~= "number" then
		error("Mock.ShowTooltipData: the data of the tooltip, with its type (Enum.TooltipDataType)", 2)
	end
	show(widget, data)
end

function Mock.TooltipLines(widget)
	local record = records[widget or own]
	if not record or record.kind ~= tooltip then error("Mock.TooltipLines: a tooltip", 2) end
	local out = {}
	for i, one in ipairs(record.lines) do out[i] = one.right and (one.left .. " " .. one.right) or one.left end
	return out
end

-- I26: the lines the addon or the test wrote; 0 for an empty one. How many an item, a spell or a link has is the game's data, and
-- whether leaving the screen empties a tooltip is not known.
ui.hidden[#ui.hidden + 1] = function(record)
	if record.kind == tooltip and record.lines and #record.lines > 0 then record.left = true end
end
function t.NumLines(self)
	local record = ui.rec(self, "NumLines")
	if record.ofGame then
		error("NumLines: how many lines the game makes of an item, a spell or a link is not known (I26)", 2)
	end
	if record.left then
		error("NumLines: the tooltip left the screen, and whether that empties it is not known (I26)", 2)
	end
	return #record.lines
end

-- A tooltip is hidden until it is shown, above everything. The game's is one; a library makes its own (LibDBIcon).
local function hidden(record)
	record.lines, record.strata, record.shown, record.reported = {}, "TOOLTIP", false, false
	record.look.lines = record.lines
end
ui.types.GameTooltip = { kind = tooltip, setup = hidden }
ui.templates.GameTooltipTemplate = { type = "GameTooltip" }
local record
own, record = ui.create(tooltip, "GameTooltip", G.UIParent)
hidden(record)
