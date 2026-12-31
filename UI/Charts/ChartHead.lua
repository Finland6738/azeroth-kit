-- What every chart has around its drawing, with axes or round: its size, its title, its texts of one line, and the words that say why there is
-- nothing. Lua 5.1. GPL-3.0. From ChartGround.lua, where it was until the round charts needed it. It is a part a chart holds, not a component:
-- a table of methods, taken by the class of the ground of a chart (Class.New), ChartGround.lua or ChartRound.lua. After ChartData.lua.
--
--   Kit.ChartHead.Options(more)                    the options every chart has, with those of `more`
--   Kit.ChartHead.Build(owner, object)             once, in `build`: gives `object` what these methods need, `plot` first, the frame that is
--                                                  drawn on
--   local width, height = ground:Room()            how large the chart is: its options, its anchors, or the usual size. ground:Resized() says
--                                                  whether its anchors give it another one since
--   ground:Titles(width)                           how high the title and its second line are, in a chart this wide
--   ground:Head(width, left)                       writes them, from `left` to the right edge
--   ground:Write(words, wide, over)                these words in the middle of the frame `over`, `wide` across
--   ground:Leave()                                 the title and the words away
--   ground:Text(pool, i, font, token, words, justify)   a text of one line, with no place yet
--   ground:High(font)                              how high the letters of a kind of text are
--   Kit.ChartHead.Take, Rest, Width                the piece i of a list, those that are not needed, how wide a text is
local _, ns = ...
local Kit = ns.Kit
local D, Client, Registry, Theme = Kit.ThemeData, Kit.Client, Kit.Registry, Kit.Theme
local shown = Kit.ChartData.Shown

local Head = {}
Kit.ChartHead = Head

local DEFAULT, TALL = 360, 200           -- without a size of its own
local XS = D.space.xs
Head.NAMES = 80                          -- the widest name beside a drawing

local OPTIONS = {
	width = { kind = "number", least = 0 },
	height = { kind = "number", least = 0 },
	text = { kind = "text" },
	note = { kind = "text" },
	empty = { kind = "text" },
	format = { kind = "call" },
}

function Head.Options(more)
	local out = {}
	for name, spec in pairs(OPTIONS) do out[name] = spec end
	for name, spec in pairs(more or {}) do out[name] = spec end
	return out
end

-- --- pieces used again, for the chart too -----------------------------------------------------------------------------------

-- The piece `i` of the list `pool`, shown; `make()` makes it the first time.
function Head.Take(pool, i, make)
	local one = pool[i]
	if not one then
		one = make()
		pool[i] = one
	end
	one:Show()
	return one
end

-- Those from `from` on are not needed now.
function Head.Rest(pool, from)
	for i = from, #pool do
		pool[i]:Hide()
		if pool[i].SetText then Theme.SetText(pool[i], nil) end
	end
end

local take, rest = Head.Take, Head.Rest

-- A text of one line, with no place and no width yet.
function Head:Text(pool, i, font, token, words, justify)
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
function Head.Width(fontString, words, other)
	if Client.IsSecret(words) then return other end
	return math.ceil(Client.Plain(fontString:GetStringWidth(), other))
end

-- How high the letters of a kind of text are: asked once for each drawing, which begins with Room.
function Head:High(font)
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

function Head.Build(owner, object)
	object.owner, object.plot, object.titles, object.heights = owner, CreateFrame("Frame", nil, owner), {}, {}
	object.probe = owner:CreateFontString(nil, "ARTWORK")
	object.probe:Hide()
	local empty = owner:CreateFontString(nil, "ARTWORK")
	object.empty = empty
	Theme.Font(empty, "body-small")   -- a text with no font takes no words, not even none
	empty:SetPoint("CENTER", owner, "CENTER")
	empty:SetWordWrap(true)
	empty:SetJustifyH("CENTER")
	return object
end

function Head:Room()
	local owner = self.owner
	local options = owner.kit.options
	local wide, tall = Registry.Room(owner)
	self.roomWidth, self.roomHeight = wide, tall
	for font in pairs(self.heights) do self.heights[font] = nil end
	local width, height = options.width or wide or DEFAULT, options.height or tall or TALL
	Registry.Resize(owner, width, height)
	return width, height
end

function Head:Resized()
	local width, height = Registry.Room(self.owner)
	return width ~= self.roomWidth or height ~= self.roomHeight
end

-- --- title and words --------------------------------------------------------------------------------------------------------

-- The title and its second line, from `left` to the right edge. Without `left` it only gives how much room they take.
local LINES = { { "text", "title-small", "text-1" }, { "note", "body-small", "text-2" } }
function Head:Head(width, left)
	local options, top, n = self.owner.kit.options, 0, 0
	for _, line in ipairs(LINES) do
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

function Head:Titles(width) return self:Head(width) end

-- The words that say why there is nothing, `wide` across, in the middle of `over`.
function Head:Write(words, wide, over)
	local empty = self.empty
	empty:SetShown(shown(words))
	Theme.Font(empty, "body-small", self.owner.kit.options.size)
	Theme.Text(empty, "text-3")
	empty:SetWidth(wide)
	Theme.SetText(empty, words)
	empty:ClearAllPoints()
	empty:SetPoint("CENTER", over, "CENTER")
end

function Head:Leave()
	rest(self.titles, 1)
	self.empty:Hide()
	Theme.SetText(self.empty, nil)
	self.empty:ClearAllPoints()
	self.empty:SetPoint("CENTER", self.owner, "CENTER")
end
