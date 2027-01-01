-- What a Message and a Toast share (family Feedback): they go away after a time, which does not run while the pointer is over them, and what
-- can be done with them is a few underlined words. Lua 5.1. GPL-3.0. Written for the kit; the time that waits under the pointer and begins
-- again when it leaves is that of the snackbar of Azeroth Unspoken (UI/Widgets/Controls.lua, issue 507), the one that stops and goes on that
-- of the toasts of Azeroth Accord (UI/Toast.lua); same owner, GPL-3.0.
--
--   Kit.Passing.Start(widget, seconds, done, how)   done(widget) once, `seconds` after now in which it is seen and the pointer is not on it.
--                                                   0: never. Again, the time begins again. how.again: it begins again when the pointer
--                                                   leaves; how.tick(widget, share) at each frame, with the share of the time left
--   Kit.Passing.Stop(widget)                        no time runs
--   Kit.Passing.Actions(widget, list, token, press) the words of `list` ({ text, onClick }) in the colour of `token`, parts of `widget`:
--                                                   press(widget, action) at a click. Gives the parts, and how wide and high they are
--   Kit.Passing.Rest(widget)                        all of it is put away (the component is released)
local _, ns = ...
-- This list may be in a folder of its own, with its own ns: it takes only the core of its version (ADR 0001, point 16).
if not (ns.Kit and ns.Kit.version == "1.1.0") then
	local found = not ns.Kit and "no core" or "the core of " .. tostring(ns.Kit.version or "an older kit")
	local function refuse() error("AzerothKit: this family is of 1.1.0 and this folder has " .. found
		.. " in ns.Kit. Set ns.Kit to the Kit of the core before its lists, with every external of the kit at one tag (ADR 0001, point 16)", 0) end
	ns.Kit = setmetatable({}, { __index = refuse, __newindex = refuse })
end
ns.Kit.Family("Feedback", ns)
local Kit = ns.Kit
local D, Behaviours, Client, Theme = Kit.ThemeData, Kit.Behaviours, Kit.Client, Kit.Theme

local Passing = {}
Kit.Passing = Passing

local GAP = D.space.md
local HIDDEN = 60

-- --- the time -----------------------------------------------------------------------------------------------------------------

local function halt(clock)
	clock:SetScript("OnUpdate", nil)
	clock.kitClock = nil
end

-- The clock is a frame of the component: it runs only while the component is seen.
local function run(clock, elapsed)
	local time = clock.kitClock
	local widget = time.widget
	if Client.Plain(widget:IsMouseOver(), false) then
		if time.again then time.left = time.total end
	else
		time.left = time.left - elapsed
	end
	if time.tick then time.tick(widget, math.max(time.left / time.total, 0)) end
	if time.left > 0 then return end
	halt(clock)
	time.done(widget)
end

function Passing.Start(widget, seconds, done, how)
	local clock = widget.kit.clock
	if not clock then
		clock = CreateFrame("Frame", nil, widget)
		widget.kit.clock = clock
	end
	if seconds <= 0 then return halt(clock) end
	clock.kitClock = { widget = widget, total = seconds, left = seconds, done = done, again = how and how.again, tick = how and how.tick }
	clock:SetScript("OnUpdate", run)
end

function Passing.Stop(widget)
	if widget.kit.clock then halt(widget.kit.clock) end
end

-- --- the words that do something ----------------------------------------------------------------------------------------------

local LOOK = {}

local function paint(part)
	local kit = part.kit
	Theme.Text(kit.label, kit.token)
	Theme.Fill(kit.under, kit.token)
	Theme.Line(kit.under, kit.flags.hover and D.line.chosen or D.line.edge)
end

local function click(part)
	local kit = part.kit
	kit.press(kit.owner, kit.action)
end

local function make(widget)
	local part = Behaviours.Part(widget, LOOK, paint, click)
	local kit = part.kit
	kit.owner = widget
	kit.label = part:CreateFontString(nil, "ARTWORK")
	kit.label:SetPoint("TOP")
	kit.label:SetWordWrap(false)
	kit.label:SetMaxLines(1)
	kit.under = part:CreateTexture(nil, "ARTWORK")
	kit.under:SetPoint("BOTTOMLEFT")
	kit.under:SetPoint("BOTTOMRIGHT")
	return part
end

function Passing.Actions(widget, list, token, press)
	local kit = widget.kit
	kit.actions = kit.actions or {}
	local parts, width, height = {}, 0, 0
	for i, action in ipairs(list or {}) do
		local part = kit.actions[i]
		if not part then
			part = make(widget)
			kit.actions[i] = part
		end
		local its = part.kit
		its.action, its.press, its.token = action, press, token
		Theme.Font(its.label, "label-large")
		its.label:SetWidth(0)
		Theme.SetText(its.label, action.text)
		local wide = math.ceil(Client.Plain(its.label:GetStringWidth(), HIDDEN))
		local high = math.ceil(Client.Plain(its.label:GetStringHeight(), 14))
		part:SetSize(wide, high + D.space.xs)
		its.label:SetWidth(wide)
		part:Show()
		paint(part)
		parts[i] = part
		width, height = width + wide + (i > 1 and GAP or 0), math.max(height, high + D.space.xs)
	end
	for i = #parts + 1, #kit.actions do Behaviours.Rest(kit.actions[i]) end
	return parts, width, height
end

function Passing.Rest(widget)
	Passing.Stop(widget)
	for _, part in ipairs(widget.kit.actions or {}) do
		Behaviours.Rest(part)
		Theme.SetText(part.kit.label, nil)
		part.kit.action = nil
	end
end
