-- Domain "secure": what the client moves by itself, in a fight too. Facts K11 to K18 of docs/client-facts.md. What is protected and refused is in the
-- core (../combat.lua). Who is there is asked of the domains "units" and "group", when they were taken.
--
-- Imitates: SecureGroupHeaderTemplate and SecureGroupPetHeaderTemplate, which put the members of a group, or their pets, on buttons, with these
-- attributes: showRaid, showParty, showPlayer, showSolo, groupFilter (numbers of groups), point (LEFT or TOP), xOffset, yOffset, unitsPerColumn,
-- maxColumns (1), startingIndex, template, templateType, minWidth, minHeight, _ignore; RegisterUnitWatch and UnregisterUnitWatch.
--
-- Gives the tests:
--   Mock.GameFrames()          makes the frames of the units of the game, protected and shown, by their names, and gives those names
--   Mock.HeaderChanges()       how many times a header looked at who is there
local Mock, G, H = ...
local lua = H.lua
local error, ipairs, pairs, rawget, tostring, max, min = lua.error, lua.ipairs, lua.pairs, lua.rawget, lua.tostring, lua.math.max, lua.math.min

local ui = Mock.ui

local function ask(name, ...)
	local fn = rawget(G, name)
	if fn then return fn(...) end
end

-- --- a group -----------------------------------------------------------------------------------------------------------------------------

local KNOWN = {}
for name in lua.string.gmatch([[showRaid showParty showPlayer showSolo groupFilter point xOffset yOffset unitsPerColumn maxColumns startingIndex template
	templateType minWidth minHeight _ignore]], "%S+") do KNOWN[name] = true end

local AWAY = { LEFT = { "RIGHT", 1, 0 }, TOP = { "BOTTOM", 0, -1 } }   -- where the next begins, and which way they go

local function wanted(filter)
	if filter == nil then return function() return true end end
	local groups = {}
	for number in lua.string.gmatch(filter, "[^,]+") do groups[lua.tonumber(number) or error("groupFilter: the mock client knows numbers", 0)] = true end
	return function(group) return groups[group] == true end
end

