-- The ground of a chart with axes: its title, the room of the drawing, the lines behind it, the words of the two axes and their names, the lines
-- of the goals, and from a value to a point. Lua 5.1. GPL-3.0. From LineChart.lua, where it was until the other charts needed it. It is a part a
-- chart holds, not a component: who draws lines, columns or points does it over this. After ChartScale.lua.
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
-- `bottom` under the axes. ground.above is then how far the plot is from the top. An axis is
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
local D, Class, Client, Registry, Theme = Kit.ThemeData, Kit.Class, Kit.Client, Kit.Registry, Kit.Theme
local shown = Kit.ChartData.Shown

local Ground = Class.New("ChartGround")
Kit.ChartGround = Ground

local DEFAULT, TALL = 360, 200           -- without a size of its own
local XS, SM = D.space.xs, D.space.sm
local NAMES = 80                         -- the widest name at the right
local LABELS = 64                        -- the least distance between two words under the plot
local AIR = 2                            -- between two words at the left, beside their height
local ON, OFF, WEIGHT = 6, 4, 2          -- the dashes of a goal; its weight is in real pixels
Ground.NAMES = NAMES

local OPTIONS = {
	width = { kind = "number", least = 0 },
	height = { kind = "number", least = 0 },
	text = { kind = "text" },
	note = { kind = "text" },
	xText = { kind = "text" },
	yText = { kind = "text" },
	empty = { kind = "text" },
	format = { kind = "call" },
	min = { kind = "number" },
	max = { kind = "number" },
	atLeast = { kind = "number" },
	atMost = { kind = "number" },
	step = { kind = "number", least = 0 },
	scale = { kind = "choice", values = { "log", "names", "time" } },
	lines = { kind = "list" },
}

function Ground.Options(more)
	local out = {}
	for name, spec in pairs(OPTIONS) do out[name] = spec end
	for name, spec in pairs(more or {}) do out[name] = spec end
	return out
end

-- --- pieces used again, for the chart too -----------------------------------------------------------------------------------

-- The piece `i` of the list `pool`, shown; `make()` makes it the first time.
function Ground.Take(pool, i, make)
	local one = pool[i]
	if not one then
		one = make()
		pool[i] = one
	end
	one:Show()
	return one
end

-- Those from `from` on are not needed now.
function Ground.Rest(pool, from)
	for i = from, #pool do
		pool[i]:Hide()
		if pool[i].SetText then Theme.SetText(pool[i], nil) end
	end
end

local take, rest = Ground.Take, Ground.Rest

-- A text of one line, with no place and no width yet.
function Ground:Text(pool, i, font, token, words, justify)
	local owner = self.owner
	local one = take(pool, i, function() return owner:CreateFontString(nil, "ARTWORK") end)
	Theme.Font(one, font, owner.kit.options.size)
	Theme.Text(one, token)
	one:SetWordWrap(false)
	one:SetMaxLines(1)
	one:SetJustifyH(justify or "LEFT")
	one:SetWidth(0)
	Theme.SetText(one, words)
	one:ClearAllPoints()
	return one
end

-- How wide a text is; `other` when the game hides its words.
function Ground.Width(fontString, words, other)
	if Client.IsSecret(words) then return other end
	return math.ceil(Client.Plain(fontString:GetStringWidth(), other))
end

local widthOf = Ground.Width

-- How high the letters of a kind of text are: asked once for each drawing, which begins with Room.
function Ground:High(font)
	local size = self.heights[font]
	if not size then
		local probe = self.probe
		Theme.Font(probe, font, self.owner.kit.options.size)
		size = select(2, probe:GetFont())
		self.heights[font] = size
	end
	return size
end

-- --- the room ---------------------------------------------------------------------------------------------------------------

