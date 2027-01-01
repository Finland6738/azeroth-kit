-- The ground of a chart with axes: its title, the room of the drawing, the lines behind it, the words of the two axes and their names, the lines
-- of the goals, and from a value to a point. Lua 5.1. GPL-3.0. From LineChart.lua, where it was until the other charts needed it. It is a part a
-- chart holds, not a component: who draws lines, columns or points does it over this. Its size, its title and its texts are those of every chart,
-- ChartHead.lua, whose calls are its own too. After ChartScale.lua and ChartHead.lua.
--
--   local ground = Kit.ChartGround.New(owner)      once, in `build`. What a chart draws goes on `ground.plot`
--   Kit.ChartGround.Options(more)                  the options every chart with axes has, with those of this one
--   local width, height = ground:Room()            how large the chart is: its options, its anchors, or the usual size. ground:Resized() says
--                                                  whether its anchors give it another one since
--   local g = ground:Lay(spec)                     lays all of it, and gives { wide, tall, x(value), y(value) }: a point of the plot from its lower
--                                                  left corner. It is ground.geometry too
--   ground:Names(ends)                             the words at the right of the plot, { y, text, token } for each, apart from each other; those of
--                                                  the goals are put among them. Always after Lay, with an empty list when the chart has none.
--                                                  ground.ends[i] is then the text of ends[i]
--   ground:Titles(width)                           how high the title and its second line are, in a chart this wide: what is under them begins there
--   ground:Say(words)                              after Lay: these words over the middle of the plot, when there is nothing in it to draw
--   ground:Empty(words)                            instead of Lay when there is nothing to draw: the title and these words
--   ground:Clear()                                 all of it away
--
-- `spec`: width and height (of Room); left and bottom, an axis for each; names, the { text, token } that Names will write; goals
-- (ChartScale.Goals); room = { top, bottom, left, right }, what the chart keeps for itself around the drawing (a legend): `top` under the title,
-- `bottom` under the axes. ground.above is then how far the plot is from the top. With `fit(wide, tall)` the chart takes less than the room of
-- the drawing: it gives how wide and how high the plot is, never more, and the plot is in the middle of the room with its words and names beside
-- it; the title stays. The make of the axes is called after it, and that of the left one also before, to measure its words. An axis is
--   make(length, apart)   gives its scale on that length (ChartScale.lua), `apart` the least that is good between two words
--   grid                  a line of the grid at each word: only for the scale of the values
--   goals                 the goals are on it: across the plot from here
--   words                 false when nothing is written along it
--   apart                 at the bottom: the least from the middle of a word to that of the next, when it is not LABELS
--   name                  its name
--   short                 its words may be cut, at a third of the chart: names. A number is never cut, it would say another one
-- The values are at the left for lines and columns, at the bottom for bars that lie, and points have values on both: it is the same to this file.
--
-- The words at the bottom are written from the last one back, each where it is LABELS from the one before, so the last is always there and
-- none lies on another; one that is wider than that is cut. The names of the axes and the title are cut where the plot ends.
local _, ns = ...
local Kit = ns.Kit
local D, Class, Theme, Head = Kit.ThemeData, Kit.Class, Kit.Theme, Kit.ChartHead
local shown = Kit.ChartData.Shown
local take, rest, widthOf = Head.Take, Head.Rest, Head.Width

local Ground = Class.New("ChartGround", Head)
Kit.ChartGround = Ground

local XS, SM = D.space.xs, D.space.sm
local NAMES = Head.NAMES                 -- the widest name at the right
local LABELS = 64                        -- the least distance between two words under the plot
local AIR = 2                            -- between two words at the left, beside their height
local ON, OFF, WEIGHT = 6, 4, 2          -- the dashes of a goal; its weight is in real pixels

local OPTIONS = {
	xText = { kind = "text" },
	yText = { kind = "text" },
	min = { kind = "number" },
	max = { kind = "number" },
	atLeast = { kind = "number" },
	atMost = { kind = "number" },
	step = { kind = "number", least = 0 },
	scale = { kind = "choice", values = { "log", "names", "time" } },
	lines = { kind = "list" },
}

function Ground.Options(more)
	local out = Head.Options(OPTIONS)
	for name, spec in pairs(more or {}) do out[name] = spec end
	return out
end

function Ground.New(owner)
	return Class.Object(Ground, Head.Build(owner, { grid = {}, dashes = {}, leftWords = {}, bottomWords = {}, leftName = {}, bottomName = {},
		names = {}, ends = {}, goals = {}, upright = 0 }))
end

-- --- words, grid ------------------------------------------------------------------------------------------------------------

-- The words at the left of the plot, not placed yet. Gives how wide the widest is.
local function measure(self, axis, scale, width)
	local widest = 0
	for i, tick in ipairs(scale.ticks) do
		local label = self:Text(self.leftWords, i, "number-small", "text-3", tick.text, "RIGHT")
		local wide = widthOf(label, tick.text, 40)
		if axis.short and wide > width / 3 then
			wide = math.max(math.floor(width / 3), 1)
			label:SetWidth(wide)
		end
		widest = math.max(widest, wide)
	end
	return widest
