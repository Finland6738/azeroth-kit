-- Component: what somebody is casting (family Game). Lua 5.1. GPL-3.0. The look is that of the drawing the owner approved (docs/look.md, "The bar of the
-- cast"); its four signs and the way they are chosen when the game hides the answer are from UI/PlateParts.lua of Azeroth Threatwarden, same
-- owner, GPL-3.0.
--
--   local bar = Kit.Widgets.CastBar(parent)
--   bar:Under(frame)                     under a UnitFrame, or any other frame, and as wide as it
--   Kit.Casts.Follow(bar, "target")      what the target casts, as it goes on (Casts.lua). Kit.Casts.Leave(bar) ends it
--
-- It is told what to show and asks the game nothing, so made-up casts do too. `casting` is "cast", whose fill grows, or "channel", whose fill goes
-- down; without it nothing is seen, but the bar keeps its place. Who wants none hides it, or makes none: it is no part of a UnitFrame and is not
-- protected, so it is shown, hidden and changed in a fight too.
--
-- From the left: the picture of the spell (`texture`), its name in the middle of the fill (`text`), the seconds that are left, and a square with a
-- sign, in the colour of the fill. The sign says whether it can be interrupted, in this order:
--   `notInterruptible` true       it cannot: a lock
--   `notInterruptible` nil        the game does not say: a question mark
--   `cooling` true                it can, but nothing of the player is ready to do it: a stopwatch. Only the addon knows; the kit has no list
--   else                          it can: a hand
-- `sign = false`: no square and the plain colour, for the player's own cast and for who is not to be interrupted.
--
-- `duration` is the client's own object, of UnitCastingDuration or UnitChannelDuration: the client moves the fill and writes the time by itself, with
-- no OnUpdate. Where it refuses it the bar has no fill and no time, and keeps the name. Without it `value` is how many seconds passed of `max`: a
-- bar that stands still.
--
-- `text`, `texture`, `duration` and `notInterruptible` may be hidden: they are handed on, and by a hidden `notInterruptible` the client itself
-- chooses between the lock and the other sign. It is as wide as `width` says or its anchors, else DEFAULT, and `height` high, else HEIGHT and more
-- with high contrast.
local _, ns = ...
local Kit = ns.Kit
local D, Client, Registry, Theme = Kit.ThemeData, Kit.Client, Kit.Registry, Kit.Theme

local DEFAULT, HEIGHT = 190, 18
local LARGE = 16               -- from this height the words are the larger ones
local EDGE, GAP, SIDE = 1, 2, 4   -- the line around it, from the frame over it, from an end to the words
local TIME = 24                -- the room of the time: its width may be hidden
local INSET = 3                -- between the square and its sign, together

-- What each answer looks like.
local LOOKS = {
	free = { token = "plate-cast", icon = "front_hand" },
	cooling = { token = "plate-cast-cooling", icon = "timer" },
	locked = { token = "plate-cast-locked", icon = "lock" },
	unknown = { token = "plate-cast-unknown", icon = "help" },
}

-- What it looks like now, and whether the lock may be there in its place: only the client knows.
local function lookOf(options)
	if not options.sign then return LOOKS.free, false end
	local free = options.cooling and LOOKS.cooling or LOOKS.free
	if Client.IsSecret(options.notInterruptible) then return free, true end
	if options.notInterruptible == nil then return LOOKS.unknown, false end
	return options.notInterruptible and LOOKS.locked or free, false
end

local function plain(self, look)
	local kit = self.kit
	for _, one in ipairs({ kit.fill, kit.stillFill, kit.square }) do Theme.Tint(one, look.token) end
	Theme.Icon(kit.sign, look.icon, kit.icon)
	Theme.Tint(kit.sign, "on-state")
	kit.lock:Hide()
end

-- The colours and the sign. Where the client must choose and cannot, it is not known.
local function dye(self)
	local kit = self.kit
	local options = kit.options
	local look, either = lookOf(options)
	plain(self, look)
	if not either then return end
	local yes, no = { Theme.Colour(LOOKS.locked.token) }, { Theme.Colour(look.token) }
	local done = true
	for _, one in ipairs({ kit.fill, kit.stillFill, kit.square }) do
		Theme.Forget(one)
		done = Client.PaintEither(one, options.notInterruptible, yes, no) and done
	end
	Theme.Icon(kit.lock, LOOKS.locked.icon, kit.icon)
	Theme.Tint(kit.lock, "on-state")
	kit.lock:Show()
	if not (done and Client.ShowEither(kit.lock, kit.sign, options.notInterruptible)) then plain(self, LOOKS.unknown) end
end

-- The fill and the time: moved by the client, or still. The two fills are two bars, because what a bar that the client moves does with a value it is
-- given is not known.
local function run(self)
	local kit = self.kit
	local options = kit.options
	local down = options.casting == "channel"
	local duration = options.casting and options.duration or nil
	local moves = duration ~= nil and Client.Timer(kit.timer, duration, down)
	kit.timer:SetShown(moves)
	local whole, passed = options.max, options.value
	local still = duration == nil and whole ~= nil and whole > 0 and passed ~= nil
	kit.still:SetShown(still)
	Client.WriteTime(kit.time, moves and duration or nil)
	if not still then return end
	local left = math.max(whole - math.max(passed, 0), 0)
	kit.still:SetMinMaxValues(0, whole)
	kit.still:SetValue(down and left or whole - left)
	kit.time:SetText((left < 10 and "%.1f" or "%.0f"):format(left))
end

local function layout(self)
	local kit = self.kit
	local options = kit.options
	local height = options.height or HEIGHT + Theme.ThickerBar()
	Registry.Resize(self, options.width or Registry.Room(self) or DEFAULT, height)
	kit.all:SetShown(options.casting ~= nil)

	local inner = math.max(height - 2 * EDGE, 1)
	local size = height >= LARGE and "md" or "sm"
	kit.icon = math.max(inner - INSET, 1)
	for _, one in ipairs({ kit.picture, kit.square }) do one:SetSize(inner, inner) end
	local file = options.texture
	local shown = Client.Picture(kit.picture, file)
	if not shown and not Client.IsSecret(file) and file ~= nil and file ~= "" then shown = Client.Picture(kit.picture, Client.MISSING) end
	kit.picture:SetShown(shown)
	kit.square:SetShown(options.sign)
	kit.sign:SetShown(options.sign)
	kit.lane:ClearAllPoints()
	kit.lane:SetPoint("TOPLEFT", kit.all, "TOPLEFT", EDGE + (shown and inner or 0), -EDGE)
	kit.lane:SetPoint("BOTTOMRIGHT", kit.all, "BOTTOMRIGHT", -EDGE - (options.sign and inner or 0), EDGE)

	Theme.Font(kit.name, "unit-name", size)
	Theme.Font(kit.time, "unit-name", size)
	local room = math.ceil(TIME * Theme.Now("textSize") / 100)
	kit.time:SetWidth(room)
	kit.name:ClearAllPoints()
	kit.name:SetPoint("LEFT", kit.lane, "LEFT", SIDE, 0)
	kit.name:SetPoint("RIGHT", kit.lane, "RIGHT", -SIDE - room, 0)
	Theme.SetText(kit.name, options.text)
end

-- The levels, from the bar up: the fills, the words, the line around it.
local function levels(self)
	local kit = self.kit
	local level = self:GetFrameLevel()
	for frame, over in pairs({ [kit.all] = 1, [kit.lane] = 2, [kit.timer] = 3, [kit.still] = 3, [kit.over] = 4, [kit.edge] = 5 }) do
		Client.SetLevel(frame, level + over)
	end
end

local function fillOf(self)
	local bar = CreateFrame("StatusBar", nil, self.kit.lane)
	bar:SetAllPoints()
	bar:SetStatusBarTexture(Client.WHITE)
	return bar, bar:GetStatusBarTexture()
end

local function words(self, justify)
	local text = self.kit.over:CreateFontString(nil, "OVERLAY")
	text:SetWordWrap(false)
	text:SetMaxLines(1)
	text:SetJustifyH(justify)
	Theme.Font(text, "unit-name")
	return text
end

local CastBar = {}

-- Puts it under `frame`, from side to side: the place it has under a UnitFrame in every addon.
function CastBar:Under(frame)
	if Registry.Gone(self) then return end
	self:ClearAllPoints()
	self:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", 0, -GAP)
	self:SetPoint("TOPRIGHT", frame, "BOTTOMRIGHT", 0, -GAP)
end

Registry.Add({
	name = "CastBar", family = "Game",
	variants = { { id = "plain" } },
	options = {
		casting = { kind = "choice", values = { "cast", "channel" } },
		text = { kind = "text" },
		texture = { kind = "text" },
		duration = { kind = "duration", hidden = true },
		value = { kind = "number", least = 0 },
		max = { kind = "number", least = 0 },
		notInterruptible = { kind = "flag", hidden = true },
		cooling = { kind = "flag", usual = false },
		sign = { kind = "flag", usual = true },
		width = { kind = "number", least = 1 },
		height = { kind = "number", least = 1 },
	},
}, CastBar, {
	build = function(self)
		local kit = self.kit
		kit.all = CreateFrame("Frame", nil, self)
		kit.all:SetAllPoints()
		kit.ground = kit.all:CreateTexture(nil, "BACKGROUND")
		kit.ground:SetAllPoints()
		kit.edge = Theme.Edge(kit.all, "bar", "health-edge", D.line.edge)
		kit.lane = CreateFrame("Frame", nil, kit.all)
		kit.timer, kit.fill = fillOf(self)
		kit.still, kit.stillFill = fillOf(self)
		kit.over = CreateFrame("Frame", nil, kit.all)
		kit.over:SetAllPoints()
		kit.picture = kit.over:CreateTexture(nil, "ARTWORK")
		kit.picture:SetPoint("LEFT", EDGE, 0)
		kit.picture:SetTexCoord(Client.TRIM, 1 - Client.TRIM, Client.TRIM, 1 - Client.TRIM)
		kit.square = kit.over:CreateTexture(nil, "ARTWORK")
		kit.square:SetTexture(Client.WHITE)
		kit.square:SetPoint("RIGHT", -EDGE, 0)
		kit.sign, kit.lock = kit.over:CreateTexture(nil, "ARTWORK", nil, 1), kit.over:CreateTexture(nil, "ARTWORK", nil, 1)
		for _, one in ipairs({ kit.sign, kit.lock }) do one:SetPoint("CENTER", kit.square, "CENTER") end
		kit.name, kit.time = words(self, "CENTER"), words(self, "RIGHT")
		kit.time:SetPoint("RIGHT", kit.lane, "RIGHT", -SIDE, 0)
	end,
	fill = function(self)
		levels(self)
		layout(self)
		run(self)
	end,
	paint = function(self)
		local kit = self.kit
		Theme.Fill(kit.ground, "vital-back")
		Theme.Text(kit.name, "health-text")
		Theme.Text(kit.time, "health-text")
		dye(self)
	end,
	look = function(self)
		layout(self)
		dye(self)
	end,
	clear = function(self)
		local kit = self.kit
		Client.WriteTime(kit.time, nil)
		Theme.SetText(kit.name, nil)
		kit.picture:SetTexture(nil)
	end,
})
