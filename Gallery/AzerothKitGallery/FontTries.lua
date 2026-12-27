-- Which fonts the client draws, and whether the moment of the first ask matters. In the game a bare font string answered false for
-- every file of an addon but one, first asked at PLAYER_LOGIN, while a font object drew a file that had been refused so
-- (docs/client-facts.md, X2 and X10). Six copies of one font, each with its own name, each asked first at another moment and again
-- 1, 3 and 10 seconds later: what a bare font string answers, and the width a shown text takes through a font object with the file.
-- tools/gallery_addon.py puts the copies at the root of the gallery, with their licence.
local addonName, ns = ...
local Client = ns.Kit.Client

local FontTries = {}
ns.FontTries = FontTries

local SAMPLE = "Azeroth Kit 0123456789 WMli"
local AGAIN, AFTER_WORLD = { 1, 3, 10 }, 5
-- in the order the moments come
FontTries.MOMENTS = {
	{ file = "Outfit-File.ttf", when = "while the file runs" },
	{ file = "Outfit-Loaded.ttf", when = "at ADDON_LOADED" },
	{ file = "Outfit-Login.ttf", when = "at PLAYER_LOGIN" },
	{ file = "Outfit-World.ttf", when = "at PLAYER_ENTERING_WORLD" },
	{ file = "Outfit-Later.ttf", when = AFTER_WORLD .. " seconds after entering the world" },
	{ file = "Outfit-Report.ttf", when = "when the report is made" },
}

local function path(file) return "Interface\\AddOns\\" .. addonName .. "\\" .. file end

local function shownText(row)
	local text = UIParent:CreateFontString(nil, "OVERLAY")
	text:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 8, 8 + 20 * row)
	return text
end

local function width(text)
	local ok, found = pcall(text.GetStringWidth, text)
	return ok and type(found) == "number" and ("%.2f"):format(found) or "no width"
end

local bare   -- a font string of no template, a new one for each ask so that none keeps an older font
local function answer(file)
	bare = UIParent:CreateFontString(nil, "OVERLAY")
	local ok, got = pcall(bare.SetFont, bare, path(file), 12, "")
	bare:Hide()
	if not ok then return "raised" end
	return tostring(got)
end

local function hear(i, moment, after)
	local said = ("font string %s, through a font object %s"):format(answer(moment.file), moment.text and width(moment.text) or "raised")
	moment.heard[#moment.heard + 1] = (after and ("+" .. after .. " s: ") or "first: ") .. said
	if after == AGAIN[#AGAIN] and moment.text then moment.text:Hide() end
end

-- The first ask of the copy `i`, and the later ones.
function FontTries.Ask(i)
	local moment = FontTries.MOMENTS[i]
	if moment.heard then return end
	moment.heard = {}
	moment.object = CreateFont(addonName .. "Try" .. i)
	if Client.SetFont(moment.object, path(moment.file), 12, "") then
		moment.text = shownText(i)
		moment.text:SetFontObject(moment.object)
		moment.text:SetText(SAMPLE)
	end
	hear(i, moment)
	for _, after in ipairs(AGAIN) do
		Client.After(after, function() hear(i, moment, after) end)
	end
end

-- The width of the sample in the game's font, to tell the two apart.
local function games()
	local text = UIParent:CreateFontString(nil, "OVERLAY")
	text:SetFont(Client.GameFont("GameFontNormal", ns.Kit.MediaData.lastFont), 12, "")
	text:SetText(SAMPLE)
	local found = width(text)
	text:Hide()
	return found
end

function FontTries.Lines(out)
	Client.Call(FontTries.Ask, #FontTries.MOMENTS)
	out[#out + 1] = "one font in six copies, each asked first at another moment of this load (after a /reload it is not the first of the game):"
	out[#out + 1] = "  the game's font takes a width of " .. games()
	for _, moment in ipairs(FontTries.MOMENTS) do
		out[#out + 1] = ("  %s, first %s: %s"):format(moment.file, moment.when, moment.heard and table.concat(moment.heard, "; ") or "not asked")
	end
end

Client.Call(FontTries.Ask, 1)
Client.Listen("ADDON_LOADED", FontTries, function(_, name)
	if name == addonName then Client.Call(FontTries.Ask, 2) end
end)
Client.Listen("PLAYER_LOGIN", FontTries, function() Client.Call(FontTries.Ask, 3) end)
Client.Listen("PLAYER_ENTERING_WORLD", FontTries, function()
	Client.Call(FontTries.Ask, 4)
	Client.After(AFTER_WORLD, function() Client.Call(FontTries.Ask, 5) end)
end)
