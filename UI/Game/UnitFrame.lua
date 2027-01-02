-- Component: the frame of a unit (family Game): a member of a group, the larger one of yourself, your target and your focus, the small one of a
-- pet. Lua 5.1. GPL-3.0. Written for the kit, from the drawing the owner approved (docs/look.md, "The frame of a unit").
--
--   local frame = Kit.Widgets.UnitFrame(button, { variant = "member", width = 112, height = 72 })
--   Kit.Units.Give(frame, "party1")             all of it, when who it is or its greatest health changes
--   Kit.Units.Give(frame, "party1", "health")   what moves, and "resource" (Units.lua)
--
-- It is told what to show and asks the game nothing, so made-up values do too. Nor is it pressed: it lies on the protected button of the addon,
-- whose click chooses the unit. It is as large as `width` and `height` say, or USUAL, and every measure follows from them.
--
-- From the top: a dark strip for what harms, the health with its marks along the top and the words along the bottom, the resource, a dark strip
-- for what helps (EffectStrips.lua). `main` has a square as high as itself before them, with who it is and the level; `pet` has only the health and
-- the resource.
--
-- The effects of a unit of the game come with Kit.Effects.Follow(frame, unit, how), which asks the game. Told ones are lists: `harmful` of kinds,
-- "magic", "curse", "poison" or "disease"; `helpful` of pictures; `heals`, those of the player, of { texture = file, duration = object of the client }.
-- `lacking` is the picture of an effect the unit should have and has not: before the others, in gold, and with `lackingEdge` a gold line around the
-- frame too. It is not said of who is dead, `away` or out of range.
--
-- The health is a StatusBar: `value`, `max`, `absorb` and `incoming` may be hidden, as there. `colours` says how it is coloured: "relation" by whose it is
-- (`power`), "class" by the `class` of a player, "wounds" by how much is left. Only you and your friends change: an enemy always has the colour of
-- who it is. A hidden health has the colour that `byCurve(curve)` gives, three numbers the game may hide, and without it that of the relation.
--
-- `number`: "none", "missing", "current" or "both" (now and the greatest, and the resource on its bar); without it "both" in `main`, else "none".
-- What is missing is computed when the health can be read; else it is `missing`, as the game gives it. `format(amount)` writes an amount, else the
-- client shortens it. `inRange` false, or hidden and false, fades the frame; `dead` makes it grey and faded, and wins. `flagged`: whether the
-- player is flagged for PvP, where the game hides it: then both signs are there, and the game shows one. The sign of the `role` is white and
-- filled, and only its outline for who is dead or `away`, farther than 100 yards (the owner, 2026-12-29). A boss, told by `who` or by `power`, has
-- its level in violet whatever the number (the owner, 2027-01-02).
local _, ns = ...
local Kit = ns.Kit
local D, Client, EffectStrips, LevelScale, Registry = Kit.ThemeData, Kit.Client, Kit.EffectStrips, Kit.LevelScale, Kit.Registry
local Settings, Theme, Widgets, WoundScale = Kit.Settings, Kit.Theme, Kit.Widgets, Kit.WoundScale

local USUAL = { member = { 112, 72 }, main = { 275, 86 }, pet = { 112, 26 } }
local LARGE, LARGE_PET = 64, 23   -- from this height the lines and the words are the larger ones
local EDGE, GAP, SIDE = 1, 1, 3   -- the line around it, the dark line between two parts, from the edge to the words
local MARKS = .42                 -- the long marks, as a part of the height of the health
local HARMFUL, HELPFUL = { part = .20, least = 9 }, { part = .23, least = 10 }
local ICON, UNDER = .535, .05     -- in the square: who it is, and from it to the level, as parts of its side

local POWERS = { "self", "ally", "neutral", "hostile", "boss", "tapped", "unknown" }
local CLASSES = { "warrior", "paladin", "hunter", "rogue", "priest", "shaman", "mage", "warlock", "druid" }

