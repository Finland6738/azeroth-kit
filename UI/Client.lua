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
