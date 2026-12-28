-- Runs the lines of Checks.lua, one at a time, each protected, and keeps what each one printed. The lines of the document are
-- chunks of text: they run here as the code of the addon, in an environment where
--   print         keeps the line for the report
--   CreateFrame   remembers what is made, to put it away when the line is over
--   C_Timer       runs no timer of a line that is over, cancels its tickers, and keeps the errors of what runs after a time
--   hooksecurefunc of a name hooks that environment in place of the globals, so no global is written
-- A global a line writes (KitT, KitA) stays in that environment.
local _, ns = ...

local Runner = { results = {}, run = 0, total = 0 }
ns.Runner = Runner
-- Runner.OnChange(), set by the windows: what is on the screen changed.

local session      -- the line that runs now
local carried      -- what a line with `keeps` left for the next one

local function changed()
	if Runner.OnChange then Runner.OnChange() end
end

local function words(value)
	if _G.issecretvalue and _G.issecretvalue(value) then return "<secret>" end
	return tostring(value)
end

-- `into`: the line that printed, which may be over: what a callback says late still belongs to it.
local function keep(line, into)
	into = into or session
	if not into or #into.lines >= 40 then return end
	line = line:gsub("%s+", " ")
	line = line:gsub("^ ", ""):gsub(" $", "")
	into.lines[#into.lines + 1] = line
	changed()
end

local function say(into, ...)
	local parts = {}
	for i = 1, select("#", ...) do parts[i] = words((select(i, ...))) end
	keep(table.concat(parts, " "), into)
end

-- Where an error was raised, as a message of a line starts: "check5:1: ", "[=check5]:1: " or '[string "=check5"]:1: '.
local PLACE = 'check%d+["%]]*:%d+: '

-- The errors that reach the handler (Errors.lua): those that name the line, the ones it raises on purpose, and blocked calls. The
-- ones of a callback of C_Timer.After do not come here: `environment` keeps them, whatever their message says.
ns.Errors.sink = function(message)
	if not session then return false end
	if not (message:find(PLACE) or message:find("wanted", 1, true) or message:find(": blocked ", 1, true)) then return false end
	keep("error: " .. message:gsub("^.-" .. PLACE, ""))
	return true
end

-- --- the environment of the lines -------------------------------------------------------------------------------------------

local function environment()
	local env = setmetatable({}, { __index = _G })
	env.CreateFrame = function(kind, name, ...)
		if name and session then
			-- a name made by an earlier run is still a global: a new one, the same for each call of this line
			local now = session.names[name]
			if not now then
				now = _G[name] and (name .. "_" .. Runner.run) or name
				session.names[name] = now
			end
			name = now
		end
		local frame = CreateFrame(kind, name, ...)
		if session then session.frames[#session.frames + 1] = frame end
		return frame
	end
	env.C_Timer = setmetatable({
		After = function(seconds, fn)
			local mine = session
			if type(fn) ~= "function" then return C_Timer.After(seconds, fn) end
			return C_Timer.After(seconds, function(...)
				if not mine or mine.over then return end
				-- the client raises with no place in the message (line 51, the auras): the error is kept here, in its own line
				local ok, wrong = pcall(fn, ...)
				if not ok then
					local message = words(wrong):gsub("^.-" .. PLACE, "")
					keep("error: " .. message, mine)
				end
			end)
		end,
		NewTicker = function(...)
			local handle = C_Timer.NewTicker(...)
			if session then session.tickers[#session.tickers + 1] = handle end
			return handle
		end,
		NewTimer = function(...)
			local handle = C_Timer.NewTimer(...)
			if session then session.tickers[#session.tickers + 1] = handle end
			return handle
		end,
	}, { __index = C_Timer })
	env.hooksecurefunc = function(holder, name, hook)
		if type(holder) == "string" then return hooksecurefunc(env, holder, name) end
		return hooksecurefunc(holder, name, hook)
	end
	return env
end

local env

-- --- one line ----------------------------------------------------------------------------------------------------------------

local SCRIPTS = { "OnHide", "OnShow", "OnUpdate", "OnEvent", "OnKeyDown", "OnEnter" }

local function putAway(held)
	for _, ticker in ipairs(held.tickers) do pcall(ticker.Cancel, ticker) end
	for i = #held.frames, 1, -1 do
		local frame = held.frames[i]
		-- a protected frame cannot be hidden in a fight: it has no size, and nothing is seen of it
		local protected = InCombatLockdown() and frame.IsProtected and frame:IsProtected()
		if not protected then
			for _, script in ipairs(SCRIPTS) do pcall(frame.SetScript, frame, script, nil) end
			pcall(frame.UnregisterAllEvents, frame)
			pcall(frame.EnableKeyboard, frame, false)
			pcall(frame.Hide, frame)
		end
	end
	if held.regions then
		local regions = { UIParent:GetRegions() }
		for i = held.regions + 1, #regions do pcall(regions[i].Hide, regions[i]) end
	end
end

local function sweep()
	if carried then
		putAway(carried)
		carried = nil
	end
end

-- Ends the line that runs and keeps its result. `answer`: what the owner said ("yes", "no", "skip"), or nil.
function Runner.Finish(answer)
	local done = session
	if not done then return end
	done.over = true
	session = nil
	if done.check.after then pcall(done.check.after) end
	if done.check.keeps and answer ~= "skip" then
		carried = done
	else
		putAway(done)
	end
	Runner.results[done.check.n] = { check = done.check, lines = done.lines, answer = answer, failed = done.failed }
	changed()
end

-- Starts a line: it may print later, until Runner.Finish.
function Runner.Start(check)
	Runner.Finish()
	env = env or environment()
	local before = carried
	carried = nil
	session = { check = check, lines = {}, names = {}, frames = before and before.frames or {}, tickers = before and before.tickers or {},
		regions = before and before.regions or select("#", UIParent:GetRegions()) }
	changed()
	local code = check.code:gsub("^/run ", "")
	local chunk, wrong = loadstring(code, "=check" .. check.n)
	local ok = chunk ~= nil
	if chunk then
		-- each line has its own print, over the environment they share
		local own, mine = env, session
		setfenv(chunk, setmetatable({ print = function(...) say(mine, ...) end }, { __index = own, __newindex = own }))
		ok, wrong = pcall(chunk)
	end
	if not ok then
		session.failed = words(wrong)
		keep("the line raised: " .. session.failed)
	end
end

-- Whether the line that runs is this one.
function Runner.Running(n)
	return session ~= nil and (n == nil or session.check.n == n)
end

function Runner.Lines()
	return session and session.lines or {}
end

-- What a line has to print, with "…" for any words. Only the signs of a pattern are escaped: `%p` of Lua follows the language of the
-- computer, and would break the bytes of "…".
local function pattern(want)
	local safe = want:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")
	safe = safe:gsub("…", ".*")
	return "^" .. safe .. "$"
end

local function printed(lines, want)
	if type(want) == "table" then
		for _, one in ipairs(want) do
			if printed(lines, one) then return true end
		end
		return false
	end
	local like = pattern(want)
	for _, line in ipairs(lines) do
		if line:find(like) then return true end
	end
	return false
end

-- "ok", "DIFFERENT", "FAILED" (the line itself raised), "skipped" or "to read" (nothing to compare with).
function Runner.Mark(result)
	local check, lines = result.check, result.lines
	if result.answer == "skip" then return "skipped" end
	if result.failed then return "FAILED" end
	if result.answer == "no" then return "DIFFERENT" end
	for _, want in ipairs(check.want or {}) do
		if not printed(lines, want) then return "DIFFERENT" end
	end
	if check.judge and not check.judge(lines) then return "DIFFERENT" end
	-- an error is expected only where the line raises it on purpose ("error: wanted", with or without the place before it)
	local raises = false
	for _, want in ipairs(check.want or {}) do raises = raises or want == "error: wanted" end
	for _, line in ipairs(lines) do
		if line:find("^error: ") and not (raises and line:find("wanted$")) then return "DIFFERENT" end
	end
	if check.want or check.judge or result.answer == "yes" then return "ok" end
	return "to read"
end

-- --- all the automatic lines ----------------------------------------------------------------------------------------------------

local queue, at, token, eye

local function list(wanted)
	local out = {}
	for _, check in ipairs(ns.Checks) do
		if wanted(check) then out[#out + 1] = check end
	end
	return out
end

function Runner.Stop()
	token = nil
	if eye then Runner.Finish("skip") else Runner.Finish() end
	sweep()
	queue, eye = nil, nil
	changed()
end

local function begin(checks, isEye, done)
	Runner.Stop()
	Runner.run = Runner.run + 1
	env = environment()
	queue, at, token = checks, 0, {}
	eye = isEye and { done = done } or nil
	return token
end

-- Runs every automatic line, one after the other; `done()` at the end.
function Runner.Auto(done)
	local checks = list(function(check) return check.mode == "auto" and check.first end)
	for _, check in ipairs(list(function(check) return check.mode == "auto" and not check.first end)) do checks[#checks + 1] = check end
	local mine = begin(checks, false, done)
	local function step()
		if token ~= mine then return end
		at = at + 1
		local check = queue[at]
		if not check then
			token, queue = nil, nil
			sweep()
			done()
			return
		end
		Runner.Start(check)
		C_Timer.After(check.wait, function()
			if token ~= mine then return end
			Runner.Finish()
			step()
		end)
	end
	Runner.total = #queue
	step()
end

-- --- the lines that need the owner --------------------------------------------------------------------------------------------------

-- The line shown now, or nil when nothing waits.
function Runner.Current()
	return eye and queue and queue[at]
end

function Runner.Position()
	return at, queue and #queue or 0
end

local function advance()
	local mine = token
	at = at + 1
	local check = queue[at]
	if not check then
		local done = eye.done
		token, queue, eye = nil, nil, nil
		sweep()
		changed()
		done()
		return
	end
	changed()
	-- A line that needs nothing of the owner runs by itself and goes on.
	if check.mode == "auto" then
		Runner.Start(check)
		C_Timer.After(check.wait, function()
			if token ~= mine or not Runner.Running(check.n) then return end
			Runner.Finish()
			advance()
		end)
	end
end

-- The lines of the second command: the bars first (lines 45 to 52), then the others that need the owner, and at the end the
-- one that asks a /reload. `which`: "bars", a number of a line, or nil for all.
function Runner.Eye(which, done)
	local bars = list(function(check) return check.group == "bars" end)
	local checks = bars
	if type(which) == "number" then
		checks = list(function(check) return check.n == which and check.mode ~= "paste" end)
	elseif which ~= "bars" then
		for _, check in ipairs(list(function(check) return check.mode == "eye" and check.group ~= "bars" and not check.last end)) do
			checks[#checks + 1] = check
		end
		for _, check in ipairs(list(function(check) return check.last end)) do checks[#checks + 1] = check end
	end
	if #checks == 0 then return false end
	begin(checks, true, done)
	advance()
	return true
end

-- The owner is ready: the line shown runs.
function Runner.Go()
	local check = Runner.Current()
	if check and check.mode == "eye" and not Runner.Running(check.n) then Runner.Start(check) end
end

-- "yes": it went as written; "no"; "skip". The next line is shown.
function Runner.Answer(answer)
	local check = Runner.Current()
	if not check then return end
	if Runner.Running(check.n) then
		Runner.Finish(answer)
	elseif answer == "skip" then
		Runner.results[check.n] = { check = check, lines = {}, answer = "skip" }
	else
		return      -- "yes" and "no" speak of a line that ran
	end
	advance()
end