-- K14: who the header has, in the order of the group.
local function members(header, pets)
	local function get(name) return header:GetAttribute(name) end
	local out, fits = {}, wanted(get("groupFilter"))
	local function add(unit, pet, group)
		if not fits(group) or not ask("UnitExists", pets and pet or unit) then return end
		out[#out + 1] = pets and pet or unit
	end
	if ask("IsInRaid") and get("showRaid") then
		for i = 1, ask("GetNumGroupMembers") do
			local _, _, group = ask("GetRaidRosterInfo", i)
			add("raid" .. i, "raidpet" .. i, group)
		end
	elseif ask("IsInGroup") and get("showParty") then
		if get("showPlayer") then add("player", "pet", 1) end
		for i = 1, ask("GetNumSubgroupMembers") do add("party" .. i, "partypet" .. i, 1) end
	elseif get("showSolo") then
		add("player", "pet", 1)
	end
	return out
end

local looks = 0
function Mock.HeaderChanges() return looks end

-- K13, K15: makes the buttons that lack, at least one; anchors those with somebody, one after the other, without taking away the anchors they had;
-- gives each its unit; hides the others; then takes its own size.
local function configure(header, units)
	local function get(name) return header:GetAttribute(name) end
	looks = looks + 1
	local point, first, five = get("point") or "TOP", get("startingIndex") or 1, get("unitsPerColumn")
	local way = AWAY[point] or error("the mock client has a header that goes from LEFT or TOP, not from " .. tostring(point), 0)
	local shown = #units - (first - 1)
	if five and shown > five then
		if (get("maxColumns") or 1) ~= 1 then error("the mock client has a header of one column: add the others to Mock/domains/secure.lua", 0) end
		shown = five
	end
	local last = min(first - 1 + shown, #units)
	shown = last - (first - 1)
	for i = 1, max(1, shown) do
		if not get("child" .. i) then
			local child = G.CreateFrame(get("templateType") or "Button", nil, header, get("template"))
			header:SetAttribute("_ignore", "child")
			header:SetAttribute("child" .. i, child)
			header:SetAttribute("_ignore", nil)
		end
	end
	local anchor = header
	for i = 1, max(shown, 0) do
		local child = get("child" .. i)
		if i == 1 then
			child:SetPoint(point, header, point, 0, 0)
		else
			child:SetPoint(point, anchor, way[1], lua.math.abs(way[2]) * (get("xOffset") or 0), lua.math.abs(way[3]) * (get("yOffset") or 0))
		end
		child:SetAttribute("unit", units[first - 1 + i])
		if not child:GetAttribute("statehidden") then child:Show() end
		anchor = child
	end
	local i = max(shown, 0) + 1
	while get("child" .. i) do
		local child = get("child" .. i)
		child:Hide()
		child:ClearAllPoints()
		child:SetAttribute("unit", nil)
		i = i + 1
	end
	local width, height = get("child1"):GetSize()
	if shown > 0 then
		header:SetWidth(width + lua.math.abs(way[2]) * (shown - 1) * (width + way[2] * (get("xOffset") or 0)))
		header:SetHeight(height + lua.math.abs(way[3]) * (shown - 1) * (height + way[3] * (get("yOffset") or 0)))
	else
		header:SetWidth(max(get("minWidth") or lua.math.abs(way[3]) * width, .1))
		header:SetHeight(max(get("minHeight") or lua.math.abs(way[2]) * height, .1))
	end
end

-- K13: it hears of the group, and looks again at a change of an attribute, only while it is seen.
local function template(pets)
	return { type = "Frame", setup = function(record)
		ui.secured(record)
		local header = record.object
		ui.setShown(header, false)
		local function look()
			if header:IsVisible() then ui.trust(function() configure(header, members(header, pets)) end) end
		end
		record.scripts.OnShow, record.scripts.OnEvent = look, look
		record.scripts.OnAttributeChanged = function(_, name)
			if name == "_ignore" or header:GetAttribute("_ignore") then return end
			if not KNOWN[name] then error("the mock client does not know the attribute '" .. name .. "' of a group header", 0) end
			look()
		end
		for _, event in ipairs({ "GROUP_ROSTER_UPDATE", pets and "UNIT_PET" or nil }) do header:RegisterEvent(event) end
	end }
end
ui.templates.SecureGroupHeaderTemplate = template(false)
ui.templates.SecureGroupPetHeaderTemplate = template(true)

-- --- a unit that may not be there ----------------------------------------------------------------------------------------------------------

-- K16: shown while its unit is there. The client looks at once when it is asked, at the next frame after an event, and five times in a second.
local EVERY = .2
local watched, order, wait = {}, {}, 0

local function look(frame)
	local unit = frame:GetAttribute("unit")
	local there = unit ~= nil and ask("UnitExists", unit) == true
	ui.trust(function()
		frame:SetShown(there)
		frame:SetAttribute("statehidden", not there or nil)
	end)
end

local driver = G.CreateFrame("Frame")
driver:SetScript("OnUpdate", function(_, elapsed)
	wait = wait - elapsed
	if wait > 0 then return end
	wait = EVERY
	for _, frame in ipairs(order) do
		if watched[frame] then look(frame) end
	end
end)
driver:SetScript("OnEvent", function() wait = 0 end)
Mock.KnowEvent("PLAYER_FOCUS_CHANGED")
for _, event in ipairs({ "PLAYER_TARGET_CHANGED", "PLAYER_FOCUS_CHANGED", "UNIT_PET", "GROUP_ROSTER_UPDATE" }) do driver:RegisterEvent(event) end

function G.RegisterUnitWatch(frame)
	if ui.blocked(ui.rec(frame, "RegisterUnitWatch"), "SetAttribute") then return end
	if watched[frame] == nil then order[#order + 1] = frame end
	watched[frame] = true
	look(frame)
end
function G.UnregisterUnitWatch(frame)
	if not ui.blocked(ui.rec(frame, "UnregisterUnitWatch"), "SetAttribute") then watched[frame] = false end
end

-- --- the frames of the game -----------------------------------------------------------------------------------------------------------------

-- K17: { name, what holds it, strata }. Those of the units are protected; the bar of the cast is not.
local GAME = { { "PlayerFrame", nil, "LOW" }, { "PetFrame", "PlayerFrame" }, { "TargetFrame", nil, "LOW" }, { "FocusFrame", nil, "LOW" },
	{ "PartyFrame", nil, "LOW" }, { "CompactRaidFrameContainer", nil, "LOW" }, { "PlayerCastingBarFrame", nil, "HIGH", open = true } }

function Mock.GameFrames()
	local names = {}
	for i, one in ipairs(GAME) do
		local frame = G.CreateFrame("Frame", one[1], one[2] and G[one[2]] or G.UIParent)
		if not one.open then ui.secured(ui.records[frame]) end
		frame:SetSize(100, 40)
		frame:SetPoint("TOPLEFT", 10, -50 * i)
		if one[3] then frame:SetFrameStrata(one[3]) end
		names[i] = one[1]
	end
	return names
end
