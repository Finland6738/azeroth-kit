-- The report of the checks: the client, what went wrong while loading, what the kit wrote, and every line of the document with what it
-- printed beside what is expected. It is a record for who develops, in English. No name of a character, a realm, a guild or an account
-- is in it.
local addonName, ns = ...

local Report = {}
ns.Report = Report

local function call(name, ...)
	local fn = _G[name]
	if type(fn) ~= "function" then return nil end
	local ok, a, b, c, d = pcall(fn, ...)
	if ok then return a, b, c, d end
end

local function words(value)
	if value == nil then return "?" end
	if _G.issecretvalue and _G.issecretvalue(value) then return "<secret>" end
	return tostring(value)
end

-- The names that must not be in the report: those of the player, whole and in their parts.
local function names()
	local out, seen = {}, {}
	local function add(value)
		if type(value) ~= "string" or (_G.issecretvalue and _G.issecretvalue(value)) then return end
		for _, one in ipairs({ value, value:match("^%s*(.-)%s*$") }) do
			if #one >= 2 and not seen[one] then
				seen[one] = true
				out[#out + 1] = one
			end
		end
		for part in value:gmatch("%S+") do
			if #part >= 3 and not seen[part] then
				seen[part] = true
				out[#out + 1] = part
			end
		end
	end
	-- the second result of a name is the surname on WoW Forever (V12)
	for _, one in ipairs({ "UnitName", "UnitFullName", "UnitNameUnmodified" }) do
		local name, second = call(one, "player")
		add(name)
		add(second)
	end
	add((call("GetRealmName")))
	add((call("GetNormalizedRealmName")))
	add((call("GetGuildInfo", "player")))
	table.sort(out, function(a, b) return #a > #b end)
	return out
end

local function scrub(text)
	for _, name in ipairs(names()) do
		local safe = name:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")   -- not `%p`: it follows the language of the computer
		text = text:gsub(safe, "<name>")
	end
	text = text:gsub("Player%-%d+%-%x+", "<guid>")
	text = text:gsub("WTF([/\\])Account([/\\])[^/\\%s]+", "WTF%1Account%2<name>")
	-- "|" begins a code in a text of the game, and the box would not show it
	return (text:gsub("|", "/"))
end

local function listed(out, title, list)
	if #list == 0 then
		out[#out + 1] = title .. ": none"
		return
	end
	out[#out + 1] = title .. ": " .. #list
	for _, one in ipairs(list) do out[#out + 1] = "  " .. one end
end

local SAMPLE = "Azeroth Kit 0123456789 WMli"

-- Every font of the kit on a text, so through a font object, and the width it takes beside the one of the game's font.
local function fonts()
	local probe = UIParent:CreateFontString(nil, "OVERLAY")
	local game = UIParent:CreateFontString(nil, "OVERLAY")
	probe:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 0, 0)
	probe:SetAlpha(0)   -- shown, so that it is measured, and not seen
	game:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 0, 0)
	game:SetAlpha(0)
	local ids, widths, bad = {}, {}, 0
	for id in pairs(ns.Kit.ThemeData.fonts) do ids[#ids + 1] = id end
	table.sort(ids)
	for _, id in ipairs(ids) do
		if ns.Kit.Media.SetFont(probe, id, 12, "") ~= "kit" then bad = bad + 1 end
		probe:SetText(SAMPLE)
		ns.Kit.Media.SetFont(game, id, 12, "", "game")
		game:SetText(SAMPLE)
		widths[#widths + 1] = ("%s %.2f (game %.2f)"):format(ns.Kit.ThemeData.fonts[id].file, probe:GetStringWidth(), game:GetStringWidth())
	end
	probe:Hide()
	game:Hide()
	local said = bad == 0 and ("all " .. #ids .. " are there") or (bad .. " of " .. #ids .. " are not there")
	-- a file that is there and is not drawn raises nothing: a width like the game's says it
	return said .. "; widths through a font object: " .. table.concat(widths, ", ")
end

-- What the client answers when a font is set, as it says it, on a font string and on a font object (X1, X2).
local probeObject

local function asked(object, known, file)
	pcall(object.SetFont, object, known, 12, "")
	local done, answer = pcall(object.SetFont, object, file, 12, "")
	local said = done and (type(answer) .. " " .. words(answer)) or ("raised " .. words(answer))
	local ok, got = pcall(object.GetFont, object)
	local out = ("SetFont %s, GetFont %s"):format(said, ok and words(got) or "raised")
	if object.GetStringWidth then
		pcall(object.SetText, object, SAMPLE)
		local measured, width = pcall(object.GetStringWidth, object)
		out = out .. (", width %s"):format(measured and type(width) == "number" and ("%.2f"):format(width) or words(width))
	end
	return out
end

local function probe()
	local known = ns.Kit.Client.GameFont("GameFontNormal", ns.Kit.MediaData.lastFont)
	local files = { { "the game's", known }, { "not there", ns.Kit.Media.Path("fonts", "NoSuchFont.ttf") } }
	local ids = {}
	for id in pairs(ns.Kit.ThemeData.fonts) do ids[#ids + 1] = id end
	table.sort(ids)
	local seen = {}
	for _, id in ipairs(ids) do
		local name = ns.Kit.ThemeData.fonts[id].file
		if not seen[name] then
			seen[name] = true
			files[#files + 1] = { name, ns.Kit.Media.Path("fonts", name .. ".ttf") }
		end
	end
	local text = UIParent:CreateFontString(nil, "OVERLAY")
	text:Hide()
	probeObject = probeObject or (_G.CreateFont and _G.CreateFont("AzerothKitGalleryProbeFont"))
	local folder = ns.Kit.Media.Path("fonts", "")
	local out = {}
	for _, one in ipairs(files) do
		out[#out + 1] = one[1] .. ", a text: " .. asked(text, known, one[2])
		if probeObject then out[#out + 1] = one[1] .. ", a font object: " .. asked(probeObject, known, one[2]) end
	end
	for i, line in ipairs(out) do
		local a, b = line:find(folder, 1, true)
		while a do
			line = line:sub(1, a - 1) .. "<kit>\\" .. line:sub(b + 1)
			a, b = line:find(folder, 1, true)
		end
		out[i] = line
	end
	return out
end

local firstProbe   -- what the first report of the session heard: a file may answer otherwise the first time it is asked

local function answers(out)
	local done, now = pcall(probe)
	if not done then
		out[#out + 1] = "the fonts could not be asked: " .. words(now)
		return
	end
	local changedSince = firstProbe and table.concat(firstProbe, "\n") ~= table.concat(now, "\n")
	listed(out, "what the client answers for a font", now)
	if changedSince then listed(out, "what it answered at the first report", firstProbe) end
	firstProbe = firstProbe or now
end

local function client()
	local version, build, _, interface = call("GetBuildInfo")
	return ("WoW %s, build %s, interface %s, %s"):format(words(version), words(build), words(interface), words((call("GetLocale"))))
end

local function version()
	local metadata = _G.C_AddOns and _G.C_AddOns.GetAddOnMetadata or _G.GetAddOnMetadata
	if type(metadata) ~= "function" then return "?" end
	local ok, found = pcall(metadata, addonName, "Version")
	return ok and words(found) or "?"
end

local function title(check, mark, answer)
	local ids = #check.ids > 0 and table.concat(check.ids, " ") or "(no fact)"
	local said = answer and (", owner: " .. answer) or ""
	local new = ""
	if check.unknown then new = ", new: " .. table.concat(check.unknown, " ") end
	return ("%d. %s -- %s%s%s"):format(check.n, ids, mark, said, new)
end

local function lines(out)
	local Runner, total, rest = ns.Runner, {}, {}
	for _, check in ipairs(ns.Checks) do
		local result = Runner.results[check.n]
		local mark = result and Runner.Mark(result) or (check.mode == "paste" and "to paste" or "not run")
		total[mark] = (total[mark] or 0) + 1
		if result then
			rest[#rest + 1] = title(check, mark, result.answer)
			rest[#rest + 1] = "   expected: " .. check.expected
			if #result.lines == 0 then rest[#rest + 1] = "   got: nothing printed" end
			for _, line in ipairs(result.lines) do rest[#rest + 1] = "   got: " .. line end
		end
	end
	local counts = {}
	for _, mark in ipairs({ "ok", "DIFFERENT", "FAILED", "to read", "skipped", "not run", "to paste" }) do
		if total[mark] then counts[#counts + 1] = total[mark] .. " " .. mark end
	end
	out[#out + 1] = "result: " .. table.concat(counts, ", ")
	out[#out + 1] = ""
	for _, one in ipairs(rest) do out[#out + 1] = one end
end

local WALKED = { yes = "as on the page", no = "not as on the page", skip = "skipped", none = "not seen" }

-- What the owner said at each stop of the walk through the look (/kitg walk), and what the game said meanwhile.
local function walked(out)
	local Walk = ns.Walk
	if not (Walk and Walk.started) then
		out[#out + 1] = "the look: not walked (/kitg walk)"
		return
	end
	out[#out + 1] = "the look, walked with /kitg walk:"
	for i, stop in ipairs(Walk.Stops) do
		local result = Walk.results[i]
		local more = (stop.contrast and ", high contrast" or "") .. (stop.text and ", text " .. stop.text or "")
		out[#out + 1] = ("  %d. %s, %s, %s%s: %s"):format(i, stop[1], stop[2], stop[3], more, WALKED[result and result.mark or "none"])
		if result and result.note ~= "" then out[#out + 1] = "     note: " .. result.note end
	end
	out[#out + 1] = "  a change of the scale of the interface: " .. (Walk.scale and "heard, now " .. Walk.scale or "not heard")
	out[#out + 1] = "  a fight during the walk: " .. (Walk.fight and "yes" or "no")
end

local function paste(out)
	for _, check in ipairs(ns.Checks) do
		if check.mode == "paste" then
			out[#out + 1] = ("%d. %s -- paste this line in the chat: %s"):format(check.n, table.concat(check.ids, " "), check.code)
			out[#out + 1] = "   expected: " .. check.expected
		end
	end
end

-- The whole report, as a text.
function Report.Text()
	local out = { "Azeroth Kit gallery: the checks of docs/client-facts.md" }
	local ok, wrong = pcall(function()
		out[#out + 1] = "client: " .. client()
		out[#out + 1] = "addon: " .. addonName .. " " .. version()
		out[#out + 1] = "the lines ran as the code of the addon, not typed with /run"
		if not ns.Errors.heard then out[#out + 1] = "the errors of the game could not be heard" end
		listed(out, "errors while loading", ns.Errors.loading)
		listed(out, "errors of the gallery after loading, outside a check", ns.Errors.later)
		out[#out + 1] = "errors of other addons: " .. ns.Errors.others
		out[#out + 1] = "fonts of the kit: " .. fonts()
		listed(out, "what the kit wrote in its report", ns.Kit.Report)
		walked(out)
		answers(out)
		ns.FontTries.Lines(out)
		ns.Trace.Lines(out)
		lines(out)
		out[#out + 1] = ""
		paste(out)
	end)
	if not ok then out[#out + 1] = "the report could not be made whole: " .. words(wrong) end
	local text = scrub(table.concat(out, "\n"))
	ns.Saved().report = text
	return text
end

-- The lines to paste, alone, as the box shows them.
function Report.Paste()
	local out = {}
	paste(out)
	return scrub(table.concat(out, "\n"))
end
