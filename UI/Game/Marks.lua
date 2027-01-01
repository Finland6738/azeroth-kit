-- The marks along a health, and under it what the smallest one is worth (docs/look.md, "The bars of who is on the screen"): a part that a bar
-- holds, not a component. Lua 5.1. GPL-3.0. From Marks.lua and Bar.lua of the gallery of the kit, where the owner saw them in the game.
-- After MarkScale.lua.
--
--   local marks = Kit.Marks.New(owner)                       a frame on `owner`, which holds nothing yet
--   local room = marks:Draw(places, greatest, key, large)    gives the points the worth takes under `places.under`, 0 when there is none
--   marks:Hide()                                             none; what was made waits for the next Draw
--
-- `places`, in points from the top left of `owner`: x, y, length and height of the health; `size`, "sm" or "md"; `under`, where the worth
-- begins; and across, `left`, where it begins, or `middle`, its middle, with `most`, where it ends at most. Without `under` there is no worth, and
-- it takes no room. The marks begin at `y`: with a smaller `height` than that of the health they are along its top edge.
--
-- A greatest health that can be read: the kit places the marks, at once. One that is hidden (that of every other unit, V3 of
-- docs/client-facts.md): the game does. For each mark a StatusBar that is not seen, from 0 to the hidden greatest health, holds the health
-- of the mark, and the mark hangs on the end of its fill (V2). The same one serves every scale that has a mark there.
--
-- The scale is picked by the game too, because the kit cannot compare a secret. Each scale is a group of marks with its worth, seen
-- from one greatest health to another: a StatusBar from a limit to the limit and one is full only over it, and frames that cut what
-- is outside them hang on its fill. Half a long mark is cut at the end of the bar, so a mark at the greatest health is not seen. The groups
-- go up to 100,000 of health, and with `large` up to 1,000,000: half as many StatusBars again.
--
-- Nobody can say whether a hidden health is the same as before. `key` does: another one means that it may be another one. Then the marks go
-- away until the new ones are there, so those of another health are never seen.
--
-- The StatusBars are made once and used again, and the bars that have something to make or to fill are done one after another for about 2 ms of
-- a frame, never all at once. `Marks.Worked` tells who wants to measure it, as fn(owner, what, ms, ...):
--   "made", bar, count            StatusBars made for `bar`, the owner of the marks
--   "hung", bar, ok, message      everything placed; whether the client took the frames that hang on a fill
--   "filled", bar, count, frame   StatusBars given a hidden health; `frame` hangs on one of them
--   "frame", done, left           the bars done in one frame, and those that still wait
local _, ns = ...
local Kit = ns.Kit
local Class, Client, D, Scale, Theme = Kit.Class, Kit.Client, Kit.ThemeData, Kit.MarkScale, Kit.Theme

local Marks = Class.New("Marks")
Kit.Marks = Marks
Marks.Worked = Kit.Signal.New()

local USUAL, LARGE = 100000, 1000000   -- the greatest health the groups go up to
local BUDGET = 2                       -- ms of one frame for making and filling; then the rest waits. One bar is always done.
local LEFT, RIGHT = 100, 80            -- how far left of the owner, and at least right, the frames that cut reach: the worth is in them
local queue, waiting = {}, false       -- the marks to do, the first first

function Marks.New(owner)
	local frame = CreateFrame("Frame", nil, owner)
	frame:SetAllPoints()
	frame:Hide()
	return Class.Object(Marks, { owner = owner, frame = frame, gates = {}, rulers = {}, parts = {}, count = 0 })
end

-- --- what both ways draw ----------------------------------------------------------------------------------------------------

