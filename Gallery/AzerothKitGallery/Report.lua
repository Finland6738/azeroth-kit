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

-- Every font file of the look, each once: the kit's, and those that take their place (readable, narrow tables).
local function looks()
	local out, seen = {}, {}
	for _, field in ipairs({ "fonts", "readableFonts", "narrowFonts" }) do
		local ids = {}
		for id in pairs(ns.Kit.ThemeData[field]) do ids[#ids + 1] = id end
		table.sort(ids)
		for _, id in ipairs(ids) do
			local spec = ns.Kit.ThemeData[field][id]
			if not seen[spec.file] then
				seen[spec.file] = true
				out[#out + 1] = spec
			end
		end
	end
	return out
end

-- Every font of the kit on a text, so through a font object, and the width it takes beside the one of the game's font.
local function fonts()
	local probe = UIParent:CreateFontString(nil, "OVERLAY")
	local game = UIParent:CreateFontString(nil, "OVERLAY")
	probe:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 0, 0)
	probe:SetAlpha(0)   -- shown, so that it is measured, and not seen
	game:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 0, 0)
	game:SetAlpha(0)
	local all, widths, bad = looks(), {}, 0
	for _, spec in ipairs(all) do
		if ns.Kit.Media.SetFont(probe, spec, 12, "") ~= "kit" then bad = bad + 1 end
		probe:SetText(SAMPLE)
		ns.Kit.Media.SetFont(game, spec, 12, "", "game")
		game:SetText(SAMPLE)
		widths[#widths + 1] = ("%s %.2f (game %.2f)"):format(spec.file, probe:GetStringWidth(), game:GetStringWidth())
	end
	probe:Hide()
	game:Hide()
	local said = bad == 0 and ("all " .. #all .. " are there") or (bad .. " of " .. #all .. " are not there")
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
	for _, spec in ipairs(looks()) do
		files[#files + 1] = { spec.file, ns.Kit.Media.Path("fonts", spec.file .. ".ttf") }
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

local function title(check, mark, answer)
	local ids = #check.ids > 0 and table.concat(check.ids, " ") or "(no fact)"
	local said = answer and (", owner: " .. answer) or ""
	local new = ""
	if check.unknown then new = ", new: " .. table.concat(check.unknown, " ") end
	return ("%d. %s -- %s%s%s"):format(check.n, ids, mark, said, new)
end

local function lines(out, short)
	local Runner, total, rest = ns.Runner, {}, {}
	for _, check in ipairs(ns.Checks) do
		local result = Runner.results[check.n]
		local mark = result and Runner.Mark(result) or (check.mode == "paste" and "to paste" or "not run")
		total[mark] = (total[mark] or 0) + 1
		if result and not (short and mark == "ok") then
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

local SHOULD = { yes = "as it should be", no = "NOT as it should be", skip = "skipped" }

-- What the owner said at each stop of the walk through the components (/kitg part), and what the gallery saw meanwhile.
local function parts(out)
	local Tour, any = ns.Tour, false
	for _, part in ipairs(ns.Stops) do any = any or Tour.Done(part) > 0 end
	if not any then
		out[#out + 1] = "the components: no part walked (/kitg part)"
		return
	end
	out[#out + 1] = "the components, walked with /kitg part:"
	for p, part in ipairs(ns.Stops) do
		local said, missing, count = {}, {}, { yes = 0, no = 0, skip = 0 }
		for n, stop in ipairs(part.stops) do
			local result = Tour.Result(part, stop)
			if result then
				count[result.mark] = count[result.mark] + 1
				local other = result.version ~= ns.Version() and ", with " .. words(result.version) or ""
				said[#said + 1] = ("    %d.%d %s: %s (%s%s)"):format(p, n, stop.id, SHOULD[result.mark], words(result.day), other)
				if result.note ~= "" then said[#said + 1] = "        note: " .. result.note end
				for _, line in ipairs(result.got or {}) do said[#said + 1] = "        seen: " .. line end
			else
				missing[#missing + 1] = p .. "." .. n .. " " .. stop.id
			end
		end
		out[#out + 1] = ("  part %d, %s: %d as it should, %d not, %d skipped, %d not seen"):format(p, part.id, count.yes, count.no,
			count.skip, #missing)
		for _, line in ipairs(said) do out[#out + 1] = line end
		if #missing > 0 and #said > 0 then out[#out + 1] = "    not seen: " .. table.concat(missing, ", ") end
	end
end

-- What the gallery saw of the look on frames that are not of the kit.
local function frames(out)
	local seen = ns.Frames.Lines()
	if #seen == 0 then
		out[#out + 1] = "frames that are not of the kit: not opened (/kitg frames)"
		return
	end
	out[#out + 1] = "frames that are not of the kit (/kitg frames):"
	for _, one in ipairs(seen) do out[#out + 1] = "  " .. one end
end

-- What it saw of the frames of units.
local function units(out)
	local seen = ns.UnitFrames.Lines()
	if #seen == 0 then
		out[#out + 1] = "frames of units: not opened (/kitg units)"
		return
	end
	out[#out + 1] = "frames of units (/kitg units):"
	for _, one in ipairs(seen) do out[#out + 1] = "  " .. one end
end

-- What it saw of those on the screen, in place of the ones of the game.
local function groups(out)
	local seen = ns.Groups.Lines()
	if #seen == 0 then
		out[#out + 1] = "frames of the units on the screen: not opened (/kitg groups)"
		return
	end
	out[#out + 1] = "frames of the units on the screen (/kitg groups):"
	for _, one in ipairs(seen) do out[#out + 1] = "  " .. one end
end

local function ms(value) return value and ("%.0f ms"):format(value) or "?" end

local function kilobytes(value) return value and ("%.0f"):format(value) or "?" end

-- What Measures.lua found, as numbers of this computer: no judgement.
local function measures(out)
	local found = ns.Saved().measures
	if not found then
		out[#out + 1] = "measures: not taken (/kitg auto, or /kitg measure)"
		return
	end
	out[#out + 1] = ("measures, taken %s with %s:"):format(words(found.day), words(found.version))
	local page, rows = found.page, found.table
	if page then
		out[#out + 1] = ("  the largest page of components (%s, %d cases, %d frames, textures and texts): made in %s over %d frames, the "
			.. "longest %s"):format(page.name, page.cases, page.objects, ms(page.total), page.frames, ms(page.longest))
	end
	out[#out + 1] = "  a change of theme with that page open: " .. ms(found.theme)
	if rows then
		out[#out + 1] = ("  a table of 1000 rows: made in %s, sorted by a number in %s, by words in %s"):format(ms(rows.made),
			ms(rows.number), ms(rows.words))
	end
	if not found.before then
		out[#out + 1] = "  memory of the gallery: the client does not say"
		return
	end
	out[#out + 1] = ("  memory of the gallery in KB: %s before, %s after every page was opened and closed once, %s after twice"):format(
		kilobytes(found.before), kilobytes(found.first), kilobytes(found.second))
end

local function paste(out)
	for _, check in ipairs(ns.Checks) do
		if check.mode == "paste" then
			-- the command on a line of its own: the chat joins the lines of what is pasted, so nothing else may be copied with it
			out[#out + 1] = ("%d. %s -- a line for the chat, which /kitg paste gives alone: from /run to the end of the next line"):format(
				check.n, table.concat(check.ids, " "))
			out[#out + 1] = check.code
			out[#out + 1] = "   expected: " .. check.expected
		end
	end
end

-- --- what a /reload would lose ----------------------------------------------------------------------------------------------

-- The lines that ran, the answers of the walk through the look, the errors and the components that raised are kept in the saved variable,
-- for this version of the gallery, so that one report has what was seen before a /reload and on other days. The answers of the walk through
-- the components are kept by Tour.lua.
local earlier = {}   -- the errors of the gallery in earlier sessions

local function errors()
	local out, seen = {}, {}
	for _, list in ipairs({ earlier, ns.Errors.loading, ns.Errors.later }) do
		for _, one in ipairs(list) do
			if not seen[one] and #out < 20 then
				seen[one] = true
				out[#out + 1] = one
			end
		end
	end
	return out
end

function Report.Keep()
	local memory = { version = ns.Version(), lines = {}, errors = errors(), failed = ns.Showcase.failed }
	for n, result in pairs(ns.Runner.results) do
		memory.lines[n] = { lines = result.lines, answer = result.answer, failed = result.failed }
	end
	local Walk = ns.Walk
	if Walk.started then memory.walk = { results = Walk.results, scale = Walk.scale, fight = Walk.fight } end
	ns.Saved().memory = memory
end

-- At the entry. What another version saw is left out: it may have been put right since.
function Report.Recall()
	local memory = ns.Saved().memory
	if type(memory) ~= "table" or memory.version ~= ns.Version() then return end
	for n, result in pairs(memory.lines or {}) do
		local check = ns.Checks[n]
		if check then
			ns.Runner.results[n] = { check = check, lines = result.lines, answer = result.answer, failed = result.failed }
		end
	end
	earlier = memory.errors or {}
	for _, one in ipairs(memory.failed or {}) do ns.Showcase.failed[#ns.Showcase.failed + 1] = one end
	local Walk, walk = ns.Walk, memory.walk
	if walk then Walk.results, Walk.scale, Walk.fight, Walk.started = walk.results, walk.scale, walk.fight, true end
end

-- What can be copied and pasted in one go. A longer report leaves out what says least: what the client answers for a font, and the lines
-- that answered as expected.
local LIMIT = 30000

local function whole(short)
	local out = { "Azeroth Kit gallery: the checks of docs/client-facts.md and of the components" }
	local ok, wrong = pcall(function()
		out[#out + 1] = "client: " .. client()
		out[#out + 1] = "addon: " .. addonName .. " " .. ns.Version()
		out[#out + 1] = "the lines ran as the code of the addon, not typed with /run"
		if short then out[#out + 1] = "shortened to be copied: no font probes, and no line that answered as expected" end
		if not ns.Errors.heard then out[#out + 1] = "the errors of the game could not be heard" end
		listed(out, "errors while loading", ns.Errors.loading)
		listed(out, "errors of the gallery after loading, outside a check", ns.Errors.later)
		listed(out, "errors of the gallery before a /reload or a logout", earlier)
		out[#out + 1] = "errors of other addons: " .. ns.Errors.others
		listed(out, "components that raised an error", ns.Showcase.failed)
		parts(out)
		walked(out)
		frames(out)
		units(out)
		groups(out)
		measures(out)
		out[#out + 1] = "fonts of the kit: " .. fonts()
		listed(out, "what the kit wrote in its report", ns.Kit.Report)
		if not short then
			answers(out)
			ns.FontTries.Lines(out)
			ns.Trace.Lines(out)
		end
		lines(out, short)
		out[#out + 1] = ""
		paste(out)
	end)
	if not ok then out[#out + 1] = "the report could not be made whole: " .. words(wrong) end
	return scrub(table.concat(out, "\n"))
end

-- The whole report, as a text.
function Report.Text()
	local text = whole()
	if #text > LIMIT then text = whole(true) end
	-- cut at the end of a line, so that no half letter is left
	if #text > LIMIT then text = text:sub(1, LIMIT):match("^(.*)\n") .. "\n(cut here: too long to be copied)" end
	ns.Saved().report = text
	Report.Keep()
	return text
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_LOGOUT")
events:SetScript("OnEvent", function(_, event)
	if event == "PLAYER_LOGIN" then Report.Recall() else Report.Keep() end
end)

-- What the box of /kitg paste holds: the command and nothing else, so that copying all of it is right. There is one line of
-- mode "paste" (tests/test_gallery.py); a second one would need a box of its own.
function Report.Paste()
	for _, check in ipairs(ns.Checks) do
		if check.mode == "paste" then return check.code end
	end
	return ""
end
