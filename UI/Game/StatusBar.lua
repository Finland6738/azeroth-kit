-- Component: the health, the resource, the experience or the shield of somebody, or a plain measure (family Game). Lua 5.1. GPL-3.0. Written for
-- the kit; the look is that of the approved page of the looks, and the colours are those the owner chose for the bars of a player (ADR 0004,
-- "The colours of a player's bars"). The fill is a StatusBar of the client, which takes a value the game hides without reading it.
--
--   local health = Kit.Widgets.StatusBar(parent, { power = "ally", value = UnitHealth(unit), max = UnitHealthMax(unit), format = fn })
--
-- `value` between `min` (0) and `max` (100), drawn at them when it is outside; with no value, or `max` not above `min`, the bar is empty.
-- `power` says whose bar it is and of what, and the colours follow: of health "self", "ally", "neutral", "hostile", "boss", "tapped" or
-- "unknown" (self without it), of a resource "mana", "rage" or "energy" (mana without it). One that is not of the variant counts as none.
-- "boss" is a boss that can be fought: a friendly one is "ally", one taken by others "tapped".
--
-- The number is `text`, else what `format(value, max)` gives; neither, no number. It gets hidden values as they are: a function that
-- computes with them raises, and then there is no number. In `md` it lies at the end of the bar on a ground of its own, beside it when it is
-- longer than the bar; in `sm` it is beside it. No text lies on the colour of a bar. A change of value moves there, unless the animations are
-- off, the value is hidden, or the bar was not seen: the addon says nothing for that.
--
-- `marks` draws the short and long marks along a health, and under the bar what the smallest one is worth (Marks.lua): only for the variant
-- `health`, from a `min` of 0. The bar is higher by that line. Where the game hides `max` it places them itself, a frame or more later, up to
-- 100,000 of health, and with `large` (an elite, a boss) up to 1,000,000. Every `max` that is hidden may be another one, and the marks go away
-- until they are placed again: give `max` when it changes, not together with each `value`.
--
-- `absorb` is the damage a shield on this health can still take: the end of the health is white for as much (Absorb.lua), hidden or not. Only for
-- the variant `health`, from a `min` of 0. Nothing, or 0: no white. A nil in the table given to Set is not seen, so a value that may be nil is
-- given by its name: bar:Set("absorb", UnitGetTotalAbsorbs(unit)).
--
-- `incoming` is the health the heals on their way will give: after the end of the health as much of the bar has its colour at half strength
-- (Incoming.lua), hidden or not, with the rules of `absorb`.
--
-- It is as wide as `width` says or its anchors, else DEFAULT; `height` is that of the bar.
--
-- A component that holds the bar (UnitFrame) may call, and an addon does not:
--   bar:Within({ ground = "health-trough", marks = .42 })    it is a part of something that has an edge: none of its own, that ground, the marks along
--                                                            the top for that part of its height, and not what one is worth
--   bar:Dye("class-druid")   bar:Dye(r, g, b)                another colour for the fill: a token, or numbers, which the game may hide. bar:Dye(): its own
local _, ns = ...
local Kit = ns.Kit
local D, Absorb, Client, Incoming, Marks = Kit.ThemeData, Kit.Absorb, Kit.Client, Kit.Incoming, Kit.Marks
local Motion, Registry, Theme = Kit.Motion, Kit.Registry, Kit.Theme

local DEFAULT, HIDDEN, SHORTEST = 200, 40, 24
local GAP, PAD = D.space.sm, D.space.xs

-- The colour of each `power`, by variant; `usual` when the addon says none, or one of another variant.
local COLOURS = {
	health = setmetatable({ usual = "self" }, { __index = D.healthColours }),
	resource = { usual = "mana", mana = "vital-mana", rage = "vital-rage", energy = "vital-energy" },
	experience = { usual = "all", all = "vital-experience" },
	shield = { usual = "all", all = "vital-shield" },
	plain = { usual = "all", all = "control-active" },
}
local POWERS = { "self", "ally", "neutral", "hostile", "boss", "tapped", "unknown", "mana", "rage", "energy" }

local function colour(self)
	local of = COLOURS[self.kit.variant.id]
	local power = self.kit.options.power
	return (power and of[power]) or of[of.usual]
end

-- The fill in the colour it was given last (Dye), or in its own, and the heals on their way after it. Numbers no token has go to the texture as they
-- are, and the theme forgets it.
local function dye(self)
	local kit = self.kit
	local fill, given = kit.bar:GetStatusBarTexture(), kit.dye
	if type(given) == "table" then
		Theme.Forget(fill)
		if pcall(Client.Colour, fill, given[1], given[2], given[3], 1) then
			if kit.incoming then kit.incoming:Dye(given[1], given[2], given[3]) end
			return
		end
	end
	local token = type(given) == "string" and given or colour(self)
	Theme.Tint(fill, token)
	if kit.incoming then kit.incoming:Dye(token) end
end

local function finite(number) return number == number and number ~= math.huge and number ~= -math.huge end