local function round(number) return math.floor(number + .5) end
local function readable(value) return value ~= nil and not Client.IsSecret(value) end
local function isMain(self) return self.kit.variant.id == "main" end
local function isPet(self) return self.kit.variant.id == "pet" end

-- --- the words -----------------------------------------------------------------------------------------------------------------

-- An amount in words. A `format` that computes with a hidden one raises: then the client writes it.
local function said(options, amount)
	if options.format then
		local ok, words = pcall(options.format, amount)
		if ok and words ~= nil then return words end
	end
	return Client.Short(amount)
end

local function missing(options)
	local value, most = options.value, options.max
	if readable(value) and readable(most) then
		return most > value and "-" .. said(options, most - value) or nil
	end
	if options.missing == nil then return end
	if options.format and Client.IsSecret(options.missing) then return ("-%s"):format(said(options, options.missing)) end
	return Client.Missing(options.missing)
end

local function kindOf(self) return self.kit.options.number or isMain(self) and "both" or "none" end

-- The words at the end of the health, or nothing.
local function figure(self)
	local options, kind = self.kit.options, kindOf(self)
	if options.dead then return Settings.Text("KIT_DEAD") end
	if kind == "missing" then return missing(options) end
	if kind == "none" or options.value == nil then return end
	if kind == "current" then return said(options, options.value) end
	return ("%s / %s"):format(said(options, options.value), said(options, options.max))
end

-- Puts `words` in `text`, at most `most` wide when they can be read, and hides it without any. Gives whether there are some.
local function write(text, words, most)
	local some = words ~= nil and (Client.IsSecret(words) or words ~= "")
	Theme.SetText(text, some and words or nil)
	text:SetShown(some)
	text:SetWidth(0)
	if some and most and Client.Plain(text:GetStringWidth(), 0) > most then text:SetWidth(most) end
	return some
end

local function writeNumbers(self)
	local kit = self.kit
	local options, name, number = kit.options, kit.name, kit.number
	local some = write(number, figure(self), kit.room)
	-- the name takes the rest, and the client cuts it: it ends where the number begins, whose width may be hidden
	name:ClearAllPoints()
	name:SetPoint("LEFT", kit.row, "LEFT", kit.begins, 0)
	if some then
		name:SetPoint("RIGHT", number, "LEFT", -SIDE, 0)
	else
		name:SetPoint("RIGHT", kit.row, "RIGHT", -SIDE, 0)
	end
	local amount = options.resourceValue
	local shown = isMain(self) and options.resource and not options.dead and kindOf(self) == "both" and amount ~= nil
	write(kit.left, shown and said(options, amount) or nil)
end

-- --- the colours ---------------------------------------------------------------------------------------------------------------

-- The colour of the health now.
local function dye(self)
	local options, health = self.kit.options, self.kit.health
	if options.dead then return health:Dye("health-dead") end
	local friend = options.power == "self" or options.power == "ally"
	if friend and options.colours == "class" and options.class then return health:Dye("class-" .. options.class) end
	if friend and options.colours == "wounds" then
		local value, most = options.value, options.max
		if readable(value) and readable(most) then
			if most > 0 then return health:Dye(WoundScale.Colour(value / most)) end
		elseif options.byCurve then
			local curve = WoundScale.Curve()
			local ok, r, g, b = pcall(options.byCurve, curve)
			if curve and ok and r ~= nil and g ~= nil and b ~= nil then return health:Dye(r, g, b) end
		end
	end
	health:Dye()
end

