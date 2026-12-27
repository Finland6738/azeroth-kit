-- The ground: every call of the client that differs between versions, may fail or needs care (ADR 0006, point 2). Lua 5.1. GPL-3.0.
-- After Class.lua and Signal.lua. It makes nothing in the game until something is asked.
--
-- GameFont and FontLoads come from UI/Theme.lua of Azeroth Threatwarden, Pixel and Slice from UI/Theme.lua of Azeroth Accord, same owner,
-- GPL-3.0.
local _, ns = ...
local Kit = ns.Kit

local Client = {}
Kit.Client = Client

-- --- calls and events --------------------------------------------------------------------------------------------------------

local function caught(err)
	local handler = _G.geterrorhandler and _G.geterrorhandler()
	if handler then handler(err) end
end

-- Calls `fn` so that its error goes to the error handler of the game and does not stop who called. Gives whether it went well.
function Client.Call(fn, ...) return (xpcall(fn, caught, ...)) end

-- Runs `fn` after `seconds`. A timer of the game has no handle that is the same everywhere, so none is given back.
function Client.After(seconds, fn) C_Timer.After(seconds, fn) end

-- A value the client gives and does not let anybody read. To ask before a comparison, a condition or a key.
function Client.IsSecret(value) return _G.issecretvalue ~= nil and _G.issecretvalue(value) end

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

-- `fn()` runs at the next frame.
function Client.NextFrame(fn) Client.After(0, fn) end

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

local probe   -- a FontString that is never shown

local function samePath(a, b)
	return a:gsub("/", "\\"):lower() == b:gsub("/", "\\"):lower()
end

local tried = {}   -- file -> whether it loads

-- Whether a font file loads. `known` is a file that does, set first so that a failure cannot be read back as a success. On this client
-- SetFont of a FONT OBJECT answers nothing, so its answer never says that a file failed; a FontString answers.
function Client.FontLoads(file, known)
	if tried[file] ~= nil then return tried[file] end
	if not probe then
		if not _G.UIParent then return true end   -- nothing to try it on: trusted, and tried again the next time
		probe = _G.UIParent:CreateFontString(nil, "OVERLAY")
	end
	probe:SetFont(known, 12, "")
	local done, ok = pcall(probe.SetFont, probe, file, 12, "")
	if not done then
		ok = false
	elseif type(ok) ~= "boolean" then   -- no answer: read it back, and trust the file when that says nothing either
		local got = probe:GetFont()
		ok = type(got) ~= "string" or samePath(got, file)
	end
	tried[file] = ok
	return ok
end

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

-- The picture is not moved to whole pixels by the client: a line of one pixel would be lost or doubled at some scales.
function Client.Crisp(texture)
	if texture.SetSnapToPixelGrid then texture:SetSnapToPixelGrid(false) end
	if texture.SetTexelSnappingBias then texture:SetTexelSnappingBias(0) end
	return texture
end

-- Puts a picture on a texture, cut in nine with `margin`, in pixels of the file (0: not cut).
function Client.Slice(texture, file, margin)
	texture:SetTexture(file)
	if texture.SetTextureSliceMargins then
		texture:SetTextureSliceMargins(margin, margin, margin, margin)
		if texture.SetTextureSliceMode then texture:SetTextureSliceMode(STRETCHED) end
	end
	return Client.Crisp(texture)
end
