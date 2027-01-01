-- The theme engine: which look is in use, what it says of each token, and the colours of what is on the screen (K2.3, layer 2 of ADR 0006).
-- The shapes, the glow and the lines are in ThemeShape.lua, the texts in ThemeText.lua. The look is data, in ThemeData.lua: no theme,
-- palette or token has a line of code here. Lua 5.1. GPL-3.0.
--
-- A component asks by token, never by value, and paints through here; when the player changes the look, everything that was painted is
-- painted again, open windows too:
--   Kit.Theme.Tint(texture, "surface-1")        Kit.Theme.Text(fontString, "text-2")
--   Kit.Theme.Changed:Listen(frame, Class.OnTheme)     for what a token cannot say: OnTheme(frame, changed), changed.palette, changed.scale...
--
-- It starts from UI/Theme.lua of Azeroth Accord, with corrections of Azeroth Threatwarden and Azeroth Unspoken (docs/comparison.md); same
-- owner, GPL-3.0.
local _, ns = ...
local Kit = ns.Kit
local D, Client, Settings, Painter = Kit.ThemeData, Kit.Client, Kit.Settings, Kit.Painter

local Theme = { Changed = Kit.Signal.New() }   -- Changed: (owner, changed), after everything was painted again
Kit.Theme = Theme

-- For the files of the engine only. `parts` run at a change, in this order, before the colours and before who listens.
local inside = { parts = {} }
Theme.inside = inside

local byId = {}
for _, theme in ipairs(D.themes) do byId[theme.id] = theme end

-- What may be read on a chosen row; the rest gives way to its own ink. Then the rules a theme has to keep are let go: they are for the tests,
-- and each addon would hold about 20 KB of them.
local CHOSEN = "secondary-container"
local onChosen = {}
for _, rule in ipairs(D.contrast) do
	for _, ground in ipairs(rule.on) do
		if ground == CHOSEN then
			for _, token in ipairs(rule.text) do onChosen[token] = true end
		end
	end
end
D.contrast, D.distance = nil, nil

-- --- the look in use --------------------------------------------------------------------------------------------------------

local begin
-- key of ThemeData.choices -> value. It is empty until something is asked: then `begin` reads the settings and follows them.
local now = setmetatable({}, { __index = function(t, key)
	begin()
	return rawget(t, key)
end })
inside.now = now

local mixed = {}   -- token -> { r, g, b, opacity } in the look of now, filled as it is asked

-- The settings are followed from the first thing that is asked: who only listens asks nothing, so listening begins it too.
function Theme.Changed:Listen(owner, fn)
	begin()
	Kit.Signal.Listen(self, owner, fn)
end

-- What the player chose, by its key: theme, palette, highContrast, effects, animations, font, textSize, scale, activeColour, harmIcons.
function Theme.Now(key)
	if not D.choices[key] then error("no setting of this name: " .. tostring(key), 2) end
	return now[key]
end

function Theme.IsDark() return byId[now.theme].dark end

-- What the theme says of `key` in one of the fields it may set, or the usual value.
local function may(field, key)
	local own, usual = byId[now.theme][field], D[D.themeMay[field]]
	if own and own[key] ~= nil then return own[key] end
	return usual[key]
end
inside.may = may

-- Whether the theme of now has another table in `field` than the last time this was asked: most themes have none, and then what comes from
-- there is not worked out again.
local had = {}
function inside.differs(field)
	local own = byId[now.theme][field]
	local other = had[field] ~= own
	had[field] = own
	return other
end

-- --- colours ----------------------------------------------------------------------------------------------------------------

local function need(token, level)
	if D.shared.colours[token] ~= nil or byId[now.theme].colours[token] ~= nil then return end
	error(('theme "%s", palette "%s": there is no token "%s"'):format(now.theme, now.palette, tostring(token)), level + 1)
end

local function mix(token)
	local colour = mixed[token]
	if colour then return colour end
	local asked = now.highContrast and D.highContrast[token] or token
	local other = D.activeColours[now.activeColour]   -- the player's colour of what is on, in place of `control-active`
	asked = other and other[asked] or asked
	local from = D.shared.colours[asked] ~= nil and D.shared or byId[now.theme]
	local palette = from.palettes[now.palette]
	local value = palette and palette[asked] or from.colours[asked]
	local hex, opacity = value, 1
	if type(value) == "table" then hex, opacity = value[1], value[2] end
	local number = tonumber(hex:sub(2), 16)
	colour = { math.floor(number / 65536) / 255, math.floor(number / 256) % 256 / 255, number % 256 / 255, opacity }
	mixed[token] = colour
	return colour
end

-- The colour of a token in the look of now: r, g, b, opacity. For what paints by itself (a chart), which listens to Changed.
function Theme.Colour(token)
	need(token, 2)
	local c = mix(token)
	return c[1], c[2], c[3], c[4]