-- The square: who it is, and the level, in the colour of the steps; that of the player is always yellow, and that of a boss violet. Where a level
-- cannot be judged its number is a light grey: the grey it has over a unit cannot be read on every ground of here.
local function paintSquare(self)
	local kit = self.kit
	local options, square = kit.options, kit.square
	local tone = D.healthColours[options.dead and "tapped" or options.power]
	Theme.Fill(square.ground, "vital-back")
	Theme.Fill(square.veil, tone, D.veils.square)
	Theme.Tint(square.who, tone)
	Theme.Tint(square.pvp, tone)
	if square.pvp:IsShown() then   -- after the colour, which has an alpha of its own
		square.who:SetAlphaFromBoolean(options.flagged, 0, 1)
		square.pvp:SetAlphaFromBoolean(options.flagged, 1, 0)
	end
	-- `who` says a boss whatever it is to the player; `power` only one that can be fought, and is enough for who is told no `who`
	local boss = options.who == "boss" or options.power == "boss"
	local token = LevelScale.Tokens(LevelScale.Difference(options.level, options.ownLevel), options.power == "self", boss)
	if options.dead or token == D.levelScale.hidden[1] then token = "health-worth" end
	Theme.Text(square.level, token)
end

local function paint(self)
	local kit = self.kit
	Theme.Fill(kit.ground, "vital-back")
	Theme.Tint(kit.disc, "vital-back")
	for _, text in ipairs({ kit.name, kit.number, kit.left }) do Theme.Text(text, "health-text") end
	if isMain(self) then paintSquare(self) end
end

-- --- the places ----------------------------------------------------------------------------------------------------------------

local function between(strip, height) return math.max(strip.least, round(strip.part * height)) end

-- Who it is and the level, in a square of `side`; a level alone is in the middle.
local function placeSquare(self, side, size)
	local kit = self.kit
	local options, square = kit.options, kit.square
	local signs = D.healthSigns.who
	local who, level = options.who, square.level
	local icon, gap = round(side * ICON), round(side * UNDER)
	square.frame:SetSize(side, side)
	Theme.Font(level, "unit-level", size)
	Theme.SetText(level, options.level and options.level > 0 and tostring(options.level) or "??")
	local tall = math.ceil(Client.Plain(level:GetStringHeight(), 22))
	local both = who == "player" and options.flagged ~= nil
	square.who:SetShown(who ~= nil)
	square.pvp:SetShown(both)
	level:ClearAllPoints()
	if not who then
		level:SetPoint("CENTER")
		return
	end
	local top = math.max((side - icon - gap - tall) / 2, 1)
	for _, one in ipairs({ { square.who, signs[who] }, { square.pvp, signs.pvp } }) do
		Theme.Icon(one[1], one[2], icon, true)
		one[1]:SetPoint("TOP", square.frame, "TOP", 0, -top)
	end
	level:SetPoint("TOP", square.frame, "TOP", 0, -(top + icon + gap))
end

-- The sign before the name: the role of a member on a disc of its colour, that of a pet on a dark one. Gives where the name begins.
local function placeSign(self, side)
	local kit = self.kit
	local role, pet = not isPet(self) and kit.options.role, isPet(self)
	local some = role or pet
	kit.disc:SetShown(some and true or false)
	kit.inner:SetShown(role and true or false)
	kit.sign:SetShown(some and true or false)
	if not some then return SIDE end
	kit.disc:SetSize(side, side)
	kit.inner:SetSize(side - 2, side - 2)
	if role then Theme.Tint(kit.inner, kit.options.dead and "health-dead" or "role-" .. role) end
	Theme.Icon(kit.sign, role and D.signs["role-" .. role] or "pets", side - 5, role and not (kit.options.dead or kit.options.away))
	Theme.Tint(kit.sign, role and "on-role" or "health-text")
	return SIDE + side + SIDE
end

local function bar(self, options)
	options.size = "sm"
	return Widgets.StatusBar(self.kit.body, options)
end

-- A bar of the frame in its place, `y` from the top.
local function put(self, one, y, width, height)
	one:ClearAllPoints()
	one:SetPoint("TOPLEFT", self.kit.body, "TOPLEFT", EDGE, -y)
	one:Set({ width = width, height = height })
end

