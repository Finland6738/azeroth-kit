-- The marks of a bar whose greatest health is hidden: of every other unit, player or creature (docs/client-facts.md, V3). The kit
-- cannot place them, so the game does: for each mark a StatusBar that is not seen, from 0 to the hidden greatest health, holds the
-- health of the mark, and the mark hangs on the end of its fill (V2). The same one serves every scale that has a mark there.
--
-- The scale is picked by the game too, because the kit cannot compare a secret. Each scale is a group of marks with its worth, seen
-- from one greatest health to another: a StatusBar from a limit to the limit and one is full only over it, and frames that cut what
-- is outside them hang on its fill. Half a long mark is cut at the end of the bar, so a mark at the greatest health is not seen.
-- That a frame cuts as a fill says was not tried in the game: the report and the page of the bars ask it.
--
-- The StatusBars are made once for each bar and used again, filled only when the greatest health may have changed, and the bars
-- that have something to make or to fill are done one after another for about 2 ms of a frame, never all at once.
local _, ns = ...
local Theme, Client, Kit = ns.Kit.Theme, ns.Kit.Client, ns.Kit
local Bar = ns.Bar

local Marks = {}
ns.Marks = Marks

local LIMIT, LARGE = 100000, 1000000   -- the greatest health the groups go up to; `case.large` may have more
local BUDGET = 2                       -- ms of one frame for making and filling; then the rest waits. One bar is always done.
local LEFT = 100                       -- how far left of the widget the frames reach: the worth may stand out there
local changes = {}                     -- unit -> how many times its greatest health may have changed
local queue, waiting = {}, false       -- the bars to do, the first first

-- The greatest health of `unit` may be another one: its bars are filled again at their next draw.
function Marks.Changed(unit)
	if unit then changes[unit] = (changes[unit] or 0) + 1 end
end

-- A word that is another one when the greatest health of `unit` may be.
function Marks.Key(unit) return unit .. " " .. (changes[unit] or 0) end

