-- The components of the kit, one at a time: every case of its description (Cases.lua) with its name over it. The components are those that
-- registered themselves; no list of them is written here. The page itself is made with a Layout of the kit.
local _, ns = ...
local Registry, Widgets = ns.Kit.Registry, ns.Kit.Widgets
local Parts, Look, Cases, L = ns.Parts, ns.Look, ns.Cases, ns.L

local CHIP, ROW, PER_ROW = 104, 30, 7

-- `case` with its name over it.
local function cell(parent, component, case, words)
	local widget = Cases.Make(component, case, parent, words)
	return Widgets.Layout(parent, { variant = "column", gap = "xs", children = {
		Widgets.Text(parent, { variant = "caption", size = "sm", text = case.label }), widget } })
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

-- The buttons for that, one for each variant.
local function openers(page, component, words, content)
	local window, out = content:GetParent():GetParent(), {}
	local covers, piles = component.options.veil, component.options.seconds and component.options.closable
	if not (covers or piles) then return out end
	for i, variant in ipairs(component.variants) do
		local open = Widgets.Button(content, { variant = "primary", text = L["SHOW_OVER"], onClick = function()
			if piles then return corner(component, variant.id, words) end
			if page.opened then page.opened:Release() end
			over(page, component, variant.id, words, window)
		end })
		out[i] = Widgets.Layout(content, { variant = "column", gap = "xs", children = {
			Widgets.Text(content, { variant = "caption", size = "sm", text = variant.id }), open } })
	end
	return out
end

Look.Add("components", function(content)
	local names = Registry.Names()
	local page = { chips = {} }
	ns.ComponentsPage = page
	local top = math.ceil(#names / PER_ROW) * ROW + 12

	-- Shows one component: what was there is released, and the next one uses it again.
	function page.Show(name)
		if page.cells then page.cells:Release() end
		if page.opened then page.opened:Release() end
		page.opened = nil
		local component, words = Registry.Get(name), { text = L["SAMPLE_WORD"], long = L["SAMPLE_LONG"] }
		local cells = openers(page, component, words, content)
		page.current, page.cases = name, Cases.Of(component, words)
		for _, case in ipairs(page.cases) do cells[#cells + 1] = cell(content, component, case, words) end
		page.cells = Widgets.Layout(content, { variant = "flow", gap = "xl", align = "start", width = Look.WIDTH, children = cells })
		page.cells:SetPoint("TOPLEFT", 0, -top)
	end

	for i, name in ipairs(names) do
		local chip = Parts.button(content, name, CHIP, 24, function()
			page.Show(name)
			Look.Refresh()
		end)
		chip:SetPoint("TOPLEFT", (i - 1) % PER_ROW * (CHIP + 5), -math.floor((i - 1) / PER_ROW) * ROW)
		page.chips[name] = chip
	end

	return function()
		if not page.current and names[1] then page.Show(names[1]) end
		for name, chip in pairs(page.chips) do Parts.choose(chip, name == page.current) end
		return top + (page.cells and page.cells:GetHeight() or 0) + 8
	end
end)
