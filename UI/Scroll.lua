-- The base of the components: what scrolls (`scrollable` of ADR 0006, point 5; its thumb is the second thing that drags, point 27).
-- Lua 5.1. GPL-3.0. Written for the kit, from the scroll bar and the scroll area of Azeroth Unspoken (UI/Widgets/Fields.lua: hidden while
-- everything shows, a click on the track goes one page towards the pointer, the thumb follows only while it is held, what is hidden lets
-- go, the offset stays inside when the content changes); same owner, GPL-3.0. The look is that of the approved page of the looks.
-- After Drag.lua and States.lua.
--
--   local pane = Kit.Scroll.New(owner, scrolled)   a frame that clips `pane.content`, with its bar. scrolled(owner) after each move
--   pane:Place(x, y, width, height, lane)          where it is in `owner`; `lane` keeps the room of the bar. Gives the width of content
--   pane:Length(points)                            how long what it holds is: the offset stays inside it
--   pane:To(offset), pane:By(points), pane:Offset(), pane:Reveal(top, bottom)
--   pane:Answer(on)                                the wheel and the thumb answer, or not (a disabled component)
--   A length the game hides (a text with a health in it) is not reckoned with: the pane keeps the one it had.
--   pane:Rest()                                    released: the drag ends, and it is at the top
--   Kit.Scroll.Reveal(widget)                      every pane that holds `widget` scrolls until it is seen
-- `pane.virtual`: what is in content does not move, and the owner places it by pane:Offset() (rows made only where they are seen).
--
-- The wheel: a pane with something to scroll takes it, at its ends too: the page under it does not slide away from under the pointer. A
-- pane with nothing to scroll does not take it, and it goes on to what holds it.
local _, ns = ...
local Kit = ns.Kit
local D, Class, Client, Drag, Theme = Kit.ThemeData, Kit.Class, Kit.Client, Kit.Drag, Kit.Theme

local Scroll = {}
Kit.Scroll = Scroll

local BAR = D.measures.scrollbarWidth
local LANE = D.space.xs + BAR   -- the room beside the content
-- What answers the mouse is wider than what is drawn: the lane, and as much over the content and beyond the edge as makes it 16 points, as
-- in Azeroth Accord. The bar is over the content, or what is in it would take the part they share.
local INSIDE, OUTSIDE, OVER = D.space.xs / 2, D.space.xs, 10
local NEAR = D.space.xs         -- a press this near to an end of the thumb takes it
local LEAST = 24                -- the shortest thumb
local STEP = 48                 -- a notch of the wheel
local MARGIN = D.space.xs       -- room around what comes into sight: its ring of the keyboard
Scroll.LANE = LANE

local Pane = Class.New("ScrollPane")

local function most(self) return math.max(self.length - self.high, 0) end

-- How high the thumb is, how far from the top of the track.
local function thumb(self)
	local size = math.min(math.max(self.high * self.high / math.max(self.length, 1), LEAST), self.high)
	local free = most(self)
	return size, free > 0 and (self.high - size) * self.offset / free or 0
end

local function ink(self)
	local token = self.grab and "control-active" or self.hot and "text-2" or "text-3"
	Theme.Tint(self.thumb, token)
end

local function paint(self)
	local shown = self.length > self.high + 0.5 and self.high > 0
	self.bar:SetShown(shown)
	-- only when it changes: a drag comes here at each frame, and nothing of the mouse is set again under the hand
	local turns = shown and not self.off
	if turns ~= self.turns then
		self.turns = turns
		self.frame:EnableMouseWheel(turns)
	end
	if not shown then return end
	local size, top = thumb(self)
	self.thumb:ClearAllPoints()
	self.thumb:SetPoint("TOPRIGHT", self.bar, "TOPRIGHT", 0, -top)
	self.thumb:SetSize(BAR, math.max(size, 1))
	ink(self)
end

local function apply(self)
	if not self.virtual then self.view:SetVerticalScroll(self.offset) end
	paint(self)
end

function Pane:Offset() return self.offset end

-- Scrolls to `offset`, kept inside. Gives whether it moved. In a fight an area with something protected in it stays where it is.
function Pane:To(offset)
	if Client.IsSecret(offset) or Client.Locked(self.view) then return false end
	offset = math.min(math.max(offset, 0), most(self))
	if offset == self.offset then return false end
	self.offset = offset
	apply(self)
	if self.scrolled then self.scrolled(self.owner) end
	return true
end

function Pane:By(points) return not Client.IsSecret(points) and self:To(self.offset + points) end

-- Scrolls the least that shows what lies between `top` and `bottom`, from the top of the content; what is higher than the view shows its top.
function Pane:Reveal(top, bottom)
	if most(self) == 0 or Client.IsSecret(top) or Client.IsSecret(bottom) then return end
	if top < self.offset then
		self:To(top)
	elseif bottom > self.offset + self.high then
		self:To(math.min(top, bottom - self.high))
	end
end

-- How long what it holds is: the offset stays inside it.
function Pane:Length(points)
	self.length = math.max(Client.Plain(points, self.length), 0)
	self.content:SetHeight(math.max(self.virtual and self.high or self.length, self.high, 1))
	self.offset = math.min(self.offset, most(self))
	apply(self)
