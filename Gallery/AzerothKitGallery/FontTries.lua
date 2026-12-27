-- The fonts of the kit did not load in the game, although the client finds the file. One file of them is asked from two places, at the
-- login, some seconds later and at the report, on a text that is hidden and on one that is shown, at two sizes, and through a font
-- object. tools/gallery_addon.py puts the copy at the root of the gallery.
local addonName, ns = ...
local Client = ns.Kit.Client

local FontTries = {}
ns.FontTries = FontTries

local FILE, SIZES, SAMPLE = "Orbitron-Bold.ttf", { 12, 32 }, "Azeroth Kit 0123456789 WMli"
local LATER = 5
local heard, shown, object = {}, {}, nil

local function places()
	return { { "at the root of the gallery", "Interface\\AddOns\\" .. addonName .. "\\" .. FILE },
		{ "in Libs\\AzerothKit\\Media\\Fonts", ns.Kit.Media.Path("fonts", FILE) } }
end

local function text(visible, i)
	local one = UIParent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	if visible then
		one:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 8, 8 + 20 * i)
		one:SetText(SAMPLE)
	else
		one:Hide()
	end
	return one
end

local function answer(one, file, size)
	local ok, got = pcall(one.SetFont, one, file, size, "")
	if not ok then return "raised" end
	return tostring(got)
end

-- The width a shown text takes through a font object that holds `file`: not the game's when the font is drawn.
local function throughObject(file)
	if not _G.CreateFont then return "no font object" end
	object = object or CreateFont("AzerothKitGalleryTryFont")
	local ok = pcall(object.SetFont, object, file, 12, "")
	if not ok then return "the font object raised" end
	shown.object = shown.object or text(true, 0)
	shown.object:SetFontObject(object)
	shown.object:SetText(SAMPLE)
	local measured, width = pcall(shown.object.GetStringWidth, shown.object)
	return measured and type(width) == "number" and ("a width of %.2f"):format(width) or "no width"
end

local function try(when)
	for i, place in ipairs(places()) do
		local key = place[1]
		shown[key] = shown[key] or text(true, i)
		shown[key]:Show()
		local said = {}
		for _, size in ipairs(SIZES) do
			shown.hidden = shown.hidden or text(false, 0)
			said[#said + 1] = ("hidden %d %s"):format(size, answer(shown.hidden, place[2], size))
			said[#said + 1] = ("shown %d %s"):format(size, answer(shown[key], place[2], size))
		end
		heard[#heard + 1] = ("%s, %s, %s: %s, through a font object %s"):format(FILE, key, when, table.concat(said, ", "),
			throughObject(place[2]))
	end
end

local function hide()
	for _, one in pairs(shown) do one:Hide() end
end

-- At the login: now, and once more a little later, when the shown texts have been drawn.
function FontTries.Start()
	try("at the login")
	Client.After(LATER, function()
		try(LATER .. " seconds later")
		hide()
	end)
end

function FontTries.Lines(out)
	local before = #heard
	try("at this report")
	out[#out + 1] = "one font from two places (true: the client took it):"
	local known = text(true, 0)
	known:SetText(SAMPLE)
	local ok, width = pcall(known.GetStringWidth, known)
	known:Hide()
	out[#out + 1] = ("  the game's font takes a width of %s"):format(ok and type(width) == "number" and ("%.2f"):format(width) or "?")
	for _, line in ipairs(heard) do out[#out + 1] = "  " .. line end
	while #heard > before do heard[#heard] = nil end
	hide()
end

Client.Listen("PLAYER_LOGIN", FontTries, function() Client.Call(FontTries.Start) end)
