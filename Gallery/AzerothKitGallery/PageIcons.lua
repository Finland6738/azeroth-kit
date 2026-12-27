-- Every icon on surface-1, at 16 and 32 points (one drawing from each sheet), outlined and filled, with the dark shape under those that
-- have no ground. The twelve call signs are in their own colours. The pointer on one says its name.
local _, ns = ...
local Kit = ns.Kit
local Parts, Look = ns.Parts, ns.Look

local COLUMNS, WIDTH, ROW = 6, 128, 40
local SMALL, LARGE = 16, 32

-- Every name, in the order of the sheets.
local function names()
	local out = {}
	for name in pairs(Kit.IconData.places) do out[#out + 1] = name end
	table.sort(out, function(a, b) return Kit.IconData.places[a] < Kit.IconData.places[b] end)
	return out
end

local function cell(content, name)
	local frame = CreateFrame("Frame", nil, content)
	frame:SetSize(WIDTH, ROW)
	frame:EnableMouse(true)
	frame:SetScript("OnEnter", function() Look.Say(name) end)
	local token = name:find("^call%-") and name or "text-1"
	local drawn, x = {}, 0
	local function add(points, form, under)
		if under then
			local shape = Parts.icon(frame, name, points, "vital-back", "under", "ARTWORK", 0)
			shape:SetPoint("LEFT", x, 0)
			drawn[#drawn + 1] = { shape, points, "under" }
		end
		local icon = Parts.icon(frame, name, points, token, form, "ARTWORK", 1)
		icon:SetPoint("LEFT", x, 0)
		drawn[#drawn + 1] = { icon, points, form }
		x = x + points + 4
	end
	local under = Kit.IconData.under[name] ~= nil
	add(SMALL, false, under)
	add(LARGE, false, under)
	if Kit.IconData.filled[name] then
		add(SMALL, true)
		add(LARGE, true)
	end
	return { frame = frame, name = name, drawn = drawn }
end

Look.Add("icons", function(content)
	local cells = {}
	for i, name in ipairs(names()) do
		cells[i] = cell(content, name)
		cells[i].frame:SetPoint("TOPLEFT", (i - 1) % COLUMNS * WIDTH, -math.floor((i - 1) / COLUMNS) * ROW)
	end

	return function()
		-- the sheet of a drawing follows its size in pixels, which the scale of the interface changes
		for _, one in ipairs(cells) do
			for _, part in ipairs(one.drawn) do Parts.dress(part[1], one.name, part[2], part[3]) end
		end
		return math.ceil(#cells / COLUMNS) * ROW
	end
end)