end

-- Where the pane is in its owner. With `lane`, room for the bar is left beside the content. Gives the width of the content.
function Pane:Place(x, y, width, height, lane)
	width, height = Client.Plain(width, self.wide), Client.Plain(height, self.high)
	self.wide, self.high = width, math.max(height, 0)
	local inner = math.max(width - (lane and LANE or 0), 1)
	self.frame:ClearAllPoints()
	self.frame:SetPoint("TOPLEFT", self.owner, "TOPLEFT", x, -y)
	self.frame:SetSize(math.max(width, 1), math.max(height, 1))
	self.view:SetSize(inner, math.max(height, 1))
	self.content:SetWidth(inner)
	self.bar:SetFrameLevel(self.frame:GetFrameLevel() + OVER)
	self:Length(self.length)
	return inner
end

-- --- the thumb --------------------------------------------------------------------------------------------------------------

-- Where the pointer is along the track, from its top; nothing when the game does not say.
local function pointer(self)
	local top = Client.Plain(self.bar:GetTop())
	return top and top - Client.CursorY(self.bar)
end

local function stop(self) Drag.Stop(self.bar) end

local function ended(bar)
	local self = bar.kitPane
	self.grab = nil
	ink(self)
end

local function follow(bar)
	local self = bar.kitPane
	local at = pointer(self)
	if not at then return end
	local size = thumb(self)
	local track = math.max(self.high - size, 1)
	self:To((at - self.grab) / track * most(self))
end

local function down(bar, button)
	local self = bar.kitPane
	if button ~= "LeftButton" or self.off then return end
	local at = pointer(self)
	if not at then return end
	local size, top = thumb(self)
	if at < top - NEAR or at > top + size + NEAR then   -- on the track: one page towards the pointer
		self:By(at < top and -self.high or self.high)
		return
	end
	self.grab = at - top
	ink(self)
	Drag.Start(bar, follow, ended)
end

local function up(bar) stop(bar.kitPane) end
local function enter(bar) bar.kitPane.hot = true ink(bar.kitPane) end
local function leave(bar) bar.kitPane.hot = nil ink(bar.kitPane) end
local function hidden(bar)
	local self = bar.kitPane
	self.hot = nil
	stop(self)
	ink(self)
end

local function wheel(frame, way) local self = frame.kitPane self:By(-way * STEP) end

-- The wheel and the thumb answer, or not.
function Pane:Answer(on)
	self.off = not on or nil
	if self.off then stop(self) end
	paint(self)
end

function Pane:Rest()
	stop(self)
	self.hot, self.off = nil, nil
	self.offset, self.length = 0, 0
	apply(self)
end

function Scroll.New(owner, scrolled)
	local frame = CreateFrame("Frame", nil, owner)
	local view = CreateFrame("ScrollFrame", nil, frame)
	local content = CreateFrame("Frame", nil, view)
	view:SetScrollChild(content)
	view:SetPoint("TOPLEFT", frame, "TOPLEFT")
	local bar = CreateFrame("Button", nil, frame)
	bar:SetWidth(LANE)
	bar:SetPoint("TOPRIGHT", frame, "TOPRIGHT")
	bar:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT")
	bar:SetHitRectInsets(-INSIDE, -OUTSIDE, 0, 0)
	local track = bar:CreateTexture(nil, "BACKGROUND")
	track:SetWidth(BAR)
	track:SetPoint("TOPRIGHT")
	track:SetPoint("BOTTOMRIGHT")
	Theme.Shape(track, "fill", "scrollbar", BAR)
	Theme.Tint(track, "border-subtle")
	local moving = bar:CreateTexture(nil, "ARTWORK")
	Theme.Shape(moving, "fill", "scrollbar", BAR)

	local self = Class.Object(Pane, { owner = owner, frame = frame, view = view, content = content, bar = bar, thumb = moving,
		scrolled = scrolled, length = 0, wide = 0, high = 0, offset = 0 })
	frame.kitPane, content.kitPane, bar.kitPane = self, self, self
	bar:SetScript("OnMouseDown", down)
	bar:SetScript("OnMouseUp", up)
	bar:SetScript("OnEnter", enter)
	bar:SetScript("OnLeave", leave)
	bar:SetScript("OnHide", hidden)
	frame:SetScript("OnMouseWheel", wheel)
	ink(self)
	paint(self)
	return self
end

-- What the keyboard goes on comes into sight: every pane that holds it scrolls, the nearest first.
function Scroll.Reveal(widget)
	local up = widget:GetParent()
	while up do
		local pane = up.kitPane
		if pane and pane.content == up then
			local top = Client.Plain(up:GetTop())
			local from, to = Client.Plain(widget:GetTop()), Client.Plain(widget:GetBottom())
			if top and from and to then
				local shift = pane.virtual and pane.offset or 0
				pane:Reveal(top - from + shift - MARGIN, top - to + shift + MARGIN)
			end
		end
		up = up:GetParent()
	end
end
