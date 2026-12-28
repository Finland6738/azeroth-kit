-- Component: an area that scrolls what it holds (family Base). Lua 5.1. GPL-3.0. Written for the kit on UI/Scroll.lua and on Layout.
--
--   local area = Kit.Widgets.ScrollArea(parent, { width = 300, height = 200, children = { title, text, buttons } })
--   area:ScrollTo(points)   area:Offset()   area:Reveal(child)   area:Arrange()
--
-- What it holds is one under the other, what takes a width and is not pressed fills the line (as in a card). The bar is drawn when what is
-- held is higher than the area, and its room is kept always, so that nothing moves when it comes. The wheel is the area's while it scrolls,
-- at its ends too; with nothing to scroll it goes on to what holds it. What gets the keyboard in it comes into sight.
--
-- It is as wide as `width` says or its anchors, else as what it holds, and as high as `height` or its anchors, else DEFAULT. `padding` is
-- between its edge and what it holds: enough, as it is, for the ring of the keyboard. An area that is released releases the components in it.
local _, ns = ...
local Kit = ns.Kit
local D, Client, Options, Registry = Kit.ThemeData, Kit.Client, Kit.Options, Kit.Registry
local Scroll, Widgets = Kit.Scroll, Kit.Widgets

local DEFAULT = 96
local GAP = "sm"

local layout
layout = function(self)
	local kit = self.kit
	if kit.busy or kit.released then return end
	if Client.Locked(self) then return Client.AfterFight(self, layout) end   -- something protected in it
	kit.busy = true
	local options, pane, body = kit.options, kit.pane, kit.body
	local padding = Options.Space(options.padding)
	local wide, high = Registry.Room(self)
	kit.roomWidth, kit.roomHeight = wide, high
	local width = options.width or wide
	local inner = width and math.max(width - 2 * padding - Scroll.LANE, 1)
	local contentWide, contentHigh = 0, 0
	if body then
		body:Set("width", inner)
		contentWide, contentHigh = Registry.Size(body)
	end
	width = width or contentWide + 2 * padding + Scroll.LANE
	local height = options.height or high or DEFAULT
	Registry.Resize(self, width, height)
	pane:Place(0, 0, width, height, true)
	if body then
		body:ClearAllPoints()
		body:SetPoint("TOPLEFT", pane.content, "TOPLEFT", padding, -padding)
	end
	pane:Length(body and contentHigh > 0 and contentHigh + 2 * padding or 0)
	kit.busy = nil
end

local function setChildren(self, list)
	local kit = self.kit
	if not (list and list[1]) then
		if kit.body then kit.body:Set("children", {}) end
		return
	end
	list = Registry.Stretched(list)
	if kit.body then
		kit.body:Set("children", list)
	else
		kit.body = Widgets.Layout(kit.pane.content, { variant = "column", gap = GAP, children = list })
		Registry.Hold(self, kit.body)
	end
end

local ScrollArea = {}

function ScrollArea:ScrollTo(points)
	if Registry.Gone(self) then return end
	self.kit.pane:To(points)
end

function ScrollArea:Offset() return self.kit.pane:Offset() end

-- Scrolls until `child`, which it holds, is seen.
function ScrollArea:Reveal(child)
	if Registry.Gone(self) then return end
	Scroll.Reveal(child)
end

-- Places everything again: a frame of the addon that is in it has another size, or was shown or hidden.
function ScrollArea:Arrange()
	if Registry.Gone(self) then return end
	if self.kit.body then self.kit.body:Arrange() end
	layout(self)
end

Registry.Add({
	name = "ScrollArea", family = "Base",
	variants = { { id = "with-its-bar" } },
	options = {
		children = { kind = "children", needed = true },
		padding = { kind = "space", usual = "xs" },
		width = { kind = "number", least = 0 },
		height = { kind = "number", least = 0 },
	},
}, ScrollArea, {
	build = function(self) self.kit.pane = Scroll.New(self) end,
	fill = function(self, options, changed)
		local kit = self.kit
		kit.busy = true
		if changed.children then setChildren(self, options.children) end
		kit.busy = nil
		layout(self)
	end,
	arrange = layout,
	drop = function(self, child)
		if child == self.kit.body then self.kit.body = nil end
	end,
	look = layout,
	scripts = {
		OnSizeChanged = function(self)
			local width, height = Registry.Room(self)
			if width ~= self.kit.roomWidth or height ~= self.kit.roomHeight then layout(self) end
		end,
	},
	clear = function(self)
		local kit = self.kit
		kit.busy = true
		local body = kit.body
		if body then
			kit.body = nil
			body:Release()
		end
		kit.pane:Rest()
		kit.busy = nil
	end,
})