function Ground.New(owner)
	local self = Class.Object(Ground, { owner = owner, plot = CreateFrame("Frame", nil, owner), grid = {}, dashes = {},
		leftWords = {}, bottomWords = {}, leftName = {}, bottomName = {}, names = {}, ends = {}, titles = {}, goals = {}, heights = {}, upright = 0 })
	self.probe = owner:CreateFontString(nil, "ARTWORK")
	self.probe:Hide()
	self.empty = owner:CreateFontString(nil, "ARTWORK")
	Theme.Font(self.empty, "body-small")   -- a text with no font takes no words, not even none
	self.empty:SetPoint("CENTER", owner, "CENTER")
	self.empty:SetWordWrap(true)
	self.empty:SetJustifyH("CENTER")
	return self
end

function Ground:Room()
	local owner = self.owner
	local options = owner.kit.options
	local wide, tall = Registry.Room(owner)
	self.roomWidth, self.roomHeight = wide, tall
	for font in pairs(self.heights) do self.heights[font] = nil end
	local width, height = options.width or wide or DEFAULT, options.height or tall or TALL
	Registry.Resize(owner, width, height)
	return width, height
end

function Ground:Resized()
	local width, height = Registry.Room(self.owner)
	return width ~= self.roomWidth or height ~= self.roomHeight
end

-- --- title, words, grid -----------------------------------------------------------------------------------------------------

-- The title and its second line, from `left` to the right edge. Without `left` it only gives how much room they take.
local HEAD = { { "text", "title-small", "text-1" }, { "note", "body-small", "text-2" } }
local function head(self, width, left)
	local options, top, n = self.owner.kit.options, 0, 0
	for _, line in ipairs(HEAD) do
		local words = options[line[1]]
		if shown(words) then
			n = n + 1
			if left then
				local one = self:Text(self.titles, n, line[2], line[3], words)
				one:SetWidth(math.max(width - left, 1))
				one:SetPoint("TOPLEFT", self.owner, "TOPLEFT", left, -top)
			end
			top = top + self:High(line[2]) + XS
		end
	end
	if left then rest(self.titles, n + 1) end
	return top
end

function Ground:Titles(width) return head(self, width) end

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
	local titles = head(self, width)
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
	local bottomScale = bottom.make(wide, bottom.apart or LABELS)

	local g = { wide = wide, tall = tall, x = bottomScale.Over(wide), y = leftScale.Over(tall) }
	self.geometry, self.left, self.bottom, self.above = g, leftScale, bottomScale, above
	plot:ClearAllPoints()
	plot:SetPoint("TOPLEFT", owner, "TOPLEFT", start, -above)
	plot:SetSize(wide, tall)
	plot:Show()

	head(self, width, start)
	rest(self.grid, drawGrid(self, drawGrid(self, 0, left, leftScale, g.y, false), bottom, bottomScale, g.x, true) + 1)
	if left.words ~= false then
		for i, tick in ipairs(leftScale.ticks) do self.leftWords[i]:SetPoint("RIGHT", plot, "BOTTOMLEFT", -XS, g.y(tick.x)) end
	end
	writeBottom(self, bottom, bottomScale, g.x, wide)
	local foot = nameOf(self, self.bottomName, bottom.name, wide)
	if foot then foot:SetPoint("TOP", plot, "BOTTOM", 0, -belowWords) end
	local side = nameOf(self, self.leftName, left.name, tall)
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

-- The words that say why there is nothing, `wide` across, in the middle of `over`.
local function say(self, words, wide, over)
	local empty = self.empty
	empty:SetShown(shown(words))
	Theme.Font(empty, "body-small", self.owner.kit.options.size)
	Theme.Text(empty, "text-3")
	empty:SetWidth(wide)
	Theme.SetText(empty, words)
	empty:ClearAllPoints()
	empty:SetPoint("CENTER", over, "CENTER")
end

function Ground:Say(words) say(self, words, self.geometry.wide, self.plot) end

function Ground:Empty(words, width)
	bare(self)
	head(self, width, 0)
	say(self, words, width, self.owner)
end

function Ground:Clear()
	bare(self)
	rest(self.titles, 1)
	self.empty:Hide()
	Theme.SetText(self.empty, nil)
	self.empty:ClearAllPoints()
	self.empty:SetPoint("CENTER", self.owner, "CENTER")
end
