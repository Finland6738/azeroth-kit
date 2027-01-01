-- What the pages of the components show of one component: the buttons that open what would cover a page, an example with data for some, and
-- every case of its description (Cases.lua) with its name over it. One copy for the window of the components (Components.lua) and for the page
-- of the window of the look (PageComponents.lua). A component that raises is shown as such, with its name, and the others still work.
local _, ns = ...
local Registry, Widgets = ns.Kit.Registry, ns.Kit.Widgets
local Cases, L = ns.Cases, ns.L

-- `more`: beside its example, what the page of a component shows of it, by its name: a list of { what, make(parent) } (Charts.lua)
local Showcase = { failed = {}, more = {} }
ns.Showcase = Showcase

local MOST_FAILED = 20

-- What raised, for the report: `what` is the component and the case, `message` what the error said.
function Showcase.Failed(what, message)
	local line = ("%s: %s"):format(what, ns.Words(message))
	for _, one in ipairs(Showcase.failed) do
		if one == line then return end
	end
	if #Showcase.failed < MOST_FAILED then Showcase.failed[#Showcase.failed + 1] = line end
end

-- `make(parent)`, protected. When it raises, what it left on `parent` is hidden and a text with the name of `what` takes its place.
function Showcase.Build(what, parent, make)
	local shown = {}
	for _, child in ipairs({ parent:GetChildren() }) do shown[child] = child:IsShown() end
	local ok, made = pcall(make, parent)
	if ok then return made end
	Showcase.Failed(what, made)
	for _, child in ipairs({ parent:GetChildren() }) do
		if not shown[child] then pcall(child.Hide, child) end
	end
	return Widgets.Text(parent, { variant = "body", token = "danger", text = L["COMPONENT_FAILED"]:format(what) })
end

-- What opens over the page when its option says so: opened there, it would lie over the other cases.
local POPS = { Menu = true, Select = true }

-- `case` with its name over it, and, for one that opens over the page, the button that opens it.
local function cell(parent, component, case, words)
	local pops = POPS[component.name] and case.options.open == true
	if pops then
		local options = {}
		for name, value in pairs(case.options) do options[name] = value end
		options.open = false
		case = { label = case.label, state = case.state, options = options }
	end
	local widget = Cases.Make(component, case, parent, words)
	local things = { Widgets.Text(parent, { variant = "caption", size = "sm", text = case.label }), widget }
	if pops then
		things[3] = Widgets.Button(parent, { variant = "outline", text = L["SHOW_OVER"], onClick = function() widget:Set("open", true) end })
	end
	return Widgets.Layout(parent, { variant = "column", gap = "xs", children = things })
end

