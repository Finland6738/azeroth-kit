-- The ground of a round chart: its title, the room of the drawing, the centre and the radius, the sheet that is drawn on, and the words in the
-- middle. It takes the place that ChartGround.lua has under a chart with axes, with the same names, so that ChartParts.lua serves both. Lua 5.1.
-- GPL-3.0. Written for the kit. It is a part a chart holds, not a component. After ChartHead.lua and ChartAngles.lua.
--
--   local ground = Kit.ChartRound.New(owner)       once, in `build`. ground.plot is the room of the drawing; ground.sheet.frame the square that
--                                                  grows at the entry (RoundSheet.lua), ground.over a frame over it for what is written there
--   its size, title and texts                      ChartHead.lua
--   local g = ground:Lay({ width, height, room })  the room and the title: g = { wide, tall, x, y, radius }, the centre from the lower left corner
--                                                  of the plot and the largest radius there. `room`: what the legend takes, as in ChartGround
--   ground:Centre(radius)                          the drawing is this large: it is g.radius, and the sheet is that large
--   ground:Circle(pool, used, radius, corners)     a line of the grid around the centre: a circle, or straight between `corners` corners. Gives
--                                                  how many pieces of `pool` are used, after the first `used`
--   ground:Middle(words, note, hole)               in a hole of this radius: a number, in the largest letters that fit, and a small name under it.
--                                                  With no number, neither
--   ground:Say(words, hole)                        these words in the middle instead
--   ground:Empty(words, width)                     instead of Lay when there is nothing to draw
--   ground:Clear()                                 all of it away
local _, ns = ...
local Kit = ns.Kit
local D, Class, Client, Theme = Kit.ThemeData, Kit.Class, Kit.Client, Kit.Theme
local Head, Angles, RoundSheet = Kit.ChartHead, Kit.ChartAngles, Kit.RoundSheet
local shown = Kit.ChartData.Shown
local take, rest = Head.Take, Head.Rest

local Round = Class.New("ChartRound", Head)
Kit.ChartRound = Round

local FONTS = { "title-large", "title-medium", "title-small", "label-small" }   -- of the number in the middle, the first that fits
local ACROSS = 1.6       -- how wide the words in a hole may be, in parts of its radius: what is left at the height of two lines
local AIR = 2            -- between the two lines

function Round.New(owner)
	local self = Class.Object(Round, Head.Build(owner, { numbers = {}, notes = {} }))
	self.sheet = RoundSheet.New(self.plot)
	-- one frame deeper than the sheet, and so over it, whatever the level of the chart
	self.over = CreateFrame("Frame", nil, CreateFrame("Frame", nil, self.plot))
	self.over:SetAllPoints(self.plot)
	return self
end

-- A text of one line over the drawing.
function Round:Label(pool, i, font, token, words, justify)
	pool[i] = pool[i] or self.over:CreateFontString(nil, "ARTWORK")
	return self:Text(pool, i, font, token, words, justify)
end

function Round:Lay(spec)
	local owner, plot, room = self.owner, self.plot, spec.room
	local above = self:Head(spec.width, 0) + (room.top or 0)
	local left = room.left or 0
	local wide = math.max(spec.width - left - (room.right or 0), 2)
	local tall = math.max(spec.height - above - (room.bottom or 0), 2)
	self.empty:Hide()
	plot:ClearAllPoints()
	plot:SetPoint("TOPLEFT", owner, "TOPLEFT", left, -above)
	plot:SetSize(wide, tall)
	plot:Show()
	self.above, self.geometry = above, { wide = wide, tall = tall, x = wide / 2, y = tall / 2, radius = math.floor(math.min(wide, tall) / 2) }
	return self.geometry
end

function Round:Centre(radius)
	local g = self.geometry
	g.radius = math.max(radius, 1)
	self.sheet:Place(self.plot, g.x, g.y, g.radius)
end

local function line(self, pool, i, x1, y1, x2, y2)
	local plot, g = self.plot, self.geometry
	local one = take(pool, i, function() return plot:CreateLine(nil, "BACKGROUND") end)
	Theme.Fill(one, "border")
	Theme.Now("scale")   -- the size of a pixel is followed: the chart is drawn again when it changes
	one:SetThickness(D.line.edge * Client.Pixel(plot))
	one:SetStartPoint("BOTTOMLEFT", plot, g.x + x1, g.y + y1)
	one:SetEndPoint("BOTTOMLEFT", plot, g.x + x2, g.y + y2)
end

-- A line of the grid between two points from the centre.
Round.Line = line

function Round:Circle(pool, used, radius, corners)
	local n = corners or Angles.Steps(radius)
	local x, y = Angles.Point(0, radius)
	for i = 1, n do
		local nextX, nextY = Angles.Point(Angles.Corner(i % n + 1, n), radius)
		line(self, pool, used + i, x, y, nextX, nextY)
		x, y = nextX, nextY
	end
	return used + n
end

function Round:Middle(words, note, hole)
	rest(self.numbers, 1)
	rest(self.notes, 1)
	if not shown(words) then return end
	local size, wide = self.owner.kit.options.size, ACROSS * hole
	local number = self:Label(self.numbers, 1, FONTS[1], "text-1", words, "CENTER")
	local high = RoundSheet.Fit(number, words, FONTS, size, wide)
	if not high then return end
	local small = shown(note) and self:High("body-small") or 0
	if small > 0 and high + AIR + small > ACROSS * hole then small = 0 end
	local x, y = self.geometry.x, self.geometry.y
	number:SetPoint("CENTER", self.plot, "BOTTOMLEFT", x, y + (small > 0 and (small + AIR) / 2 or 0))
	if small > 0 then
		local label = self:Label(self.notes, 1, "body-small", "text-2", note, "CENTER")
		label:SetWidth(wide)
		label:SetPoint("CENTER", self.plot, "BOTTOMLEFT", x, y - (high + AIR) / 2)
	end
end

function Round:Say(words, hole)
	self:Middle(nil)
	self:Write(words, math.max(ACROSS * hole, 1), self.plot)
end

local function bare(self)
	self:Middle(nil)
	self.geometry = nil
	self.plot:Hide()
end

function Round:Empty(words, width)
	bare(self)
	self:Head(width, 0)
	self:Write(words, width, self.owner)
end

function Round:Clear()
	bare(self)
	self.sheet:Reset()
	self:Leave()
end
