-- The family Data: Table, what it does beside what every component does (test_components.lua).
local ns, Kit, W, saved, texts, prefixes = nil, nil, nil, {}, {}, 0

local function load(style)
	prefixes = prefixes + 1
	saved, texts = {}, {}
	ns = { KitSettings = { name = "Example Addon", prefix = "ExampleData" .. prefixes, style = style, path = "Interface\\AddOns\\ExampleAddon\\",
		get = function(key) return saved[key] end, set = function(key, value) saved[key] = value end, watch = function() end,
		text = function(key) return texts[key] end } }
	Mock.LoadList("Kit.xml", "ExampleAddon", ns)
	Mock.LoadFamily("UI/Data/Data.xml", "ExampleAddon", ns)
	Kit = ns.Kit
	W = Kit.Widgets
end

local function put(widget)
	widget:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 10, -10)
	return widget
end

local function painted(have, token)
	local r, g, b = Kit.Theme.Colour(token)
	near(have[1], r, 1e-6, token)
	near(have[2], g, 1e-6, token)
	near(have[3], b, 1e-6, token)
end

local COLUMNS = { { id = "name", title = "Name" }, { id = "n", title = "Number", width = 80, align = "end" } }

local function data(...)
	local out = {}
	for i = 1, select("#", ...) do
		local one = select(i, ...)
		out[i] = { id = "r" .. i, name = one[1], n = one[2] }
	end
	return out
end

local function few() return data({ "Bea", 3 }, { "alba", 1 }, { "Carlo", 2 }) end

local function table_(options)
	options = options or {}
	options.columns = options.columns or COLUMNS
	options.rows = options.rows or few()
	options.width = options.width or 300
	return put(W.Table(UIParent, options))
end

-- The row frame that shows the place `index`.
local function row(one, index) return one.kit.rows:Of(index) end

local function said(one, index, column)
	local frame = row(one, index)
	return frame and frame.kit.cells[column or 1]:GetText()
end