-- A component with data as an addon has them, not only words that show each option: a table with its search and its menu, a sheet, a chart and
-- a box to copy. No name of a person, a realm or a guild.
local function list(text)
	local out = {}
	for one in text:gmatch("[^|]+") do out[#out + 1] = one end
	return out
end

local function closeWindow(page)
	local window = page.window
	if not window then return end
	page.window = nil
	if page.opened then page.opened:Release() end
	page.opened = nil
	for _, thing in ipairs(page.things) do thing:Release() end
	window:Release()
end

local SHOWCASE = {}

function SHOWCASE.Table(parent)
	local rows, counts = {}, { 42, 3, 118, 16, 2, 67, 240, 9 }
	for i, name in ipairs(list(L["DATA_ITEMS"])) do
		rows[i] = { id = i, name = name, count = counts[i], note = counts[i] < 10 and L["DATA_LOW"] or L["DATA_ENOUGH"] }
	end
	return Widgets.Table(parent, { id = "sample-materials", width = 460, visibleRows = 5, search = true, onChange = function() end,
		columns = { { id = "name", title = L["DATA_ITEM"] }, { id = "count", title = L["DATA_COUNT"], width = 90, align = "end" },
			{ id = "note", title = L["DATA_NOTE"], width = 130 } }, rows = rows,
		menu = { { id = "ask", text = L["DATA_WHISPER"], icon = "chat" }, { id = "hide", text = L["DATA_HIDE"], icon = "visibility_off" } } })
end

function SHOWCASE.Sheet(parent)
	return Widgets.Sheet(parent, { variant = "name-and-value", width = 320, text = L["DATA_HOW_TEXT"], rows = { { title = L["DATA_HOW"] },
		{ text = L["DATA_NEEDED"], value = L["DATA_NEEDED_VALUE"] }, { text = L["DATA_WHERE"], value = L["DATA_WHERE_VALUE"] } } })
end

function SHOWCASE.LineChart(parent)
	local days, gathered, used = list(L["DATA_DAYS"]), {}, {}
	for i, value in ipairs({ 24, 36, 31, 52, 60, 78, 66 }) do gathered[i] = { y = value, text = days[i] } end
	for i, value in ipairs({ 18, 22, 40, 34, false, 55, 48 }) do used[i] = value end
	return Widgets.LineChart(parent, { width = 460, height = 220, toggle = true, series = { { text = L["DATA_GATHERED"], points = gathered },
		{ text = L["DATA_USED"], points = used } } })
end

function SHOWCASE.CopyBox(parent)
	return Widgets.CopyBox(parent, { width = 320, value = "KIT-7F3C-22", text = L["DATA_COPY"] })
end

local function choicesOf(text)
	local out = {}
	for i, one in ipairs(list(text)) do out[i] = { id = i, text = one } end
	return out
end

local function column(parent, gap, things)
	return Widgets.Layout(parent, { variant = "column", gap = gap, align = "start", children = things })
end

function SHOWCASE.Field(parent)
	local function field(options, control)
		options.width, options.children = 260, { control }
		return Widgets.Field(parent, options)
	end
	return column(parent, "lg", {
		field({ text = L["DATA_HOW_MANY"], hint = L["DATA_HOW_MANY_HINT"], required = true },
			Widgets.TextBox(parent, { variant = "number", value = "20" })),
		field({ text = L["DATA_HOW_MANY"], hint = L["DATA_HOW_MANY_HINT"], error = L["DATA_HOW_MANY_ERROR"], required = true },
			Widgets.TextBox(parent, { variant = "number", value = "60" })),
		field({ text = L["DATA_NOTE"] }, Widgets.TextArea(parent, { placeholder = L["DATA_HOW_TEXT"] })),
		-- the words at the left: a form gives them one column
		Widgets.Form(parent, { width = 360, children = {
			Widgets.Field(parent, { variant = "horizontal", text = L["DATA_WHO"],
				children = { Widgets.Select(parent, { choices = choicesOf(L["DATA_WHO_CHOICES"]), value = 1 }) } }),
			Widgets.Field(parent, { variant = "horizontal", text = L["DATA_HOW_MANY"], hint = L["DATA_HOW_MANY_HINT"],
				children = { Widgets.TextBox(parent, { variant = "number", value = "20" }) } }) } }) })
end

-- Filters as an addon has them: one of a few, and more than one in a row that goes to a second line.
function SHOWCASE.ChipGroup(parent)
	local kinds = choicesOf(L["DATA_KINDS"])
	kinds[1].badge = "3"
	return column(parent, "lg", { Widgets.ChipGroup(parent, { choices = choicesOf(L["DATA_FILTER_CHOICES"]), value = 1 }),
		Widgets.ChipGroup(parent, { variant = "filter", multiple = true, choices = kinds, value = { 1, 3 }, width = 300 }) })
end

-- A form as an addon has one: two rows that are off while the notices are, a name asked only for one person, and the buttons at its end.
function SHOWCASE.Form(parent)
	local function field(text, control, more)
		local options = { text = text, children = { control } }
		for key, value in pairs(more or {}) do options[key] = value end
		return Widgets.Field(parent, options)
	end
	local notices = Widgets.Checkbox(parent, { text = L["DATA_NOTICES"], value = true })
	local often = Widgets.ButtonGroup(parent, { choices = choicesOf(L["DATA_OFTEN_CHOICES"]), value = 1 })
	local sound = Widgets.Switch(parent, { text = L["DATA_SOUND"] })
	local who = Widgets.Select(parent, { choices = choicesOf(L["DATA_WHO_CHOICES"]), value = 1 })
	local buttons = Widgets.Layout(parent, { variant = "row", gap = "sm", justify = "end", children = {
		Widgets.Button(parent, { variant = "outline", text = L["DATA_CANCEL"] }), Widgets.Button(parent, { variant = "primary", text = L["DATA_SEND"] }) } })
	return Widgets.Form(parent, { width = 360, children = { notices, { field(L["DATA_OFTEN"], often), needs = notices },
		{ sound, needs = notices }, field(L["DATA_WHO"], who, { variant = "horizontal" }),
		{ field(L["DATA_WHO_NAME"], Widgets.TextBox(parent, {}), { variant = "horizontal", required = true }), needs = who, is = 3, hide = true }, buttons } })
end

function SHOWCASE.Toolbar(parent)
	return Widgets.Toolbar(parent, { width = 520, children = { Widgets.TextBox(parent, { variant = "search", width = 200 }),
		Widgets.Select(parent, { choices = choicesOf(L["DATA_FILTER_CHOICES"]), value = 1, width = 180 }),
		Widgets.Button(parent, { variant = "primary", text = L["DATA_NEW"] }), Widgets.IconButton(parent, { icon = "refresh" }),
		Widgets.IconButton(parent, { icon = "settings" }) } })
end

-- The page of the look, which acts on the gallery itself; in a window of the kit too, to see the scale.
function SHOWCASE.AppearanceForm(parent, page)
	local open = Widgets.Button(parent, { variant = "primary", text = L["SHOW_OVER"], onClick = function()
		closeWindow(page)
		local window = Widgets.Window(UIParent, { id = "sample-appearance", title = L["DATA_LOOK"], width = 620, height = 520,
			onClose = function() closeWindow(page) end })
		window:Set("children", { Widgets.AppearanceForm(window:Content(), { form = window:Form() }) })
		page.window, page.things = window, {}
	end })
	return column(parent, "lg", { open, Widgets.AppearanceForm(parent, {}) })
end

-- Bars of every colour with the numbers an addon would write on them, and the health of the player now, which the game hides. A health has its
-- marks; that of the enemy is hidden here, as the game hides it, so the game places them.
function SHOWCASE.StatusBar(parent)
	local hide = _G.secretwrap or function(value) return value end
	local bars = { { "health", "self", 3120, 4500, "3 120 / 4 500" }, { "health", "ally", 2040, 3000, "68 %" },
		{ "health", "neutral", 900, 900, "900" }, { "health", "hostile", hide(27000), hide(45000), "60 %" },
		{ "health", "boss", hide(2400000), hide(4000000), "60 %" }, { "health", "ally", 2040, 3000, "68 %", 750 },
		{ "health", "self", hide(1575), hide(4500), "35 %", hide(2700) }, { "resource", "mana", 1210, 2200, "1 210" },
		{ "experience", nil, 6400, 12000, "53 %" }, { "shield", nil, 300, 4500, "300" } }
	local names, things = list(L["DATA_BARS"]), {}
	local function line(name, options)
		options.width = 260
		things[#things + 1] = column(parent, "xs", { Widgets.Text(parent, { variant = "caption", text = name }),
			Widgets.StatusBar(parent, options) })
	end
	for i, bar in ipairs(bars) do line(names[i], { variant = bar[1], power = bar[2], value = bar[3], max = bar[4], text = bar[5],
		absorb = bar[6], marks = bar[1] == "health", large = bar[2] == "boss" }) end
	line(L["DATA_HEALTH_NOW"], { marks = true, value = _G.UnitHealth and _G.UnitHealth("player"), max = _G.UnitHealthMax and _G.UnitHealthMax("player"),
		absorb = _G.UnitGetTotalAbsorbs and _G.UnitGetTotalAbsorbs("player"),
		format = function(value) return value end })
	return column(parent, "md", things)
