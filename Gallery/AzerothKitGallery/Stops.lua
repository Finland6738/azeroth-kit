-- The parts of the walk through the components (Tour.lua), in the order they are best done: what is most likely to be wrong, and what the
-- rest stands on, first. A stop has an `id`, a `scene(stage)` that opens what is to be looked at, and what of its look is not the usual one
-- (Tour.lua): `theme`, `palette`, `highContrast`, `textSize`, `scale`, `effects`, `animations`, `font`, `activeColour`. `reload`: it asks a /reload.
-- `check(stage)`: what the gallery sees by itself when the stop is answered. `watch`: what the pointer does there goes in the report
-- (Pointer.lua), with "note" that of the note of the panel too. `lines()`: more lines for the report (Tries.lua). A part with `world` leaves the world
-- of the game in sight. Its words are L["TOUR_<part>_<stop>"].
local _, ns = ...
local Kit = ns.Kit
local Client, Widgets = Kit.Client, Kit.Widgets
local Parts, Showcase, L = ns.Parts, ns.Showcase, ns.L
local examples = Showcase.examples

-- Where the window of a stop is: left of the panel.
local PLACE = { x = -140, y = 20, width = 560, height = 420 }
local CODE = "KIT-COPY-1234"

local function place(x, y, width, height) return { x = x, y = y, width = width, height = height } end

