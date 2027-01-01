-- What is in the two strips of a UnitFrame (docs/look.md, "The frame of a unit"): a part that it holds, not a component. Lua 5.1. GPL-3.0. Written for
-- the kit, from the drawing the owner approved. The questions to the game are in Effects.lua.
--
-- Over the health, from the left: what harms and can be taken away, a dark sign on the colour of its kind. Under the resource: from the left what
-- helps, with its picture; from the right the heals of the player, each with a dark hand that covers the part of its time that has passed; and
-- before everything the effect that is lacking (Draw), which pulses in gold, with a gold line around the whole frame when it is asked.
--
-- What harms has two looks, the player's choice `harmIcons`: "signs", a dark sign on the colour of its kind, and "spells", the picture of the spell
-- with a line of that colour around it and the sign of the kind small in a corner, because a colour is never alone. An effect that is there more than
-- once says how many, from two on, at its bottom right: on the rows of the client it is the client that writes it.
--
-- There are two ways to fill them, with one look:
--   strips:Draw(options)        what the options of the frame say: `harmful`, `helpful`, `heals`; it asks nobody. For made-up effects
--   strips:Follow(unit, heals)  the client draws those of `unit` by itself, hidden or not (Client.AuraRow). `heals`: the numbers of the spells that go
--                               to the right when the player cast them
-- Rows are made and changed only out of a fight and while effects are not hidden. What could not be done waits: strips:Settle() does it, and gives
-- whether all is done; `strips.waits` says that something is left. A row that is not right yet is not shown. In a fight one goes to another unit, is shown and hidden: nothing else.
-- The other look of what harms is a row of its own, made when it is first chosen out of a fight; until then the one there is stays.
--
-- Nobody knows how many of the client's icons there are, so what does not fit cannot be left out by counting: the heals lie over the others, and
-- each has a dark ground as long as what is left of an icon that is half under it.
local _, ns = ...
local Kit = ns.Kit
local D, Class, Client, Media, Motion, Theme = Kit.ThemeData, Kit.Class, Kit.Client, Kit.Media, Kit.Motion, Kit.Theme

local EffectStrips = Class.New("EffectStrips")
Kit.EffectStrips = EffectStrips

local LINE, BETWEEN = 1, 1        -- around an icon, and from one to the next
local KIND_LINE = 1.5             -- around the picture of a spell that harms: the colour of its kind
local GOLD, GOLD_LINE = "guard-full", 2
local OVER = { heals = 4, alert = 8 }   -- levels over the strips

-- --- the look of one icon ------------------------------------------------------------------------------------------------------

-- As Theme.Fill, on a button of the client: nobody may touch one in a fight, so the theme does not remember it. These colours are the same in every
-- theme and palette.
local function plain(texture, token, opacity)
	local r, g, b = Theme.Colour(token)
	texture:SetTexture(Client.WHITE)
	Client.Colour(texture, r, g, b, opacity or 1)
end

local function inset(texture, by)
	texture:SetPoint("TOPLEFT", by, -by)
	texture:SetPoint("BOTTOMRIGHT", -by, by)
	return texture
end

-- How many times an effect is there, at the bottom right of `frame` and over the hand of its time. The colour is set by hand, as in `plain`: on a
-- button of the client nothing may be remembered. The client takes the font object, which follows the player's choice by itself.
local function counter(frame)
	local over = CreateFrame("Frame", nil, frame)
	over:SetAllPoints()
	over:SetFrameLevel(frame:GetFrameLevel() + 2)
	local text = over:CreateFontString(nil, "OVERLAY")
	Theme.Font(text, "bar-number", "sm")
	text:SetPoint("BOTTOMRIGHT", 1, 0)
	text:SetJustifyH("RIGHT")
	text:SetTextColor(Theme.Colour("health-text"))
	return text
end

-- Writes it on a square of ours: from two on. One the game hides goes to the client as it is.
local function write(text, times)
	if Client.IsSecret(times) then return text:SetText(times) end
	text:SetText(type(times) == "number" and times > 1 and times or "")
end

