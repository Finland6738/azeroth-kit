-- The first file of the gallery, before the kit: it hears the errors of the game, so that what goes wrong while the addon loads is in the
-- report, and a check that runs takes the errors it causes. The handler there was still gets the others.
local addonName, ns = ...

local Errors = { loading = {}, later = {}, others = 0, heard = false }
ns.Errors = Errors       -- sink: the function of the check that runs, which answers true when the error is its own
local loaded = false

local function words(value)
	if _G.issecretvalue and _G.issecretvalue(value) then return "<secret>" end
	return tostring(value)
end

local function note(message)
	if Errors.sink and Errors.sink(message) then return true end
	if not message:find(addonName, 1, true) then
		Errors.others = Errors.others + 1
		return false
	end
	local list = loaded and Errors.later or Errors.loading
	if #list < 20 then list[#list + 1] = message end
	return false
end

if type(_G.seterrorhandler) == "function" and type(_G.geterrorhandler) == "function" then
	local before = _G.geterrorhandler()
	_G.seterrorhandler(function(err, ...)
		local ok, taken = pcall(note, words(err))
		if ok and taken then return end
		if before then return before(err, ...) end
	end)
	Errors.heard = true
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
pcall(events.RegisterEvent, events, "ADDON_ACTION_BLOCKED")
pcall(events.RegisterEvent, events, "ADDON_ACTION_FORBIDDEN")
events:SetScript("OnEvent", function(_, event, who, what)
	if event == "PLAYER_LOGIN" then
		loaded = true
	elseif who == addonName then
		pcall(note, addonName .. ": blocked " .. words(what) .. " (" .. event .. ")")
	end
end)
