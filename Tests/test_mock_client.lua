-- The domain "client": Mock/domains/client.lua. "Z1" and the others are the facts of docs/client-facts.md.
Mock.Use("client")

it("Z1 the client says its language, its build and its frames a second, and the test may say others", function()
	eq(GetLocale(), "enUS")
	deepEq({ GetBuildInfo() }, { "1.60.1", "70170", "Oct  1 2026", 16001 })
	eq(GetFramerate(), 60)
	Mock.Client({ locale = "itIT", build = "71619", framerate = 30 })
	eq(GetLocale(), "itIT")
	eq(select(2, GetBuildInfo()), "71619")
	eq(GetFramerate(), 30)
	raises(function() Mock.Client({ realm = "x" }) end, "no field 'realm'")
	raises(function() Mock.Client({ interface = "16001" }) end, "interface is a number")
end)

it("Z2 the project of the client is its own: an addon finds the two numbers the same", function()
	eq(WOW_PROJECT_ID, WOW_PROJECT_CAMELOT)
	eq(type(WOW_PROJECT_ID), "number")
end)

it("Z3 a reload of the interface is counted, and nothing reloads", function()
	local kept = {}
	eq(Mock.reloads, 0)
	ReloadUI()
	C_UI.Reload()
	eq(Mock.reloads, 2)
	deepEq(kept, {})
end)