-- The groups of the size `size` up to a greatest health of `ceiling`: { over, upTo, step, long }, seen when the greatest health is
-- over `over` and not over `upTo`. They come from Bar.Step, so that a hidden health has the marks a readable one has.
function Marks.Groups(size, ceiling)
	local rule = Kit.ThemeData.healthMarks
	local limits = { rule.little.upTo, rule.shortUpTo[size] }
	local upTo = rule.upTo
	while upTo <= ceiling do
		limits[#limits + 1] = upTo
		upTo = upTo * rule.times
	end
	table.sort(limits)
	local groups, over = {}, 0
	for _, limit in ipairs(limits) do
		local step, long = Bar.Step(limit, size)
		if step < limit then groups[#groups + 1] = { over = math.max(over, step), upTo = limit, step = step, long = long } end
		over = limit
	end
	return groups
end

local function unseen(widget)
	local bar = CreateFrame("StatusBar", nil, widget)
	bar:SetStatusBarTexture(Client.WHITE)
	bar:SetAlpha(0)
	return bar
end

local function cutting(parent)
	local frame = CreateFrame("Frame", nil, parent)
	frame:SetClipsChildren(true)
	return frame
end

local function group(widget)
	local above = cutting(widget.ticks)
	local below = cutting(above)
	local ends = cutting(below)
	local hold, holder = CreateFrame("Frame", nil, ends), CreateFrame("Frame", nil, below)
	hold:SetAllPoints()
	holder:SetAllPoints()
	return { above = above, below = below, ends = ends, hold = hold, holder = holder, marks = {}, worth = {} }
end

-- Makes what the groups of `job` still miss. Gives how many StatusBars that was.
local function build(widget, state, job)
	local made = 0
	local function bar(list, key)
		if not list[key] then
			list[key] = unseen(widget)
			made = made + 1
		end
	end
	for i, one in ipairs(job.groups) do
		state.parts[i] = state.parts[i] or group(widget)
		bar(state.gates, one.over)
		bar(state.gates, one.upTo)
		for amount = one.step, one.upTo - 1, one.step do bar(state.rulers, amount) end
	end
	return made
end

-- Where everything lies. Gives false and the message when the client would not hang a frame on a fill.
local function lay(widget, state, job)
	local box, rule, size = widget.box, Kit.ThemeData.healthMarks, job.size
	local m = Theme.Size("healthBar", size)
	local width, height = LEFT + box.x + box.length, job.bottom + m.ruler   -- the widget and, under and beside it, the worth
	local wide = { short = rule.width.short, long = rule.width[size == "sm" and "short" or "long"] }

	for limit, gate in pairs(state.gates) do
		gate:ClearAllPoints()
		gate:SetPoint("TOPLEFT", widget, "TOPLEFT", -LEFT, 0)
		gate:SetSize(width, height)
		gate:SetMinMaxValues(limit, limit + 1)
	end
	for _, ruler in pairs(state.rulers) do
		ruler:ClearAllPoints()
		ruler:SetPoint("TOPLEFT", widget, "TOPLEFT", box.x, -box.y)
		ruler:SetSize(box.length, box.height)
	end
	local ok, why = true, nil
	for i, one in ipairs(job.groups) do
		local part = state.parts[i]
		part.ends:ClearAllPoints()
		part.ends:SetPoint("TOPLEFT", widget, "TOPLEFT", box.x, -box.y)
		part.ends:SetSize(box.length - wide.long / 2, box.height)
		local n = 0
		for amount = one.step, one.upTo - 1, one.step do
			n = n + 1
			local mark = part.marks[n]
			if not mark then
				mark = part.hold:CreateTexture(nil, "ARTWORK", nil, -1)
				part.marks[n] = mark
			end
			local long = amount % one.long == 0
			Theme.Fill(mark, rule.colour)
			mark:ClearAllPoints()
			mark:SetSize(long and wide.long or wide.short, box.height * (long and 1 or rule.shortHeight))
			mark:SetPoint("TOP", state.rulers[amount]:GetStatusBarTexture(), "TOPRIGHT")
			mark:Show()
		end
		for k = n + 1, #part.marks do part.marks[k]:Hide() end
		Bar.WriteWorth(widget, part.holder, part.worth, m, size, one.step)
		local done, message = pcall(function()
			part.above:ClearAllPoints()
			part.above:SetAllPoints(state.gates[one.over]:GetStatusBarTexture())
			part.below:ClearAllPoints()
			part.below:SetPoint("TOPLEFT", state.gates[one.upTo]:GetStatusBarTexture(), "TOPRIGHT")
			part.below:SetPoint("BOTTOMRIGHT", state.gates[one.upTo], "BOTTOMRIGHT")
		end)
		if not done then ok, why = false, message end
	end
	return ok, why
end

local function levels(widget, state)
	local level = widget:GetFrameLevel()
	for _, part in ipairs(state.parts) do
		for _, frame in ipairs({ part.above, part.below, part.ends, part.hold, part.holder }) do frame:SetFrameLevel(level + 2) end
	end
	for _, ruler in pairs(state.rulers) do ruler:SetFrameLevel(level + 1) end
end

local function show(widget, state, count)
	levels(widget, state)
	for i, part in ipairs(state.parts) do part.above:SetShown(i <= count) end
end

-- Gives every StatusBar that does not have it yet the hidden health of `job`. Gives how many that was.
local function fill(state, job)
	local n = 0
	local function give(bar, low, value)
		if bar.key == job.key then return end
		bar.key = job.key
		if low then
			bar:SetMinMaxValues(low, job.greatest)
			bar:SetValue(value)
		else
			bar:SetValue(job.greatest)
		end
		n = n + 1
	end
	for _, gate in pairs(state.gates) do give(gate) end
	for amount, ruler in pairs(state.rulers) do give(ruler, 0, amount) end
	return n
end

local function work(widget)
	local state = widget.secret
	local job = state.job
	if not job then return end
	state.job = nil
	local began = ns.Trace.Clock()
	local made = build(widget, state, job)
	if made > 0 then
		ns.Trace.Made(began, widget, made)
		state.place = nil
	end
	if state.place ~= job.place then
		state.place = job.place
		ns.Trace.Hung(lay(widget, state, job))
	end
	began = ns.Trace.Clock()
	if fill(state, job) > 0 then
		ns.Trace.Filled(began)
		ns.Trace.Read(state.parts[1].below)
	end
	state.key = job.key
	show(widget, state, #job.groups)
end

local function frame()
	waiting = false
	local began, done = ns.Trace.Clock(), 0
	-- a time below zero: somebody started the clock of the client again
	local function left()
		local spent = ns.Trace.Clock() - began
		return spent >= 0 and spent < BUDGET
	end
	while queue[1] and (done == 0 or left()) do
		local widget = table.remove(queue, 1)
		widget.secret.queued = false
		if widget.secret.job then
			done = done + 1
			Client.Call(work, widget)
		end
	end
	ns.Trace.Frame(began, done, #queue)
	if queue[1] then
		waiting = true
		Client.NextFrame(frame)
	end
end

function Marks.Hide(widget)
	local state = widget.secret
	if not state then return end
	state.job = nil
	show(widget, state, 0)
end

-- Draws over `widget` the marks of the hidden `greatest` health, after Bar.Draw gave it its box and its height. `key`: another word
-- when the greatest health may be another one (Marks.Key). What has to be made or filled comes a frame or more later.
function Marks.Draw(widget, case, size, greatest, key)
	local state = widget.secret or { rulers = {}, gates = {}, parts = {} }
	widget.secret = state
	local box, bottom = widget.box, widget:GetHeight()
	-- where things lie changes with the size, the box and the look: not at every draw
	local r, g, b = Theme.Colour(Kit.ThemeData.healthMarks.colour)
	local place = table.concat({ size, box.x, box.y, box.length, box.height, box.under, box.line or 0, bottom, r, g, b,
		Theme.Now("textSize"), case.large and "large" or "" }, " ")
	local groups = Marks.Groups(size, case.large and LARGE or LIMIT)
	if state.key == key and state.place == place then
		state.job = nil
		return show(widget, state, #groups)
	end
	-- never the marks of another health, while these wait
	show(widget, state, 0)
	state.job = { size = size, groups = groups, greatest = greatest, key = key, place = place, bottom = bottom }
	if not state.queued then
		state.queued = true
		queue[#queue + 1] = widget
	end
	if not waiting then
		waiting = true
		Client.NextFrame(frame)
	end
end
