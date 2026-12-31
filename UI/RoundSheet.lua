-- What the round things of two families have alike, the charts and the half ring of a goal: the square sheet they are drawn on, how it grows
-- at the entry, the words in the middle, and how a part of the whole is written. Lua 5.1. GPL-3.0. Written for the kit, with the entry of the
-- drawing the owner approved. After MotionWipe.lua.
--
--   local sheet = Kit.RoundSheet.New(owner)          once, in `build`. What is drawn goes on `sheet.frame`
--   sheet:Place(over, x, y, radius)                  the centre at (x, y) of the frame `over`, from its lower left corner. sheet.side is its side
--   sheet:Enter()                                    after each drawing with something in it: it grows from the centre, once, the first time it is
--                                                    seen. Never again for new data, and not with the animations off
--   sheet:Finish()                                   now at its end (the owner was hidden)
--   sheet:Reset()                                    whole, and it may enter again (release)
--   local high = Kit.RoundSheet.Fit(text, words, kinds, size, wide)
--                                                    writes a number in the first of these kinds of text in which it is no wider than `wide`, and
--                                                    gives how high it is. In none, it is left out (nothing): a number is never cut
--   Kit.RoundSheet.Percent(part, down)               a part of the whole, from 0 to 1, as "42%": what is over nothing is never "0%", and what is
--                                                    not the whole never "100%". `down`: rounded down, for how far something has got
local _, ns = ...
local Kit = ns.Kit
local D, Class, Client, Motion, Theme = Kit.ThemeData, Kit.Class, Kit.Client, Kit.Motion, Kit.Theme

local Sheet = Class.New("RoundSheet")
Kit.RoundSheet = Sheet

local LEAST = .01   -- a frame with a scale of zero is refused
local MOST = 1e6    -- the most a part is written as: an infinite one has no digits

function Sheet.New(owner)
	-- the scale of a frame is that of its own offsets too: the sheet has none, and hangs on a point that is not scaled
	local pin = CreateFrame("Frame", nil, owner)
	pin:SetSize(1, 1)
	local frame = CreateFrame("Frame", nil, owner)
	frame:SetPoint("CENTER", pin, "CENTER")
	local self = Class.Object(Sheet, { pin = pin, frame = frame, side = 0 })
	self.step = function(part) frame:SetScale(math.max(part, LEAST)) end
	return self
end

function Sheet:Place(over, x, y, radius)
	self.side = 2 * radius
	self.pin:ClearAllPoints()
	self.pin:SetPoint("CENTER", over, "BOTTOMLEFT", x, y)
	self.frame:SetSize(self.side, self.side)
end

function Sheet:Enter()
	if self.done or not self.frame:IsVisible() then return end
	self.done = true
	if Motion.Wipe(self.frame, D.motion.pop, true, self.step) then self.step(0) end
end

function Sheet:Finish() Motion.EndWipe(self.frame) end

function Sheet:Reset()
	Motion.DropWipe(self.frame)
	self.step(1)
	self.done = nil
end

function Sheet.Fit(text, words, kinds, size, wide)
	for i, kind in ipairs(kinds) do
		Theme.Font(text, kind, size)
		text:SetWidth(0)
		Theme.SetText(text, words)
		-- what the game hides has no width to look at: it is written in the smallest
		local width = Client.Plain(text:GetStringWidth())
		if width and width <= wide or not width and i == #kinds then
			text:Show()
			return (select(2, text:GetFont()))
		end
	end
	text:Hide()
	Theme.SetText(text, nil)
end

function Sheet.Percent(part, down)
	local n = math.floor(math.min(part, MOST) * 100 + (down and 1e-9 or .5))
	if n < 1 and part > 0 then return "<1%" end
	if n > 99 and part < 1 then n = 99 end
	return ("%d%%"):format(n)
end
