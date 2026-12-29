-- What the bars over the units heard and did, written in the report: the greatest health and power the game gave for each kind of
-- unit, hidden or not, what each way of asking a control gave, the order of the frames and the time the drawing takes. No name of
-- anybody is kept.
local _, ns = ...
local Client = ns.Kit.Client

local Trace = {}
ns.Trace = Trace

local MOST = 5            -- controls written in full
local health, power = {}, {}
local asked = { n = 0, loss = 0, aura = 0, first = {} }
local controls, seen = {}, {}
local cost = { n = 0, total = 0, most = 0, hidden = 0, redraws = 0, redrawMost = 0, bars = 0 }
local made = { n = 0, on = 0, total = 0, most = 0 }      -- the StatusBars of the marks the game places
local filled = { n = 0, total = 0, most = 0 }
local hung = { n = 0, total = 0 }                                   -- frames hung on a hidden fill
local frames = { n = 0, total = 0, most = 0, waited = 0 }  -- the frames that made or filled marks
local answers, heard = {}, 0                             -- what the game said of a boss and of a shield, by kind of unit; how many times a shield changed
local texts = {}                                         -- health and resource as texts: taken, refused and why
local of = setmetatable({}, { __mode = "k" })            -- bar -> the time its StatusBars took
local layers

local function ask(name, ...)
	local fn = _G[name]
	if type(fn) ~= "function" then return end
	local ok, got = pcall(fn, ...)
	if ok then return got end
end

local function known(value)
	if Client.IsSecret(value) then return nil end
	return value
end

-- Which kind of unit it is, never which unit.
function Trace.Kind(unit)
	if unit == "player" or known(ask("UnitIsUnit", unit, "player")) then return "you" end
	if unit == "pet" or known(ask("UnitIsUnit", unit, "pet")) then return "your pet" end
	local reaction = known(ask("UnitReaction", unit, "player"))
	local friend = reaction and reaction > 4
	if known(ask("UnitIsPlayer", unit)) then
		if not friend then return "an enemy player" end
		local group = known(ask("UnitInParty", unit)) or known(ask("UnitInRaid", unit))
		return group and "a friendly player of your group" or "a friendly player"
	end
	if known(ask("UnitPlayerControlled", unit)) then return "the pet of another" end
	return friend and "a friendly creature" or "another creature"
end

local function note(into, kind, value)
	local one = into[kind] or { read = 0, secret = 0 }
	into[kind] = one
	if Client.IsSecret(value) then
		one.secret = one.secret + 1
	elseif type(value) == "number" then
		one.read = one.read + 1
		if not one.first then one.first = value end
	end
end

-- One more answer of `name` for a unit of `kind`: hidden, nothing, a number that is not told, or the word itself.
local function answer(name, kind, unit)
	local fn, said = _G[name], "not there"
	if type(fn) == "function" then
		local ok, got = pcall(fn, unit)
		said = not ok and "raised" or Client.IsSecret(got) and "secret" or type(got) == "number" and got ~= 0 and "a number" or tostring(got)
	end
	local what = name .. ", " .. kind
	answers[what] = answers[what] or {}
	answers[what][said] = (answers[what][said] or 0) + 1
end

pcall(Client.Listen, "UNIT_ABSORB_AMOUNT_CHANGED", Trace, function() heard = heard + 1 end)

local NAMES = { "UnitName", "UnitFullName", "UnitNameUnmodified" }
local shapes = {}   -- kind of a player -> what each call of a name gave, never the names

local function results(...) return select("#", ...), { ... } end