-- The first cells of the rows in sight, in their order.
local function names(one, column)
	local out = {}
	for i = 1, #one.kit.view do
		local frame = row(one, i)
		if not frame then break end
		out[#out + 1] = frame.kit.cells[column or 1]:GetText()
	end
	return out
end

local function head(one, i) return one.kit.heads[i] end

local function formed(one)
	local form = Kit.Keys.Form(CreateFrame("Frame", nil, UIParent))
	one:Set("form", form)
	return form
end

describe("a table", function()
	before_boot(function() load() end)

	it("has its columns: fixed ones, those that share what is left, and the numbers at the end in the font of numbers", function()
		local one = table_()
		local places = one.kit.places
		eq(places[2].width, 80)
		eq(places[1].width, 220)
		eq(places[1].left + places[1].width, places[2].left)
		local cell = row(one, 1).kit.cells
		eq(cell[1]:GetText(), "Bea")
		eq(cell[2]:GetText(), "3")
		eq(Mock.Look(cell[1]).justifyH, "LEFT")
		eq(Mock.Look(cell[2]).justifyH, "RIGHT")
		local number = select(1, cell[2]:GetFont())
		truthy(number ~= select(1, cell[1]:GetFont()), "the font of numbers")
		eq(head(one, 2).kit.label:GetText(), "Number")
		painted(Mock.Look(head(one, 1).kit.label).textColor, "text-3")
		one:Set("align", "center")
		eq(Mock.Look(row(one, 1).kit.cells[1]).justifyH, "CENTER")
		eq(Mock.Look(row(one, 1).kit.cells[2]).justifyH, "RIGHT", "what the column says")
	end)

	it("says what `text` of a column says, a hidden value too", function()
		local secret = Mock.Secret("hidden name")
		local one = table_({ columns = { { id = "name", title = "Name" }, { id = "double", title = "Double", text = function(datum)
			return datum.n and datum.n * 2
		end } }, rows = { { id = 1, name = secret, n = 2 }, { id = 2, name = "Plain", n = 4 } } })
		truthy(issecretvalue(row(one, 1).kit.cells[1]:GetText()))
		eq(row(one, 1).kit.cells[2]:GetText(), "4")
		eq(row(one, 2).kit.cells[1]:GetText(), "Plain")
		one:Set("search", true)
		Mock.Click(one.kit.field.kit.edit)
		Mock.Type("p")
		eq(#one.kit.view, 1, "a hidden value is not compared")
		eq(said(one, 1), "Plain")
	end)

	it("keeps every column at least as wide as it says, and lets the fixed ones give way", function()
		local columns = { { id = "a", width = 200 }, { id = "b", minWidth = 100 }, { id = "c" } }
		local one = table_({ columns = columns, width = 360 })
		local places = one.kit.places
		eq(places[2].width, 100, "its least")
		eq(places[3].width, 60, "what is left")
		eq(places[1].width, 200)
		one:Set("width", 250)
		places = one.kit.places
		eq(places[2].width, 100)
		eq(places[3].width, 48)
		near(places[1].width, 102, 1)
		one:Set("width", 150)
		places = one.kit.places
		eq(places[1].width, 32, "the fixed one gives way to its floor")
		eq(places[2].width, 100)
		eq(places[3].width, 18, "what does not fit is cut")
		one:Set("width", 100)
		places = one.kit.places
		eq(#places, 2, "what starts past the edge is not there")
		eq(places[2].width, 68)
		falsy(head(one, 3):IsShown())
		falsy(row(one, 1).kit.cells[3]:IsShown())
		one:Set("width", 360)
		truthy(head(one, 3):IsShown())
		truthy(row(one, 1).kit.cells[3]:IsShown())
	end)

	it("sorts by a column at a click of its header, and turns at another", function()
		local told = {}
		local one = table_({ onSort = function(self, column, descending) told[#told + 1] = { self, column, descending } end })
		deepEq(names(one), { "Bea", "alba", "Carlo" }, "as they are given")
		falsy(head(one, 1).kit.arrow:IsShown())
		Mock.Click(head(one, 1))
		deepEq(names(one), { "alba", "Bea", "Carlo" }, "whatever their case")
		truthy(head(one, 1).kit.arrow:IsShown())
		painted(Mock.Look(head(one, 1).kit.label).textColor, "accent-text")
		deepEq(one:Get("sort"), { column = "name", descending = false })
		Mock.Click(head(one, 1))
		deepEq(names(one), { "Carlo", "Bea", "alba" })
		eq(#told, 2)
		eq(told[1][1], one)
		eq(told[1][2], "name")
		eq(told[1][3], false)
		eq(told[2][3], true)
		Mock.Click(head(one, 2))
		deepEq(names(one, 2), { "1", "2", "3" })
		falsy(head(one, 1).kit.arrow:IsShown())
		one:Set("sort", { column = "n", descending = true })
		deepEq(names(one, 2), { "3", "2", "1" })
		eq(#told, 3, "a Set tells nobody")
		one:Set("sort", nil)
		deepEq(names(one), { "Bea", "alba", "Carlo" })
	end)

	it("does not sort by a column that says it does not", function()
		local one = table_({ columns = { { id = "name", title = "Name", sortable = false }, COLUMNS[2] } })
		Mock.Click(head(one, 1))
		isNil(one:Get("sort"))
		deepEq(names(one), { "Bea", "alba", "Carlo" })
		one:Set("sort", { column = "name" })
		deepEq(names(one), { "Bea", "alba", "Carlo" })
		Mock.Hover(head(one, 1))
		eq(head(one, 1).kit.parts.layer:GetAlpha(), 0, "it does not look pressable")
		Mock.Hover(head(one, 2))
		Mock.Advance(1)
		truthy(head(one, 2).kit.parts.layer:GetAlpha() > 0)
	end)

	it("keeps what is equal in the order given, and what has no value last both ways", function()
		local secret = Mock.Secret(5)
		local rows = data({ "one", 2 }, { "two", secret }, { "three", 1 }, { "four", 2 }, { "five", "" }, { "six", 0 / 0 },
			{ "seven", nil }, { "eight", 1 })
		local one = table_({ rows = rows, visibleRows = 20 })
		Mock.Click(head(one, 2))
		deepEq(names(one), { "three", "eight", "one", "four", "two", "five", "six", "seven" })
		Mock.Click(head(one, 2))
		deepEq(names(one), { "one", "four", "three", "eight", "two", "five", "six", "seven" })
	end)

	it("sorts numbers and texts that are numbers before the other texts, and \"nan\" and \"inf\" are texts", function()
		local rows = data({ "inf", "inf" }, { "ten", "10" }, { "nine", 9 }, { "nan", "nan" }, { "a", "apple" }, { "n", "Zed" })
		local one = table_({ rows = rows, visibleRows = 20 })
		Mock.Click(head(one, 2))
		deepEq(names(one), { "nine", "ten", "a", "inf", "nan", "n" })
		-- true over false, and the codes of a colour do not count
		one:Set({ rows = data({ "yes", true }, { "no", false }), sort = { column = "n" } })
		deepEq(names(one), { "no", "yes" })
		one:Set({ rows = data({ "b", "Beta" }, { "a", "|cffff0000Alpha|r" }), sort = { column = "n" } })
		deepEq(names(one), { "a", "b" })
	end)

	it("orders texts as the game does, accented letters whole", function()
		local rows = data({ "\195\137mile" }, { "\195\169lan" }, { "zoo" }, { "Emma" })
		local one = table_({ rows = rows, sort = { column = "name" }, visibleRows = 20 })
		deepEq(names(one), { "Emma", "zoo", "\195\169lan", "\195\137mile" })
	end)

	it("sorts by `value` of the column when it has one", function()
		local columns = { { id = "name", title = "Name", value = function(datum) return datum.rank end } }
		local one = table_({ columns = columns, rows = { { name = "x", rank = 3 }, { name = "y" }, { name = "z", rank = 1 } },
			sort = { column = "name" } })
		deepEq(names(one), { "z", "x", "y" })
	end)

	it("keeps the order the player chose under its id, before the one given at the start", function()
		local one = table_({ id = "members" })
		Mock.Click(head(one, 1))
		Mock.Click(head(one, 1))
		deepEq(saved["table.members"], { column = "name", descending = true })
		local two = table_({ id = "members", sort = { column = "n" } })
		deepEq(names(two), { "Carlo", "Bea", "alba" })
		deepEq(two:Get("sort"), { column = "name", descending = true })
		two:Set("sort", { column = "n" })
		deepEq(names(two, 2), { "1", "2", "3" }, "a Set after that wins")
		two:Set("rows", few())
		deepEq(names(two, 2), { "1", "2", "3" })
		-- a saved order for a column that is not there, or is not one, is not taken
		saved["table.other"] = { column = "gone" }
		saved["table.third"] = "name"
		deepEq(names(table_({ id = "other", sort = { column = "n" } }), 2), { "1", "2", "3" })
		deepEq(names(table_({ id = "third", sort = { column = "n" } }), 2), { "1", "2", "3" })
	end)

	it("applies the saved order also when its columns come later", function()
		saved["table.late"] = { column = "n", descending = true }
		local one = put(W.Table(UIParent, { id = "late", width = 300 }))
		one:Set({ columns = COLUMNS, rows = few() })
		deepEq(names(one, 2), { "3", "2", "1" })
	end)

	it("reads its rows again in the kept order when its id comes after it", function()
		saved["table.members"] = { column = "n" }
		local one = table_()
		deepEq(names(one, 2), { "3", "1", "2" }, "as given, without an id")
		one:Set("id", "members")
		deepEq(names(one, 2), { "1", "2", "3" })
		deepEq(one:Get("sort"), { column = "n", descending = false })
		-- another id has another order, or that of the addon when nothing is kept under it
		saved["table.back"] = { column = "n", descending = true }
		one:Set("id", "back")
		deepEq(names(one, 2), { "3", "2", "1" })
		one:Set("id", "nothing kept")
		deepEq(names(one, 2), { "3", "1", "2" })
		isNil(one:Get("sort"))
	end)

	it("follows the kept order after a change of profile or a reset, without telling onSort", function()
		local told = 0
		local one = table_({ id = "members", sort = { column = "name" }, onSort = function() told = told + 1 end })
		deepEq(names(one), { "alba", "Bea", "Carlo" })
		-- another profile: its order is under the same key
		saved["table.members"] = { column = "n", descending = true }
		Kit.Settings.Changed:Fire()
		deepEq(names(one, 2), { "3", "2", "1" })
		eq(told, 0)
		-- a click turns the order of the new profile, not that of the old one
		Mock.Click(head(one, 2))
		deepEq(saved["table.members"], { column = "n", descending = false })
		eq(told, 1)
		-- the value of this table alone, and that of another one
		saved["table.members"] = { column = "n", descending = true }
		Kit.Settings.Changed:Fire("table.other")
		deepEq(names(one, 2), { "1", "2", "3" })
		Kit.Settings.Changed:Fire("table.members")
		deepEq(names(one, 2), { "3", "2", "1" })
		-- a reset: the order the addon gave
		saved["table.members"] = nil
		Kit.Settings.Changed:Fire()
		deepEq(names(one), { "alba", "Bea", "Carlo" })
		eq(told, 1)
		-- released, it hears nothing more
		one:Release()
		saved["table.members"] = { column = "n" }
		Kit.Settings.Changed:Fire()
		local two = table_()
		deepEq(names(two, 2), { "3", "1", "2" })
		Kit.Settings.Changed:Fire()
		deepEq(names(two, 2), { "3", "1", "2" })
		deepEq(Mock.errors, {})
	end)

	it("does not sort again when the settings change and its order does not", function()
		local made = 0
		saved["table.same"] = { column = "n", descending = true }
		local one = table_({ id = "same", columns = { { id = "name", title = "Name" },
			{ id = "n", title = "N", value = function(datum) made = made + 1 return datum.n end } } })
		deepEq(names(one, 2), { "3", "2", "1" })
		local before = made
		truthy(before > 0)
		Kit.Settings.Changed:Fire()
		eq(made, before)
		saved["table.same"] = nil
		one:Release()
	end)

	it("takes a row at a click, by its id, and keeps it when the data are given again or sorted", function()
		local told = {}
		local one = table_({ onChange = function(self, id) told[#told + 1] = id end })
		Mock.Click(row(one, 2))
		deepEq(told, { "r2" })
		eq(one:Get("value"), "r2")
		truthy(row(one, 2).kit.flags.selected)
		Mock.Click(row(one, 2))
		eq(#told, 1, "the chosen one again tells nothing")
		Mock.Click(head(one, 1))
		eq(said(one, 1), "alba")
		truthy(row(one, 1).kit.flags.selected)
		falsy(row(one, 2).kit.flags.selected)
		one:Set("rows", data({ "Dora", 4 }, { "alba", 1 }))
		truthy(row(one, 1).kit.flags.selected)
		one:Set("value", { "r1", "r2" })
		eq(#told, 1, "a Set tells nobody")
		truthy(row(one, 1).kit.flags.selected and row(one, 2).kit.flags.selected)
		Mock.Click(row(one, 2))
		eq(one:Get("value"), "r1", "one only is chosen by a click")
		eq(#told, 2)
	end)

	it("takes no row without onChange, and hears every press with onRowClick", function()
		local heard = {}
		local one = table_({ onRowClick = function(_, datum, button) heard[#heard + 1] = datum.name .. " " .. button end })
		Mock.Click(row(one, 1))
		Mock.Click(row(one, 2), "RightButton")
		deepEq(heard, { "Bea LeftButton", "alba RightButton" })
		isNil(one:Get("value"))
		falsy(row(one, 1).kit.flags.selected)
	end)

	it("opens the menu of a row at the right button, and the choice hears the row as it is then", function()
		local heard = {}
		local choices = { { id = "whisper", text = "Whisper", onClick = function(self, id, datum)
			heard[#heard + 1] = { self, id, datum.name }
		end } }
		local one = table_({ menu = choices })
		Mock.Click(row(one, 1))
		falsy(Kit.Popup.Of(one), "the left button opens nothing")
		Mock.Click(row(one, 2), "RightButton")
		truthy(Kit.Popup.Of(one))
		-- the data come again while it is open: the row of the same id is the one heard
		one:Set("rows", data({ "Bea", 3 }, { "Alda", 1 }))
		truthy(Kit.Popup.Of(one))
		Mock.Key("DOWN")
		Mock.Key("ENTER")
		eq(#heard, 1)
		eq(heard[1][1], one)
		eq(heard[1][2], "whisper")
		eq(heard[1][3], "Alda")
		falsy(Kit.Popup.Of(one))
		Mock.Click(row(one, 2), "RightButton")
		one:Set("rows", data({ "Bea", 3 }))
		falsy(Kit.Popup.Of(one), "its row is gone")
		Mock.Click(row(one, 1), "RightButton")
		one:Set("menu", { { id = "invite", text = "Invite" } })
		truthy(Kit.Popup.Of(one))
		one:Set("loading", true)
		falsy(Kit.Popup.Of(one))
		one:Set("loading", false)
		Mock.Click(row(one, 1), "RightButton")
		one:Set("disabled", true)
		falsy(Kit.Popup.Of(one))
		one:Set("disabled", false)
		Mock.Click(row(one, 1), "RightButton")
		one:Set("menu", nil)
		falsy(Kit.Popup.Of(one))
		Mock.Click(row(one, 1), "RightButton")
		falsy(Kit.Popup.Of(one))
		one:Set("menu", choices)
		Mock.Click(row(one, 1), "RightButton")
		truthy(Kit.Popup.Of(one))
		one:Release()
		falsy(Kit.Popup.Of(one), "released with its menu open")
		falsy(Kit.Popup.Of(table_({ menu = choices })))
	end)

	it("has titles in the menu of a row, which the keys pass over", function()
		local heard = {}
		local one = table_({ menu = { { header = true, text = "Message" },
			{ id = "whisper", text = "Whisper", onClick = function(_, id) heard[#heard + 1] = id end } } })
		Mock.Click(row(one, 1), "RightButton")
		Mock.Key("DOWN")
		Mock.Key("ENTER")
		deepEq(heard, { "whisper" })
		one:Set("menu", { { header = true, text = "Nothing" } })
		Mock.Click(row(one, 1), "RightButton")
		falsy(Kit.Popup.Of(one))
		one:Release()
	end)

	it("opens the menu onRowClick set for that row", function()
		local one = table_({ onRowClick = function(self, datum, button)
			if button == "RightButton" then self:Set("menu", { { id = datum.id, text = datum.name } }) end
		end })
		Mock.Click(row(one, 3), "RightButton")
		truthy(Kit.Popup.Of(one))
		eq(one.kit.menu[1].id, "r3")
	end)

	it("makes only the rows it shows, and keeps the place and the keyboard when the data come again", function()
		local many = {}
		for i = 1, 1000 do many[i] = { id = i, name = "n" .. i, n = i } end
		local one = table_({ rows = many, visibleRows = 6 })
		local made = #one.kit.rows.frames
		truthy(made <= 8, made)
		local form = formed(one)
		truthy(form:Focus(one))
		Mock.Key("END")
		eq(said(one, 1000), "n1000")
		truthy(row(one, 1000):IsShown())
		truthy(row(one, 1000).kit.flags.focus)
		eq(#one.kit.rows.frames, made)
		local offset = one.kit.pane:Offset()
		truthy(offset > 0)
		one:Set("rows", many)
		eq(one.kit.pane:Offset(), offset, "the place stays")
		truthy(row(one, 1000).kit.flags.focus)
		Mock.Click(head(one, 1))
		eq(one.kit.pane:Offset(), offset)
		truthy(row(one, 1000), "n999 is last as text")
		local at = one.kit.cursor
		eq(one.kit.view[at].id, 1000, "the keyboard goes with its row")
		truthy(at < 1000)
		one:Set("rows", { many[1] })
		eq(one.kit.pane:Offset(), 0)
		eq(one.kit.cursor, 1)
		eq(said(one, 1), "n1")
	end)

	it("is one stop of Tab: the arrows move over the rows, Space and Enter press", function()
		local heard = {}
		local one = table_({ rows = data({ "a" }, { "b" }, { "c" }, { "d" }, { "e" }, { "f" }, { "g" }, { "h" }), visibleRows = 4,
			onRowClick = function(_, datum) heard[#heard + 1] = datum.name end })
		local form = formed(one)
		truthy(form:Focus(one))
		local function on() return one.kit.view[one.kit.cursor].datum.name end
		eq(on(), "a")
		truthy(row(one, 1).kit.flags.focus)
		Mock.Key("DOWN")
		Mock.Key("DOWN")
		eq(on(), "c")
		Mock.Key("UP")
		eq(on(), "b")
		Mock.Key("END")
		eq(on(), "h")
		truthy(row(one, 8), "in sight")
		Mock.Key("HOME")
		eq(on(), "a")
		Mock.Key("PAGEDOWN")
		truthy(on() > "b")
		Mock.Key("PAGEUP")
		eq(on(), "a")
		Mock.Key("SPACE")
		Mock.Key("ENTER")
		deepEq(heard, { "a", "a" })
	end)

	it("has a field over the header that keeps the rows that hold what is written", function()
		texts.KIT_SEARCH, texts.KIT_NOTHING_FOUND = "Search", "Nothing found"
		local one = table_({ search = true, empty = "No rows" })
		local field = one.kit.field
		truthy(field:IsShown())
		truthy(one.kit.head:GetTop() < field:GetBottom())
		Mock.Click(field.kit.edit)
		Mock.Type("A")
		deepEq(names(one), { "Bea", "alba", "Carlo" })
		Mock.Type("L")
		deepEq(names(one), { "alba" })
		Mock.Type("z")
		eq(#one.kit.view, 0)
		eq(one.kit.empty:GetText(), "Nothing found")
		one:Set("rows", {})
		eq(one.kit.empty:GetText(), "No rows")
		one:Set("rows", few())
		eq(#one.kit.view, 0, "what was written stays")
		one:Set("search", false)
		isNil(one.kit.field)
		deepEq(names(one), { "Bea", "alba", "Carlo" })
		one:Set("search", true)
		eq(one.kit.field:Get("value"), nil)
	end)

	it("goes to its search field first with Tab", function()
		local parent = CreateFrame("Frame", nil, UIParent)
		local form = Kit.Keys.Form(parent)
		local one = table_({ search = true, form = form })
		truthy(form:Focus())
		truthy(one.kit.field.kit.flags.focus)
		Mock.Key("TAB")
		truthy(one.kit.flags.focus)
	end)

	it("says `empty` without rows, and waits with a spinner that answers to nothing", function()
		local one = table_({ rows = {}, empty = "No rows" })
		truthy(one.kit.empty:IsShown())
		eq(one.kit.empty:GetText(), "No rows")
		falsy(one:IsEnabled(), "not a stop of Tab")
		one:Set("rows", few())
		falsy(one.kit.empty:IsShown())
		truthy(one:IsEnabled())
		one:Set("loading", true)
		truthy(one.kit.spinner:IsShown())
		falsy(one.kit.pane.frame:IsShown())
		truthy(one.kit.head:IsShown())
		Mock.Click(head(one, 1))
		isNil(one:Get("sort"))
		one:Set("loading", false)
		isNil(one.kit.spinner)
		truthy(one.kit.pane.frame:IsShown())
	end)

	it("answers to nothing when it is disabled", function()
		local heard = 0
		local one = table_({ disabled = true, onRowClick = function() heard = heard + 1 end, onSort = function() heard = heard + 1 end })
		Mock.Click(row(one, 1))
		Mock.Click(head(one, 1))
		eq(heard, 0)
		isNil(one:Get("sort"))
		falsy(one:IsEnabled())
	end)

	local TREE = {
		{ id = "g1", name = "Group one", kids = { { id = "b", name = "Bet" }, { id = "a", name = "Alf" } } },
		{ id = "g2", name = "Another", kids = {} },
		{ id = "g3", name = "Last", kids = { { id = "c", name = "Cid", kids = { { id = "d", name = "Deep" } } } } },
	}
	local function tree(_, datum) return datum.kids end

	it("has a tree: rows under a row, closed until the player opens them", function()
		local one = table_({ variant = "tree", rows = TREE, tree = tree, columns = { COLUMNS[1] } })
		deepEq(names(one), { "Group one", "Another", "Last" })
		truthy(row(one, 1).kit.twist:IsShown())
		falsy(row(one, 2).kit.twist and row(one, 2).kit.twist:IsShown(), "nothing under it")
		Mock.Click(row(one, 1).kit.twist)
		deepEq(names(one), { "Group one", "Bet", "Alf", "Another", "Last" })
		truthy(row(one, 2).kit.cells[1]:GetLeft() > row(one, 1).kit.cells[1]:GetLeft(), "further in")
		Mock.Click(head(one, 1))
		deepEq(names(one), { "Another", "Group one", "Alf", "Bet", "Last" }, "sorted under its row")
		Mock.Click(row(one, 2).kit.twist)
		deepEq(names(one), { "Another", "Group one", "Last" })
	end)

	it("opens and closes a tree with right and left", function()
		local one = table_({ variant = "tree", rows = TREE, tree = tree, columns = { COLUMNS[1] } })
		local form = formed(one)
		truthy(form:Focus(one))
		Mock.Key("RIGHT")
		eq(#one.kit.view, 5)
		Mock.Key("DOWN")
		Mock.Key("LEFT")
		eq(one.kit.view[one.kit.cursor].id, "g1", "to the row it is under")
		Mock.Key("LEFT")
		eq(#one.kit.view, 3)
		Mock.Key("LEFT")
		eq(#one.kit.view, 3)
	end)

	it("shows what a search finds under a closed row", function()
		local one = table_({ variant = "tree", rows = TREE, tree = tree, columns = { COLUMNS[1] }, search = true })
		Mock.Click(one.kit.field.kit.edit)
		Mock.Type("deep")
		deepEq(names(one), { "Last", "Cid", "Deep" })
		one:Set("search", false)
		deepEq(names(one), { "Group one", "Another", "Last" })
	end)

	it("is a plain table with `tree` in the plain variant", function()
		local one = table_({ rows = TREE, tree = tree, columns = { COLUMNS[1] } })
		deepEq(names(one), { "Group one", "Another", "Last" })
		falsy(row(one, 1).kit.twist)
	end)

	it("lets the addon draw on a row, over its cells", function()
		local made, filled = 0, {}
		local one = table_({ makeRow = function(_, frame)
			made = made + 1
			frame.mark = frame:CreateTexture()
		end, fillRow = function(_, frame, datum, index, places)
			filled[index] = { datum.name, places.n.left, places.n.width, frame.mark ~= nil }
		end })
		eq(made, 3)
		deepEq(filled[1], { "Bea", 220, 80, true })
		eq(row(one, 1).kit.cells[1]:GetText(), "Bea")
		Mock.Click(head(one, 1))
		eq(filled[1][1], "alba")
		eq(made, 3)
	end)

	it("can be released from inside what it tells, and the next one begins anew", function()
		local function released(one)
			truthy(one.kit.released)
			falsy(Kit.Popup.Of(one))
		end
		local one = table_({ onChange = function(self) self:Release() end, onRowClick = function() error("after") end })
		Mock.Click(row(one, 1))
		released(one)
		one = table_({ onRowClick = function(self) self:Release() end, menu = { { id = "x", text = "X" } } })
		Mock.Click(row(one, 1), "RightButton")
		released(one)
		one = table_({ id = "gone", onSort = function(self) self:Release() end })
		Mock.Click(head(one, 1))
		released(one)
		one = table_({ menu = { { id = "x", text = "X", onClick = function(self) self:Release() end } } })
		Mock.Click(row(one, 1), "RightButton")
		Mock.Key("DOWN")
		Mock.Key("ENTER")
		released(one)
		one = table_({ variant = "tree", rows = TREE, tree = tree, search = true, columns = { COLUMNS[1] }, id = "again",
			onChange = function() end })
		Mock.Click(row(one, 1).kit.twist)
		Mock.Click(row(one, 1))
		Mock.Click(head(one, 1))
		Mock.Click(one.kit.field.kit.edit)
		Mock.Type("o")
		one:Release()
		local again = W.Table(UIParent, { columns = COLUMNS, rows = few(), width = 300 })
		eq(again, one)
		put(again)
		deepEq(names(again), { "Bea", "alba", "Carlo" })
		isNil(again.kit.field)
		isNil(again:Get("value"))
		isNil(again:Get("sort"))
		falsy(row(again, 1).kit.flags.selected)
		falsy(row(again, 1).kit.twist and row(again, 1).kit.twist:IsShown())
		eq(again.kit.pane:Offset(), 0)
		deepEq(Mock.errors, {})
	end)

	it("is as high as `height` says, else as its anchors, else the rows it is asked to show", function()
		local one = table_({ visibleRows = 2 })
		local head = one.kit.head:GetHeight() + 4
		eq(one:GetHeight(), head + 2 * 32)
		one:Set("height", 200)
		eq(one:GetHeight(), 200)
		eq(one.kit.pane.high, 200 - head)
		one:Set("height", nil)
		one:SetPoint("BOTTOM", UIParent, "TOP", 0, -310)
		eq(one:GetHeight(), 300)
	end)

	it("in the size sm writes its titles and cells in the narrow font, the numbers too", function()
		local small = table_({ size = "sm" })
		local big = table_({ size = "md" })
		local function file(fontString) return (fontString:GetFont()):match("([%w-]+)%.ttf$") end
		eq(file(row(small, 1).kit.cells[1]), "RobotoCondensed-Regular")
		eq(file(row(small, 1).kit.cells[2]), "RobotoCondensed-Medium")
		matches(file(head(small, 1).kit.label), "^RobotoCondensed%-")
		eq(file(row(big, 1).kit.cells[1]), "Outfit-Regular")
		eq(file(row(big, 1).kit.cells[2]), "JetBrainsMono-Medium")
		matches(file(head(big, 1).kit.label), "^Outfit%-")
		Kit.Settings.Set("font", "readable")
		eq(file(row(small, 1).kit.cells[1]), "AtkinsonHyperlegibleNext-Regular")
		eq(file(row(small, 1).kit.cells[2]), "JetBrainsMono-Medium")
		Kit.Settings.Set("font", "kit")
		eq(file(row(small, 1).kit.cells[1]), "RobotoCondensed-Regular")
		deepEq(Mock.errors, {})
	end)

	it("follows the size of the addon and of the player", function()
		local small = table_({ size = "sm" })
		local big = table_({ size = "md" })
		truthy(big.kit.head:GetHeight() > small.kit.head:GetHeight())
		truthy(row(big, 1):GetHeight() > row(small, 1):GetHeight())
		local height = big:GetHeight()
		Kit.Settings.Set("textSize", 130)
		truthy(big:GetHeight() >= height)
		Kit.Settings.Set("scale", 150)
		Kit.Settings.Set("animations", false)
		Mock.Advance(1)
		deepEq(Mock.errors, {})
	end)
end)