end

-- The token to write with on a chosen row (`secondary-container`): the outcomes and the hints cannot be read there and give way.
function Theme.OnChosen(token)
	need(token, 2)
	return onChosen[token] and token or "on-" .. CHOSEN
end

local function linear(c)
	if c <= 0.04045 then return c / 12.92 end
	return ((c + 0.055) / 1.055) ^ 2.4
end
local function luminance(r, g, b) return 0.2126 * linear(r) + 0.7152 * linear(g) + 0.0722 * linear(b) end

local NEAR_WHITE = 0.9

-- A colour of the game (a class, the quality of an item) as it can be seen now: as it is in a dark theme; darker, with its tone, in a light
-- one, until it has the contrast of `kind` (a key of leastContrast, "text" when it is not said) on a chosen row, the darkest ground a row
-- has. As a text, white is `text-1`.
function Theme.Readable(r, g, b, kind)
	kind = kind or "text"
	if Theme.IsDark() then return r, g, b end
	if kind == "text" and r >= NEAR_WHITE and g >= NEAR_WHITE and b >= NEAR_WHITE then
		local c = mix("text-1")
		return c[1], c[2], c[3]
	end
	local ground = mix(CHOSEN)
	local limit = (luminance(ground[1], ground[2], ground[3]) + 0.05) / D.leastContrast[kind] - 0.05
	local k = 1
	while k > 0 and luminance(r * k, g * k, b * k) > limit do k = k - 0.02 end
	k = math.max(k, 0)
	return r * k, g * k, b * k
end

-- --- painting ---------------------------------------------------------------------------------------------------------------

local colours = Painter.New()   -- an object has one colour: the last way it was painted is the only one
inside.colours = colours

local function mixToken(style)
	local c = mix(style.what)
	style.r, style.g, style.b, style.a = c[1], c[2], c[3], c[4] * style.how
end

-- An edge (ThemeShape.lua) is a frame and paints its own lines; a texture takes its opacity with a call of its own.
local function putColour(object, style)
	if object.kit then
		object:SetVertexColor(style.r, style.g, style.b, style.a)
	else
		Client.Colour(object, style.r, style.g, style.b, style.a)
	end
end

local TINT = { mix = mixToken, put = putColour }
local FILL = { mix = mixToken, put = TINT.put }
-- In the game the opacity of SetVertexColor and SetAlpha are one value: what somebody else moves is read and given back.
local INK = { mix = mixToken, put = function(object, style)
	object:SetVertexColor(style.r, style.g, style.b, object:GetAlpha())
end }
local TEXT = { mix = mixToken, put = function(object, style) object:SetTextColor(style.r, style.g, style.b, style.a) end }

local GAME = {
	mix = function(style)
		local c = style.how
		style.r, style.g, style.b = Theme.Readable(c[1], c[2], c[3])
		style.a = 1
	end,
	put = TEXT.put,
}
local gameColours = setmetatable({}, { __mode = "v" })   -- a number for the colour -> { r, g, b }: the styles are found by it

local GRADIENT = {
	mix = function(style)
		style.from = CreateColor(unpack(mix(style.what)))
		style.to = CreateColor(unpack(mix(now.effects and style.how.to or style.what)))
	end,
	put = function(object, style) object:SetGradient(style.how.orientation, style.from, style.to) end,
	leave = function(object)   -- white, or the next colour would be mixed with it
		local white = CreateColor(1, 1, 1, 1)
		object:SetGradient("HORIZONTAL", white, white)
	end,
}
local ways = {}   -- "to orientation" -> { to, orientation }

-- In the game a disabled button was white until the pointer went over it: its ground, made while its window entered, had its colour and not its
-- opacity of .12, and the same colour written after the entry put it right (docs/client-facts.md, G14). So when something that grew visible has
-- come (Motion.lua) what lets see through in it, texts too, is put once more: whatever took an opacity on the way, it is there at the end.
local function within(object, frame)
	local parent = object:GetParent()
	while parent and parent ~= frame do parent = parent:GetParent() end
	return parent == frame
end

function Theme.PutAgain(frame)
	for object, style in pairs(colours.of) do
		if style.a and style.a < 1 and within(object, frame) then colours:Put(object) end
	end
end

-- A white picture in the colour of `token`. `opacity` multiplies the one of the token.
function Theme.Tint(texture, token, opacity)
	need(token, 2)
	return colours:Set(texture, TINT, token, opacity or 1)
end

-- The same, for a picture whose opacity somebody else moves (SetAlpha, an animation): it keeps the one it has.
function Theme.Ink(texture, token)
	need(token, 2)
	return colours:Set(texture, INK, token, 1)
end

