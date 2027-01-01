-- The domain "restrictions": Mock/domains/restrictions.lua. "Z21" and the others are the facts of docs/client-facts.md.
Mock.Use("restrictions")

it("Z21 the kinds of restriction have their numbers, none is on until the test says so, and the change is told", function()
	deepEq({ Enum.AddOnRestrictionType.Combat, Enum.AddOnRestrictionType.Encounter, Enum.AddOnRestrictionType.ChallengeMode,
		Enum.AddOnRestrictionType.PvPMatch, Enum.AddOnRestrictionType.Map, Enum.AddOnRestrictionType.Chat }, { 0, 1, 2, 3, 4, 5 })
	local heard = {}
	local frame = CreateFrame("Frame")
	frame:RegisterEvent("ADDON_RESTRICTION_STATE_CHANGED")
	frame:SetScript("OnEvent", function(_, _, kind, state) heard[#heard + 1] = { kind, state } end)
	Mock.EnterCombat()
	eq(C_RestrictedActions.GetAddOnRestrictionState(0), 0)
	Mock.Restriction("Encounter")
	Mock.Restriction("Encounter")
	eq(C_RestrictedActions.GetAddOnRestrictionState(1), 2)
	truthy(C_RestrictedActions.IsAddOnRestrictionActive(1))
	Mock.Restriction("Encounter", false)
	eq(C_RestrictedActions.GetAddOnRestrictionState(1), 0)
	deepEq(heard, { { 1, 2 }, { 1, 0 } })
	raises(function() Mock.Restriction("Raid") end, "a name of Enum")
	raises(function() C_RestrictedActions.GetAddOnRestrictionState(9) end, "Usage")
end)

it("Z22 while the change is heard no restriction says that it is active", function()
	local inside
	local frame = CreateFrame("Frame")
	frame:RegisterEvent("ADDON_RESTRICTION_STATE_CHANGED")
	frame:SetScript("OnEvent", function()
		inside = { C_RestrictedActions.IsAddOnRestrictionActive(0), C_RestrictedActions.GetAddOnRestrictionState(0) }
	end)
	Mock.Restriction("Combat")
	deepEq(inside, { false, 2 })
	truthy(C_RestrictedActions.IsAddOnRestrictionActive(0))
end)

it("Z23 the client has secrets; whether the combat log is restricted the test says", function()
	eq(C_Secrets.HasSecretRestrictions(), true)
	raises(function() C_CombatLog.IsCombatLogRestricted() end, "did not say it")
	Mock.CombatLogRestricted(true)
	eq(C_CombatLog.IsCombatLogRestricted(), true)
	Mock.CombatLogRestricted(false)
	eq(C_CombatLog.IsCombatLogRestricted(), false)
	raises(function() return C_RestrictedActions.InCombatLockdown end, "the client has no")
end)