-- What one result is, in words. `first` is the name it came after, when this is the second result.
local function word(value, first)
	if Client.IsSecret(value) then return "hidden" end
	if value == nil then return "nil" end
	if type(value) ~= "string" then return "a " .. type(value) end
	if value == "" then return "empty" end
	if value == known(ask("GetRealmName")) or value == known(ask("GetNormalizedRealmName")) then return "the realm" end
	if type(first) == "string" and not Client.IsSecret(first) and first:sub(-#value - 1) == " " .. value then
		return "a text already in the first"
	end
	return value:find(" ", 1, true) and "a text with a space" or "a text"
end

local function shape(unit)
	local parts = {}
	for _, name in ipairs(NAMES) do
		local fn, said = _G[name], "not there"
		if type(fn) == "function" then
			local n, got = results(pcall(fn, unit))
			if got[1] then
				local words = {}
				for i = 2, n do words[#words + 1] = word(got[i], i == 3 and got[2] or nil) end
				said = ("%d (%s)"):format(n - 1, table.concat(words, ", "))
			else
				said = "raised"
			end
		end
		parts[#parts + 1] = name .. " " .. said
	end
	return table.concat(parts, "; ")
end

local function values(unit)
	local kind = Trace.Kind(unit)
	if known(ask("UnitIsPlayer", unit)) then shapes[kind] = shapes[kind] or shape(unit) end
	note(health, kind, ask("UnitHealthMax", unit))
	answer("UnitIsBossMob", kind .. " (" .. tostring(known(ask("UnitClassification", unit))) .. ")", unit)
	answer("UnitGetTotalAbsorbs", kind, unit)
	local most = ask("UnitPowerMax", unit)
	if Client.IsSecret(most) then note(power, kind, ask("UnitPower", unit)) end
end

-- A bar was drawn for `unit`: what the game gave, and the control when one has just come.
function Trace.Bar(widget, unit)
	values(unit)
	if not widget.case.loss then
		seen[unit] = nil
		return
	end
	if seen[unit] or #controls >= MOST then return end
	seen[unit] = true
	local control = ns.Control.Ask(unit)
	if not control then return end
	local list, time = ns.Control.More(unit, control.instance)
	local taken = widget.spellTaken
	controls[#controls + 1] = ("on %s, %s: GetActiveLossOfControlDataByUnit %s; GetAuraDataByIndex %s; %s; %s; the icon %s"):format(
		Trace.Kind(unit), known(ask("UnitAffectingCombat", unit)) and "in a fight" or "not in a fight", control.loss, control.aura, list,
		time, taken == true and "was taken" or taken and ("was refused: " .. taken) or "was not there")
end

function Trace.Asked(loss, aura)
	asked.n = asked.n + 1
	for key, said in pairs({ loss = loss, aura = aura }) do
		if said:find("^a table") then
			asked[key] = asked[key] + 1
		elseif said ~= "nothing" and not asked.first[key] then
			asked.first[key] = said
		end
	end
end

-- --- the time -----------------------------------------------------------------------------------------------------------------------

function Trace.Clock() return _G.debugprofilestop and debugprofilestop() or 0 end

local function levelsOf(one)
	local widget, plate = one.widget, one.plate
	local function merged(frame)
		local ok, got = pcall(function() return frame:GetFlattensRenderLayers() end)
		if ok and not Client.IsSecret(got) then return got and "yes" or "no" end
		return "not known"
	end
	return ("plate %d, bar %d, health %d, marks %d, signs %d; the plate merges its layers: %s, the game's frame: %s"):format(
		plate:GetFrameLevel(), widget:GetFrameLevel(), widget.health:GetFrameLevel(), widget.marks.frame:GetFrameLevel(),
		widget.over:GetFrameLevel(), merged(plate), merged(rawget(plate, "UnitFrame")))
end

-- One bar of a nameplate was drawn, from `began`.
function Trace.Drawn(began, one)
	local took = Trace.Clock() - began
	cost.n, cost.total, cost.most = cost.n + 1, cost.total + took, math.max(cost.most, took)
	if Client.IsSecret(one.widget.case.greatest) then cost.hidden = cost.hidden + 1 end
	local ok, said = pcall(levelsOf, one)
	if ok then layers = said end
end

-- Every bar was drawn again, `n` of them.
function Trace.Redrawn(began, n)
	local took = Trace.Clock() - began
	cost.redraws, cost.redrawMost, cost.bars = cost.redraws + 1, math.max(cost.redrawMost, took), math.max(cost.bars, n)
end

-- `count` StatusBars were made for the bar `widget`.
function Trace.Made(took, widget, count)
	if not of[widget] then made.on = made.on + 1 end
	of[widget] = (of[widget] or 0) + took
	made.n, made.total, made.most = made.n + count, made.total + took, math.max(made.most, of[widget])
end

-- The StatusBars of one bar were given a hidden health; `frame` hangs on one of them.
function Trace.Filled(took, _, _, frame)
	Trace.Read(frame)
	filled.n, filled.total, filled.most = filled.n + 1, filled.total + took, math.max(filled.most, took)
end

-- The marks of one bar were placed: the client took, or raised at, a frame hung on the fill of a StatusBar.
function Trace.Hung(took, _, ok, why)
	hung.n, hung.total = hung.n + 1, hung.total + took
	if not ok and not hung.why then hung.why = tostring(why) end
end

-- One frame made or filled the marks of `done` bars, and `left` still wait.
function Trace.Frame(took, done, left)
	frames.n, frames.total = frames.n + 1, frames.total + took
	frames.most, frames.waited = math.max(frames.most, took), math.max(frames.waited, done + left)
end

-- The client took, or refused, a number of the game as a text.
function Trace.Text(what, ok, why)
	local one = texts[what] or { taken = 0, refused = 0 }
	texts[what] = one
	if ok then
		one.taken = one.taken + 1
	else
		one.refused, one.why = one.refused + 1, one.why or tostring(why)
	end
end

-- What a frame that hangs on a fill says of its width: hidden, or a number.
function Trace.Read(frame)
	if hung.width then return end
	local ok, width = pcall(frame.GetWidth, frame)
	if not ok then
		hung.width = "raised: " .. tostring(width)
	else
		hung.width = Client.IsSecret(width) and ("a secret " .. type(width)) or ("%.1f"):format(width or 0)
	end
end

-- What the kit says of the marks the game places, on these bars and on every StatusBar with `marks` (UI/Game/Marks.lua).
local TOLD = { made = "Made", hung = "Hung", filled = "Filled", frame = "Frame" }
ns.Kit.Marks.Worked:Listen(Trace, function(_, what, ms, ...) Trace[TOLD[what]](ms, ...) end)

-- --- the report ---------------------------------------------------------------------------------------------------------------------

local function sorted(list)
	local keys = {}
	for key in pairs(list) do keys[#keys + 1] = key end
	table.sort(keys)
	return keys
end

local function byKind(out, title, list)
	for _, kind in ipairs(sorted(list)) do
		local one = list[kind]
		local more = ""
		if one.read > 0 then more = (", the first %d"):format(one.first) end
		out[#out + 1] = ("  %s, %s: read %d times%s; secret %d times"):format(title, kind, one.read, more, one.secret)
	end
end

local function answered(out)
	for _, what in ipairs(sorted(answers)) do
		local parts = {}
		for _, said in ipairs(sorted(answers[what])) do parts[#parts + 1] = ("%s %d times"):format(said, answers[what][said]) end
		out[#out + 1] = "  " .. what .. ": " .. table.concat(parts, ", ")
	end
	out[#out + 1] = ("  a shield that absorbs changed (UNIT_ABSORB_AMOUNT_CHANGED): heard %d times"):format(heard)
end

function Trace.Lines(out)
	-- also asked now, so that the report has them without the new bars
	for _, unit in ipairs({ "player", "pet", "target" }) do
		if unit == "player" or ask("UnitExists", unit) then values(unit) end
	end
	out[#out + 1] = "the bars over the units:"
	for _, kind in ipairs({ "you", "a friendly player of your group", "a friendly player", "an enemy player" }) do
		if shapes[kind] then out[#out + 1] = ("  results of the name of %s: %s"):format(kind, shapes[kind]) end
	end
	for _, name in ipairs({ "GetRealmName", "GetNormalizedRealmName" }) do
		local value = ask(name)
		out[#out + 1] = ("  %s: %s"):format(name, value == nil and "nothing" or Client.IsSecret(value) and "hidden"
			or value == "" and "empty" or "a text")
	end
	byKind(out, "greatest health", health)
	byKind(out, "power where the greatest is secret", power)
	answered(out)
	out[#out + 1] = ("  bars of nameplates drawn: %d, %d of them with the marks placed by the game"):format(cost.n, cost.hidden)
	out[#out + 1] = ("  marks of the game: %d StatusBars made on %d bars in %.3f ms, at most %.3f for one bar; filled %d times in %.3f ms, "
		.. "at most %.3f"):format(made.n, made.on, made.total, made.most, filled.n, filled.total, filled.most)
	out[#out + 1] = ("  frames hung on a hidden fill: %d times, %s; the width of one: %s"):format(hung.n,
		hung.why and ("raised: " .. hung.why) or "taken", hung.width or "not asked")
	if made.on > 0 and hung.n > 0 and filled.n > 0 then
		out[#out + 1] = ("  the marks of one bar, as a mean: %.0f StatusBars; %.3f ms to make them, %.3f to place them, %.3f to fill them again"):format(
			made.n / made.on, made.total / made.on, hung.total / hung.n, filled.total / filled.n)
	end
	out[#out + 1] = ("  frames that made or filled marks: %d, %.3f ms as a mean, %.3f at most; up to %d bars waited"):format(frames.n,
		frames.n > 0 and frames.total / frames.n or 0, frames.most, frames.waited)
	for _, what in ipairs({ "health", "resource" }) do
		local one = texts[what]
		out[#out + 1] = ("  the %s as a text: %s"):format(what, one and ("taken %d times, refused %d%s"):format(one.taken, one.refused,
			one.why and (": " .. one.why) or "") or "never written")
	end
	if cost.n > 0 then
		out[#out + 1] = ("  time of one bar: %.3f ms as a mean, %.3f at most; every bar again: %d times, %.3f ms at most, up to %d bars"):format(
			cost.total / cost.n, cost.most, cost.redraws, cost.redrawMost, cost.bars)
	end
	out[#out + 1] = "  levels of the last bar: " .. (layers or "no bar on a nameplate yet")
	out[#out + 1] = ("  a control asked %d times: said by GetActiveLossOfControlDataByUnit %d, by GetAuraDataByIndex %d"):format(
		asked.n, asked.loss, asked.aura)
	for key, said in pairs(asked.first) do out[#out + 1] = ("  the first other answer of the way of %s: %s"):format(key, said) end
	for _, one in ipairs(controls) do out[#out + 1] = "  control " .. one end
	if #controls == 0 then out[#out + 1] = "  no control was seen" end
end