local function layout(self)
	local kit = self.kit
	local options, usual = kit.options, USUAL[kit.variant.id]
	local width, height = options.width or usual[1], options.height or usual[2]
	local main, pet = isMain(self), isPet(self)
	local size = height >= (pet and LARGE_PET or LARGE) and "md" or "sm"
	Registry.Resize(self, width, height)

	-- the line of the square and that of the frame are one line
	local pixel = Client.Pixel(self)
	local before = main and height - pixel or 0
	kit.body:ClearAllPoints()
	kit.body:SetPoint("TOPLEFT", kit.all, "TOPLEFT", before, 0)
	kit.body:SetSize(math.max(width - before, 1), height)
	kit.square.frame:SetShown(main)
	if main then placeSquare(self, height, size) end
	kit.chosen:SetShown(options.chosen)
	kit.chosen:ClearAllPoints()
	kit.chosen:SetPoint("TOPLEFT", -D.line.chosen * pixel, D.line.chosen * pixel)
	kit.chosen:SetPoint("BOTTOMRIGHT", D.line.chosen * pixel, -D.line.chosen * pixel)

	local inner = math.max(width - before - 2 * EDGE, 1)
	local harmful, helpful = pet and 0 or between(HARMFUL, height), pet and 0 or between(HELPFUL, height) + 1
	local thin = 0
	if options.resource then
		thin = (main and 12 * height / usual[2] or size == "md" and (pet and 4 or 5) or pet and 2 or 3) + Theme.ThickerBar()
		thin = math.max(round(thin), 1)
	end
	local top = EDGE + harmful + GAP
	local bottom = EDGE + helpful + (thin > 0 and thin or 0) + GAP
	local high = math.max(height - top - bottom, 1)
	put(self, kit.health, top, inner, high)
	kit.health:Set({ size = size, marks = options.marks and not pet and not options.dead, large = options.large })
	kit.resource:SetShown(thin > 0)
	if thin > 0 then put(self, kit.resource, height - EDGE - helpful - thin, inner, thin) end
	for _, one in ipairs({ { kit.harmful, EDGE, harmful }, { kit.helpful, height - EDGE - helpful, helpful } }) do
		one[1]:SetShown(not pet)
		one[1]:ClearAllPoints()
		one[1]:SetPoint("TOPLEFT", kit.body, "TOPLEFT", EDGE, -one[2])
		one[1]:SetSize(inner, math.max(one[3], 1))
	end
	kit.effects:Draw(options, inner, not pet and { harmful = harmful, helpful = helpful - 1 } or nil)

	-- the words, in one row: at the bottom of the health, or in the middle of that of a pet
	for _, text in ipairs({ kit.name, kit.number }) do Theme.Font(text, "unit-name", size) end
	Theme.Font(kit.left, "unit-name", "sm")
	local font = D.type["unit-name"]
	local side = math.min(round((size == "sm" and font.sm or font.size) * Theme.Now("textSize") / 100) + 3, math.max(high, 8))
	kit.row:ClearAllPoints()
	kit.row:SetPoint("BOTTOMLEFT", kit.health, "BOTTOMLEFT")
	kit.row:SetSize(inner, pet and high or side)
	kit.begins = placeSign(self, side)
	kit.room = math.max(inner - kit.begins - SIDE, 1)
	kit.left:ClearAllPoints()
	kit.left:SetPoint("RIGHT", kit.resource, "RIGHT", -SIDE, 0)
	Theme.SetText(kit.name, options.text)
	kit.name:SetShown(options.text ~= nil)
	writeNumbers(self)
end

-- --- what is shown -------------------------------------------------------------------------------------------------------------

