-- The components of the kit, one at a time, in the window of the look: every case of its description with its name over it (Showcase.lua).
-- The components are those that registered themselves; no list of them is written here. The page itself is made with a Layout of the kit.
-- The window of the components (Components.lua) shows the same in a window of the kit; this page stays for when that one fails.
local _, ns = ...
local Registry, Widgets = ns.Kit.Registry, ns.Kit.Widgets
local Parts, Look, Showcase = ns.Parts, ns.Look, ns.Showcase

local CHIP, ROW, PER_ROW = 104, 30, 7

Look.Add("components", function(content)
	local names = Registry.Names()
	local page = { chips = {} }
	ns.ComponentsPage = page
	local top = math.ceil(#names / PER_ROW) * ROW + 12

	-- Shows one component: what was there is released, and the next one uses it again.
	function page.Show(name)
		if page.cells then page.cells:Release() end
		Showcase.Close(page)
		local window = content:GetParent():GetParent()
		local plan, cases = Showcase.Plan(page, name, window)
		page.current, page.cases = name, cases
		local cells = {}
		for i, one in ipairs(plan) do cells[i] = Showcase.Build(one[1], content, one[2]) end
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
