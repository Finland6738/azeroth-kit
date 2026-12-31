-- What the client moves by itself: Mock/domains/secure.lua. "K11" and the others are the facts of docs/client-facts.md.
Mock.Use("units", "group", "secure")

local function person(name, you) return { name = name, surname = "Oak", you = you } end
local function group(raid, ...)
	local members = { ... }
	members.raid = raid
	Mock.Group(members)
end
local function header(attributes, template)
	local frame = CreateFrame("Frame", nil, UIParent, template or "SecureGroupHeaderTemplate")
	frame:SetPoint("TOPLEFT", 10, -10)
	for name, value in pairs(attributes) do frame:SetAttribute(name, value) end
	return frame
end
local function party(more)
	local all = { showParty = true, showPlayer = true, showRaid = true, point = "LEFT", xOffset = 2, template = "SecureUnitButtonTemplate" }
	for name, value in pairs(more or {}) do all[name] = value end
	return all
end
local function units(frame)
	local out, i = {}, 1
	while frame:GetAttribute("child" .. i) do
		local child = frame:GetAttribute("child" .. i)
		out[i] = child:IsShown() and child:GetAttribute("unit") or "-"
		i = i + 1
	end
	return table.concat(out, " ")
end

describe("what the client moves by itself", function()
	it("K11 an attribute is kept and told, also when it is the same", function()
		local frame, heard = CreateFrame("Frame"), {}
		frame:SetScript("OnAttributeChanged", function(_, name, value) heard[#heard + 1] = name .. "=" .. tostring(value) end)
		frame:SetAttribute("unit", "player")
		frame:SetAttribute("unit", "player")
		frame:SetAttribute("unit", nil)
		deepEq(heard, { "unit=player", "unit=player", "unit=nil" })
		isNil(frame:GetAttribute("unit"))
	end)

	it("K12 in a fight the client moves what is protected, and an addon that runs meanwhile may not", function()
		group(false, person("Tester", true))
		local frame = header(party())
		frame:Show()
		local first = frame:GetAttribute("child1")
		first:SetSize(100, 50)
		first:HookScript("OnAttributeChanged", function(self) self:SetSize(1, 1) end)
		Mock.EnterCombat()
		Mock.AllowBlocked()
		group(false, person("Tester", true), person("Fern"))
		eq(units(frame), "player party1")
		eq(first:GetWidth(), 100)
		eq(#Mock.blocked, 1)
	end)

	it("K13 a header is hidden at first, and looks only while it is seen, at the group and at its attributes", function()
		group(false, person("Tester", true))
		local frame = header(party())
		falsy(frame:IsShown())
		isNil(frame:GetAttribute("child1"))
		frame:Show()
		eq(units(frame), "player")
		frame:Hide()
		group(false, person("Tester", true), person("Fern"))
		eq(units(frame), "player")
		frame:Show()
		eq(units(frame), "player party1")
		frame:SetAttribute("_ignore", "me")
		frame:SetAttribute("showPlayer", false)
		eq(units(frame), "player party1")
		frame:SetAttribute("_ignore", nil)
		eq(units(frame), "player party1")
		frame:SetAttribute("startingIndex", 1)
		eq(units(frame), "party1 -")
	end)

	it("K14 it has the party with you first, one group of a raid, or their pets", function()
		group(false, person("Tester", true), person("Fern"), person("Ash"))
		Mock.Unit("partypet2", { name = "Wolf" })
		local frame, pets = header(party()), header(party(), "SecureGroupPetHeaderTemplate")
		frame:Show()
		pets:Show()
		eq(units(frame), "player party1 party2")
		eq(units(pets), "partypet2")
		Mock.Unit("partypet2", false)
		Mock.Fire("UNIT_PET", "party2")
		eq(units(pets), "-")
		local members = { raid = true, person("Tester", true) }
		for i = 2, 7 do members[i] = person("Fern" .. i) end
		members[3].subgroup = 2
		Mock.Group(members)
		frame:SetAttribute("groupFilter", "2")
		eq(units(frame), "raid3 raid6 raid7 - - - -")
		Mock.Group()
		eq(units(frame), "- - - - - - -")
		frame:SetAttribute("groupFilter", "1")
		frame:SetAttribute("showSolo", true)
		eq(units(frame), "player - - - - - -")
	end)

	it("K15 it makes the buttons that lack, one after the other, and takes its own size", function()
		local frame = header(party({ unitsPerColumn = 5, maxColumns = 1, startingIndex = -4, minWidth = .1, minHeight = .1 }))
		frame:Show()
		eq(units(frame), "- - - - -", "asked to begin before the first, it makes them for nobody")
		for i = 1, 5 do frame:GetAttribute("child" .. i):SetSize(100, 50) end
		frame:SetAttribute("startingIndex", 1)
		near(frame:GetWidth(), .1, .001)
		group(false, person("Tester", true), person("Fern"), person("Ash"))
		eq(units(frame), "player party1 party2 - -")
		eq(frame:GetWidth(), 304)
		eq(frame:GetHeight(), 50)
		eq(frame:GetAttribute("child3"):GetLeft(), 10 + 204)
		frame:SetAttribute("startingIndex", 6)
		eq(units(frame), "- - - - -", "five after the others, of three")
		-- an anchor that was there stays with the new one
		frame:SetAttribute("startingIndex", 1)
		frame:SetAttribute("point", "TOP")
		eq(frame:GetAttribute("child2"):GetNumPoints(), 2)
	end)

	it("K16 a frame is shown while its unit is there, in a fight too", function()
		local button = CreateFrame("Button", nil, UIParent, "SecureUnitButtonTemplate")
		button:SetAttribute("unit", "target")
		RegisterUnitWatch(button)
		falsy(button:IsShown())
		Mock.EnterCombat()
		Mock.Unit("target", { name = "Boar" })
		Mock.Fire("PLAYER_TARGET_CHANGED")
		Mock.NextFrame()
		truthy(button:IsShown())
		Mock.Unit("target", false)
		Mock.Advance(.3)
		falsy(button:IsShown(), "without an event, soon after")
		Mock.LeaveCombat()
		UnregisterUnitWatch(button)
		Mock.Unit("target", { name = "Boar" })
		Mock.Advance(.3)
		falsy(button:IsShown())
	end)

	it("K18 the game may give one of them its parent again, and says that its layouts changed", function()
		Mock.GameFrames()
		local away, heard = CreateFrame("Frame"), 0
		away:Hide()
		TargetFrame:SetParent(away)
		falsy(TargetFrame:IsVisible())
		away:SetScript("OnEvent", function() heard = heard + 1 end)
		away:RegisterEvent("EDIT_MODE_LAYOUTS_UPDATED")
		TargetFrame:SetParent(UIParent)
		Mock.Fire("EDIT_MODE_LAYOUTS_UPDATED")
		truthy(TargetFrame:IsVisible())
		eq(heard, 1)
	end)

	it("K17 the frames of the units of the game are protected, and that of the pet is in that of the player", function()
		eq(#Mock.GameFrames(), 7)
		truthy((PlayerFrame:IsProtected()))
		falsy((PlayerCastingBarFrame:IsProtected()))
		eq(PetFrame:GetParent(), PlayerFrame)
	end)
end)