-- The values, to the two bars. A hidden greatest health is given only when it may be another one: the marks are placed again for it.
local function feed(self, all, changed)
	local kit = self.kit
	local options = kit.options
	if options.dead then
		kit.health:Set({ value = 1, max = 1 })
		Registry.Pass({}, kit.health, "absorb", "incoming")
	elseif all or changed.max or changed.dead then
		Registry.Pass(options, kit.health, "value", "max", "absorb", "incoming")
	else
		Registry.Pass(options, kit.health, "value", "absorb", "incoming")
	end
	if options.dead then
		kit.resource:Set({ value = 0, max = 1 })
	else
		kit.resource:Set({ max = options.resourceMax or 100 })
		kit.resource:Set("value", options.resourceValue)
	end
end

local function fade(self)
	local options, all = self.kit.options, self.kit.all
	local near = options.inRange
	if options.dead then
		all:SetAlpha(D.veils.dead)
	elseif near == nil then
		all:SetAlpha(1)
	elseif Client.IsSecret(near) then
		all:SetAlphaFromBoolean(near, 1, D.veils.far)
	else
		all:SetAlpha(near and 1 or D.veils.far)
	end
end

-- The levels, from the frame up: the bars with their marks, the words and the effects, what lacks (EffectStrips.lua), the line of the chosen one.
local function levels(self)
	local kit = self.kit
	local level = self:GetFrameLevel()
	for frame, over in pairs({ [kit.all] = 1, [kit.body] = 2, [kit.square.frame] = 2, [kit.edge] = 3, [kit.square.edge] = 3, [kit.health] = 3,
		[kit.resource] = 3, [kit.over] = 8, [kit.harmful] = 8, [kit.helpful] = 8, [kit.chosen] = 20 }) do
		Client.SetLevel(frame, level + over)
	end
end

local MOVING = { value = true, missing = true, absorb = true, incoming = true, resourceValue = true, byCurve = true }

-- Whether only what moves changed: then nothing is placed or painted again but that.
local function onlyMoved(changed)
	local some = false
	for name in pairs(changed) do
		if not MOVING[name] then return false end
		some = true
	end
	return some
end

local function square(parent)
	local frame = CreateFrame("Frame", nil, parent)
	frame:SetPoint("TOPLEFT")
	local out = { frame = frame, ground = frame:CreateTexture(nil, "BACKGROUND"), veil = frame:CreateTexture(nil, "BACKGROUND", nil, 1),
		who = frame:CreateTexture(nil, "ARTWORK"), pvp = frame:CreateTexture(nil, "ARTWORK", nil, 1),
		level = frame:CreateFontString(nil, "OVERLAY") }
	out.ground:SetAllPoints()
	out.veil:SetAllPoints()
	out.edge = Theme.Edge(frame, "bar", "health-edge", D.line.edge)
	return out
end

local function line(parent, justify)
	local text = parent:CreateFontString(nil, "OVERLAY")
	text:SetWordWrap(false)
	text:SetMaxLines(1)
	text:SetJustifyH(justify)
	Theme.Font(text, "unit-name")
	return text
end