-- A plain colour with square corners. The texture becomes a white square; for round corners there is Theme.Shape.
function Theme.Fill(texture, token, opacity)
	need(token, 2)
	local before = colours.of[texture]
	if not before or before.paint ~= FILL then
		inside.unshape(texture)
		Client.Uncropped(Client.Slice(texture, Client.WHITE, 0))
	end
	return colours:Set(texture, FILL, token, opacity or 1)
end

-- The layer a state lays over a component (docs/look.md, "States"): `text-1` at the opacity of the state, nothing for a state without one.
-- The texture has the shape of the component.
function Theme.Layer(texture, state)
	return colours:Set(texture, TINT, "text-1", Theme.State(state).layer or 0)
end

function Theme.Text(fontString, token, opacity)
	need(token, 2)
	return colours:Set(fontString, TEXT, token, opacity or 1)
end

-- A text in a colour of the game, made readable in a light theme.
function Theme.GameText(fontString, r, g, b)
	local code = math.floor(r * 255 + .5) * 65536 + math.floor(g * 255 + .5) * 256 + math.floor(b * 255 + .5)
	local colour = gameColours[code]
	if not colour then
		colour = { r, g, b }
		gameColours[code] = colour
	end
	return colours:Set(fontString, GAME, "game", colour)
end

-- A white picture that goes from a token to another, "HORIZONTAL" (as when it is not said) or "VERTICAL"; with the effects off, in the
-- first one only.
function Theme.Gradient(texture, from, to, orientation)
	need(from, 2)
	need(to, 2)
	orientation = orientation or "HORIZONTAL"
	local key = to .. " " .. orientation
	ways[key] = ways[key] or { to = to, orientation = orientation }
	return colours:Set(texture, GRADIENT, from, ways[key])
end

-- --- what the data say of sizes and states -----------------------------------------------------------------------------------

-- The measures of a kind of thing (ThemeData.sizes). Without `size`, the one of the addon's windows (KitSettings.style).
function Theme.Size(kind, size)
	size = size or Settings.size
	local measures = D.sizes[kind] and D.sizes[kind][size]
	if not measures then error(('no size "%s" of "%s"'):format(tostring(size), tostring(kind)), 2) end
	return measures
end

-- What a state changes (ThemeData.states).
function Theme.State(name)
	return D.states[name] or error("no state of this name: " .. tostring(name), 2)
end

-- How many points a bar is thicker now: some with high contrast.
function Theme.ThickerBar() return now.highContrast and D.measures.highContrastBar or 0 end

-- One value of the window (ThemeData.frame): line, lineWidth, inner, highlight, corner, band.
function Theme.Frame(key)
	if D.frame[key] == nil then error("a window has no " .. tostring(key), 2) end
	return may("frame", key)
end

-- The layers that move behind a window; an empty list in a theme that has none. Data only: Motion moves them (K2.5).
function Theme.Ambient() return may("ambient", "layers") end

-- --- when the look changes ---------------------------------------------------------------------------------------------------

-- Reads every choice of the player. Gives which ones changed, or nothing.
local function read()
	local changed
	for key in pairs(D.choices) do
		local value = Settings.Get(key)
		if rawget(now, key) ~= value then
			now[key] = value
			changed = changed or {}
			changed[key] = true
		end
	end
	return changed
end

local function refresh(_, key)
	if key ~= nil and not D.choices[key] then return end   -- the place of a window, the order of a table
	local changed = read()
	if not changed then return end
	mixed = {}
	for _, part in ipairs(inside.parts) do part(changed) end
	colours:Again()   -- after the texts: a text takes the colour of the font it is given
	Theme.Changed:Fire(changed)
	if changed.scale then Theme.Measure() end   -- now the windows have their new scale
end

local begun
function begin()
	if begun then return end
	begun = true
	read()
	for field in pairs(D.themeMay) do inside.differs(field) end
	Settings.Listen(Theme, refresh)
	inside.follow()
end

-- Puts on `object` once more what it was given here: its picture (the white one of Fill, a shape, an icon), whole, its glow, its colour. For a
-- frame of the game, when the game painted it again (UI/README.md, "On a frame that is not of the kit"). What was given nothing stays as it
-- is. A font is not remembered: who saw the game change it calls Theme.Font again. (PutAgain, above, is for what entered with a movement.)
function Theme.Again(object)
	local style = colours.of[object]
	if style and style.paint == FILL then Client.Uncropped(Client.Slice(object, Client.WHITE, 0)) end
	inside.reshape(object)
	colours:Put(object)
	inside.letters:Put(object)
end

-- Forgets a colour, a shape and a glow: for an object that will show a picture of the game as it is. A text keeps the font and the colour it
-- has until who calls gives it others, and nothing of the kit is written on it any more.
function Theme.Forget(object)
	local before = colours.of[object]
	colours:Forget(object)
	if before and before.paint.put ~= TEXT.put then object:SetVertexColor(1, 1, 1, 1) end
	inside.unshape(object)
	inside.unwrite(object)
end
