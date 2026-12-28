-- The box with a text to copy, and the panel of the line that needs the owner. The box is a window of the kit with a CopyBox; when that
-- fails, and with "/kitg report plain", it is a plain frame of the gallery, painted with the theme of the kit, as the panel is. Neither
-- of those hears the keyboard nor is closed by the kit: a check of the keys would be disturbed. The window of the look and its pages are
-- in Look.lua.
local _, ns = ...
local Kit = ns.Kit
local Theme, Client, Backdrop = Kit.Theme, Kit.Client, ns.Backdrop

local Panel = {}
ns.Panel = Panel

local function window(name, width, height)
	local frame = CreateFrame("Frame", name, UIParent)
	frame:SetSize(width, height)
	frame:SetFrameStrata("DIALOG")
	frame:EnableMouse(true)
	-- dragged away when it is over what a line shows
	frame:SetMovable(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", frame.StartMoving)
	frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
	local back = frame:CreateTexture(nil, "BACKGROUND")
	back:SetAllPoints()
	Theme.Fill(back, "surface-1")
	Theme.Edge(frame, "card", "border")
	frame:Hide()
	return frame
end

local function label(parent, token, width, kind)
	local text = parent:CreateFontString(nil, "OVERLAY")
	Theme.Font(text, kind or "body-medium")
	Theme.Text(text, token)
	text:SetJustifyH("LEFT")
	if width then text:SetWidth(width) end
	return text
end

local function button(parent, key, width, click)
	local one = CreateFrame("Button", nil, parent)
	one:SetSize(width, 26)
	local back = one:CreateTexture(nil, "BACKGROUND")
	back:SetAllPoints()
	Theme.Fill(back, "surface-3")
	local over = one:CreateTexture(nil, "HIGHLIGHT")
	over:SetAllPoints()
	Theme.Fill(over, "raised")
	Theme.Edge(one, "field", "outline")
	local text = label(one, "text-1")
	text:SetPoint("CENTER")
	text:SetText(ns.L[key])
	one.text = text
	one:SetScript("OnClick", click)
	return one
end

-- --- the box ------------------------------------------------------------------------------------------------------------------

local box

local function buildBox()
	local frame = window("AzerothKitGalleryReport", 640, 480)
	frame:SetPoint("CENTER")
	local title = label(frame, "text-1", 500, "title-small")
	title:SetPoint("TOPLEFT", 12, -12)
	title:SetText(ns.L["REPORT_TITLE"])
	local close = button(frame, "CLOSE", 90, function() frame:Hide() end)
	close:SetPoint("TOPRIGHT", -10, -6)

	-- the kit's own scrolling: the script of the game's template does sums with a range the client may hide
	local pane = Kit.Scroll.New(frame)
	local edit = CreateFrame("EditBox", nil, pane.content)
	edit:SetPoint("TOPLEFT")
	edit:SetMultiLine(true)
	edit:SetAutoFocus(false)
	edit:SetMaxLetters(0)
	Theme.Font(edit, "body-small")
	Theme.Text(edit, "text-1")
	edit:SetWidth(590)
	edit:SetScript("OnEscapePressed", function() frame:Hide() end)
	edit:SetScript("OnSizeChanged", function(_, _, height) pane:Length(Client.Plain(height, 0)) end)
	pane:Place(12, 40, 590 + Kit.Scroll.LANE, 428, true)
	frame.edit, frame.pane = edit, pane
	frame:SetScript("OnShow", function() Backdrop.Want("report", true) end)
	frame:SetScript("OnHide", function() Backdrop.Want("report", false) end)
	return frame
end

local function showPlain(text)
	box = box or buildBox()
	box:Show()
	box.edit:SetText(text)
	box.edit:SetCursorPosition(0)
	box.pane:Length(Client.Plain(box.edit:GetHeight(), 0))
	box.pane:To(0)
	box.edit:SetFocus()
	box.edit:HighlightText()
end

-- The window of the kit with the CopyBox, while it is open: { window, copy }.
local kit

local function closeKit()
	local open = kit
	if not open then return end
	kit = nil
	if open.copy then open.copy:Release() end
	open.window:Release()
	Backdrop.Want("report", false)
end

local function showKit(text)
	local Widgets = ns.Kit.Widgets
	kit = { window = Widgets.Window(UIParent, { id = "gallery-report", title = ns.L["REPORT_WINDOW"], width = 660, height = 520,
		onClose = closeKit }) }
	kit.copy = Widgets.CopyBox(kit.window:Content(), { variant = "text", value = text, text = ns.L["REPORT_HOW"],
		form = kit.window:Form() })
	kit.copy:SetPoint("TOPLEFT")
	kit.copy:SetPoint("BOTTOMRIGHT")
	Backdrop.Want("report", true)
end

local shown   -- the text in the box now

-- Shows `text` to be copied: in a window of the kit, or, when that fails or `plain` asks it, in the plain box, chosen already.
function Panel.Show(text, plain)
	Panel.Close()
	shown = text
	if not plain then
		local ok, wrong = pcall(showKit, text)
		if ok then return end
		ns.Showcase.Failed("the box of the report", wrong)
		pcall(closeKit)
	end
	showPlain(text)
end

-- The text that is shown to be copied, and the frame it is in: nothing when none is.
function Panel.Shown()
	if kit then return shown, kit.window, kit.copy end
	if box and box:IsShown() then return shown, box end
end

-- The box is put away before a line runs: its text would take the keys the line asks.
function Panel.Close()
	closeKit()
	if not (box and box:IsShown()) then return end
	box.edit:ClearFocus()
	box:Hide()
end

-- --- the line that needs the owner ---------------------------------------------------------------------------------------------

local guide

local function buildGuide()
	local frame = window("AzerothKitGalleryGuide", 440, 260)
	-- on the right: the middle of the screen is where the lines put their squares and bars, and the top left has the target
	frame:SetPoint("TOPRIGHT", -40, -180)
	local title = label(frame, "accent-text", 416, "title-small")
	title:SetPoint("TOPLEFT", 12, -12)
	local todo = label(frame, "text-1", 416)
	todo:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -10)
	local look = label(frame, "text-2", 416)
	look:SetPoint("TOPLEFT", todo, "BOTTOMLEFT", 0, -10)
	local heard = label(frame, "text-1", 416)
	heard:SetPoint("TOPLEFT", look, "BOTTOMLEFT", 0, -10)
	frame.title, frame.todo, frame.look, frame.heard = title, todo, look, heard

	local Runner = ns.Runner
	frame.go = button(frame, "GO", 90, function() Runner.Go() end)
	frame.yes = button(frame, "YES", 90, function() Runner.Answer("yes") end)
	frame.no = button(frame, "NO", 90, function() Runner.Answer("no") end)
	frame.skip = button(frame, "SKIP", 90, function() Runner.Answer("skip") end)
	frame.stop = button(frame, "STOP", 70, function() Runner.Stop() end)
	frame.go:SetPoint("BOTTOMLEFT", 12, 12)
	frame.yes:SetPoint("BOTTOMLEFT", 12, 12)
	frame.no:SetPoint("BOTTOMLEFT", 108, 12)
	frame.skip:SetPoint("BOTTOMLEFT", 204, 12)
	frame.stop:SetPoint("BOTTOMRIGHT", -12, 12)
	return frame
end

-- Draws the panel again for the line shown now; hides it when no line waits.
function Panel.Guide()
	local Runner, L = ns.Runner, ns.L
	local check = Runner.Current()
	if not check then
		if guide then guide:Hide() end
		return
	end
	Panel.Close()
	guide = guide or buildGuide()
	local at, total = Runner.Position()
	local ran = Runner.Running(check.n)
	local auto = check.mode == "auto"
	guide.title:SetText(L["LINE"]:format(check.n, table.concat(check.ids, " "), at, total))
	guide.todo:SetText(auto and L["RUNS_ITSELF"] or L["DO_" .. check.n])
	guide.look:SetText(auto and "" or L["LOOK_" .. check.n])
	local lines = Runner.Lines()
	local shown = {}
	for i = math.max(1, #lines - 4), #lines do shown[#shown + 1] = lines[i] end
	guide.heard:SetText(ran and #shown > 0 and (L["HEARD"] .. "\n" .. table.concat(shown, "\n")) or "")
	guide.go:SetShown(not ran and not auto)
	guide.yes:SetShown(ran and not auto)
	guide.no:SetShown(ran and not auto)
	guide.skip:SetShown(not auto)
	guide:Show()
end

ns.Runner.OnChange = Panel.Guide