end

local function writeBottom(self, axis, scale, place, wide)
	local used, lastAt, apart = 0, nil, axis.apart or LABELS
	for i = axis.words and #scale.ticks or 0, 1, -1 do
		local tick = scale.ticks[i]
		local at = place(tick.x)
		if shown(tick.text) and (not lastAt or lastAt - at >= apart) then
			used, lastAt = used + 1, at
			local label = self:Text(self.bottomWords, used, "number-small", "text-3", tick.text, "CENTER")
			local half = math.min(widthOf(label, tick.text, apart), apart - XS) / 2
			label:SetWidth(math.max(2 * half, 1))
			label:SetPoint("TOP", self.plot, "BOTTOMLEFT", math.max(math.min(at, wide - half), half), -XS)
		end
	end
	rest(self.bottomWords, used + 1)
end

-- A line across the whole plot at `at` of the axis: level for one at the left, upright for one at the bottom.
local function across(texture, plot, at, upright)
	texture:ClearAllPoints()
	texture:SetPoint("BOTTOMLEFT", plot, "BOTTOMLEFT", upright and at or 0, upright and 0 or at)
	texture:SetPoint(upright and "TOPLEFT" or "BOTTOMRIGHT", plot, upright and "TOPLEFT" or "BOTTOMRIGHT", upright and at or 0, upright and 0 or at)
end

local function drawGrid(self, used, axis, scale, place, upright)
	if not axis.grid then return used end
	local plot = self.plot
	for _, tick in ipairs(scale.ticks) do
		used = used + 1
		local line = take(self.grid, used, function() return plot:CreateTexture(nil, "BACKGROUND") end)
		Theme.Fill(line, "border")
		Theme.Line(line, D.line.edge, upright)
		across(line, plot, place(tick.x), upright)
	end
	return used
end

-- The name of an axis, cut at `most`, not placed yet. Nothing when it has none.
local function nameOf(self, pool, words, most)
	if not shown(words) then return rest(pool, 1) end
	local label = self:Text(pool, 1, "body-small", "text-2", words, "CENTER")
	label:SetWidth(math.max(math.min(widthOf(label, words, most), most), 1))
	return label
end

-- --- the goals --------------------------------------------------------------------------------------------------------------

-- A dashed line for each goal, over the data.
local function drawGoals(self, g, place, upright)
	local plot, used, titled = self.plot, 0, 0
	local length = upright and g.tall or g.wide
	for _, goal in ipairs(self.goals) do
		local at = place(goal.value)
		for from = 0, length - 1, ON + OFF do
			used = used + 1
			local dash = take(self.dashes, used, function() return plot:CreateTexture(nil, "OVERLAY", nil, -1) end)
			Theme.Fill(dash, "text-2")
			Theme.Line(dash, WEIGHT, upright)
			dash:ClearAllPoints()
			local long = math.min(ON, length - from)
			if upright then dash:SetHeight(long) else dash:SetWidth(long) end
			dash:SetPoint(upright and "BOTTOM" or "LEFT", plot, "BOTTOMLEFT", upright and at or from, upright and from or at)
		end
		goal.at = at
		if upright then   -- its name is over its end, there is nothing at the right of it
			titled = titled + 1
			local label = self:Text(self.names, titled, "label-small", "text-2", goal.name, "CENTER")
			local half = math.min(widthOf(label, goal.name, NAMES), NAMES) / 2
			label:SetWidth(math.max(2 * half, 1))
			label:SetPoint("BOTTOM", plot, "TOPLEFT", math.max(math.min(at, g.wide - half), half), XS)
		end
	end
	rest(self.dashes, used + 1)
	self.upright = titled
end

-- --- all of it --------------------------------------------------------------------------------------------------------------

