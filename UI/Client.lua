-- The ground: every call of the client that differs between versions, may fail or needs care (ADR 0006, point 2). Lua 5.1. GPL-3.0.
-- After Class.lua and Signal.lua. It makes nothing in the game until something is asked.
--
-- GameFont comes from UI/Theme.lua of Azeroth Threatwarden, Pixel and Slice from UI/Theme.lua of Azeroth Accord, same owner,
-- GPL-3.0.
local _, ns = ...
local Kit = ns.Kit

local Client = {}
Kit.Client = Client

-- --- calls and events --------------------------------------------------------------------------------------------------------

-- What a function of the client says, by its name: its first two results, hidden or not. Nothing when this client does not have it, or it fails.
function Client.Ask(name, ...)
	local fn = _G[name]
	if type(fn) ~= "function" then return end
	local ok, first, second = pcall(fn, ...)
	if ok then return first, second end
end

local function answers(ok, ...) return ok and { ... } or {} end

-- The same with every result, in a table by their number: empty when there is none.
function Client.Answers(name, ...)
	local fn = _G[name]
	if type(fn) ~= "function" then return {} end
	return answers(pcall(fn, ...))
end

local function caught(err)
	local handler = _G.geterrorhandler and _G.geterrorhandler()
	if handler then handler(err) end
end

-- Calls `fn` so that its error goes to the error handler of the game and does not stop who called. Gives whether it went well.
function Client.Call(fn, ...) return (xpcall(fn, caught, ...)) end

local said = {}

