-- The colours of each group, with their names: each colour alone, and then on every surface where it may lie (ThemeData.contrast).
-- The pointer on a square says the pair.
local _, ns = ...
local Theme, Kit = ns.Kit.Theme, ns.Kit
local Parts, Look, L = ns.Parts, ns.Look, ns.L

local COLUMN, ROW = 384, 22

-- The grounds of a token, in the order of the rules: { token of the ground, whether it is a text there }.
local function grounds(token)
	local out, seen = {}, {}
	for _, rule in ipairs(ns.Contrast) do
		for _, text in ipairs(rule.text) do
			if text == token and not rule.veil then
				for _, ground in ipairs(rule.on) do
					if not seen[ground] then
						seen[ground] = true
						out[#out + 1] = { ground, (rule.kind or "text") == "text" }
					end
				end
			end
		end
	end
	return out
end
ns.Grounds = grounds

local function square(parent, x, width, said)
	local one = CreateFrame("Frame", nil, parent)
	one:SetSize(width, 18)
	one:SetPoint("TOPLEFT", x, -2)
	one:EnableMouse(true)
	one:SetScript("OnEnter", function() Look.Say(said) end)
	return one
end

local function row(content, token)
	local frame = CreateFrame("Frame", nil, content)
	frame:SetSize(COLUMN, ROW)
	local alone = square(frame, 0, 26, token)
	Parts.rect(alone, token):SetAllPoints()
	Theme.Edge(alone, "field", "border")
	local name = Parts.label(frame, "label-small", "text-2", 140)
	name:SetPoint("TOPLEFT", 32, -5)
	name:SetText(token)
	for i, pair in ipairs(grounds(token)) do
		local ground, isText = pair[1], pair[2]
		local one = square(frame, 176 + (i - 1) * 34, 30, token .. " / " .. ground)
		Parts.rect(one, ground, "BACKGROUND"):SetAllPoints()
		if isText then
			local text = Parts.label(one, "label-medium", token)
			text:SetPoint("CENTER")
			text:SetText(L["SAMPLE_AA"])
		else
			local mark = Parts.rect(one, token)
			mark:SetPoint("CENTER")
			mark:SetSize(20, 8)
		end
	end
	return frame
end

Look.Add("colours", function(content)
	local groups = {}
	for _, group in ipairs(Kit.ThemeData.groups) do
		local head = Parts.label(content, "title-small", "text-1")
		head:SetText(group.id)
		local rows = {}
		for i, token in ipairs(group.tokens) do rows[i] = row(content, token) end
		groups[#groups + 1] = { head = head, rows = rows }
	end

	return function()
		local y = 0
		for _, group in ipairs(groups) do
			group.head:ClearAllPoints()
			group.head:SetPoint("TOPLEFT", 0, -y - 4)
			y = y + Parts.points("title-small") + 12
			for i, one in ipairs(group.rows) do
				one:ClearAllPoints()
				one:SetPoint("TOPLEFT", (i - 1) % 2 * COLUMN, -y - math.floor((i - 1) / 2) * ROW)
			end
			y = y + math.ceil(#group.rows / 2) * ROW + 4
		end
		return y + 8
	end
end)