function Ground:Lay(spec)
	local owner, plot = self.owner, self.plot
	local width, height = spec.width, spec.height
	local left, bottom, goals = spec.left, spec.bottom, spec.goals or {}
	local small = self:High("number-small")
	local named = self:High("body-small") + XS
	local room = spec.room or {}
	local atLeft, atRight, atTop = room.left or 0, room.right or 0, room.top or 0
	self.empty:Hide()
	self.goals = goals

	-- up and down first: how many words the left has depends on it, and how wide the plot is on them
	local titles = self:Titles(width)
	local above, under = titles + atTop + math.ceil(small / 2), 0
	if bottom.words then under = small + XS end
	local belowWords = under + XS
	if shown(bottom.name) then under = under + named end
	under = under + (room.bottom or 0)
	if bottom.goals and goals[1] then above = math.max(above, titles + atTop + self:High("label-small") + XS) end
	local tall = math.max(height - above - under, 1)
	local leftScale = left.make(tall, small + AIR)

	local beside = shown(left.name) and named or 0
	local widest = left.words == false and 0 or measure(self, left, leftScale, width)
	rest(self.leftWords, left.words == false and 1 or #leftScale.ticks + 1)
	local start = atLeft + beside + widest + SM
	local right = XS
	local function name(words, token)
		local label = self:Text(self.names, 1, "label-small", token, words)
		right = math.max(right, math.min(widthOf(label, words, NAMES), NAMES) + XS)
	end
	for _, one in ipairs(spec.names or {}) do
		if shown(one.text) then name(one.text, one.token) end
	end
	for _, goal in ipairs(left.goals and goals or {}) do name(goal.name, "text-2") end
	right = right + atRight
	local wide = math.max(width - start - right, 1)
	local titleAt, wideRoom, tallRoom = start, wide, tall
	if spec.fit then
		wide, tall = spec.fit(wide, tall)
		leftScale = left.make(tall, small + AIR)
		if left.words ~= false then
			measure(self, left, leftScale, width)
			rest(self.leftWords, #leftScale.ticks + 1)
		end
		local aside = math.floor((wideRoom - wide) / 2)
		start, atLeft, above = start + aside, atLeft + aside, above + math.floor((tallRoom - tall) / 2)
	end
	local bottomScale = bottom.make(wide, bottom.apart or LABELS)

	local g = { wide = wide, tall = tall, x = bottomScale.Over(wide), y = leftScale.Over(tall) }
	self.geometry, self.left, self.bottom, self.above = g, leftScale, bottomScale, above
	plot:ClearAllPoints()
	plot:SetPoint("TOPLEFT", owner, "TOPLEFT", start, -above)
	plot:SetSize(wide, tall)
	plot:Show()

	self:Head(width, titleAt)
	rest(self.grid, drawGrid(self, drawGrid(self, 0, left, leftScale, g.y, false), bottom, bottomScale, g.x, true) + 1)
	if left.words ~= false then
		for i, tick in ipairs(leftScale.ticks) do self.leftWords[i]:SetPoint("RIGHT", plot, "BOTTOMLEFT", -XS, g.y(tick.x)) end
	end
	writeBottom(self, bottom, bottomScale, g.x, wide)
	local foot = nameOf(self, self.bottomName, bottom.name, wideRoom)
	if foot then foot:SetPoint("TOP", plot, "BOTTOM", 0, -belowWords) end
	local side = nameOf(self, self.leftName, left.name, tallRoom)
	if side then
		side:SetRotation(math.pi / 2)   -- it goes up; its place is that of its middle, whichever way it is turned
		side:SetPoint("CENTER", owner, "TOPLEFT", atLeft + self:High("body-small") / 2, -above - tall / 2)
	end
	drawGoals(self, g, bottom.goals and g.x or g.y, bottom.goals and true or false)
	return g
end

function Ground:Names(ends)
	local first = self.upright   -- after those that are over the plot
	local g, high = self.geometry, self:High("label-small")
	local all = {}
	for i, one in ipairs(ends) do all[i] = { y = one.y, text = one.text, token = one.token, n = i, ofEnds = i } end
	for i = #self.ends, 1, -1 do self.ends[i] = nil end
	for _, goal in ipairs(first == 0 and self.goals or {}) do
		all[#all + 1] = { y = goal.at, text = goal.name, token = "text-2", n = #all + 1 }
	end
	table.sort(all, function(a, b) if a.y == b.y then return a.n < b.n end return a.y > b.y end)
	local under = g.tall + high / 2
	for i, one in ipairs(all) do
		one.y = math.min(one.y, under - (i == 1 and 0 or high))
		under = one.y
	end
	local lift = 0
	for i = #all, 1, -1 do
		if all[i].y < lift then all[i].y = lift end
		lift = all[i].y + high
	end
	for i, one in ipairs(all) do
		local label = self:Text(self.names, first + i, "label-small", one.token, one.text)
		label:SetWidth(math.max(math.min(widthOf(label, one.text, NAMES), NAMES), 1))
		label:SetPoint("LEFT", self.plot, "BOTTOMLEFT", g.wide + XS, one.y)
		if one.ofEnds then self.ends[one.ofEnds] = label end
	end
	rest(self.names, first + #all + 1)
end

local function bare(self)
	for _, pool in ipairs({ self.grid, self.dashes, self.leftWords, self.bottomWords, self.names, self.leftName, self.bottomName }) do rest(pool, 1) end
	self.goals, self.geometry, self.upright, self.ends = {}, nil, 0, {}
	self.plot:Hide()
end

function Ground:Say(words) self:Write(words, self.geometry.wide, self.plot) end

function Ground:Empty(words, width)
	bare(self)
	self:Head(width, 0)
	self:Write(words, width, self.owner)
end

function Ground:Clear()
	bare(self)
	self:Leave()
end