local function split(text)
	local out = {}
	for one in text:gmatch("[^|]+") do out[#out + 1] = one end
	return out
end

local function choices(key, icons)
	local out = {}
	for i, one in ipairs(split(L[key])) do out[i] = { id = i, text = one, icon = icons and icons[i] or nil } end
	return out
end

local ICONS = { "home", "account_balance", "assignment", "settings" }

-- The same with titles over two groups of them: a menu and pages show them.
local function grouped(key, icons, titles)
	local out, words = choices(key, icons), split(L[titles])
	table.insert(out, 3, { header = true, text = words[2] })
	table.insert(out, 1, { header = true, text = words[1] })
	return out
end

local function long(times)
	local out = {}
	for i = 1, times do out[i] = i .. ". " .. L["SAMPLE_LONG"] end
	return table.concat(out, "\n")
end

local function text(parent, words) return Widgets.Text(parent, { variant = "body", text = words or L["SAMPLE_LONG"], wrap = true }) end

local function row(parent, things) return Widgets.Layout(parent, { variant = "flow", gap = "md", children = things }) end

-- A window of the stop whose things are one under the other and scroll. `make(content, window)` gives them.
local function window(stage, make, options, at)
	options = options or {}
	options.title = options.title or L["TOUR_WINDOW"]
	options.minWidth, options.minHeight = options.minWidth or 420, options.minHeight or 300
	local made = stage.Window(options, at or PLACE)
	local content = made:Content()
	local area = stage.Make("ScrollArea", content, { children = make(content, made) })
	area:SetPoint("TOPLEFT")
	area:SetPoint("BOTTOMRIGHT")
	return made, area
end

-- A window as an addon has one: pages at the side, and a page that scrolls.
local function plain(stage, at, id, title)
	local made = stage.Window({ id = id, title = title or L["TOUR_WINDOW"], minWidth = 420, minHeight = 300 }, at or PLACE)
	local content, form = made:Content(), made:Form()
	local pages = stage.Make("Nav", content, { choices = grouped("TOUR_PAGES", ICONS, "TOUR_PAGES_TITLES"), value = 1, width = 150,
		form = form })
	pages:SetPoint("TOPLEFT")
	pages:SetPoint("BOTTOMLEFT")
	local area = stage.Make("ScrollArea", content, { children = { text(content),
		Widgets.TextBox(content, { placeholder = L["SAMPLE_WORD"] }), Widgets.Checkbox(content, { text = L["DATA_NOTICES"], value = true }),
		Widgets.Button(content, { variant = "primary", text = L["DATA_SEND"] }), text(content, long(8)) } })
	area:SetPoint("TOPLEFT", pages, "TOPRIGHT", 12, 0)
	area:SetPoint("BOTTOMRIGHT")
	return made
end

local function dialog(stage, over, variant)
	local options = { variant = variant, title = L["TOUR_DIALOG"], text = L["SAMPLE_LONG"], open = true, actions = {
		{ text = L["DATA_CANCEL"], variant = "outline" },
		{ text = L["DATA_SEND"], variant = "primary", onClick = function() stage.Note("confirmed", L["TOUR_CONFIRMED"]) end } } }
	if variant == "question-with-text" then options.children = { Widgets.TextBox(over, { placeholder = L["SAMPLE_WORD"] }) } end
	return stage.Make("Dialog", over, options)
end

local function opener(parent, words, click) return Widgets.Button(parent, { variant = "primary", text = words, onClick = click }) end

-- A square of the gallery's own that a right click opens a menu on.
local spot

local function rightSpot(stage, parent)
	if not spot then
		spot = CreateFrame("Frame", nil, parent)
		spot:SetSize(300, 56)
		spot:EnableMouse(true)
		Parts.ground(spot, "field", "surface-2", "outline")
		spot.words = Parts.label(spot, "label-medium", "text-2", 280)
		spot.words:SetPoint("LEFT", 10, 0)
		spot:SetScript("OnMouseUp", function(self, button)
			if button == "RightButton" and self.menu then self.menu:Set("open", true) end
		end)
	end
	spot:SetParent(parent)
	spot:ClearAllPoints()
	spot:Show()
	spot.words:SetText(L["TOUR_RIGHT_HERE"])
	spot.menu = stage.Make("Menu", spot, { variant = "from-right-click", open = false, choices = grouped("TOUR_CHOICES", ICONS, "TOUR_CHOICES_TITLES") })
	stage.Later(function()
		spot.menu = nil
		spot:Hide()
		spot:ClearAllPoints()
		spot:SetParent(UIParent)
	end)
	return spot
end

-- A box of many lines as plain as the client allows, beside that of the kit: what fails in both is of the client. Its one script is the
-- gallery's own: Escape gives the keyboard back.
local plainBox

local function gameBox(stage, parent, words)
	if not plainBox then
		plainBox = CreateFrame("Frame", nil, parent)
		plainBox:SetSize(460, 180)
		Parts.ground(plainBox, "field", "surface-1", "outline")
		local view = CreateFrame("ScrollFrame", nil, plainBox)
		view:SetPoint("TOPLEFT", 12, -8)
		view:SetPoint("BOTTOMRIGHT", -12, 8)
		local edit = CreateFrame("EditBox", nil, view)
		edit:SetMultiLine(true)
		edit:SetAutoFocus(false)
		edit:SetFontObject(GameFontHighlight)
		edit:SetSize(436, 164)
		edit:SetScript("OnEscapePressed", edit.ClearFocus)
		view:SetScrollChild(edit)
		edit.galleryName = "GameBox"   -- for the report (Pointer.lua)
		plainBox.edit = edit
	end
	plainBox:SetParent(parent)
	plainBox:ClearAllPoints()
	plainBox:Show()
	plainBox.edit:SetText(words)
	stage.Later(function()
		plainBox:Hide()
		plainBox:ClearAllPoints()
		plainBox:SetParent(UIParent)
	end)
	return plainBox
end

-- What the gallery sees of the code in the box to paste in: nothing without `last` while it is not there.
local function pasted(stage, value, last)
	local there = value:find(CODE, 1, true)
	if not (there or last) then return end
	stage.Note("pasted", L[not there and "TOUR_NOT_PASTED" or value:match("^%s*(.-)%s*$") == CODE and "TOUR_PASTED" or "TOUR_PASTED_BESIDE"])
end

local function menus(stage)
	window(stage, function(content)
		return { text(content, L["TOUR_MENUS"]),
			row(content, { Widgets.Button(content, { text = L["TOUR_MENU"], menu = grouped("TOUR_CHOICES", ICONS, "TOUR_CHOICES_TITLES") }),
				Widgets.Select(content, { variant = "with-search", choices = choices("DATA_ITEMS"), value = 1 }),
				Widgets.Select(content, { variant = "more-than-one", choices = choices("TOUR_CHOICES"), value = { 1 } }) }),
			rightSpot(stage, content) }
	end)
end

-- A secure button, as one that targets or casts. The client never lets it go once it is made, so there is one, and it waits out of the way.
local secure, store

local function secureButton(stage, parent)
	if not secure then
		store = CreateFrame("Frame", nil, UIParent)
		store:Hide()
		secure = CreateFrame("Button", nil, store, "SecureActionButtonTemplate")
		secure:SetSize(200, 30)
		secure:RegisterForClicks("AnyUp", "AnyDown")
		secure:SetAttribute("type", "target")
		secure:SetAttribute("unit", "player")
		Parts.ground(secure, "button", "secondary-container", "outline", 30)
		secure.words = Parts.label(secure, "label-large", "on-secondary-container")
		secure.words:SetPoint("CENTER")
	end
	secure.words:SetText(L["TOUR_TARGET"])
	secure:SetParent(parent)
	secure:ClearAllPoints()
	secure:Show()
	-- left in a fight, it goes back when the fight ends, before any other stop can place it: that is done only out of a fight
	local function away()
		if InCombatLockdown() then return Client.AfterFight(store, away) end
		secure:ClearAllPoints()
		secure:SetParent(store)
	end
	stage.Later(away)
	return secure
end

-- The look on frames that are not of the kit: the same at each stop, which says what to look at.
local function frames(stage)
	ns.Frames.On()
	stage.Later(ns.Frames.Off)
end

-- The frames of units: your own and made-up ones, the same at each stop.
local function units(stage)
	ns.UnitFrames.On()
	stage.Later(ns.UnitFrames.Off)
end

-- The frames of the units on the screen, in place of those of the game.
local function groups(stage)
	ns.Groups.On()
	stage.Later(ns.Groups.Off)
end

-- A bar of each colour, some with a shield.
local function kinds(stage)
	window(stage, function(content) return { examples.StatusBar(content) } end, nil, place(-140, 0, 420, 520))
end

-- One of each kind of thing that shows it is on, for the colour of what is on.
local function lit(stage)
	window(stage, function(content)
		return { row(content, { Widgets.Checkbox(content, { text = L["DATA_SOUND"], value = true }),
				Widgets.Switch(content, { text = L["DATA_SOUND"], value = true }), Widgets.Spinner(content, {}) }),
			Widgets.RadioGroup(content, { choices = choices("DATA_WHO_CHOICES"), value = 1 }),
			Widgets.Range(content, { min = 0, max = 100, value = 40, width = 200 }),
			Widgets.ButtonGroup(content, { choices = choices("TOUR_PAGES"), value = 1 }),
			Widgets.ChipGroup(content, { choices = choices("DATA_WHO_CHOICES"), value = 1 }),
			Widgets.Tabs(content, { choices = choices("TOUR_PAGES", ICONS), value = 1, width = 500 }),
			Widgets.Progress(content, { token = "control-active", value = 40, max = 100, width = 200 }) }
	end, nil, place(-140, 0, 560, 480))
end

-- A table as long as a guild bank.
local function thousand(parent, size)
	local names, rows = split(L["DATA_ITEMS"]), {}
	for i = 1, 1000 do
		local count = (i * 37) % 1000
		rows[i] = { id = i, name = names[(i - 1) % #names + 1] .. " " .. i, count = count,
			note = count < 100 and L["DATA_LOW"] or L["DATA_ENOUGH"] }
	end
	return Widgets.Table(parent, { size = size, width = 500, visibleRows = 10, search = true, rows = rows,
		columns = { { id = "name", title = L["DATA_ITEM"] }, { id = "count", title = L["DATA_COUNT"], width = 90, align = "end" },
			{ id = "note", title = L["DATA_NOTE"], width = 130 } } })
end
ns.Thousand = thousand

-- A page with a bit of everything, for the themes: one place to look at, not forty-five.
local function dense(content)
	local buttons = {}
	for i, variant in ipairs({ "primary", "secondary", "outline", "text", "danger" }) do
		buttons[i] = Widgets.Button(content, { variant = variant, text = L["SAMPLE_WORD"] })
	end
	buttons[6] = Widgets.Button(content, { text = L["SAMPLE_WORD"], disabled = true })
	local badges = {}
	for i, variant in ipairs({ "neutral", "accent", "success", "warning", "danger" }) do
		badges[i] = Widgets.Badge(content, { variant = variant, text = L["SAMPLE_WORD"] })
	end
	badges[6] = Widgets.Chip(content, { variant = "filter", text = L["DATA_LOW"], chosen = true })
	badges[7] = Widgets.Chip(content, { variant = "label", text = L["DATA_ENOUGH"], closable = true })
	local bars = {}
	for i, one in ipairs({ { "accent", 30 }, { "success", 60 }, { "warning", 80 }, { "danger", 15 } }) do
		bars[i] = Widgets.Progress(content, { variant = one[1], value = one[2], max = 100, width = 120 })
	end
	return { row(content, buttons), row(content, badges), row(content, bars),
		Widgets.Message(content, { variant = "success", text = L["TOUR_CONFIRMED"], seconds = 0 }),
		Widgets.Alert(content, { variant = "warning", title = L["DATA_HOW"], text = L["DATA_HOW_TEXT"] }),
		Widgets.Alert(content, { variant = "danger", title = L["DATA_HOW"], text = L["DATA_HOW_MANY_ERROR"] }),
		examples.StatusBar(content),
		row(content, { Widgets.TextBox(content, { value = "60", error = L["DATA_HOW_MANY_ERROR"] }),
			Widgets.Select(content, { choices = choices("DATA_WHO_CHOICES"), value = 1 }),
			Widgets.Checkbox(content, { text = L["DATA_SOUND"], value = true }), Widgets.Switch(content, { text = L["DATA_SOUND"], value = true }),
			Widgets.Range(content, { min = 0, max = 100, value = 40, width = 200 }) }),
		Widgets.Tabs(content, { choices = choices("TOUR_PAGES", ICONS), value = 1, width = 500 }),
		row(content, { Widgets.Card(content, { variant = "with-number", title = L["DATA_COUNT"], note = L["DATA_ENOUGH"], width = 160 }),
			Widgets.Card(content, { variant = "with-title", title = L["DATA_HOW"], width = 240,
				children = { text(content, L["DATA_HOW_TEXT"]) } }) }),
		examples.Table(content), examples.LineChart(content) }
end

local function themes(stage) window(stage, dense, { title = L["PART_themes"] }, place(-140, 20, 620, 520)) end

local PARTS = {
	{ id = "windows", minutes = 7, stops = {
		{ id = "move", scene = plain },
		{ id = "large", scale = 150, scene = plain },
		{ id = "small", scale = 80, scene = plain },
		{ id = "reload", reload = true, scene = function(stage) plain(stage, PLACE, "gallery-reload") end },
		{ id = "gamescale", scene = plain },
		{ id = "two", scene = function(stage)
			plain(stage, place(-260, 60, 460, 320), "gallery-first", L["TOUR_FIRST"])
			plain(stage, place(-60, -60, 460, 320), "gallery-second", L["TOUR_SECOND"])
		end },
		-- the limits an addon may ask beyond those of the kit (KitSettings.lua); the large one is small enough to fit twice its size
		{ id = "half", scale = 50, scene = plain },
		{ id = "double", scale = 200, scene = function(stage) plain(stage, place(-260, 0, 420, 320)) end },
	} },
	{ id = "over", minutes = 6, stops = {
		{ id = "menu", scene = menus },
		{ id = "escape", scene = menus },
		{ id = "menularge", scale = 150, scene = menus },
		{ id = "dialog", scene = function(stage)
			local made
			window(stage, function(content)
				return { opener(content, L["TOUR_AGAIN_DIALOG"], function() made:Set("open", true) end), text(content, long(30)) }
			end)
			made = dialog(stage, stage.main, "confirmation")
		end },
		{ id = "question", scene = function(stage)
			local made
			window(stage, function(content)
				return { opener(content, L["TOUR_AGAIN_DIALOG"], function() made:Set("open", true) end), text(content, long(4)) }
			end)
			made = dialog(stage, stage.main, "question-with-text")
		end },
		{ id = "side", scene = function(stage)
			local panel
			window(stage, function(content)
				return { opener(content, L["TOUR_AGAIN_PANEL"], function() panel:Set("open", true) end), text(content, long(10)) }
			end)
			local main = stage.main
			panel = stage.Make("Drawer", main, { variant = "right", title = L["DATA_HOW"], text = L["DATA_HOW_TEXT"], open = true,
				children = { Widgets.Checkbox(main, { text = L["DATA_NOTICES"] }), text(main, long(6)) },
				actions = { { text = L["DATA_SEND"], variant = "primary" } } })
		end },
		{ id = "toasts", scene = function(stage)
			local function send()
				for i, variant in ipairs({ "info", "success", "warning", "danger" }) do
					Widgets.Toast(nil, { variant = variant, text = i .. ". " .. L["SAMPLE_WORD"] .. "\n" .. L["DATA_HOW_TEXT"],
						actions = { { text = L["SAMPLE_WORD"] } } })
				end
			end
			window(stage, function(content) return { opener(content, L["TOUR_AGAIN_TOASTS"], send) } end, { minHeight = 200 },
				place(-140, 60, 420, 220))
			send()
		end },
		{ id = "tips", scene = function(stage)
			window(stage, function(content)
				local tip = L["SAMPLE_LONG"]
				return { row(content, { Widgets.IconButton(content, { icon = "refresh", tooltip = L["SAMPLE_WORD"] }),
						Widgets.IconButton(content, { icon = "settings", tooltip = tip }),
						Widgets.Button(content, { text = L["DATA_SEND"], disabled = true, tooltip = L["DATA_HOW_MANY_ERROR"] }),
						Widgets.Chip(content, { variant = "filter", text = L["DATA_LOW"], tooltip = tip }) }),
					Widgets.TextBox(content, { placeholder = L["SAMPLE_WORD"], tooltip = tip }),
					Widgets.Checkbox(content, { text = L["DATA_NOTICES"], tooltip = tip }) }
			end, nil, place(-140, 20, 480, 320))
		end },
	} },
	{ id = "fight", minutes = 4, world = true, stops = {
		{ id = "window", scene = function(stage)
			local made
			window(stage, function(content)
				return { row(content, { Widgets.Button(content, { text = L["TOUR_MENU"], menu = choices("TOUR_CHOICES", ICONS) }),
						opener(content, L["TOUR_AGAIN_DIALOG"], function() made:Set("open", true) end) }),
					Widgets.TextBox(content, { placeholder = L["SAMPLE_WORD"] }), text(content, long(20)) }
			end)
			made = dialog(stage, stage.main, "confirmation")
			made:Set("open", false)
		end },
		{ id = "protected", scene = function(stage)
			-- a secure button is made and placed only out of a fight
			if InCombatLockdown() then
				stage.Note("wait", L["TOUR_WAIT_FIGHT"])
				local run = ns.Tour.running
				return Client.AfterFight(stage, function()
					if ns.Tour.running == run then ns.Tour.Go(run.part, run.stop) end
				end)
			end
			local made = stage.Window({ id = "gallery-protected", title = L["TOUR_PROTECTED"], minWidth = 420, minHeight = 300 }, PLACE)
			local content = made:Content()
			local box = Widgets.Checkbox(content, { text = L["DATA_NOTICES"], value = true })
			local field = Widgets.Field(content, { text = L["DATA_WHO_NAME"], children = { Widgets.TextBox(content, {}) } })
			-- the button is one of the things of the form, as an addon would have it: the form is protected with it
			local button = secureButton(stage, content)
			local form = stage.Make("Form", content, { width = 360, children = { box, { field, needs = box, hide = true }, button } })
			form:SetPoint("TOPLEFT")
		end },
	} },
	{ id = "typing", minutes = 7, stops = {
		{ id = "boxes", scene = function(stage)
			window(stage, function(content, made)
				local form = made:Form()   -- what Tab goes through
				return { Widgets.TextBox(content, { placeholder = L["SAMPLE_WORD"], width = 320, form = form }),
					Widgets.TextBox(content, { variant = "number", value = "20", stepButtons = true, min = 0, max = 100, form = form }),
					Widgets.TextBox(content, { variant = "search", width = 320, form = form }),
					Widgets.TextBox(content, { variant = "with-prefix-or-suffix", prefix = "+", suffix = "%", value = "5", form = form }) }
			end)
		end },
		{ id = "area", watch = true, scene = function(stage)
			window(stage, function(content)
				return { text(content, L["TOUR_BOX_KIT"]), Widgets.TextArea(content, { value = long(30), width = 460, height = 180 }),
					text(content, L["TOUR_BOX_GAME"]), gameBox(stage, content, long(30)) }
			end, nil, place(-140, 20, 560, 540))
		end },
		{ id = "copy", watch = "note", scene = function(stage)
			window(stage, function(content)
				stage.paste = ""   -- what is in the box now; it may be closed when the stop is answered
				local paste = Widgets.TextArea(content, { value = L["TOUR_PASTE_WORDS"], width = 460, height = 60, onChange = function(_, value)
					stage.paste = value
					pasted(stage, value)
				end })
				return { Widgets.CopyBox(content, { value = CODE, text = L["DATA_COPY"], width = 320 }),
					Widgets.Field(content, { text = L["TOUR_PASTE_HERE"], width = 460, children = { paste } }),
					Widgets.CopyBox(content, { variant = "text", value = long(40), text = L["TOUR_ONLY_COPY"], width = 460, height = 210 }) }
			end, nil, place(-140, 20, 560, 540))
		end, check = function(stage) pasted(stage, stage.paste or "", true) end },
		{ id = "wheel", watch = true, scene = function(stage)
			local rows = {}
			for i = 1, 100 do rows[i] = { id = i, text = i .. ". " .. L["SAMPLE_WORD"] } end
			window(stage, function(content)
				return { Widgets.List(content, { choices = rows, visibleRows = 6, width = 320 }), text(content, long(20)) }
			end)
		end },
		{ id = "table", scene = function(stage)
			window(stage, function(content) return { thousand(content) } end, nil, place(-140, 20, 560, 480))
		end },
		{ id = "chartsmall", scale = 80, scene = function(stage)
			window(stage, function(content) return { examples.LineChart(content) } end)
		end },
		{ id = "chartlarge", scale = 150, scene = function(stage)
			window(stage, function(content) return { examples.LineChart(content) } end)
		end },
		{ id = "chartnames", scene = function(stage)
			window(stage, function(content) return { ns.Showcase.NamedChart(content) } end)
		end },
		{ id = "chartcolumns", scene = function(stage)
			window(stage, function(content) return { ns.Showcase.NamedBars(content) } end)
		end },
		{ id = "chartlines", scene = function(stage)
			window(stage, function(content) return { ns.Showcase.NamedLines(content), ns.Showcase.NamedSparks(content) } end)
		end },
		{ id = "chartareas", scene = function(stage)
			window(stage, function(content) return { ns.Showcase.NamedAreas(content), ns.Showcase.NamedFade(content) } end)
		end },
		{ id = "chartround", scene = function(stage)
			window(stage, function(content) return { ns.Showcase.NamedRing(content), ns.Showcase.NamedPie(content) } end)
		end },
		{ id = "chartpoints", scene = function(stage)
			window(stage, function(content) return { ns.Showcase.NamedBubbles(content), ns.Showcase.NamedGrid(content) } end)
		end },
		{ id = "choices", scene = function(stage)
			window(stage, function(content)
				return { Widgets.Range(content, { min = 0, max = 100, value = 40, width = 300 }),
					Widgets.Range(content, { variant = "with-steps", min = 0, max = 100, step = 25, value = 50, stepButtons = true, width = 300 }),
					Widgets.Switch(content, { text = L["DATA_SOUND"] }),
					Widgets.ButtonGroup(content, { choices = choices("DATA_OFTEN_CHOICES"), value = 1 }),
					Widgets.Checkbox(content, { text = L["DATA_NOTICES"] }),
					Widgets.RadioGroup(content, { choices = choices("DATA_WHO_CHOICES"), value = 1 }),
					Widgets.ChipGroup(content, { variant = "filter", multiple = true, choices = choices("DATA_KINDS"), value = { 1 }, width = 300 }) }
			end)
		end },
	} },
	{ id = "things", minutes = 6, stops = {
		{ id = "shapes", scene = ns.Tries.Open, lines = ns.Tries.Lines },
		{ id = "bars", scene = kinds },
		{ id = "icons", scene = function(stage)
			window(stage, function(content)
				return { examples.IconSlot(content), text(content, L["TOUR_NO_ICON"]),
					row(content, { Widgets.IconSlot(content), Widgets.IconSlot(content, { texture = "Interface\\Icons\\KitNoSuchIcon" }),
						Widgets.IconSlot(content, { texture = "Interface\\Icons\\INV_Misc_Note_01", count = 99999 }),
						Widgets.IconSlot(content, { texture = "Interface\\Icons\\INV_Misc_Note_01", disabled = true, count = 5 }) }) }
			end)
		end },
		{ id = "appearance", scene = function(stage)
			local made = stage.Window({ id = "gallery-stage", title = L["DATA_LOOK"], minWidth = 420, minHeight = 300 },
				place(-140, 0, 620, 520))
			made:Set("children", { Widgets.AppearanceForm(made:Content(), { form = made:Form() }) })
		end },
		{ id = "form", scene = function(stage)
			window(stage, function(content) return { examples.Form(content) } end, nil, place(-140, 0, 440, 520))
		end },
		{ id = "onteal", scene = lit },
		{ id = "ontheme", activeColour = "theme", scene = lit },
	} },
	{ id = "themes", minutes = 7, stops = {
		{ id = "nebula", scene = themes },
		{ id = "aurora", theme = "aurora", scene = themes },
		{ id = "comet", theme = "comet", scene = themes },
		{ id = "redgreen", theme = "aurora", palette = "red-green", scene = themes },
		{ id = "blueyellow", theme = "comet", palette = "blue-yellow", scene = themes },
		{ id = "contrast", highContrast = true, textSize = 130, scene = themes },
		{ id = "game", font = "game", animations = false, effects = false, scene = themes },
		{ id = "readable", font = "readable", scene = themes },
		{ id = "narrow", scene = function(stage)
			window(stage, function(content) return { thousand(content, "sm") } end, nil, place(-140, 20, 560, 480))
		end },
		{ id = "browse", scene = function(stage)
			ns.Components.Open()
			stage.Later(ns.Components.Close)
		end },
	} },
	{ id = "frames", minutes = 5, world = true, stops = {
		{ id = "unit", scene = frames, lines = ns.Frames.Lines },
		{ id = "boss", scene = kinds },
		{ id = "bars", scene = frames, lines = ns.Frames.Lines },
		{ id = "skin", scene = frames, lines = ns.Frames.Lines },
		{ id = "fight", scene = frames, lines = ns.Frames.Lines },
	} },
	{ id = "units", minutes = 8, world = true, stops = {
		{ id = "members", scene = units },
		{ id = "yours", scene = units, lines = ns.UnitFrames.Lines },
		{ id = "wounds", scene = units, lines = ns.UnitFrames.Lines },
		{ id = "casts", scene = units, lines = ns.UnitFrames.Lines },
		{ id = "effects", scene = units, lines = ns.UnitFrames.Lines },
		{ id = "moved", reload = true, scene = groups, lines = ns.Groups.Lines },
	} },
}

ns.Stops = PARTS