-- What the fill is given: its limits and its value. The client draws hidden values by itself, so only what can be read is looked at.
local function values(options)
	local low, high, value = options.min, options.max, options.value
	local hiddenLow, hiddenHigh, hiddenValue = Client.IsSecret(low), Client.IsSecret(high), Client.IsSecret(value)
	if not hiddenLow and not finite(low) then low = 0 end
	if not hiddenHigh and (not finite(high) or not hiddenLow and high <= low) then
		high = hiddenLow and 1 or low + 1
		return low, high, low   -- nothing to measure against: empty
	end
	if value == nil then return low, high, low end
	if not hiddenValue then
		if not finite(value) then value = low end
		if not hiddenLow then value = math.max(value, low) end
		if not hiddenHigh then value = math.min(value, high) end
	end
	return low, high, value
end

-- The words of the number, or nothing.
local function figure(options)
	if options.text ~= nil then return options.text end
	local format, value, most = options.format, options.value, options.max
	if not format or value == nil then return end
	local words
	if Client.IsSecret(value) or Client.IsSecret(most) then
		-- arithmetic on a hidden value raises: then there are no words
		local ok, said = pcall(format, value, most)
		if ok then words = said end
	else
		Client.Call(function() words = format(value, most) end)
	end
	if Client.IsSecret(words) or type(words) == "string" or type(words) == "number" then return words end
end

-- --- the movement ------------------------------------------------------------------------------------------------------------

local function stop(self)
	local kit = self.kit
	local tween = kit.tween
	if not tween then return end
	kit.tween = nil
	kit.drawn = tween.to
	kit.bar:SetValue(tween.to)
end

local function move(self, elapsed)
	local kit = self.kit
	local tween = kit.tween
	if not tween then return end
	tween.at = tween.at + elapsed / D.motion.seconds.base
	if tween.at >= 1 then return stop(self) end
	local left = 1 - tween.at
	kit.drawn = tween.to + (tween.from - tween.to) * left * left   -- eased out
	kit.bar:SetValue(kit.drawn)
end

-- Puts the fill where the values say: moving from where it is when both ends are known and somebody sees it.
local function fillBar(self)
	local kit = self.kit
	local low, high, value = values(kit.options)
	local from = kit.drawn
	local same = not (Client.IsSecret(low) or Client.IsSecret(high)) and low == kit.low and high == kit.high
	local hidden = Client.IsSecret(value)
	kit.low, kit.high = not Client.IsSecret(low) and low or nil, not Client.IsSecret(high) and high or nil
	kit.bar:SetMinMaxValues(low, high)
	if same and not hidden and from and from ~= value and Motion.On() and self:IsVisible() then
		kit.tween = { from = from, to = value, at = 0 }
		kit.bar:SetValue(from)
	else
		kit.tween = nil
		kit.drawn = not hidden and value or nil
		kit.bar:SetValue(value)
	end
end

-- --- the shield and the marks ------------------------------------------------------------------------------------------------

-- What a shield covers of the health and what the heals on their way will add to it, on the bar `length` long.
local function drawParts(self, length)
	local kit = self.kit
	local options = kit.options
	local low, high = values(options)
	local can = kit.variant.id == "health" and not Client.IsSecret(low) and low == 0
	for name, part in pairs({ absorb = Absorb, incoming = Incoming }) do
		if can and options[name] ~= nil then
			if not kit[name] then
				kit[name] = part.New(kit.bar)
				if name == "incoming" then dye(self) end
			end
			kit[name]:Draw(length, high, options[name])
		elseif kit[name] then
			kit[name]:Hide()
		end
	end
end

-- Draws the marks on the bar `length` long and `height` high, `y` from the top, with their worth from `under`. Gives the room that takes.
local function drawMarks(self, length, y, height, under)
	local kit = self.kit
	local options, size = kit.options, kit.options.size
	local low, high = values(options)
	if not options.marks or kit.variant.id ~= "health" or Client.IsSecret(low) or low ~= 0 then
		if kit.marks then kit.marks:Hide() end
		return 0
	end
	kit.marks = kit.marks or Marks.New(self)
	if kit.within then
		return kit.marks:Draw({ size = size, x = 0, y = y, length = length, height = math.max(height * kit.within.marks, 1) }, high, kit.most, options.large)
	end
	local edge = D.line.edge   -- the line of the bar stays whole
	return kit.marks:Draw({ size = size, x = 0, y = y + edge, length = length, height = math.max(height - 2 * edge, 1), left = 0, under = under },
		high, kit.most, options.large)
end

-- --- drawn --------------------------------------------------------------------------------------------------------------------