Registry.Add({
	name = "UnitFrame", family = "Game",
	variants = { { id = "member" }, { id = "main" }, { id = "pet" } },
	options = {
		text = { kind = "text" },
		power = { kind = "choice", values = POWERS, usual = "self" },
		value = { kind = "number", hidden = true },
		max = { kind = "number", hidden = true, usual = 100 },
		missing = { kind = "number", hidden = true },
		absorb = { kind = "number", hidden = true },
		incoming = { kind = "number", hidden = true },
		marks = { kind = "flag", usual = true },
		large = { kind = "flag", usual = false },
		resource = { kind = "choice", values = { "mana", "rage", "energy" } },
		resourceValue = { kind = "number", hidden = true },
		resourceMax = { kind = "number", hidden = true, usual = 100 },
		number = { kind = "choice", values = { "none", "missing", "current", "both" } },
		format = { kind = "call" },
		colours = { kind = "choice", values = { "relation", "class", "wounds" }, usual = "relation" },
		class = { kind = "choice", values = CLASSES },
		byCurve = { kind = "call" },
		role = { kind = "choice", values = { "tank", "healer", "damage" } },
		who = { kind = "choice", values = { "player", "pvp", "rare", "elite", "boss" } },
		flagged = { kind = "flag", hidden = true },
		level = { kind = "number" },
		ownLevel = { kind = "number" },
		inRange = { kind = "flag", hidden = true },
		away = { kind = "flag", usual = false },
		dead = { kind = "flag", usual = false },
		chosen = { kind = "flag", usual = false },
		harmful = { kind = "list" },
		helpful = { kind = "list" },
		heals = { kind = "list" },
		lacking = { kind = "text" },
		lackingEdge = { kind = "flag", usual = false },
		width = { kind = "number", least = 1 },
		height = { kind = "number", least = 1 },
	},
}, {}, {
	build = function(self)
		local kit = self.kit
		kit.all = CreateFrame("Frame", nil, self)
		kit.all:SetAllPoints()
		kit.square = square(kit.all)
		kit.body = CreateFrame("Frame", nil, kit.all)
		kit.ground = kit.body:CreateTexture(nil, "BACKGROUND")
		kit.ground:SetAllPoints()
		kit.edge = Theme.Edge(kit.body, "bar", "health-edge", D.line.edge)
		kit.harmful, kit.helpful = CreateFrame("Frame", nil, kit.body), CreateFrame("Frame", nil, kit.body)
		kit.over = CreateFrame("Frame", nil, kit.body)
		kit.over:SetAllPoints()
		kit.row = CreateFrame("Frame", nil, kit.over)
		kit.disc, kit.inner = kit.over:CreateTexture(nil, "ARTWORK"), kit.over:CreateTexture(nil, "ARTWORK", nil, 1)
		kit.sign = kit.over:CreateTexture(nil, "ARTWORK", nil, 2)
		kit.disc:SetPoint("LEFT", kit.row, "LEFT", SIDE, 0)
		for _, disc in ipairs({ kit.disc, kit.inner }) do Theme.Shape(disc, "circle") end
		for _, one in ipairs({ kit.inner, kit.sign }) do one:SetPoint("CENTER", kit.disc, "CENTER") end
		kit.name, kit.number, kit.left = line(kit.over, "LEFT"), line(kit.over, "RIGHT"), line(kit.over, "RIGHT")
		kit.number:SetPoint("RIGHT", kit.row, "RIGHT", -SIDE, 0)
		kit.effects = EffectStrips.New(kit.all, { harmful = kit.harmful, helpful = kit.helpful })
		kit.chosen = Theme.Edge(self, "bar", "control-active", D.line.chosen)
	end,
	fill = function(self, options, changed)
		local kit = self.kit
		kit.light = onlyMoved(changed)
		local new = not kit.health
		if new then
			kit.health, kit.resource = bar(self, {}), bar(self, { variant = "resource" })
			kit.health:Within({ ground = "health-trough", marks = MARKS })
			kit.resource:Within({ ground = "health-trough" })
		end
		if kit.light then
			feed(self, false, changed)
			writeNumbers(self)
		else
			levels(self)
			Registry.Pass(options, kit.health, "power")
			if options.resource then kit.resource:Set("power", options.resource) end
			feed(self, new, changed)
			layout(self)
			fade(self)
		end
		dye(self)
	end,
	look = function(self, changed)
		if changed.harmIcons then self.kit.effects:Choose() end
	end,
	paint = function(self)
		if not self.kit.light then paint(self) end
	end,
	look = function(self)
		layout(self)
		dye(self)
		if isMain(self) then paintSquare(self) end
	end,
	clear = function(self)
		local kit = self.kit
		kit.effects:Clear()
		kit.health:Release()
		kit.resource:Release()
		kit.health, kit.resource, kit.light = nil, nil, nil
		for _, text in ipairs({ kit.name, kit.number, kit.left }) do Theme.SetText(text, nil) end
	end,
})