-- Somebody uses the kit in a way it does not have (an option nobody defined, a value that does not fit). In the tests it is an error, at `level`
-- above who calls this: the mock client says that it is one, with KIT_TESTS. In the game nothing stops: one line in ns.Kit.Report, once.
function Client.Wrong(words, level)
	if _G.KIT_TESTS then error(words, (level or 1) + 1) end
	if said[words] then return end
	said[words] = true
	Kit.Report = Kit.Report or {}
	Kit.Report[#Kit.Report + 1] = words
end

-- Runs `fn` after `seconds`. A timer of the game has no handle that is the same everywhere, so none is given back.
function Client.After(seconds, fn) C_Timer.After(seconds, fn) end

-- A value the client gives and does not let anybody read. To ask before a comparison, a condition or a key.
function Client.IsSecret(value) return _G.issecretvalue ~= nil and _G.issecretvalue(value) end

-- The language of the client, as "koKR"; an empty text where the game does not say it.
function Client.Locale() return _G.GetLocale and _G.GetLocale() or "" end

-- `value` when it can be read, otherwise `other`.
function Client.Plain(value, other)
	if Client.IsSecret(value) then return other end
	return value
end

local watcher            -- the one frame that hears the events of the game
local events = {}        -- event -> its signal

-- `fn(owner, ...)` runs at each `event` of the game, with what the event says.
function Client.Listen(event, owner, fn)
	if not watcher then
		watcher = CreateFrame("Frame")
		watcher:SetScript("OnEvent", function(_, name, ...) events[name]:Fire(...) end)
	end
	if not events[event] then
		watcher:RegisterEvent(event)
		events[event] = Kit.Signal.New()
	end
	events[event]:Listen(owner, fn)
end

local ears = {}   -- unit -> the frame that hears what happens to it, and event -> its signal

-- `fn(owner)` runs at each `event` that speaks of `unit`. What the event says is not handed on: of a cast the game may hide it, and who hears
-- asks anew. Gives whether this client has that event.
function Client.ListenUnit(event, unit, owner, fn)
	local ear = ears[unit]
	if not ear then
		ear = { frame = CreateFrame("Frame"), events = {} }
		ear.frame:SetScript("OnEvent", function(_, name)
			if ear.events[name] then ear.events[name]:Fire() end
		end)
		ears[unit] = ear
	end
	if not ear.events[event] then
		if not pcall(ear.frame.RegisterUnitEvent, ear.frame, event, unit) then return false end
		ear.events[event] = Kit.Signal.New()
	end
	ear.events[event]:Listen(owner, fn)
	return true
end

-- `owner` hears nothing more of `unit`. What nobody hears any more is not asked of the game.
function Client.LeaveUnit(unit, owner)
	local ear = ears[unit]
	for event, signal in pairs(ear and ear.events or {}) do
		signal:Leave(owner)
		if next(signal.of) == nil then
			ear.frame:UnregisterEvent(event)
			ear.events[event] = nil
		end
	end
end

-- `fn()` runs at the next frame.
function Client.NextFrame(fn) Client.After(0, fn) end

-- The milliseconds of the clock that also goes on inside a frame, to say how long some work took; nothing on a client without it.
function Client.Clock()
	local fn = _G.debugprofilestop
	return fn and fn() or nil
end

-- The date of `at`, seconds since 1970, in the zone of the computer: words by a pattern of `date`, or its parts with "*t". Nothing when the client
-- has no date for it.
function Client.Date(pattern, at)
	local ok, said = pcall(date, pattern, at)
	return ok and said or nil
end

-- The seconds since 1970 of an hour of a day in the zone of the computer, with or without summer time as it was that day.
function Client.Moment(year, month, day, hour)
	local ok, at = pcall(time, { year = year, month = month, day = day, hour = hour, min = 0, sec = 0 })
	return ok and at or nil
end

-- The edit box the keys of the player go to now, one of the kit or not; nothing when there is none.
function Client.Focused()
	local fn = _G.GetCurrentKeyBoardFocus
	return fn and fn() or nil
end

-- Which of two texts comes first in a list: -1, 0 or 1. The client compares without case, letters of UTF-8 taken whole (E14 of
-- docs/client-facts.md); without its function, by the bytes of the small letters.
function Client.Compare(a, b)
	local fn = _G.strcmputf8i
	local order
	if fn then
		order = fn(a, b)
	else
		local function small(one) return string.char(one:byte() + 32) end
		local x, y = a:gsub("[A-Z]", small), b:gsub("[A-Z]", small)
		order = x < y and -1 or x > y and 1 or 0
	end
	return order < 0 and -1 or order > 0 and 1 or 0
end

-- --- who -------------------------------------------------------------------------------------------------------------------------

local SECOND = { "UnitFullName", "UnitNameUnmodified", "UnitName" }
local ask = Client.Ask

local function realm(text) return text == ask("GetRealmName") or text == ask("GetNormalizedRealmName") end

-- The name of `unit` and, for a player, the surname: nil when there is none. On WoW Forever the second result of a call of a name is
-- the surname of a character, not a realm (V12): each of the three calls gave it for a friendly player; each is asked until one
-- does. Either may be hidden: format them, never compare them.
function Client.UnitName(unit)
	local name = ask("UnitName", unit)
	local player = ask("UnitIsPlayer", unit)
	if Client.IsSecret(player) or not player then return name end
	for _, call in ipairs(SECOND) do
		local _, surname = ask(call, unit)
		if Client.IsSecret(surname) then return name, surname end
		if type(surname) == "string" and surname ~= "" and not realm(surname) then
			-- not twice, when the first result holds both
			if name ~= nil and not Client.IsSecret(name) and name:sub(-#surname - 1) == " " .. surname then return name end
			return name, surname
		end
	end
	return name
end

-- --- amounts that may be hidden --------------------------------------------------------------------------------------------------

-- An amount in a few letters, as the client shortens it (V11); without its function, the whole number. Hidden goes in, hidden comes out.
function Client.Short(amount)
	local fn = _G.AbbreviateNumbers
	if fn then
		local ok, words = pcall(fn, amount)
		if ok and words ~= nil then return words end
	end
	if Client.IsSecret(amount) then return tostring(amount) end
	return ("%d"):format(amount)
end

-- What is missing, with its sign, from an amount: the empty text when it is 0. Nobody can ask a hidden one whether it is 0, but the client writes
-- nothing for it (V20, read and not seen); where it does not, "-0" stays.
function Client.Missing(amount)
	if not Client.IsSecret(amount) then return amount > 0 and "-" .. Client.Short(amount) or "" end
	local util = _G.C_StringUtil
	if util and util.TruncateWhenZero and util.WrapString then
		local ok, words = pcall(function() return util.WrapString(util.TruncateWhenZero(amount), "-") end)
		if ok and words ~= nil then return words end
	end
	return ("-%s"):format(Client.Short(amount))
end

-- A curve of the client from a part, 0 to 1, to a colour: `points` is { { part, r, g, b }, ... }. The client reads it for a value nobody else can
-- read (V17, read and not seen). Nothing on a client without them.
function Client.ColourCurve(points)
	local util = _G.C_CurveUtil
	if not (util and util.CreateColorCurve) then return end
	local ok, curve = pcall(function()
		local made = util.CreateColorCurve()
		for _, point in ipairs(points) do made:AddPoint(point[1], CreateColor(unpack(point, 2))) end
		return made
	end)
	return ok and curve or nil
end

-- --- time the client moves by itself ---------------------------------------------------------------------------------------------

-- Gives a status bar a duration object of the client, which then moves the fill by itself: it grows with the time that passed or, with `down`,
-- goes down with the time that is left (V22, read and not seen). Gives whether the client took it: the object may be hidden.
function Client.Timer(bar, duration, down)
	local enum = _G.Enum
	local ways = enum and enum.StatusBarTimerDirection
	local way = ways and ways[down and "RemainingTime" or "ElapsedTime"] or (down and 1 or 0)
	return (pcall(bar.SetTimerDuration, bar, duration, 0, way))   -- 0: at once, not smoothed
end

local EVERY = .1                                                                -- seconds between two times that are written
local TENTHS = { { threshold = 0, format = "%.1f" }, { threshold = 10, format = "%.0f" } }   -- from 10 seconds on, whole ones
local writers = {}   -- text -> what writes on it; false on a client that has no such thing

local function writer(text)
	local time, words = _G.C_DurationUtil, _G.C_StringUtil
	if not (time and time.CreateDurationTextBinding and words and words.CreateNumericRuleFormatter) then return false end
	local ok, made = pcall(function()
		local formatter, one = words.CreateNumericRuleFormatter(), time.CreateDurationTextBinding()
		formatter:SetBreakpoints(TENTHS)
		one:SetFontString(text)
		one:SetFormatter(formatter)
		one:SetUpdateInterval(EVERY)
		one:SetExpiredText("")
		one:SetZeroDurationText("")
		return one
	end)
	return ok and made
end

-- The client writes on `text` the seconds that are left of a duration object, and goes on by itself: nobody else can, where they are hidden (V23,
-- read and not seen). Without `duration` it stops, and the text is empty; so it is on a client that cannot. Gives whether it writes.
function Client.WriteTime(text, duration)
	if writers[text] == nil and duration ~= nil then writers[text] = writer(text) end
	local one = writers[text]
	local ok = one and duration ~= nil and pcall(function()
		one:SetDuration(duration)
		one:SetEnabled(true)
		one:UpdateFontString()
	end)
	if ok then return true end
	if one then pcall(one.SetEnabled, one, false) end
	text:SetText("")
	return false
end

-- --- a yes or no that may be hidden -------------------------------------------------------------------------------------------------

-- Paints a texture with one of two colours, `yes` and `no`, each { r, g, b }, by a flag the game hides: the client chooses. Gives whether it did.
function Client.PaintEither(texture, flag, yes, no)
	return (pcall(function() texture:SetVertexColorFromBoolean(flag, CreateColor(unpack(yes, 1, 3)), CreateColor(unpack(no, 1, 3))) end))
end

-- Shows the first of two things of the same place, or the second, by such a flag. Gives whether the client did.
function Client.ShowEither(first, second, flag)
	return (pcall(function()
		first:SetAlphaFromBoolean(flag, 1, 0)
		second:SetAlphaFromBoolean(flag, 0, 1)
	end))
end

-- --- keyboard and fight ---------------------------------------------------------------------------------------------------------

-- Whether the client forbids now what is forbidden in a fight. Still false in PLAYER_REGEN_DISABLED, false again in PLAYER_REGEN_ENABLED.
function Client.InCombat() return InCombatLockdown() end

-- Whether every key `frame` hears goes on to the next frame and to the game. Forbidden in a fight on every frame: then nothing is asked.
function Client.PassKeys(frame, on)
	if not InCombatLockdown() then frame:SetPropagateKeyboardInput(on) end
end

-- Whether `frame` hears the keys. Forbidden in a fight only on a protected frame, and those of the kit are not.
function Client.HearKeys(frame, on)
	if frame:IsKeyboardEnabled() ~= on then frame:EnableKeyboard(on) end
end

-- Whether `frame` is protected: a secure one, one that holds it, or one it is anchored to (K3, K8).
function Client.Protected(frame) return (frame:IsProtected()) and true or false end

-- Whether the client refuses now to move, size, show and hide `frame`: in a fight, and only a protected one.
function Client.Locked(frame) return InCombatLockdown() and Client.Protected(frame) end

local waits, order = {}, {}   -- owner -> what it waits to do; the owners, in the order they came

local function peace()
	local list, all = order, waits
	order, waits = {}, {}
	for _, owner in ipairs(list) do
		for _, fn in ipairs(all[owner]) do Client.Call(fn, owner) end
	end
end

-- `fn(owner)` runs once when the fight ends: what was refused is done then. Asked twice, it is done once.
function Client.AfterFight(owner, fn)
	Client.Listen("PLAYER_REGEN_ENABLED", Client, peace)
	if not waits[owner] then
		waits[owner], order[#order + 1] = {}, owner
	end
	for _, one in ipairs(waits[owner]) do
		if one == fn then return end
	end
	table.insert(waits[owner], fn)
end

local function levels(frame, by, out)
	for _, child in ipairs({ frame:GetChildren() }) do
		-- one the client lets nobody ask in a fight, a button of its effects (ClientAuras.lua), moves with what it is in
		local ok, level = pcall(child.GetFrameLevel, child)
		if ok and not Client.IsSecret(level) then
			out[#out + 1] = { child, level + by }
			levels(child, by, out)
		end
	end
	return out
end

-- Gives `frame` another level, and what is in it moves by as much. The client was seen to do that by itself (docs/client-facts.md, W20); each
-- is still looked at after, those above first, and moved only if it is not there. Not for a protected frame in a fight.
function Client.SetLevel(frame, level)
	local by = level - frame:GetFrameLevel()
	if by == 0 then return end
	local list = levels(frame, by, {})
	frame:SetFrameLevel(level)
	for _, one in ipairs(list) do
		if one[1]:GetFrameLevel() ~= one[2] then one[1]:SetFrameLevel(one[2]) end
	end
end

local HELD = { shift = "IsShiftKeyDown", control = "IsControlKeyDown", alt = "IsAltKeyDown" }

function Client.IsHeld(modifier) return _G[HELD[modifier]]() end

-- Gives `frame` the strata and the level of another: the client gives a key first to who is above. Not for a protected frame in a fight.
function Client.PutBeside(frame, other)
	frame:SetFrameStrata(other:GetFrameStrata())
	frame:SetFrameLevel(other:GetFrameLevel())
end

-- Whether the interface is on the screen: the player can hide it all.
function Client.ScreenShown() return UIParent:IsVisible() end

-- The game hides `frame`, which has a name, at Escape, together with every other one of its list. In a fight too: it is no protected call.
function Client.LetGameClose(frame)
	local list, name = UISpecialFrames, frame:GetName()
	for _, one in ipairs(list) do
		if one == name then return end
	end
	list[#list + 1] = name
end

-- The frames of that list whose name ends with `ending`.
function Client.ClosedByGame(ending)
	local out = {}
	for _, name in ipairs(UISpecialFrames) do
		local frame = type(name) == "string" and name:sub(-#ending) == ending and _G[name]
		if type(frame) == "table" then out[#out + 1] = frame end
	end
	return out
end

-- --- fonts -------------------------------------------------------------------------------------------------------------------

-- The file of a font object of the game; `last` when not even the game says it.
function Client.GameFont(name, last)
	local object = _G[name]
	local file = object and object:GetFont()
	if type(file) ~= "string" then file = _G.STANDARD_TEXT_FONT end
	return type(file) == "string" and file or last
end

-- Sets a font file on `object` and says whether the client took it. Only an error says that it did not: a file that is not there
-- raises, on a font object and on a font string. The answer of the call says nothing (X1, X2): a font string answered false for files
-- of an addon that a font object then drew.
function Client.SetFont(object, file, size, flags)
	return (pcall(object.SetFont, object, file, size, flags or ""))
end

-- --- the pointer ------------------------------------------------------------------------------------------------------------

-- Where the pointer is across the screen, in the units of `frame`, as its GetLeft.
function Client.CursorX(frame)
	local x = GetCursorPosition()
	return x / frame:GetEffectiveScale()
end

-- Where the pointer is up the screen, in the units of `frame`, as its GetTop.
function Client.CursorY(frame)
	local _, y = GetCursorPosition()
	return y / frame:GetEffectiveScale()
end

-- Whether the player holds that button of the mouse down, wherever the pointer is.
function Client.MouseHeld(button) return IsMouseButtonDown(button) end

-- --- pixels and pictures ----------------------------------------------------------------------------------------------------

-- The side of one real pixel of the screen, in the units of `frame` (of the screen without it).
function Client.Pixel(frame)
	frame = frame or _G.UIParent
	local scale = frame and frame:GetEffectiveScale() or 1
	local _, height = GetPhysicalScreenSize()
	if type(height) ~= "number" or height <= 0 then height = 768 end
	if scale <= 0 then scale = 1 end
	return 768 / height / scale
end

-- A white square of the game: painted, it is a plain colour.
Client.WHITE = "Interface\\Buttons\\WHITE8X8"

local STRETCHED = _G.Enum and _G.Enum.UITextureSliceMode and _G.Enum.UITextureSliceMode.Stretched or 0

-- Puts a picture of the game on a texture, a file or its number, when the client takes it. Gives whether it did. For a file it does not have the
-- client answers true and holds nothing (G11); a file the game hides is not asked about.
function Client.Picture(texture, file)
	if file == nil or not Client.IsSecret(file) and file == "" then return false end
	local ok, done = pcall(texture.SetTexture, texture, file)
	if not ok then return false end
	if Client.IsSecret(file) then return true end
	if not Client.IsSecret(done) and done == false then return false end
	local held = texture:GetTexture()
	return Client.IsSecret(held) or held ~= nil
end

-- For a picture that was given and is not there; and the border a picture of the game has in itself, as a part of it.
Client.MISSING, Client.TRIM = "Interface\\Icons\\INV_Misc_QuestionMark", .08

-- The picture is not moved to whole pixels by the client: a line of one pixel would be lost or doubled at some scales.
function Client.Crisp(texture)
	if texture.SetSnapToPixelGrid then texture:SetSnapToPixelGrid(false) end
	if texture.SetTexelSnappingBias then texture:SetTexelSnappingBias(0) end
	return texture
end

-- The colour of a texture and its opacity, each with its own call. In the game a ground made while its window entered was drawn full: the
-- opacity given with SetVertexColor was lost, while that of the layer over it, given with SetAlpha, was not (docs/client-facts.md, G14).
function Client.Colour(texture, r, g, b, opacity)
	texture:SetVertexColor(r, g, b)
	texture:SetAlpha(opacity)
end

-- Puts a picture on a texture, cut in nine with `margin`, in pixels of the file (0: not cut). A texture smaller than the file, in points, is
-- drawn smaller as a whole, corners and lines too (docs/client-facts.md, G13): Media.Shape gives a file for that.
function Client.Slice(texture, file, margin)
	texture:SetTexture(file)
	if texture.SetTextureSliceMargins then
		texture:SetTextureSliceMargins(margin, margin, margin, margin)
		if texture.SetTextureSliceMode then texture:SetTextureSliceMode(STRETCHED) end
	end
	return Client.Crisp(texture)
end

-- The whole picture is drawn: a texture of the game may have shown a piece of its own. Not part of Slice, which runs again when a theme
-- changes its shapes: a component may show a piece of ours (the round ends of a ButtonGroup), and would lose it.
function Client.Uncropped(texture)
	texture:SetTexCoord(0, 1, 0, 1)
	return texture
end

-- The picture is not cut in nine any more: one of the game that comes in its place would be cut at the margins of ours.
function Client.Whole(texture)
	if texture.ClearTextureSlice then texture:ClearTextureSlice() end
	return texture
end
