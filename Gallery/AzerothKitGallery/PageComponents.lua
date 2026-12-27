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

Look.Add("components", function(content)
	local names = Registry.Names()
	local page = { chips = {} }
	ns.ComponentsPage = page
	local top = math.ceil(#names / PER_ROW) * ROW + 12

	-- Shows one component: what was there is released, and the next one uses it again.
	function page.Show(name)
		if page.cells then page.cells:Release() end
		local component, words = Registry.Get(name), { text = L["SAMPLE_WORD"], long = L["SAMPLE_LONG"] }
		local cells = {}
		page.current, page.cases = name, Cases.Of(component, words)
		for i, case in ipairs(page.cases) do cells[i] = cell(content, component, case, words) end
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
