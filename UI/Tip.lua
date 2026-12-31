-- The base of the components: the one tooltip of the kit, over the page beside a thing, and the option `tooltip` of the components. Lua 5.1.
-- GPL-3.0. Written for the kit, from the tooltip of Azeroth Accord (UI/Widgets/Tooltip.lua: one form, a title, lines of a kind with their icon,
-- it never takes the mouse) and that of Azeroth Unspoken (UI/Widgets/Tooltip.lua: shown also while a field has the keyboard, #502; attached
-- again it changes what it says); same owner, GPL-3.0. It is a frame of the kit, never the GameTooltip of the game. After Place.lua.
--
--   Kit.Tip.Attach(owner, value, placement, how)   what `owner` says under the pointer or with the keyboard on it; nil: nothing any more. Again, it
--                                             changes what is said. `placement` "bottom" when it is not said; `how` = { title, first, width,
--                                             maxLines }: `first` makes the first of several lines the title
--   Kit.Tip.Part(owner, region)               a region of `owner` that answers to the mouse by itself (the box of a field): over it, what
--                                             `owner` says is shown too
--   Kit.Tip.Hide()                            what is shown goes away: something covers it
--   Kit.Tip.Read(value, title, first)         `value` as lines: { title = t, { text = t, token = "warning" }, ... }; nothing when it says nothing
--   Kit.Tip.Box(frame), Kit.Tip.Lay(frame, content, width, maxLines)   the drawing, for the component Tooltip; Lay gives width and height
--
-- `value` is a text, its lines cut at each newline, or a list of lines, each a text or { text, token }, with `title` when it has one. A line
-- with the token success, warning or danger has the icon of that kind; "text-2" is a secondary line. A text the game hides is shown and never read.
-- A line of a chart may have `mark` = { shape, token }: a shape of D.marks, or "line", drawn beside it.
--
-- There is one, shared: what is said last wins. It is a child of UIParent with the scale of its thing, placed beside it and never anchored to
-- it (Place.lua), inside the screen. It goes away when the pointer leaves and the keyboard is not there, when its thing is hidden, released
-- or out of sight, and when a menu, a dialog or a side panel opens. The behaviour `tooltip`, which brings the option, is at the end.
local _, ns = ...
local Kit = ns.Kit
local D, Behaviours, Client, Motion, Place, Theme = Kit.ThemeData, Kit.Behaviours, Kit.Client, Kit.Motion, Kit.Place, Kit.Theme

local Tip = {}
Kit.Tip = Tip

local PAD, MOST = D.measures.tooltipPadding, D.measures.tooltipWidth
local GAP, BESIDE = D.space.xs, D.space.sm
local KINDS = { success = "check_circle", warning = "warning", danger = "error" }
local QUIET = { ["text-2"] = true, ["text-3"] = true }
local LINE = 12   -- the height of a line, when the game does not say it
local SHAPE = 12  -- the room of a shape beside a line: the widest of D.marks

-- --- what is said -----------------------------------------------------------------------------------------------------------

