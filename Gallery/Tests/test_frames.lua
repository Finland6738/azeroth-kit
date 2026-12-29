-- The look on frames that are not of the kit (K3.17), on the mock client: the frame of a unit, the bars of the client alone and the plate
-- of the zone over the minimap. What it looks like, and whether the game blocks nothing, is for the game.

local ADDON = "AzerothKitGallery"
local ns, Kit, Theme

local target, writes, absorb
local plate, cluster, zone

-- The plate with the name of the zone, as the client builds it (Blizzard_Minimap, 1.60.1, build 71619): what it writes and when.
local function gameMinimap()
	cluster = CreateFrame("Frame", "MinimapCluster", UIParent)
	plate = CreateFrame("Button", nil, cluster)
	plate:SetSize(152, 23)
	plate:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT")
	cluster.ZoneTextButton = plate
	plate.StateTexture = plate:CreateTexture(nil, "BACKGROUND")
	plate.StateTexture:SetAtlas("ui-hud-minimap-header-button", true)
	plate.AddTexture = plate:CreateTexture(nil, "BACKGROUND")
	plate.AddTexture:SetAtlas("ui-hud-minimap-header-button", true)
	plate.AddTexture:SetAlpha(0)
	plate.AddTexture:Hide()
	local text = plate:CreateFontString("MinimapZoneText", "OVERLAY")
	text:SetFontObject(GameFontHighlightSmall)
	text:SetPoint("LEFT", 8, -1)
	local over, down = false, false
	writes = 0
	local function changed()
		local alpha = down and .2 or over and .1 or 0
		plate.StateTexture:SetAtlas("ui-hud-minimap-header-button", true)
		plate.AddTexture:SetShown(alpha > 0)
		plate.AddTexture:SetAlpha(alpha)
		writes = writes + 1
	end
	plate:SetScript("OnEnter", function() over = true changed() end)
	plate:SetScript("OnLeave", function() over = false changed() end)
	plate:SetScript("OnMouseDown", function() down = true changed() end)
	plate:SetScript("OnMouseUp", function() down = false changed() end)
	zone = { name = "Goldshire", 0.1, 1, 0.1 }
	_G.Minimap_Update = function()
		text:SetText(zone.name)
		text:SetTextColor(zone[1], zone[2], zone[3])
	end
	Minimap_Update()
end

local function game()
	_G.SlashCmdList = {}
	_G.GetLocale = function() return "enUS" end
	_G.GetBuildInfo = function() return "1.60.1", "71619", "Dec 1 2026", 16001 end
	_G.GetRealmName = function() return "Wwwrealm Vvv" end
	_G.GetGuildInfo = function() return "Uuuguild" end
	Mock.KnowEvent("UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_POWER_UPDATE", "UNIT_MAXPOWER", "UNIT_DISPLAYPOWER", "UNIT_ABSORB_AMOUNT_CHANGED")
	Mock.Name("player", "Zzzname", "Qqqsurname")
	target, absorb = nil, Mock.Secret(0)
	_G.UnitGetTotalAbsorbs = function(unit) if unit == "player" then return absorb end end
	_G.UnitName = function(unit) if unit == "player" then return "Zzzname" end end
	_G.UnitIsPlayer = function(unit) return unit == "player" end
	_G.UnitHealth, _G.UnitHealthMax = function() return 120 end, function() return 340 end
	_G.UnitPower, _G.UnitPowerMax = function() return 30 end, function() return 100 end
	_G.UnitPowerType = function() return 1, "RAGE" end
	_G.UnitIsUnit = function(a, b) return a == "target" and b == target end
	Mock.MayAsk("AzerothKitGalleryDB")
end

local function load(without)
	game()
	if not without then gameMinimap() end
	ns = {}
	Mock.LoadList(ADDON .. "/" .. ADDON .. ".toc", ADDON, ns)
	Mock.Fire("PLAYER_LOGIN")
	Kit, Theme = ns.Kit, ns.Kit.Theme
end

local function command(text) SlashCmdList.AZEROTHKITGALLERY(text) end
local function said() return table.concat(Mock.output, "\n") end
local function open()
	command("frames")
	Mock.Advance(1)
end