-- One mark for each `step` of a health of `greatest`, on `parent`. `list` keeps them for the next time. `put(mark, amount, width)` places it.
local function draw(parent, list, places, step, long, greatest, put)
	local rule = D.healthMarks
	local n = 0
	for amount = step, math.ceil(greatest) - 1, step do
		n = n + 1
		local mark = list[n]
		if not mark then
			mark = parent:CreateTexture(nil, "ARTWORK", nil, -1)
			list[n] = mark
			Theme.Fill(mark, rule.colour)
		end
		local isLong = amount % long == 0
		local width = rule.width[isLong and places.size ~= "sm" and "long" or "short"]
		mark:SetSize(width, places.height * (isLong and 1 or rule.shortHeight))
		put(mark, amount, width)
		mark:Show()
	end
	for i = n + 1, #list do list[i]:Hide() end
end

-- What a mark is worth, `step`: the ruler and the number. `regions` keeps the three it is made of, on `parent`.
local function worth(self, parent, regions, places, step)
	if not places.under then
		for _, region in pairs(regions) do region:Hide() end
		return
	end
	local side = Theme.Size("healthBar", places.size).ruler
	local name, token = unpack(D.healthSigns.worth)
	if not regions.text then
		regions.under = parent:CreateTexture(nil, "ARTWORK", nil, 6)
		regions.sign = parent:CreateTexture(nil, "ARTWORK", nil, 7)
		regions.text = parent:CreateFontString(nil, "OVERLAY")
	end
	local number, words = regions.text, Scale.Worth(step)
	Theme.Font(number, "worth-number", places.size)
	Theme.Text(number, token)
	number:SetShadowColor(Theme.Colour("vital-back"))
	number:SetShadowOffset(1, -1)
	number:SetText(words)
	-- in a frame that hangs on a hidden fill the game may hide the width too: then it is judged by the digits
	local whole = side + 1 + Client.Plain(number:GetStringWidth(), #words * 7)
	local left = places.left or places.middle - whole / 2
	if places.most then left = math.min(left, places.most - whole) end
	local middle = places.under + 1 + side / 2
	for region, how in pairs({ [regions.under] = { "vital-back", "under" }, [regions.sign] = { token, false } }) do
		Theme.Icon(region, name, side, how[2])
		Theme.Tint(region, how[1])
		region:ClearAllPoints()
		region:SetPoint("CENTER", self.owner, "TOPLEFT", left + side / 2, -middle)
	end
	number:ClearAllPoints()
	number:SetPoint("LEFT", self.owner, "TOPLEFT", left + side + 1, -middle)
	for _, region in pairs(regions) do region:Show() end
end

-- --- a health that can be read ----------------------------------------------------------------------------------------------

local function drawKnown(self, places, greatest, step, long)
	local known = self.known
	if not known then
		known = { frame = CreateFrame("Frame", nil, self.frame), marks = {}, worth = {} }
		known.frame:SetAllPoints()
		self.known = known
	end
	draw(known.frame, known.marks, places, step, long, greatest, function(mark, amount, width)
		mark:SetPoint("TOPLEFT", self.owner, "TOPLEFT", places.x + places.length * amount / greatest - width / 2, -places.y)
	end)
	worth(self, known.frame, known.worth, places, step)
end

-- --- a hidden one -----------------------------------------------------------------------------------------------------------

-- A StatusBar nobody sees, with the end of its fill to hang things on. `key`: whose health it holds. Its fill is transparent too: in the
-- game these were seen as white boxes with the alpha of the frame alone.
local function unseen(self)
	local bar = CreateFrame("StatusBar", nil, self.frame)
	bar:SetStatusBarTexture(Client.WHITE)
	bar:SetAlpha(0)
	local fill = bar:GetStatusBarTexture()
	Client.Colour(fill, 1, 1, 1, 0)
	return { bar = bar, fill = fill }
end

local function cutting(parent)
	local frame = CreateFrame("Frame", nil, parent)
	frame:SetClipsChildren(true)
	return frame
end

local function part(self)
	local above = cutting(self.frame)
	local below = cutting(above)
	local ends = cutting(below)
	local hold, holder = CreateFrame("Frame", nil, ends), CreateFrame("Frame", nil, below)
	hold:SetAllPoints()
	holder:SetAllPoints()
	above:Hide()
	self.level = nil   -- the levels are set again
	return { above = above, below = below, ends = ends, hold = hold, holder = holder, marks = {}, worth = {} }
end

-- Makes what the groups of `job` still miss. Gives how many StatusBars that was.
local function build(self, job)
	local made = 0
	local function need(list, key)
		if list[key] then return end
		list[key] = unseen(self)
		made = made + 1
	end
	for i in ipairs(job.limits) do need(self.gates, i) end
	for i, one in ipairs(job.groups) do
		self.parts[i] = self.parts[i] or part(self)
		for amount = one.step, one.upTo - 1, one.step do need(self.rulers, amount) end
	end
	return made
end

-- Where everything lies. Gives false and the message when the client would not hang a frame on a fill.
local function lay(self, job)
	local owner, places = self.owner, job.places
	local m, rule = Theme.Size("healthBar", places.size), D.healthMarks
	local half = rule.width[places.size == "sm" and "short" or "long"] / 2
	-- the health and, under it, the worth
	local width = LEFT + math.max(places.x + places.length, RIGHT)
	local height = math.max(places.y + places.height, places.under and places.under + 2 * m.ruler + 3 or 0)

	local gateOf = {}
	for i, limit in ipairs(job.limits) do
		local gate = self.gates[i]
		gateOf[limit] = gate
		gate.bar:ClearAllPoints()
		gate.bar:SetPoint("TOPLEFT", owner, "TOPLEFT", -LEFT, 0)
		gate.bar:SetSize(width, height)
		if gate.limit ~= limit then
			gate.limit, gate.key = limit, nil   -- it takes its value again, in its new limits
			gate.bar:SetMinMaxValues(limit, limit + 1)
		end
	end
	for _, ruler in pairs(self.rulers) do
		ruler.bar:ClearAllPoints()
		ruler.bar:SetPoint("TOPLEFT", owner, "TOPLEFT", places.x, -places.y)
		ruler.bar:SetSize(places.length, places.height)
	end
	local ok, why = true, nil
	for i, one in ipairs(job.groups) do
		local its = self.parts[i]
		its.ends:ClearAllPoints()
		its.ends:SetPoint("TOPLEFT", owner, "TOPLEFT", places.x, -places.y)
		its.ends:SetSize(places.length - half, places.height)
		draw(its.hold, its.marks, places, one.step, one.long, one.upTo, function(mark, amount)
			mark:SetPoint("TOP", self.rulers[amount].fill, "TOPRIGHT")
		end)
		worth(self, its.holder, its.worth, places, one.step)
		local done, message = pcall(function()
			its.above:ClearAllPoints()
			its.above:SetAllPoints(gateOf[one.over].fill)
			its.below:ClearAllPoints()
			its.below:SetPoint("TOPLEFT", gateOf[one.upTo].fill, "TOPRIGHT")
			its.below:SetPoint("BOTTOMRIGHT", gateOf[one.upTo].bar, "BOTTOMRIGHT")
		end)
		if not done then ok, why = false, message end
	end
	return ok, why
end

-- Gives each StatusBar of the groups that does not have it yet the hidden health of `job`. Gives how many that was.
local function fill(self, job)
	local n = 0
	for i in ipairs(job.limits) do
		local gate = self.gates[i]
		if gate.key ~= job.key then
			gate.key, n = job.key, n + 1
			gate.bar:SetValue(job.greatest)
		end
	end
	for _, one in ipairs(job.groups) do
		for amount = one.step, one.upTo - 1, one.step do
			local ruler = self.rulers[amount]
			if ruler.key ~= job.key then
				ruler.key, n = job.key, n + 1
				ruler.bar:SetMinMaxValues(0, job.greatest)
				ruler.bar:SetValue(amount)
			end
		end
	end
	return n
end

local function show(self, count)
	for i, one in ipairs(self.parts) do one.above:SetShown(i <= count) end
end

-- Over the health, which is one level over the owner. The game changes the level of a nameplate, so they are looked at in each Draw.
local function levels(self)
	local level = self.owner:GetFrameLevel() + 2
	if self.level == level and self.frame:GetFrameLevel() == level then return end
	self.level = level
	self.frame:SetFrameLevel(level)
	if self.known then self.known.frame:SetFrameLevel(level) end
	for _, one in ipairs(self.parts) do
		for _, frame in ipairs({ one.above, one.below, one.ends, one.hold, one.holder }) do frame:SetFrameLevel(level) end
	end
end

-- The milliseconds since `began`; 0 without a clock, or when somebody started that of the client again.
local function since(began) return began and math.max((Client.Clock() or began) - began, 0) or 0 end

local function work(self)
	local job = self.job
	self.job = nil
	local began = Client.Clock()
	local made = build(self, job)
	if made > 0 then
		Marks.Worked:Fire("made", since(began), self.owner, made)
	end
	if self.place ~= job.place then
		began = Client.Clock()
		local ok, why = lay(self, job)
		self.place, self.count = job.place, #job.groups
		Marks.Worked:Fire("hung", since(began), self.owner, ok, why)
	end
	began = Client.Clock()
	local filled = fill(self, job)
	if filled > 0 then Marks.Worked:Fire("filled", since(began), self.owner, filled, self.parts[1].below) end
	self.key = job.key
	levels(self)
	show(self, self.count)
end

local function frame()
	waiting = false
	local began, done = Client.Clock(), 0
	-- without a clock, or with one started again meanwhile, one bar a frame
	local function left()
		local now = began and Client.Clock()
		return now and now >= began and now - began < BUDGET
	end
	while queue[1] and (done == 0 or left()) do
		local marks = table.remove(queue, 1)
		marks.queued = false
		if marks.job then
			done = done + 1
			Client.Call(work, marks)
		end
	end
	Marks.Worked:Fire("frame", since(began), done, #queue)
	if queue[1] then
		waiting = true
		Client.NextFrame(frame)
	end
end

local function later(self, job)
	self.job = job
	if not self.queued then
		self.queued = true
		queue[#queue + 1] = self
	end
	if not waiting then
		waiting = true
		Client.NextFrame(frame)
	end
end

-- --- for a bar --------------------------------------------------------------------------------------------------------------

function Marks:Hide()
	self.job = nil
	self.frame:Hide()
end

function Marks:Draw(places, greatest, key, large)
	local size, length = places.size, places.length
	local hidden = Client.IsSecret(greatest)
	local step, long
	if not hidden then
		if greatest then step, long = Scale.Step(greatest, size, length) end
		if not step then
			self:Hide()
			return 0
		end
	end
	-- where things lie changes with these: not at every draw
	local place = table.concat({ size, places.x, places.y, length, places.height, places.under or "-", places.left or "-", places.middle or "-",
		places.most or "-", Theme.Now("textSize"), Theme.Now("font") }, " ")
	local room = places.under and Theme.Size("healthBar", size).ruler + 3 or 0
	if not hidden then
		self.job = nil
		show(self, 0)
		if self.drawn ~= place .. " " .. greatest then
			drawKnown(self, places, greatest, step, long)
			self.drawn = place .. " " .. greatest
		end
		self.known.frame:Show()
	else
		if self.known then self.known.frame:Hide() end
		place = place .. (large and " large" or "")
		if self.key == key and self.place == place then
			self.job = nil
			show(self, self.count)
		else
			local groups, limits = Scale.Groups(size, large and LARGE or USUAL, length)
			-- never the marks of another health, while these wait; those of the same one stay until they are in their new place
			if self.key ~= key then show(self, 0) end
			later(self, { places = places, groups = groups, limits = limits, greatest = greatest, key = key, place = place })
		end
	end
	levels(self)
	self.frame:Show()
	return room
end