end

local UNITS = 500   -- how wide the rows of the made-up units are: what the window of /kitg units has room for

-- Made-up units in every state: the three ways to colour a health, what a member can be, the larger frame, the one of a pet, small ones, and those
-- with effects.
local function units(parent)
	local names, titles, at, things = list(L["FRAMES_NAMES"]), list(L["DATA_UNITS"]), 0, {}
	local hide = _G.secretwrap or function(value) return value end
	-- a unit with a health of 4,000, unless it says another
	local function one(options)
		at = at % #names + 1
		options.text, options.max = names[at], options.max or 4000
		options.power = options.power or "ally"
		if options.resource then options.resourceValue, options.resourceMax = options.resourceValue or 60, 100 end
		return Widgets.UnitFrame(parent, options)
	end
	local function group(made)
		things[#things + 1] = column(parent, "xs", { Widgets.Text(parent, { variant = "caption", text = titles[#things + 1] }),
			Widgets.Layout(parent, { variant = "flow", gap = "sm", width = UNITS, children = made }) })
	end
	for _, colours in ipairs({ "relation", "class", "wounds" }) do
		local made = {}
		for i, member in ipairs({ { 4000, "warrior", "rage", "tank" }, { 3000, "priest", "mana", "healer", 700 }, { 2100, "mage", "mana", "damage" },
			{ 1300, "druid", "energy", "damage", 900 }, { 500, "rogue", "energy", "damage" } }) do
			made[i] = one({ value = member[1], class = member[2], resource = member[3], role = member[4], absorb = member[5], colours = colours })
		end
		-- the other classes, where the health has their colour
		if colours == "class" then
			for i, class in ipairs({ "paladin", "hunter", "shaman", "warlock" }) do made[5 + i] = one({ value = 3000, class = class, resource = "mana", colours = colours }) end
		end
		group(made)
	end
	group({ one({ value = 2600, chosen = true, resource = "mana", role = "healer" }), one({ value = 2600, inRange = false, resource = "mana", role = "damage" }),
		one({ value = 2600, inRange = false, away = true, resource = "mana", role = "damage" }),
		one({ value = 0, dead = true, resource = "rage", role = "tank" }), one({ value = 2600, number = "missing", resource = "energy" }),
		one({ value = 2600, number = "current", resource = "mana" }),
		one({ value = hide(2600), max = hide(4000), missing = hide(1400), absorb = hide(600), number = "missing", resource = "mana" }),
		one({ value = 1200, max = 1500 }) })
	group({ one({ variant = "main", power = "self", value = 3100, absorb = 500, resource = "mana", who = "player", level = 60, ownLevel = 60 }),
		one({ variant = "main", power = "hostile", value = hide(5200), max = hide(9000), who = "elite", level = 63, ownLevel = 60 }),
		one({ variant = "main", power = "boss", value = hide(2400000), max = hide(4000000), large = true, who = "boss", level = -1, ownLevel = 60 }),
		one({ variant = "main", value = 0, dead = true, resource = "mana", who = "player", level = 52, ownLevel = 60 }),
		one({ variant = "main", power = "neutral", value = 700, max = 900, level = 57, ownLevel = 60 }) })
	group({ one({ variant = "pet", value = 1900, max = 2200, resource = "energy" }), one({ variant = "pet", value = 400, max = 2200, colours = "wounds" }) })
	local small = {}
	for i, value in ipairs({ 4000, 2900, 1700, 800, 0 }) do
		small[i] = one({ value = value, width = 82, height = 50, resource = "mana", dead = value == 0, colours = "wounds", role = i < 3 and "damage" or nil })
	end
	group(small)
	-- every kind of what harms, what helps, heals with a minute to go and one that began a while ago, what lacks in its two ways, and heals on their
	-- way with a shield, also hidden
	local function picture(name) return "Interface\\Icons\\" .. name end
	local mark, word = picture("Spell_Nature_Regeneration"), picture("Spell_Holy_WordFortitude")
	local heals, util = {}, _G.C_DurationUtil
	-- one that harms, with its picture for the other look, and how many times it is there
	local pictures = { magic = "Spell_Frost_FrostNova", curse = "Spell_Shadow_CurseOfSargeras", poison = "Ability_Creature_Poison_02",
		disease = "Spell_Shadow_CreepingPlague" }
	local function sick(kind, count) return { kind = kind, count = count, texture = picture(pictures[kind]) } end
	local magic, curse, poison, disease = sick("magic"), sick("curse"), sick("poison", 3), sick("disease")
	for i, name in ipairs({ "Spell_Nature_Rejuvenation", "Spell_Holy_Renew" }) do
		heals[i] = { texture = picture(name), count = i == 1 and 3 or nil }
		if util and util.CreateDuration then
			heals[i].duration = util.CreateDuration()
			heals[i].duration:SetTimeFromStart(GetTime() - (i - 1) * 40, 60)
		end
	end
	group({ one({ value = 2600, resource = "mana", role = "healer", harmful = { magic, curse, poison, disease }, helpful = { { texture = mark, count = 5 }, word } }),
		one({ value = 1900, resource = "energy", role = "damage", harmful = { poison }, helpful = { mark }, heals = heals, absorb = 500, incoming = 900 }),
		one({ value = 3300, resource = "mana", role = "damage", helpful = { mark }, lacking = word }),
		one({ value = 2600, resource = "rage", role = "tank", helpful = { mark }, heals = { heals[1] }, lacking = word, lackingEdge = true }),
		one({ value = hide(2200), max = hide(4000), resource = "mana", absorb = hide(500), incoming = hide(700) }),
		one({ value = 3600, resource = "mana", absorb = 500, incoming = 1500 }),
		one({ value = 1400, resource = "mana", width = 82, height = 50, harmful = { curse, sick("disease", 12) }, helpful = { mark, word }, heals = { heals[2] },
			incoming = 900 }),
		one({ variant = "main", power = "self", value = 2100, absorb = 300, incoming = 900, resource = "mana", who = "player", level = 60, ownLevel = 60,
			harmful = { magic, poison }, helpful = { mark }, heals = heals, lacking = word, lackingEdge = true }) })
	return column(parent, "md", things)