-- A dark square with something in it: `fill` is Theme.Fill or `plain`.
local function box(frame, fill)
	local ground = frame:CreateTexture(nil, "BACKGROUND")
	ground:SetAllPoints()
	fill(ground, "vital-back")
end

local function harm(frame, fill)
	box(frame, fill)
	local tone, sign = inset(frame:CreateTexture(nil, "BORDER"), LINE), inset(frame:CreateTexture(nil, "ARTWORK"), 1.5 * LINE)
	fill(tone, "vital-back")
	return tone, sign
end

local function picture(frame, fill)
	box(frame, fill)
	local icon, trim = inset(frame:CreateTexture(nil, "ARTWORK"), LINE), Client.TRIM
	icon:SetTexCoord(trim, 1 - trim, trim, 1 - trim)
	return icon
end

-- The picture of a spell that harms: `edge` is all of the square, for the colour of the kind; in the top left quarter a dark square for the sign.
local function real(frame, fill)
	local edge = frame:CreateTexture(nil, "BACKGROUND")
	edge:SetAllPoints()
	local icon, trim = inset(frame:CreateTexture(nil, "ARTWORK"), KIND_LINE), Client.TRIM
	icon:SetTexCoord(trim, 1 - trim, trim, 1 - trim)
	local corner, sign = frame:CreateTexture(nil, "ARTWORK", nil, 1), frame:CreateTexture(nil, "OVERLAY")
	corner:SetPoint("TOPLEFT")
	corner:SetPoint("BOTTOMRIGHT", frame, "CENTER", 1, -1)
	sign:SetAllPoints(corner)
	fill(edge, "vital-back")
	fill(corner, "vital-back")
	return edge, icon, sign
end

-- The hand of a clock that covers `icon` as time goes: dark is what has passed, from the top.
local function hand(frame, icon)
	local clock = CreateFrame("Cooldown", nil, frame, "CooldownFrameTemplate")
	clock:ClearAllPoints()
	clock:SetAllPoints(icon)
	clock:SetReverse(true)
	clock:SetDrawEdge(false)
	clock:SetDrawBling(false)
	clock:SetHideCountdownNumbers(true)
	local r, g, b = Theme.Colour("vital-back")
	clock:SetSwipeColor(r, g, b, D.veils.gone)
	return clock
end

-- The counter of a button of the client, which the client writes. `uncounted`: it took none, for a report.
local function count(self, button)
	if not Client.AuraCount(button, counter(button)) then self.uncounted = true end
end

-- What each kind of harm has, for the client: colours and pictures. `side`: that of the icon.
local function ofKinds(side)
	local colours, signs = {}, {}
	for kind, how in pairs(D.harms) do
		colours[kind] = { Theme.Colour(how[1]) }
		signs[kind] = { Media.Icon(how[2], true, side / Client.Pixel()) }
	end
	return colours, signs
end

-- --- the rows of the client -----------------------------------------------------------------------------------------------------