local function layout(self)
	local kit = self.kit
	local options = kit.options
	local measures = Theme.Size("statusBar", options.size)
	local height = options.height or measures.height + Theme.ThickerBar()
	local room = (Registry.Room(self))
	kit.room = room
	local width = options.width or room or DEFAULT
	Theme.Font(kit.number, measures.font or "number-small", options.size)

	local words = figure(options)
	if not Client.IsSecret(words) and words == "" then words = nil end
	local number, back = kit.number, kit.back
	number:SetShown(words ~= nil)
	number:SetWidth(0)
	number:ClearAllPoints()
	local wide, tall, inside = 0, 0, false
	if words ~= nil then
		Theme.SetText(number, words)
		local hidden = Client.IsSecret(words)
		wide = hidden and HIDDEN or math.ceil(Client.Plain(number:GetStringWidth(), HIDDEN))
		tall = math.ceil(Client.Plain(number:GetStringHeight(), 12))
		inside = measures.font ~= nil and (hidden or wide + 3 * PAD <= width)
		if not inside then
			local most = math.max(width - SHORTEST - GAP, 1)
			if hidden or wide > most then
				wide = math.min(wide, most)
				number:SetWidth(wide)
			end
		end
	end
	back:SetShown(words ~= nil and inside)

	local beside = words ~= nil and not inside
	local bar = beside and math.max(width - wide - GAP, 1) or width
	local total = beside and math.max(height, tall) or height
	kit.bar:ClearAllPoints()
	kit.bar:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -(total - height) / 2)
	kit.bar:SetSize(bar, height)
	kit.ground:ClearAllPoints()
	kit.ground:SetAllPoints(kit.bar)
	if inside then
		number:SetPoint("RIGHT", kit.bar, "RIGHT", -2 * PAD, 0)
		back:ClearAllPoints()
		back:SetPoint("TOPLEFT", number, "TOPLEFT", -PAD, 0)
		back:SetPoint("BOTTOMRIGHT", number, "BOTTOMRIGHT", PAD, 0)
	elseif beside then
		number:SetPoint("RIGHT", self, "TOPLEFT", width, -total / 2)
	end
	drawParts(self, bar)
	Registry.Resize(self, width, total + drawMarks(self, bar, (total - height) / 2, height, total))
end

local function paint(self)
	local kit = self.kit
	local plain = kit.variant.id == "plain"
	Theme.Fill(kit.ground, kit.within and kit.within.ground or plain and "surface-3" or "vital-back")
	dye(self)
	Theme.Tint(kit.edge, plain and "border-strong" or "health-edge")
	Theme.Fill(kit.back, "surface-1")
	Theme.Text(kit.number, "text-1")
end

local StatusBar = {}

function StatusBar:Within(how)
	self.kit.within = how
	self.kit.edge:SetShown(how == nil)
	layout(self)
	paint(self)
end

function StatusBar:Dye(red, green, blue)
	self.kit.dye = green ~= nil and { red, green, blue } or red
	dye(self)
end

Registry.Add({
	name = "StatusBar", family = "Game",
	variants = { { id = "health" }, { id = "resource" }, { id = "experience" }, { id = "shield" }, { id = "plain" } },
	sizes = { "sm", "md" },
	options = {
		value = { kind = "number", hidden = true },
		min = { kind = "number", hidden = true, usual = 0 },
		max = { kind = "number", hidden = true, usual = 100 },
		power = { kind = "choice", values = POWERS },
		format = { kind = "call" },
		text = { kind = "text" },
		absorb = { kind = "number", hidden = true },
		incoming = { kind = "number", hidden = true },
		marks = { kind = "flag", usual = false },
		large = { kind = "flag", usual = false },
		width = { kind = "number", least = 0 },
		height = { kind = "number", least = 1 },
	},
}, StatusBar, {
	build = function(self)
		local kit = self.kit
		kit.ground = self:CreateTexture(nil, "BACKGROUND")
		kit.bar = CreateFrame("StatusBar", nil, self)
		kit.bar:SetStatusBarTexture(Client.WHITE)
		kit.bar:GetStatusBarTexture():SetDrawLayer("ARTWORK", Absorb.LAYER)
		kit.edge = Theme.Edge(kit.bar, "bar", "health-edge", D.line.edge)
		kit.over = CreateFrame("Frame", nil, self)
		kit.over:SetAllPoints()
		kit.back = kit.over:CreateTexture(nil, "ARTWORK")
		kit.number = kit.over:CreateFontString(nil, "OVERLAY")
		kit.number:SetWordWrap(false)
		kit.number:SetMaxLines(1)
		kit.number:SetJustifyH("RIGHT")
		Theme.Font(kit.number, "number-small")
	end,
	fill = function(self, options, changed)
		local kit = self.kit
		kit.over:SetFrameLevel(self:GetFrameLevel() + 3)   -- over the bar and its line
		if changed.max then kit.most = (kit.most or 0) + 1 end   -- maybe another health, also of who has the bar now
		if changed.value or changed.min or changed.max then fillBar(self) end
		layout(self)
	end,
	paint = paint,
	look = function(self)
		if not Motion.On() then stop(self) end
		layout(self)
	end,
	scripts = {
		OnUpdate = move,
		OnHide = stop,
		OnSizeChanged = function(self)
			if not self.kit.options.width and Registry.Room(self) ~= self.kit.room then layout(self) end
		end,
	},
	clear = function(self)
		local kit = self.kit
		kit.tween, kit.drawn, kit.low, kit.high, kit.within, kit.dye = nil, nil, nil, nil, nil, nil
		kit.edge:Show()
		if kit.marks then kit.marks:Hide() end
		if kit.absorb then kit.absorb:Hide() end
		if kit.incoming then kit.incoming:Hide() end
		Theme.SetText(kit.number, nil)
	end,
})