end
SHOWCASE.UnitFrame = units

-- Made-up casts: the look of each answer, the player's own, a channel, hidden, one with no picture and a long name; two that the client moves, for a
-- minute; and one under the larger frame of a unit.
function SHOWCASE.CastBar(parent)
	local titles, spells, things = list(L["DATA_CASTS"]), list(L["DATA_SPELLS"]), {}
	local hide, util = _G.secretwrap or function(value) return value end, _G.C_DurationUtil
	local function one(options)
		options.casting = options.casting or "cast"
		options.text = options.text or spells[1]
		if not options.duration then options.value, options.max = options.value or 1.7, options.max or 3 end
		return Widgets.CastBar(parent, options)
	end
	local function titled(made)
		things[#things + 1] = column(parent, "xs", { Widgets.Text(parent, { variant = "caption", text = titles[#things + 1] }), made })
	end
	local function picture(name) return "Interface\\Icons\\" .. name end
	local fire, holy = picture("Spell_Fire_FlameBolt"), picture("Spell_Holy_FlashHeal")
	for _, look in ipairs({ { notInterruptible = false }, { notInterruptible = false, cooling = true }, { notInterruptible = true }, {}, { sign = false } }) do
		look.texture = fire
		titled(one(look))
	end
	titled(one({ casting = "channel", text = spells[2], texture = holy, notInterruptible = false }))
	titled(one({ text = hide(spells[1]), texture = hide(fire), notInterruptible = hide(true) }))
	titled(one({ text = hide(spells[2]), texture = hide(holy), notInterruptible = hide(false), cooling = true }))
	titled(one({ text = spells[3], notInterruptible = false, value = 20, max = 62 }))
	if util and util.CreateDuration then
		for i, casting in ipairs({ "cast", "channel" }) do
			local minute = util.CreateDuration()
			minute:SetTimeFromStart(GetTime(), 60)
			titled(one({ casting = casting, text = spells[i], texture = i == 1 and fire or holy, duration = minute, notInterruptible = false }))
		end
	end
	titles[#things + 1] = titles[#titles]
	titled(column(parent, 2, { Widgets.UnitFrame(parent, { variant = "main", power = "hostile", value = hide(5200), max = hide(9000), who = "elite", level = 63,
		ownLevel = 60, text = list(L["FRAMES_NAMES"])[3] }), one({ width = 275, texture = fire, notInterruptible = false }) }))
	return Widgets.Layout(parent, { variant = "flow", gap = "md", width = UNITS, children = things })
end

function SHOWCASE.IconSlot(parent)
	local out = {}
	for i, slot in ipairs({ { "item", "INV_Potion_54", 20 }, { "item" }, { "ability", "Spell_Holy_FlashHeal" },
		{ "buff", "Spell_Holy_WordFortitude" }, { "debuff", "Spell_Shadow_ShadowWordPain", 3 } }) do
		out[i] = Widgets.IconSlot(parent, { variant = slot[1], texture = slot[2] and "Interface\\Icons\\" .. slot[2], count = slot[3],
			tooltip = list(L["DATA_SLOTS"])[i], onClick = function() end })
	end
	return Widgets.Toolbar(parent, { children = out })
end

-- What opens over a window is not open in the page, which it would cover: a button opens it over the gallery, and it is released when it closes.
local function over(page, component, variant, words, window)
	local options = { variant = variant, title = words.text, open = true,
		actions = { { text = words.text, variant = "outline" }, { text = words.text, variant = "primary" } } }
	if component.options.text then options.text = words.long end
	if component.options.children then
		options.children = { Widgets.Text(window, { variant = "body", text = words.long, wrap = true }) }
		if variant == "question-with-text" then
			options.children[2] = Widgets.TextBox(window, { placeholder = words.text })
		end
	end
	options.onClose = function(widget)
		page.opened = nil
		widget:Release()
	end
	page.opened = Widgets[component.name](window, options)
end

-- The same for what goes to a corner of the screen: the kit releases it when it is gone.
local function corner(component, variant, words)
	Widgets[component.name](nil, { variant = variant, text = words.text .. "\n" .. words.long, actions = { { text = words.text } } })
end

-- A real window over the gallery, with its pages at the side, what opens on it, and a button that locks it. It keeps its place as those of an
-- addon do.
local function openWindow(page, variant, words)
	closeWindow(page)
	local narrow = variant == "compact"
	local window = Widgets.Window(UIParent, { variant = variant, id = "sample-" .. variant, title = words.text, note = words.long, icon = "hub",
		onClose = function() closeWindow(page) end })
	local content, form = window:Content(), window:Form()
	local choices = {}
	for i, icon in ipairs({ "home", "account_balance", "assignment", "receipt_long", "group_add", "person", "settings", "lock" }) do
		choices[i] = { id = i, text = words.text .. " " .. i, icon = icon, badge = i == 3 and 3 or nil, new = i == 5, disabled = i == 8,
			note = i == 8 and words.long or nil }
	end
	-- titles over two groups of pages: words, and a line in the narrow form
	table.insert(choices, 5, { header = true, text = words.text })
	table.insert(choices, 1, { header = true, text = words.text })
	local pages = Widgets.Nav(content, { variant = narrow and "icons-only" or "side-menu", choices = choices, value = 2, form = form,
		width = narrow and 44 or 200 })
	pages:SetPoint("TOPLEFT")
	pages:SetPoint("BOTTOMLEFT")
	local lock = Widgets.IconButton(window:TitleBar(), { icon = "lock", form = form, onClick = function(self)
		local locked = not window:Get("locked")
		window:Set("locked", locked)
		self:Set("chosen", locked)
	end })
	window:TitleBar():Add(lock)
	local list = { Widgets.Text(content, { variant = "body", text = words.long, wrap = true }) }
	for i, one in ipairs({ { "Dialog", "confirmation" }, { "Drawer", "right" } }) do
		list[i + 1] = Widgets.Button(content, { text = one[1], form = form, onClick = function()
			if page.opened then page.opened:Release() end
			over(page, Registry.Get(one[1]), one[2], words, window)
		end })
	end
	local area = Widgets.ScrollArea(content, { children = list })
	area:SetPoint("TOPLEFT", pages, "TOPRIGHT", 12, 0)
	area:SetPoint("BOTTOMRIGHT")
	page.window, page.things = window, { pages, area }
end

-- The buttons for that, one for each variant.
local function openers(plan, page, component, words, window)
	local covers, piles, stands = component.options.backdrop, component.options.seconds and component.options.closable, component.options.resizable
	if not (covers or piles or stands) then return end
	for _, variant in ipairs(component.variants) do
		plan[#plan + 1] = { component.name .. " " .. variant.id, function(parent)
			local open = Widgets.Button(parent, { variant = "primary", text = L["SHOW_OVER"], onClick = function()
				if piles then return corner(component, variant.id, words) end
				if stands then return openWindow(page, variant.id, words) end
				if page.opened then page.opened:Release() end
				over(page, component, variant.id, words, window)
			end })
			return Widgets.Layout(parent, { variant = "column", gap = "xs", children = {
				Widgets.Text(parent, { variant = "caption", size = "sm", text = variant.id }), open } })
		end }
	end
end

-- The things of the page of one component, in order, each as { what, make }, and its cases. `page` remembers what is opened over `window`.
function Showcase.Plan(page, name, window)
	local component, words = Registry.Get(name), { text = L["SAMPLE_WORD"], long = L["SAMPLE_LONG"] }
	local plan = {}
	openers(plan, page, component, words, window)
	if SHOWCASE[name] then plan[#plan + 1] = { name, function(parent) return SHOWCASE[name](parent, page) end } end
	for _, one in ipairs(Showcase.more[name] or {}) do plan[#plan + 1] = one end
	local ok, cases = pcall(Cases.Of, component, words)
	if not ok then
		local message = cases
		plan[#plan + 1] = { name, function() error(message, 0) end }
		cases = {}
	end
	for _, case in ipairs(cases) do
		plan[#plan + 1] = { name .. " " .. case.label, function(parent) return cell(parent, component, case, words) end }
	end
	return plan, cases
end

-- Takes away what was opened over the page.
function Showcase.Close(page)
	if page.opened then page.opened:Release() end
	page.opened = nil
	closeWindow(page)
end

Showcase.examples = SHOWCASE
