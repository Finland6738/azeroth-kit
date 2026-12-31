-- The entry of the lines of a chart: at its first drawing that is seen they draw themselves from the left, once, and never again for new
-- data. Lua 5.1. GPL-3.0. Written for the kit, with the two cases of the drawing the owner approved. It is a part a chart holds, not a
-- component. After ChartLines.lua.
--
--   local entry = Kit.ChartEntry.New(chart, draw)   once, in `build`. draw(chart) draws the chart again, when the entry is over
--   local drawer = entry:Drawer(main, how)     at each drawing with data: the lines go on `drawer`. It is `main`, the ChartLines of the
--                                              chart, but while the entry runs one of its own, on a sheet that shows them from the left.
--                                              `how`: nil (no entry), "even" or "slowing"
--   entry:End()                                now at its end (the chart was hidden)
--   entry:Drop()                               away, with nothing drawn again (nothing to show)
--   entry:Reset()                              away, and it may happen again (release)
--
-- While it runs the lines are on a frame that cuts what is beyond it (SetClipsChildren), and grows with the time (Motion.Wipe). After it
-- the chart draws them where it always does, so that nothing of the entry is left.
local _, ns = ...
local Kit = ns.Kit
local D, Class, Motion = Kit.ThemeData, Kit.Class, Kit.Motion
local Lines = Kit.ChartLines

local Entry = Class.New("ChartEntry")
Kit.ChartEntry = Entry

local EDGE = 8    -- around the plot, so that a mark at its edge is whole

local function width(self, part)
	local geometry = self.chart.kit.geometry
	self.sheet:SetWidth(math.max(part * (geometry.wide + 2 * EDGE), 0.01))
end

local function over(self)
	self.moving = nil
	self.sheet:Hide()
	self.ink:Rest()
end

function Entry.New(chart, draw)
	local self = Class.Object(Entry, { chart = chart })
	self.step = function(part)
		if part < 1 then return width(self, part) end
		over(self)
		draw(chart)
	end
	return self
end

local function build(self)
	if self.sheet then return end
	local plot = self.chart.kit.plot
	local sheet = CreateFrame("Frame", nil, plot)
	sheet:SetPoint("TOPLEFT", plot, "TOPLEFT", -EDGE, EDGE)
	sheet:SetPoint("BOTTOMLEFT", plot, "BOTTOMLEFT", -EDGE, -EDGE)
	sheet:SetClipsChildren(true)
	self.sheet = sheet
	self.ink = Lines.New(plot, nil, nil, nil, sheet)
end

function Entry:Drawer(main, how)
	if not self.moving and not self.done and self.chart:IsVisible() then
		self.done = true
		if how then
			build(self)
			self.sheet:Show()
			width(self, 0)
			self.moving = Motion.Wipe(self.sheet, D.motion.wipe, how == "slowing", self.step) or nil
			if not self.moving then self.sheet:Hide() end
		end
	end
	if self.moving then
		main:Rest()
		return self.ink
	end
	if self.ink then self.ink:Rest() end
	return main
end

function Entry:End()
	if self.moving then Motion.EndWipe(self.sheet) end
end

function Entry:Drop()
	if not self.moving then return end
	Motion.DropWipe(self.sheet)
	over(self)
end

function Entry:Reset()
	self:Drop()
	self.done = nil
end