local function clean()
	deepEq(Mock.errors, {})
	deepEq(Mock.blocked, {})
	eq(#Kit.Report, 0, table.concat(Kit.Report, "\n"))
end

local function rgb(object, get)
	local r, g, b = object[get or "GetVertexColor"](object)
	return { r, g, b }
end
local function colour(token)
	local r, g, b = Theme.Colour(token)
	return { r, g, b }
end

-- What is painted on a frame itself, by its kind.
local function painted(frame, kind)
	local out = {}
	for _, one in ipairs({ frame:GetRegions() }) do
		if one:GetObjectType() == kind then out[#out + 1] = one end
	end
	return out
end

local function clientBars(frame, out)
	out = out or {}
	for _, child in ipairs({ frame:GetChildren() }) do
		if child:GetObjectType() == "StatusBar" and not (child.kit or child:GetParent().kit and child:GetParent().kit.bar == child) then out[#out + 1] = child end
		-- what a StatusBar of the kit holds is its shield
		if child:GetObjectType() ~= "StatusBar" then clientBars(child, out) end
	end
	return out
end

-- Everything of the three has the colours and the font of now.
local function dressed(what)
	local unit = AzerothKitGalleryUnit
	deepEq(rgb(unit.back), colour("surface-1"), what .. ": the unit")
	deepEq(rgb(unit.name, "GetTextColor"), colour("text-1"), what .. ": its name")
	deepEq(rgb(unit.health.kit.bar:GetStatusBarTexture()), colour("health-self"), what .. ": its health")
	local bars = clientBars(UIParent)
	eq(#bars, 12)
	for i, bar in ipairs(bars) do
		deepEq(rgb(bar:GetStatusBarTexture()), colour("health-self"), what .. ": the fill of bar " .. i)
		deepEq(rgb(painted(bar, "Texture")[2]), colour("vital-back"), what .. ": the ground of bar " .. i)
		deepEq(rgb(painted(bar, "FontString")[1], "GetTextColor"), colour("text-1"), what .. ": the text of bar " .. i)
	end
	local textures = painted(plate, "Texture")
	eq(#textures, 3)
	deepEq(rgb(textures[3]), colour("surface-1"), what .. ": the plate")
	deepEq(rgb(MinimapZoneText, "GetTextColor"), colour("text-1"), what .. ": the zone")
	eq((MinimapZoneText:GetFont()), (unit.name:GetFont()), what .. ": its font")
	eq(plate.StateTexture:GetAlpha(), 0, what)
	eq(plate.AddTexture:GetAlpha(), 0, what)
end

local function fields(object)
	local out = {}
	for key in pairs(object) do out[tostring(key)] = true end
	return out
end

describe("the look on frames that are not of the kit", function()
	before_boot(function() load() end)

	it("is off at the start: nothing is made, and the game's plate is as it was", function()
		falsy(ns.Frames.on)
		isNil(rawget(_G, "AzerothKitGalleryUnit"))
		eq(#painted(plate, "Texture"), 2)
		eq(MinimapZoneText:GetFontObject(), GameFontHighlightSmall)
		deepEq(ns.Frames.Lines(), {})
		command("report")
		contains(ns.Panel.Shown(), "not opened (/kitg frames)")
		clean()
	end)

	it("shows your own frame, a party of 4, a raid of 10 and bars of the client alone, with the colours of the theme", function()
		open()
		local unit = AzerothKitGalleryUnit
		truthy(unit:IsVisible())
		deepEq({ unit:IsProtected() }, { true, true })
		eq(unit.name:GetText(), "Zzzname")
		eq(unit.health:Get("value"), 120)
		eq(unit.health:Get("max"), 340)
		eq(unit.resource:Get("power"), "rage")
		dressed("at the start")
		-- nothing else is protected: the window can be moved in a fight
		falsy(ns.Panel.Shown())
		for _, child in ipairs({ UIParent:GetChildren() }) do
			if child ~= unit then falsy(child:IsProtected(), tostring(child:GetName())) end
		end
		clean()
	end)

	it("shows the shield of your own, hidden, and some made-up ones, one of each group larger than the health", function()
		open()
		local bar = AzerothKitGalleryUnit.health
		-- a hidden 0: the bars are there and the client draws nothing
		eq(Mock.Reveal(bar.kit.absorb.white:GetValue()), 0)
		absorb = Mock.Secret(90)
		Mock.Fire("UNIT_ABSORB_AMOUNT_CHANGED", "player")
		truthy(bar.kit.absorb.frame:IsVisible())
		eq(Mock.Reveal(bar.kit.absorb.white:GetValue()), 90)
		eq(bar.kit.absorb.white:GetWidth(), bar.kit.bar:GetWidth())
		absorb = nil
		Mock.Fire("UNIT_ABSORB_AMOUNT_CHANGED", "player")
		falsy(bar.kit.absorb.frame:IsVisible(), "a client that answers nil")
		local shields, larger = 0, 0
		local function look(frame)
			for _, child in ipairs({ frame:GetChildren() }) do
				local on = child.kit and child.kit.absorb
				if on and child ~= bar and on.frame:IsVisible() then
					shields = shields + 1
					if on.white:GetValue() > child:Get("value") then larger = larger + 1 end
				end
				look(child)
			end
		end
		look(UIParent)
		eq(shields, 5)
		eq(larger, 2)
		clean()
	end)

	it("follows theme, palette, contrast, font and size of the text while it is seen, out of a fight and in it", function()
		open()
		for _, fight in ipairs({ false, true }) do
			if fight then Mock.EnterCombat() end
			for _, one in ipairs({ { "theme", "aurora" }, { "palette", "red-green" }, { "highContrast", true }, { "font", "game" },
				{ "textSize", 130 }, { "font", "readable" }, { "theme", "comet" }, { "palette", "standard" }, { "highContrast", false },
				{ "font", "kit" }, { "textSize", 100 }, { "theme", "nebula" } }) do
				Kit.Settings.Set(one[1], one[2])
				Mock.Advance(1)
				dressed(one[1] .. " " .. tostring(one[2]))
			end
			if fight then Mock.LeaveCombat() end
		end
		contains(table.concat(ns.Frames.Lines(), "\n"), "changes of the look: in a fight 12; out of a fight 12; without the colours of the theme after one: none")
		clean()
	end)

	it("chooses you with a click, out of a fight and in it, and lights the edge", function()
		open()
		local unit = AzerothKitGalleryUnit
		local function click()
			Mock.Click(unit)
			target = Mock.secured[#Mock.secured].unit
			Mock.Fire("PLAYER_TARGET_CHANGED")
			Mock.Advance(1)
		end
		eq(unit.edge.kit.pixels, 1)
		click()
		deepEq(Mock.secured, { { action = "target", unit = "player" } })
		eq(unit.edge.kit.pixels, 2)
		target = nil
		Mock.Fire("PLAYER_TARGET_CHANGED")
		eq(unit.edge.kit.pixels, 1)
		Mock.EnterCombat()
		click()
		eq(#Mock.secured, 2)
		eq(unit.edge.kit.pixels, 2)
		Mock.Fire("UNIT_HEALTH", "player")
		Mock.LeaveCombat()
		contains(ns.Frames.Lines()[1], "protected true; clicks: in a fight 1; in a fight, chosen 1; out of a fight 1; out of a fight, chosen 1")
		clean()
	end)

	it("writes hidden values as they are, and says it when the game hides who the target is", function()
		_G.UnitHealth, _G.UnitHealthMax = function() return Mock.Secret(120) end, function() return Mock.Secret(340) end
		_G.UnitPower, _G.UnitPowerMax = function() return Mock.Secret(3) end, function() return Mock.Secret(100) end
		_G.UnitIsUnit = function() return Mock.Secret(true) end
		open()
		Mock.Click(AzerothKitGalleryUnit)
		Mock.Advance(1)
		contains(ns.Frames.Lines()[1], "out of a fight, hidden 1")
		clean()
	end)

	it("keeps the plate dressed when the game paints it again, and gives back what the game wanted last", function()
		open()
		Mock.Hover(plate)
		eq(writes, 1)
		eq(plate.AddTexture:GetAlpha(), 0)
		zone = { name = "Stormwind", 0.41, 0.8, 0.94 }
		Minimap_Update()
		eq(MinimapZoneText:GetText(), "Stormwind")
		dressed("after the game painted")
		command("frames off")
		eq(plate.StateTexture:GetAlpha(), 1)
		near(plate.AddTexture:GetAlpha(), .1, .001)   -- the pointer is still on it
		eq(plate.StateTexture:GetAtlas(), "ui-hud-minimap-header-button")
		eq(MinimapZoneText:GetFontObject(), GameFontHighlightSmall)
		deepEq(rgb(MinimapZoneText, "GetTextColor"), { 0.41, 0.8, 0.94 })
		falsy(painted(plate, "Texture")[3]:IsShown())
		for _, child in ipairs({ plate:GetChildren() }) do falsy(child:IsShown()) end
		contains(table.concat(ns.Frames.Lines(), "\n"), "given back to the game: whole 1")
		-- and nothing of ours is written on it any more
		Mock.Unhover(plate)
		zone = { name = "Westfall", 1, .7, 0 }
		Minimap_Update()
		for _, one in ipairs({ { "font", "readable" }, { "theme", "aurora" }, { "textSize", 130 } }) do Kit.Settings.Set(one[1], one[2]) end
		Mock.Advance(1)
		eq(MinimapZoneText:GetText(), "Westfall")
		deepEq(rgb(MinimapZoneText, "GetTextColor"), { 1, .7, 0 })
		eq(MinimapZoneText:GetFontObject(), GameFontHighlightSmall)
		eq(plate.AddTexture:GetAlpha(), 0)
		clean()
	end)

	it("puts nothing on the tables of the game, and moves, sizes and hides nothing of it", function()
		local things = { cluster, plate, plate.StateTexture, plate.AddTexture, MinimapZoneText }
		local before, places = {}, {}
		for i, one in ipairs(things) do
			before[i], places[i] = fields(one), { one:GetSize() }
			places[i][3] = one:GetNumPoints()
		end
		local shown = { plate:IsShown(), plate.StateTexture:IsShown(), plate.AddTexture:IsShown(), MinimapZoneText:IsShown() }
		local function same(what)
			for i, one in ipairs(things) do
				deepEq(fields(one), before[i], what .. " " .. i)
				-- the size of a text follows its font
				if one ~= MinimapZoneText then deepEq({ one:GetSize() }, { places[i][1], places[i][2] }, what .. " size " .. i) end
				eq(one:GetNumPoints(), places[i][3], what .. " points " .. i)
			end
			deepEq({ plate:IsShown(), plate.StateTexture:IsShown(), plate.AddTexture:IsShown(), MinimapZoneText:IsShown() }, shown, what)
		end
		open()
		same("dressed")
		Kit.Settings.Set("theme", "aurora")
		Mock.Hover(plate)
		Mock.Unhover(plate)
		same("after a theme")
		command("frames off")
		same("given back")
		clean()
	end)

	it("opened in a fight waits for its end with what is protected, and left in a fight goes at its end", function()
		Mock.EnterCombat()
		open()
		isNil(rawget(_G, "AzerothKitGalleryUnit"))
		contains(said(), ns.L["FRAMES_WAIT"])
		eq(#clientBars(UIParent), 12)
		Mock.LeaveCombat()
		truthy(AzerothKitGalleryUnit:IsVisible())
		Mock.EnterCombat()
		command("frames off")
		truthy(AzerothKitGalleryUnit:IsVisible())
		contains(said(), ns.L["FRAMES_OFF_FIGHT"])
		eq(MinimapZoneText:GetFontObject(), GameFontHighlightSmall)
		Mock.LeaveCombat()
		falsy(AzerothKitGalleryUnit:IsShown())
		-- off and on again inside one fight: it stays
		open()
		Mock.EnterCombat()
		command("frames off")
		command("frames")
		Mock.LeaveCombat()
		truthy(AzerothKitGalleryUnit:IsVisible())
		dressed("after it all")
		clean()
	end)

	it("closes with the cross of its window, and its buttons change the look and give the plate back", function()
		open()
		local buttons = {}
		local function collect(frame)
			for _, child in ipairs({ frame:GetChildren() }) do
				local component = child.kit and child.kit.component
				if component and component.name == "Button" and child:IsVisible() then buttons[child:Get("text")] = child end
				collect(child)
			end
		end
		collect(UIParent)
		Mock.EnterCombat()
		Mock.Click(buttons["Theme: Nebula"])
		eq(Kit.Settings.Get("theme"), "aurora")
		eq(buttons["Theme: Nebula"]:Get("text"), "Theme: Aurora")
		Mock.Click(buttons["Colours: Standard"])
		eq(Kit.Settings.Get("palette"), "red-green")
		Mock.Click(buttons["High contrast: no"])
		eq(Kit.Settings.Get("highContrast"), true)
		Mock.Click(buttons["Font: Of the kit"])
		eq(Kit.Settings.Get("font"), "game")
		dressed("after the buttons")
		local give = buttons[ns.L["FRAMES_SKIN_OFF"]]
		Mock.Click(give)
		eq(MinimapZoneText:GetFontObject(), GameFontHighlightSmall)
		eq(give:Get("text"), ns.L["FRAMES_SKIN_ON"])
		Mock.Click(give)
		dressed("dressed again")
		Mock.LeaveCombat()
		local window
		for _, child in ipairs({ UIParent:GetChildren() }) do
			local component = child.kit and child.kit.component
			if component and component.name == "Window" and child:IsVisible() then window = child end
		end
		Mock.Click(window.kit.cross)
		Mock.Advance(1)
		falsy(window:IsShown())
		falsy(AzerothKitGalleryUnit:IsShown())
		falsy(ns.Frames.on)
		clean()
	end)

	it("goes away with the other commands, and its report names nobody", function()
		open()
		command("stop")
		falsy(ns.Frames.on)
		open()
		command("frames wrong")
		contains(said(), ns.L["FRAMES_HOW"])
		command("report")
		local text = ns.Panel.Shown()
		contains(text, "frames that are not of the kit (/kitg frames):")
		contains(text, "actions the game blocked: 0")
		falsy(text:find("Zzzname", 1, true))
		Mock.Fire("ADDON_ACTION_BLOCKED", ADDON, "a call")
		contains(ns.Frames.Lines()[5], "blocked: 1")
		clean()
	end)
end)

describe("on a client without that plate", function()
	before_boot(function() load(true) end)

	it("shows the rest and says it", function()
		open()
		contains(said(), ns.L["FRAMES_NO_PLATE"])
		truthy(AzerothKitGalleryUnit:IsVisible())
		contains(ns.Frames.Lines()[3], "not in this client")
		command("frames off")
		clean()
	end)
end)