local function add(out, line)
	local text, token, mark = line, nil, nil
	if not Client.IsSecret(line) and type(line) == "table" then text, token, mark = line.text, line.token, line.mark end
	if Client.IsSecret(text) then
		out[#out + 1] = { text = text, token = token, mark = mark }
	elseif text ~= nil then
		for piece in tostring(text):gmatch("[^\n]+") do out[#out + 1] = { text = piece, token = token, mark = mark } end
	end
end

function Tip.Read(value, title, first)
	local out = {}
	if Client.IsSecret(value) or value ~= nil then
		if Client.IsSecret(value) or type(value) ~= "table" then
			add(out, value)
		else
			if not Client.IsSecret(title) and title == nil then title = value.title end
			if Client.IsSecret(value.text) or value.text ~= nil then add(out, value) end
			for _, line in ipairs(value) do add(out, line) end
		end
	end
	if not Client.IsSecret(title) and title == "" then title = nil end
	if first and not Client.IsSecret(title) and title == nil and #out > 1 then title = table.remove(out, 1).text end
	if not Client.IsSecret(title) and title == nil and not out[1] then return end
	out.title = title
	return out
end

-- --- the drawing ------------------------------------------------------------------------------------------------------------

function Tip.Box(frame)
	local box = { texts = {}, marks = {}, shapes = {} }
	box.ground = frame:CreateTexture(nil, "BACKGROUND")
	box.ground:SetAllPoints()
	Theme.Shape(box.ground, "fill", "tooltip")
	Theme.Tint(box.ground, "surface-3")
	box.shadow = Theme.Shadow(frame)
	box.edge = Theme.Edge(frame, "tooltip", "border")
	frame.kitTip = box
end

local function textOf(frame, i)
	local box = frame.kitTip
	local one = box.texts[i]
	if not one then
		one = frame:CreateFontString(nil, "ARTWORK")
		one:SetJustifyH("LEFT")
		one:SetJustifyV("TOP")
		box.texts[i] = one
	end
	return one
end

-- How wide the text is on one line, and how high that line is.
local function natural(fontString, text)
	fontString:SetWordWrap(false)
	fontString:SetMaxLines(0)
	fontString:SetWidth(0)
	Theme.SetText(fontString, text)
	if Client.IsSecret(text) then return MOST, LINE end
	return math.ceil(Client.Plain(fontString:GetStringWidth(), MOST)), Client.Plain(fontString:GetStringHeight(), LINE)
end

-- What tells a series of a chart apart beside its line: the shape of its points (D.marks), or a "line", in its colour.
local function shapeOf(frame, i, mark, y, high)
	local box = frame.kitTip
	local one = box.shapes[i]
	if not one then
		one = frame:CreateTexture(nil, "ARTWORK")
		box.shapes[i] = one
	end
	local wide, tall = SHAPE, D.line.chosen + 1
	if mark.shape == "line" then
		Theme.Fill(one, mark.token)
	else
		wide = Theme.Mark(one, mark.shape, mark.token)
		tall = wide
	end
	one:SetSize(wide, tall)
	one:ClearAllPoints()
	one:SetPoint("CENTER", frame, "TOPLEFT", PAD + SHAPE / 2, -y - high / 2)
	one:Show()
end

-- Lays `content` in the box of `frame`, `width` wide or as wide as it needs up to the widest of the look, with at most `maxLines` lines under
-- the title. Gives the width and the height of it all.
function Tip.Lay(frame, content, width, maxLines)
	local box = frame.kitTip
	local side = Theme.Size("badge").icon
	local items = {}
	if Client.IsSecret(content.title) or content.title ~= nil then items[1] = { text = content.title, title = true } end
	for _, line in ipairs(content) do items[#items + 1] = line end

	local most = math.max((width or MOST) - 2 * PAD, 1)
	local widest = 1
	for i, item in ipairs(items) do
		local text = textOf(frame, i)
		Theme.Font(text, item.title and "label-large" or "body-medium")
		Theme.Text(text, not item.title and QUIET[item.token] and "text-2" or "text-1")
		item.indent = not item.title and (KINDS[item.token] and side + GAP or item.mark and SHAPE + GAP) or 0
		local said, one = natural(text, item.text)
		item.one = one
		widest = math.max(widest, said + item.indent)
	end
	local inner = width and most or math.min(widest, most)

	local y, left, shown = PAD, maxLines, 0
	for i, item in ipairs(items) do
		if not item.title and left and left < 1 then break end
		local text = textOf(frame, i)
		text:SetWordWrap(true)
		text:SetMaxLines(not item.title and left or 0)
		text:SetWidth(math.max(inner - item.indent, 1))
		Theme.SetText(text, item.text)
		local high = math.ceil(Client.Plain(text:GetStringHeight(), item.one))
		if left and not item.title then left = left - math.max(math.floor(high / math.max(item.one, 1) + .5), 1) end
		text:ClearAllPoints()
		text:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD + item.indent, -y)
		text:Show()

		local mark = box.marks[i]
		if item.indent > 0 and not item.mark then
			if not mark then
				mark = frame:CreateTexture(nil, "ARTWORK")
				box.marks[i] = mark
			end
			Theme.Icon(mark, KINDS[item.token], side, true)
			Theme.Tint(mark, item.token)
			mark:ClearAllPoints()
			mark:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD, -y)
			mark:Show()
			high = math.max(high, side)
		elseif mark then
			mark:Hide()
		end
		if item.mark then
			shapeOf(frame, i, item.mark, y, item.one)
		elseif box.shapes[i] then
			box.shapes[i]:Hide()
		end
		y, shown = y + high + GAP, i
	end
	for i = shown + 1, #box.texts do
		box.texts[i]:Hide()
		Theme.SetText(box.texts[i], nil)
		if box.marks[i] then box.marks[i]:Hide() end
		if box.shapes[i] then box.shapes[i]:Hide() end
	end
	return width or inner + 2 * PAD, shown > 0 and y - GAP + PAD or 2 * PAD
end

-- --- over the page ----------------------------------------------------------------------------------------------------------

local panel, current, seen
local records = setmetatable({}, { __mode = "k" })   -- owner -> { content, placement, how, hover, focus }
local partOf = setmetatable({}, { __mode = "k" })    -- region -> its owner
local hooked = setmetatable({}, { __mode = "k" })

-- Popup.lua: whether what has its menu open says nothing now.
Tip.silent = nil

local function quiet(owner) return Tip.silent ~= nil and Tip.silent(owner) end

function Tip.Hide()
	current = nil
	if not panel then return end
	panel:Hide()
	Motion.Finish(panel)
end

local function place(owner)
	local record = records[owner]
	local scale = owner:GetEffectiveScale()
	local by = scale / UIParent:GetEffectiveScale()
	if panel:GetScale() ~= by then
		panel:SetScale(by)
		panel.kitTip.edge:Measure()
	end
	local how = record.how
	local width, height = Tip.Lay(panel, record.content, how and how.width, how and how.maxLines)
	local at = Place.Of(owner, scale) or Place.Pointer(scale)
	local wide, high = Place.Screen(scale)
	local to = Place.Beside(width, height, at, wide, high, record.placement or "bottom", BESIDE, height)
	panel:ClearAllPoints()
	panel:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", to.left, to.top)
	panel:SetSize(to.width, to.height)
	seen = { at.left, at.right, at.top, at.bottom, scale }
end

-- At each frame while it is shown: its thing moved, was scrolled out of sight or has its menu open.
local function follow()
	local owner = current
	if not owner then return end
	if not owner:IsVisible() or quiet(owner) or not Place.InSight(owner) then return Tip.Hide() end
	local scale = owner:GetEffectiveScale()
	local at = Place.Of(owner, scale)
	if not at then return end
	for i, value in ipairs({ at.left, at.right, at.top, at.bottom, scale }) do
		if math.abs(value - seen[i]) > 0.01 then return place(owner) end
	end
end

local function again()
	if current then place(current) end
end

local function build()
	if panel then return end
	panel = CreateFrame("Frame", nil, UIParent)
	panel:Hide()
	panel:SetFrameStrata("TOOLTIP")
	panel:EnableMouse(false)   -- it never takes a click: the pointer goes through to what is under it
	Tip.Box(panel)
	panel:SetScript("OnUpdate", follow)
	Theme.Changed:Listen(Tip, again)
end

local function show(owner)
	local record = records[owner]
	if not (record and record.content) or not owner:IsVisible() or quiet(owner) then
		if current == owner then Tip.Hide() end
		return
	end
	build()
	local before = current
	current = owner
	place(owner)
	if before ~= owner or not panel:IsShown() then Motion.FadeIn(panel, "fast") end
end

local function entered(region)
	local owner = partOf[region] or region
	local record = records[owner]
	if not record then return end
	record.hover = true
	show(owner)
end

local function left(region)
	local owner = partOf[region] or region
	local record = records[owner]
	if not record then return end
	record.hover = nil
	if record.focus then
		show(owner)
	elseif current == owner then
		Tip.Hide()
	end
end

local function hidden(owner)
	local record = records[owner]
	if record then record.hover, record.focus = nil, nil end
	if current == owner then Tip.Hide() end
end

-- What Behaviours.lua and Field.lua tell: the keyboard came on it, or went.
local function focused(owner, on)
	local record = records[owner]
	if not record then return end
	record.focus = on or nil
	if on then
		show(owner)
	elseif not record.hover and current == owner then
		Tip.Hide()
	end
end

local function hook(region)
	if hooked[region] then return end
	hooked[region] = true
	region:HookScript("OnEnter", entered)
	region:HookScript("OnLeave", left)
end

function Tip.Part(owner, region)
	partOf[region] = owner
	hook(region)
end

function Tip.Attach(owner, value, placement, how)
	local content
	if Client.IsSecret(value) or value ~= nil then content = Tip.Read(value, how and how.title, how and how.first) end
	local record = records[owner]
	if not record then
		if not content then return end
		record = {}
		records[owner] = record
		hook(owner)
		owner:HookScript("OnHide", hidden)
	end
	record.content, record.placement, record.how = content, placement, how
	if owner.kit then owner.kit.focusTold = content and focused or nil end
	if current == owner then
		if content then show(owner) else Tip.Hide() end
	elseif content and record.hover then
		show(owner)
	end
end

-- --- the behaviour ----------------------------------------------------------------------------------------------------------

-- The option `tooltip`: what the pointer reads. A disabled component says it too: it is where it says why.
Behaviours.tooltip = {
	options = { tooltip = { kind = "tip", hidden = true } },
	build = function(widget)
		if widget.SetMotionScriptsWhileDisabled then widget:SetMotionScriptsWhileDisabled(true) end
	end,
	fill = function(widget, options, changed)
		if changed.tooltip then Tip.Attach(widget, options.tooltip) end
	end,
	clear = function(widget) Tip.Attach(widget, nil) end,
}