local ROWS = {
	harmful = {
		strip = "harmful", from = "LEFT", y = 0,
		groups = function() return { { filter = "HARMFUL", kinds = true } } end,
		dress = function(self, button, look)
			if look == "spells" then
				local edge, icon, sign = real(button, plain)
				local colours, signs = ofKinds(self.sides.harmful / 2)
				Client.AuraKind(button, edge, colours)
				button:SetIcon(icon)
				Client.AuraSign(button, sign, signs, colours)
			else
				local tone, sign = harm(button, plain)
				local colours, signs = ofKinds(self.sides.harmful)
				Client.AuraKind(button, tone, colours)
				Client.AuraSign(button, sign, signs, { Theme.Colour("on-state") })
			end
			count(self, button)
		end,
	},
	helpful = {
		strip = "helpful", from = "LEFT", y = 1,
		-- without heals of the player to put apart, one row of all: the client puts those of the player first
		groups = function(heals)
			if #heals == 0 then return { { filter = "HELPFUL" } } end
			return { { filter = "HELPFUL|PLAYER", without = heals }, { filter = "HELPFUL|!PLAYER" } }
		end,
		dress = function(self, button)
			button:SetIcon(picture(button, plain))
			count(self, button)
		end,
	},
	heals = {
		strip = "helpful", from = "RIGHT", y = 1,
		groups = function(heals) return #heals > 0 and { { filter = "HELPFUL|PLAYER", only = heals } } or nil end,
		dress = function(self, button)
			local icon = picture(button, plain)
			local under = button:CreateTexture(nil, "BACKGROUND", nil, -8)
			under:SetPoint("TOPLEFT", -self:Left(), 0)
			under:SetPoint("BOTTOMRIGHT")
			plain(under, "vital-back")
			self.unders[#self.unders + 1] = under
			button:SetIcon(icon)
			button:SetDurationCooldown(hand(button, icon))
			count(self, button)
		end,
	},
}
local ORDER = { "harmful", "helpful", "heals" }

-- `all`: the frame that is faded; `strips`: { harmful, helpful }, frames of it.
function EffectStrips.New(all, strips)
	return Class.Object(EffectStrips, { all = all, strips = strips, told = { harmful = {}, helpful = {}, heals = {} }, live = {}, spare = {},
		unders = {}, heals = {} })
end

-- What remains of the strip under the last whole icon from the right: of an icon from the left as much is seen beside it.
function EffectStrips:Left() return (self.inner - 1) % (self.sides.helpful + BETWEEN) end

function EffectStrips:Fit(strip)
	local least = strip == "helpful" and 3 or 1   -- as in the drawing
	return math.max(math.floor((self.inner - least) / (self.sides[strip] + BETWEEN)), 0)
end

-- Where a row of the client is: a frame of ours that cuts it, moved only when the row may change.
local function place(self, name)
	local how, one = ROWS[name], self.live[name]
	local side, x = self.sides[how.strip], name == "helpful" and self.lacking and self.sides.helpful + BETWEEN or 0
	local width = name == "heals" and self.inner - 2 or self:Fit(how.strip) * (side + BETWEEN) - BETWEEN - x
	local where = table.concat({ side, x, width }, " ")
	if one.where == where then return true end
	if not Client.AurasFree() then return false end
	one.where = where
	one.holder:ClearAllPoints()
	one.holder:SetPoint("TOP" .. how.from, how.from == "LEFT" and 1 + x or -1, -how.y)
	one.holder:SetSize(math.max(width, 1), side)
	return true
end

-- The row `name` shows what it has to, or is hidden. Gives whether nothing is left to do.
local function settle(self, name)
	local how, one = ROWS[name], self.live[name]
	local groups = self.unit and self.sides and how.groups(self.heals)
	if not groups or self.refused then
		if one then one.holder:Hide() end
		return true
	end
	-- The other look of what harms: its own row, out of a fight. A button that is dressed is not dressed again.
	local look, current = name == "harmful" and Theme.Now("harmIcons") or nil, true
	if one and one.look ~= look then
		if Client.AurasFree() then
			one.holder:Hide()
			self.spare[one.look] = one
			one = self.spare[look]
			self.spare[look], self.live[name] = nil, one
			if one then one.row:Again() end
		else
			current = false
		end
	end
	local fit, side = self:Fit(how.strip), self.sides[how.strip]
	local key = table.concat({ side, fit, name ~= "harmful" and table.concat(self.heals, " ") or "" }, " ")
	if not one then
		if not Client.AurasFree() then return false end
		local holder = CreateFrame("Frame", nil, self.strips[how.strip])
		holder:SetClipsChildren(true)
		if name == "heals" then holder:SetFrameLevel(holder:GetFrameLevel() + OVER.heals) end
		one = { holder = holder, look = look, row = Client.AuraRow(holder, how.from, function(button) how.dress(self, button, look) end) }
		if not one.row then
			holder:Hide()
			self.refused = true   -- this client has no such thing: nothing is shown, and it is not asked again
			return true
		end
		self.live[name] = one
	end
	if one.key == key and one.unit ~= self.unit then
		if one.row:Unit(self.unit) then one.unit = self.unit else one.key = nil end
	end
	if one.key ~= key then
		one.holder:Hide()
		if not Client.AurasFree() then return false end
		for _, under in ipairs(name == "heals" and self.unders or {}) do under:SetPoint("TOPLEFT", -self:Left(), 0) end
		if not one.row:Set(self.unit, groups, side, fit) then
			self.refused = true
			return true
		end
		one.key, one.unit = key, self.unit
	end
	local placed = place(self, name)
	one.holder:SetShown(one.where ~= nil)
	return placed and current
end

-- Does what waited. Gives whether all is done.
function EffectStrips:Settle()
	self.waits = false
	for _, name in ipairs(ORDER) do
		if not settle(self, name) then self.waits = true end
	end
	return not self.waits
end

function EffectStrips:Follow(unit, heals)
	self.unit, self.heals = unit, heals or {}
	return self:Settle()
end

-- The same name is another unit now.
function EffectStrips:Again()
	for _, one in pairs(self.live) do one.row:Again() end
end

function EffectStrips:Leave()
	self.unit = nil
	self:Settle()
end

-- What the client said when the rows were asked: for a report. Gives how many are made, how many buttons they have, whether it refused them, and
-- whether it refused to count on one.
function EffectStrips:Made()
	local rows, buttons = 0, 0
	for _, list in ipairs({ self.live, self.spare }) do
		for _, one in pairs(list) do rows, buttons = rows + 1, buttons + #one.row.buttons end
	end
	return rows, buttons, self.refused == true, self.uncounted == true
end

-- --- what the options say ---------------------------------------------------------------------------------------------------------

-- The square `i` of a list, made once.
local function told(self, name, i)
	local list = self.told[name]
	if not list[i] then
		local frame = CreateFrame("Frame", nil, self.strips[ROWS[name].strip])
		local square = { frame = frame }
		list[i] = square
		if name == "harmful" then   -- both looks, one of them seen
			square.signs, square.spells = CreateFrame("Frame", nil, frame), CreateFrame("Frame", nil, frame)
			square.signs:SetAllPoints()
			square.spells:SetAllPoints()
			square.tone, square.sign = harm(square.signs, Theme.Fill)
			square.edge, square.icon, square.mark = real(square.spells, Theme.Fill)
		else
			square.icon = picture(frame, Theme.Fill)
		end
		if name == "heals" then square.clock = hand(frame, square.icon) end
		square.count = counter(frame)
	end
	list[i].frame:Show()
	return list[i]
end

-- Shows the first `most` of `list` that `show(square, one)` takes, `at` icons from the end of the strip. Gives how many.
local function tell(self, name, list, most, at, show)
	local how, done = ROWS[name], 0
	local side = self.sides and self.sides[how.strip]
	for _, one in ipairs(self.sides and list or {}) do
		if done >= most then break end
		local square = told(self, name, done + 1)
		if show(square, one) then
			local x = 1 + (at + done) * (side + BETWEEN)
			square.frame:ClearAllPoints()
			square.frame:SetPoint("TOP" .. how.from, how.from == "LEFT" and x or -x, -how.y)
			square.frame:SetSize(side, side)
			done = done + 1
		end
	end
	for i = done + 1, #self.told[name] do self.told[name][i].frame:Hide() end
	return done
end

local function shown(icon, file) return Client.Picture(icon, file) or not Client.IsSecret(file) and Client.Picture(icon, Client.MISSING) end

-- --- what is lacking -----------------------------------------------------------------------------------------------------------------

local function buildAlert(self)
	local alert = { frame = CreateFrame("Frame", nil, self.all) }
	alert.frame:SetAllPoints()
	alert.square = CreateFrame("Frame", nil, alert.frame)
	alert.icon = picture(alert.square, Theme.Fill)
	alert.line = Theme.Edge(alert.square, "bar", GOLD, LINE)
	alert.around = Theme.Edge(alert.frame, "bar", GOLD, GOLD_LINE)
	self.alert = alert
	return alert
end

-- Whether the effect that is lacking is said: not of who is dead or too far. Where the game hides whether a unit is near, the client shows it or not.
local function lack(self, options)
	local file, near = options.lacking, options.inRange
	local hidden = Client.IsSecret(near)
	local some = self.sides ~= nil and (Client.IsSecret(file) or file ~= nil) and not options.dead and not options.away and (hidden or near ~= false)
	self.lacking = some
	local alert = self.alert or some and buildAlert(self)
	if not alert then return end
	alert.frame:SetShown(some)
	if not some then
		alert.pulses = nil
		return Motion.StopPulse(alert.square)
	end
	Client.SetLevel(alert.frame, self.strips.helpful:GetFrameLevel() + OVER.alert)
	if hidden then alert.frame:SetAlphaFromBoolean(near, 1, 0) else alert.frame:SetAlpha(1) end
	alert.square:ClearAllPoints()
	alert.square:SetPoint("TOPLEFT", self.strips.helpful, "TOPLEFT", 1, -1)
	alert.square:SetSize(self.sides.helpful, self.sides.helpful)
	shown(alert.icon, file)
	-- one pixel on the line of the frame and one outside it
	local pixel = Client.Pixel(alert.frame)
	alert.around:SetShown(options.lackingEdge)
	alert.around:ClearAllPoints()
	alert.around:SetPoint("TOPLEFT", -pixel, pixel)
	alert.around:SetPoint("BOTTOMRIGHT", pixel, -pixel)
	-- with the animations off it is there, whole: a pulse that stands still would be a pale gold
	if Motion.On() == (alert.pulses == true) then return end
	alert.pulses = Motion.On()
	if alert.pulses then Motion.Pulse(alert.square) else Motion.StopPulse(alert.square) end
end

-- One that is told: what it is, and of a table what else it says.
local function parts(one, first)
	if Client.IsSecret(one) or type(one) ~= "table" then return one end
	return one[first], one.count, one.texture
end

-- `inner`: the width of the strips. `sides`: { harmful, helpful }, the side of an icon in each; nothing in a frame without strips.
function EffectStrips:Draw(options, inner, sides)
	self.options, self.inner, self.sides = options, inner, sides
	lack(self, options)
	local spells = Theme.Now("harmIcons") == "spells"
	tell(self, "harmful", options.harmful, sides and self:Fit("harmful") or 0, 0, function(square, one)
		local kind, times, file = parts(one, "kind")
		local how = not Client.IsSecret(kind) and D.harms[kind]
		if not how then return false end
		square.signs:SetShown(not spells)
		square.spells:SetShown(spells)
		if spells then
			Theme.Fill(square.edge, how[1])
			if file == nil or not shown(square.icon, file) then shown(square.icon, Client.MISSING) end
			Theme.Icon(square.mark, how[2], sides.harmful / 2, true)
			Theme.Tint(square.mark, how[1])
		else
			Theme.Fill(square.tone, how[1])
			Theme.Icon(square.sign, how[2], sides.harmful, true)
			Theme.Tint(square.sign, "on-state")
		end
		write(square.count, times)
		return true
	end)
	local first = self.lacking and 1 or 0
	local room = sides and self:Fit("helpful") - first or 0
	local heals = tell(self, "heals", options.heals, room, 0, function(square, one)
		if type(one) ~= "table" or not shown(square.icon, one.texture) then return false end
		write(square.count, one.count)
		if one.duration == nil or not pcall(square.clock.SetCooldownFromDurationObject, square.clock, one.duration, true) then square.clock:Clear() end
		return true
	end)
	tell(self, "helpful", options.helpful, room - heals, first, function(square, one)
		local file, times = parts(one, "texture")
		write(square.count, times)
		return shown(square.icon, file)
	end)
	self:Settle()
end

-- The player chose another look for what harms.
function EffectStrips:Choose()
	if self.options then self:Draw(self.options, self.inner, self.sides) end
end

-- Another one will have the frame.
function EffectStrips:Clear()
	self:Leave()
	for _, list in pairs(self.told) do
		for _, square in ipairs(list) do square.frame:Hide() end
	end
	if self.alert then
		Motion.StopPulse(self.alert.square)
		self.alert.pulses = nil
		self.alert.frame:Hide()
	end
	self.lacking, self.options = nil, nil
end
