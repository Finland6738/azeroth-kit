-- Component: how far something has got towards a goal, half a ring with its number (family Feedback). Lua 5.1. GPL-3.0. Written for the kit, with
-- the look of the drawing the owner approved. The bar is Progress.lua, whose options it has with the same meaning.
--
-- `value` of `max` (100 when it is not said). Reached or passed, the half ring is full, and the number still says how far it is. The number is
-- what `format(value, max)` gives, else the part of the goal, rounded down: 100% is a goal that is reached. `text` is the small name under it.
-- It is as wide as `width` says or its anchors, else as its size, and half as high, with the name under it.
--
-- A value the game hides cannot be drawn on a ring, and there is no goal without a `max`: then only the ground of the ring is there, and only what
-- `format` gives is written. A Progress draws a hidden value.
--
-- At its first drawing that is seen it grows from its centre (RoundSheet.lua). Never again, and not with the animations off.
local _, ns = ...
local Kit = ns.Kit
local D, Client, Registry, Theme = Kit.ThemeData, Kit.Client, Kit.Registry, Kit.Theme
local Slices, RoundSheet, Value = Kit.Slices, Kit.RoundSheet, Kit.ProgressValue

local GAP = D.space.xs
local HOLE, THICK = .72, .65              -- of the radius; the second with high contrast, as a Progress is thicker
local FROM, HALF = -math.pi / 2, math.pi  -- from the left end, over the top, to the right one
local SEEN = Slices.GAP + 2               -- the least a slice takes of the outer edge, its gap too
-- the kinds of text of its number, the first that fits in the hole
local KINDS = { sm = { "title-small", "label-small" }, md = { "title-large", "title-medium", "title-small", "label-small" } }
local ACROSS = 1.6                        -- how wide the number may be, in parts of the radius of the hole

local function drawRing(self, radius, hole)
	local kit = self.kit
	local slices, token = kit.slices, kit.options.token or kit.variant.token
	local part = Value.Part(kit.options) or 0
	local least = math.min(SEEN / radius, HALF / 4)
	local done = HALF * math.min(part, 1)
	if part > 0 and part < 1 then done = math.max(math.min(done, HALF - least), least) end
	slices:Begin(2 * radius)
	if done > 0 then slices:Put(self, token, 1, radius, hole, FROM, FROM + done) end
	if done < HALF then slices:Put(self, "surface-3", 1, radius, hole, FROM + done, FROM + HALF) end
	slices:End()
end

local function writeWords(self, wide, hole, base)
	local kit = self.kit
	local options, part = kit.options, Value.Part(kit.options)
	local words = Value.Words(options)
	if not Client.IsSecret(words) and words == nil and part then words = RoundSheet.Percent(part, true) end
	local number = kit.figure
	if Client.IsSecret(words) or words ~= nil then
		RoundSheet.Fit(number, words, KINDS[options.size], options.size, ACROSS * hole)
		number:ClearAllPoints()
		number:SetPoint("BOTTOM", self, "BOTTOMLEFT", wide / 2, base + GAP)
	else
		number:Hide()
		Theme.SetText(number, nil)
	end
	kit.name:SetWidth(math.max(wide, 1))
end

local function layout(self)
	local kit = self.kit
	local options = kit.options
	local room = (Registry.Room(self))
	kit.room = room
	local wide = math.max(options.width or room or Theme.Size("progressRing", options.size).width, 2)
	local radius = math.floor(wide / 2)
	local hole = Slices.Hole(Theme.ThickerBar() > 0 and THICK or HOLE)

	Theme.Font(kit.name, "body-small", options.size)
	Theme.SetText(kit.name, options.text)
	local named = Client.IsSecret(options.text) or options.text ~= nil
	kit.name:SetShown(named)
	local base = named and select(2, kit.name:GetFont()) + GAP or 0
	Registry.Resize(self, wide, base + radius)
	kit.sheet:Place(self, wide / 2, base, radius)
	drawRing(self, radius, hole)
	writeWords(self, wide, radius * hole / 100, base)
	kit.sheet:Enter()
end

Registry.Add({
	name = "ProgressRing", family = "Feedback",
	variants = {
		{ id = "accent", token = "accent" }, { id = "success", token = "success" }, { id = "warning", token = "warning" }, { id = "danger", token = "danger" },
	},
	sizes = { "sm", "md" },
	options = {
		value = { kind = "number", hidden = true, usual = 0 },
		max = { kind = "number", hidden = true, least = 0, usual = 100 },
		width = { kind = "number", least = 0 },
		format = { kind = "call" },
		text = { kind = "text" },
		token = { kind = "token" },
	},
}, {}, {
	build = function(self)
		local kit = self.kit
		kit.sheet = RoundSheet.New(self)
		kit.slices = Slices.New(kit.sheet.frame)
		kit.figure = self:CreateFontString(nil, "ARTWORK")
		Theme.Font(kit.figure, "label-small")   -- a text with no font takes no words, not even none
		kit.figure:SetWordWrap(false)
		Theme.Text(kit.figure, "text-1")
		kit.name = self:CreateFontString(nil, "ARTWORK")
		kit.name:SetPoint("BOTTOM")
		kit.name:SetWordWrap(false)
		kit.name:SetMaxLines(1)
		Theme.Text(kit.name, "text-2")
	end,
	fill = layout,
	look = layout,
	scripts = {
		OnSizeChanged = function(self)
			if not self.kit.options.width and Registry.Room(self) ~= self.kit.room then layout(self) end
		end,
		OnShow = function(self) self.kit.sheet:Enter() end,
		OnHide = function(self) self.kit.sheet:Finish() end,
	},
	clear = function(self)
		local kit = self.kit
		kit.sheet:Reset()
		kit.slices:Rest()
		Theme.SetText(kit.figure, nil)
		Theme.SetText(kit.name, nil)
	end,
})
