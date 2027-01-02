-- Part 10: showing and hiding, alpha and scale, frames and their events. Ideas from Azeroth Accord (Tests/mock/20_frames.lua)
-- and Azeroth Threatwarden (Tests/mock/20_frames.lua), same owner, GPL-3.0.
--
-- Imitates: CreateFrame, UIParent, Minimap; Show, Hide, SetShown, IsShown, IsVisible, OnShow, OnHide; SetParent, GetChildren,
-- GetRegions; the frame level and strata, Raise, Lower; SetAlpha, SetAlphaFromBoolean, GetEffectiveAlpha, SetScale; RegisterEvent,
-- RegisterUnitEvent, UnregisterEvent, OnEvent; OnUpdate; SetAttribute, GetAttribute, OnAttributeChanged; SetMovable, StartMoving, StartSizing, StopMovingOrSizing and the
-- settings of a window. Facts W4 to W6, W8 to W11, W13, W15 and G8 of docs/client-facts.md.
--
-- Gives the tests:
--   Mock.Fire(event, ...)          a game event, to the frames that registered it, in the order they registered (W9)
--   Mock.KnowEvent(name, ...)      the event exists; for an event nobody needed here yet
--   Mock.Listeners(event)          how many frames are registered for the event, seen or not, and then those frames in the order
--                                  they registered. From Azeroth Threatwarden (Tests/mock/20_frames.lua), same owner, GPL-3.0.
local Mock, G, H = ...
local lua = H.lua
local type, error, ipairs, pairs, tostring, floor, max, min = lua.type, lua.error, lua.ipairs, lua.pairs, lua.tostring,
	lua.math.floor, lua.math.max, lua.math.min
local rawget, rawset, remove = lua.rawget, lua.rawset, lua.table.remove

local ui = Mock.ui
local records = ui.records

-- Visibility ----------------------------------------------------------------------------------------------------------

local function visible(widget)
	while widget do
		local record = records[widget]
		if not record.shown then return false end
		widget = record.parent
	end
	return true
end
ui.visible = visible

ui.hidden = {}   -- who wants to know that a widget left the screen (the keyboard)

-- OnShow and OnHide go with what is seen, not with what was asked (W4): the children first, then the widget (W6).
local function sync(widget)
	local record = records[widget]
	local now = visible(widget)
	for _, child in ipairs({ lua.unpack(record.children) }) do sync(child) end
	if now ~= record.reported then
		record.reported = now
		if not now then
			for _, fn in ipairs(ui.hidden) do fn(record) end
		end
		ui.run(widget, now and "OnShow" or "OnHide")
	end
end

local function setShown(widget, shown)
	local record = records[widget]
	if record.shown == shown then return end   -- W5
	record.shown = shown
	sync(widget)
end
ui.setShown = setShown

local region = ui.ScriptRegion
local r = region.methods

local function shower(name, value)
	r[name] = function(self)
		local record = ui.rec(self, name)
		if ui.blocked(record, name) then return end
		setShown(self, value)
	end
end
shower("Show", true)
shower("Hide", false)
function r.SetShown(self, shown)
	local record = ui.rec(self, "SetShown")
	if ui.blocked(record, "SetShown") then return end
	setShown(self, ui.boolean(shown))
end
function r.IsShown(self) return ui.rec(self, "IsShown").shown end
function r.IsVisible(self) ui.rec(self, "IsVisible") return visible(self) end

function r.SetParent(self, parent)
	local record = ui.rec(self, "SetParent")
	if ui.blocked(record, "SetParent") then return end
	if parent ~= nil then ui.widget(parent, "Frame", "SetParent") end
	local up = parent
	while up do
		if up == self then error("SetParent: a widget cannot be inside itself", 2) end
		up = records[up].parent
	end
	if record.parent == parent then return end
	if record.parent then
		local list = records[record.parent].children
		for i, child in ipairs(list) do
			if child == self then remove(list, i) break end
		end
	end
	record.parent = parent
	if parent then
		local list = records[parent].children
		list[#list + 1] = self
	end
	sync(self)
end
ui.scripts(region, "OnShow OnHide OnSizeChanged")

-- Alpha and scale: of frames and regions --------------------------------------------------------------------------------

local function alphaAndScale(kind)
	local m = kind.methods
	function m.SetAlpha(self, alpha)
		local record = ui.rec(self, "SetAlpha")
		if G.issecretvalue(alpha) and G.type(alpha) == "number" then
			record.alpha = alpha   -- W15
		else
			record.alpha = max(0, min(1, ui.number(alpha, "SetAlpha")))
		end
	end
	function m.GetAlpha(self) return ui.rec(self, "GetAlpha").alpha or 1 end
	function m.SetAlphaFromBoolean(self, flag, whenTrue, whenFalse)
		local record = ui.rec(self, "SetAlphaFromBoolean")
		whenTrue, whenFalse = ui.optional(whenTrue, "SetAlphaFromBoolean") or 1, ui.optional(whenFalse, "SetAlphaFromBoolean") or 0
		if G.type(flag) ~= "boolean" then error("SetAlphaFromBoolean: a boolean expected", 2) end
		if G.issecretvalue(flag) then
			record.alpha = Mock.Secret(Mock.Reveal(flag) and whenTrue or whenFalse)
		else
			record.alpha = flag and whenTrue or whenFalse
		end
	end
	function m.SetScale(self, scale)
		local record = ui.rec(self, "SetScale")
		if ui.blocked(record, "SetScale") then return end
		if not (ui.number(scale, "SetScale") > 0) then error("SetScale: a number above 0 expected", 2) end
		record.scale = scale
	end
	function m.GetScale(self) return ui.rec(self, "GetScale").scale or 1 end
	function m.GetEffectiveScale(self) ui.rec(self, "GetEffectiveScale") return ui.effectiveScale(self) end
	ui.keep(kind, "SetIgnoreParentAlpha", "ignoreParentAlpha", ui.check.flag)
end

-- Regions: textures, lines and texts ------------------------------------------------------------------------------------

local drawn = ui.kind("Region", { region }, { "Region", "Animatable" })
ui.Region = drawn
alphaAndScale(drawn)

ui.layers = { BACKGROUND = true, BORDER = true, ARTWORK = true, OVERLAY = true, HIGHLIGHT = true }
function ui.layer(value, name)
	if not ui.layers[value] then error(name .. ": a draw layer expected, got " .. tostring(value), 3) end
	return value
end
function drawn.methods.SetDrawLayer(self, layer, sublevel)
	local record = ui.rec(self, "SetDrawLayer")
	record.look.layer, record.look.sublevel = ui.layer(layer, "SetDrawLayer"), ui.optional(sublevel, "SetDrawLayer")
	record.layerUnknown = nil
end
-- G24: the layer and the level in it, 0 when none was given.
function drawn.methods.GetDrawLayer(self)
	local record = ui.rec(self, "GetDrawLayer")
	if record.layerUnknown then
		error("GetDrawLayer: " .. record.layerUnknown .. " made this texture, and the layer the client gives it is not known (G24)", 2)
	end
	return record.look.layer, record.look.sublevel or 0
end

-- V18: the numbers of a colour may be secret.
local function colour(name, red, green, blue, alpha)
	local type = G.type
	if alpha == nil then alpha = 1 end
	if type(red) ~= "number" or type(green) ~= "number" or type(blue) ~= "number" or type(alpha) ~= "number" then
		error(name .. ": the numbers of a colour expected", 3)
	end
	return { red, green, blue, alpha }
end
ui.colour = colour
function drawn.methods.SetVertexColor(self, red, green, blue, alpha)
	ui.rec(self, "SetVertexColor").look.vertexColor = colour("SetVertexColor", red, green, blue, alpha)
end
function drawn.methods.GetVertexColor(self)
	local c = ui.rec(self, "GetVertexColor").look.vertexColor
	if not c then return 1, 1, 1, 1 end
	return c[1], c[2], c[3], c[4]
end
function drawn.methods.SetVertexColorFromBoolean(self, flag, whenTrue, whenFalse)
	local record = ui.rec(self, "SetVertexColorFromBoolean")
	if G.type(flag) ~= "boolean" or type(whenTrue) ~= "table" or type(whenFalse) ~= "table" then
		error("SetVertexColorFromBoolean: a boolean and two colours expected", 2)
	end
	local secret = G.issecretvalue(flag)
	if secret then flag = Mock.Reveal(flag) end
	local c = flag and whenTrue or whenFalse
	record.look.vertexColor = colour("SetVertexColorFromBoolean", c.r, c.g, c.b, c.a)
end

-- A region inside a frame.
function ui.newRegion(kind, frame, name)
	local widget, record = ui.new(kind, name)
	record.parent, record.shown, record.children = frame, true, {}
	local list = records[frame].children
	list[#list + 1] = widget
	record.reported = visible(widget)
	if name then
		-- W10 was asked of frames only
		if rawget(G, name) ~= nil then error("a global '" .. name .. "' already exists: nobody knows what the client does (W10)", 3) end
		rawset(G, name, widget)
	end
	return widget, record
end

-- Frames ----------------------------------------------------------------------------------------------------------------

local frame = ui.kind("Frame", { region }, { "Frame", "Animatable" })
ui.Frame = frame
local f = frame.methods
alphaAndScale(frame)
ui.scripts(frame, "OnEvent OnUpdate OnAttributeChanged", "OnLoad OnGamePadButtonDown OnGamePadButtonUp OnGamePadStick")

local frames = {}   -- in the order they were made
ui.frames = frames

local STRATA = { "WORLD", "BACKGROUND", "LOW", "MEDIUM", "HIGH", "DIALOG", "FULLSCREEN", "FULLSCREEN_DIALOG", "TOOLTIP" }
local strataRank = {}
for i, name in ipairs(STRATA) do strataRank[name] = i end
ui.strataRank = strataRank

local function level(widget)
	local record = records[widget]
	if record.level then return record.level end
	return record.parent and level(record.parent) + 1 or 0   -- W12
end
local function strata(widget)
	while widget do
		local record = records[widget]
		if record.strata then return record.strata end
		widget = record.parent
	end
	return "MEDIUM"
end
ui.level, ui.strata = level, strata

-- W20: a frame that moves takes with it, by as much, what is in it and was given a level; the rest follows by itself (W12).
local function carry(record, by)
	for _, child in ipairs(record.children or {}) do
		local held = records[child]
		if held.level then held.level = lua.math.max(held.level + by, 0) end
		carry(held, by)
	end
end

-- The opacity of a frame with that of what holds it, up to one that does not follow its parent (Blizzard's documentation of SimpleFrameAPI).
-- A hidden value anywhere hides the answer.
function f.GetEffectiveAlpha(self)
	ui.rec(self, "GetEffectiveAlpha")
	local alpha, hidden, widget = 1, false, self
	while widget do
		local record = records[widget]
		local own = record.alpha or 1
		if G.issecretvalue(own) then own, hidden = Mock.Reveal(own), true end
		alpha = alpha * own
		widget = not record.look.ignoreParentAlpha and record.parent or nil
	end
	return hidden and Mock.Secret(alpha) or alpha
end
-- W24, guessed: a level that was given stays when the frame, or what holds it, moves to another parent.
function f.GetFrameLevel(self) ui.rec(self, "GetFrameLevel") return level(self) end
function f.SetFrameLevel(self, value)
	local record = ui.rec(self, "SetFrameLevel")
	if ui.blocked(record, "SetFrameLevel") then return end
	if ui.number(value, "SetFrameLevel") < 0 or value ~= floor(value) then error("SetFrameLevel: a whole number, 0 or more", 2) end
	local by = value - level(self)
	record.level = value
	carry(record, by)
end
function f.GetFrameStrata(self) ui.rec(self, "GetFrameStrata") return strata(self) end
function f.SetFrameStrata(self, value)
	local record = ui.rec(self, "SetFrameStrata")
	if ui.blocked(record, "SetFrameStrata") then return end
	if not strataRank[value] then error("SetFrameStrata: a strata of the client expected, got " .. tostring(value), 2) end
	record.strata = value
end

-- The order among frames of the same strata and level: the one raised last is on top.
local raises = 0
local function raiser(name, sign)
	f[name] = function(self)
		local record = ui.rec(self, name)
		if ui.blocked(record, name) then return end
		raises = raises + 1
		record.raised = sign * raises
	end
end
raiser("Raise", 1)
raiser("Lower", -1)

local function children(self, name, frameWanted)
	local out = {}
	for _, child in ipairs(ui.rec(self, name).children) do
		if ui.isa(records[child].kind, "Frame") == frameWanted then out[#out + 1] = child end
	end
	return lua.unpack(out)
end
function f.GetChildren(self) return children(self, "GetChildren", true) end
function f.GetRegions(self) return children(self, "GetRegions", false) end

-- Settings of a window that only the eye or the hand sees.
ui.keep(frame, "SetClipsChildren", "clipsChildren", ui.check.flag)
ui.keep(frame, "SetHyperlinksEnabled", "hyperlinks", ui.check.flag)
ui.keep(frame, "SetToplevel", "toplevel", ui.check.flag)
ui.keep(frame, "SetDontSavePosition", "dontSavePosition", ui.check.flag)
ui.keep(frame, "SetClampedToScreen", "clampedToScreen", ui.check.flag)
-- W21: only what SetClampedToScreen was told is known.
function f.IsClampedToScreen(self)
	local told = ui.rec(self, "IsClampedToScreen").look.clampedToScreen
	if told == nil then
		error("IsClampedToScreen: SetClampedToScreen was not called, and what the client or a template of the game answers then is "
			.. "not known (W21)", 2)
	end
	return told
end
ui.keep(frame, "SetClampRectInsets", "clampInsets", ui.check.numbers(4))
ui.keep(frame, "SetHitRectInsets", "hitInsets", ui.check.numbers(4))
-- G25: left, right, top, bottom. A frame made from a template and never told may have some of its own.
function f.GetHitRectInsets(self)
	local record = ui.rec(self, "GetHitRectInsets")
	local told = record.look.hitInsets
	if told then return told[1], told[2], told[3], told[4] end
	if record.template then
		error("GetHitRectInsets: SetHitRectInsets was not called, and what " .. record.template .. " sets in the client is not known (G25)",
			2)
	end
	return 0, 0, 0, 0
end

-- SetAttribute keeps a value and runs OnAttributeChanged, also for the value it had (K11); a secret one is refused, nobody knows what a secure frame
-- does with it.
function f.SetAttribute(self, name, value)
	local record = ui.rec(self, "SetAttribute")
	if ui.blocked(record, "SetAttribute") then return end
	if type(name) ~= "string" or G.issecretvalue(value) then error("SetAttribute: a name and a value expected", 2) end
	record.look.attributes = record.look.attributes or {}
	record.look.attributes[name] = value
	ui.run(self, "OnAttributeChanged", name, value)
end
function f.GetAttribute(self, name)
	local all = ui.rec(self, "GetAttribute").look.attributes
	return all and all[name]
end

-- Moving and sizing -----------------------------------------------------------------------------------------------------

function f.SetMovable(self, value) ui.rec(self, "SetMovable").movable = ui.boolean(value) end
function f.SetResizable(self, value) ui.rec(self, "SetResizable").resizable = ui.boolean(value) end
function f.SetUserPlaced(self, value)
	local record = ui.rec(self, "SetUserPlaced")
	if not (record.movable or record.resizable) then error("SetUserPlaced: the frame is not movable or resizable", 2) end
	record.look.userPlaced = ui.boolean(value)
end
function f.SetResizeBounds(self, minWidth, minHeight, maxWidth, maxHeight)
	local record = ui.rec(self, "SetResizeBounds")
	record.bounds = { ui.number(minWidth, "SetResizeBounds"), ui.number(minHeight, "SetResizeBounds"),
		ui.optional(maxWidth, "SetResizeBounds"), ui.optional(maxHeight, "SetResizeBounds") }
	record.look.resizeBounds = record.bounds
end
-- G26: only what SetResizeBounds was told is known, all four limits of it.
function f.GetResizeBounds(self)
	local bounds = ui.rec(self, "GetResizeBounds").bounds
	if not (bounds and bounds[3] and bounds[4]) then
		error("GetResizeBounds: SetResizeBounds was not called with all four limits, and what the client answers for one it was not "
			.. "given is not known (G26)", 2)
	end
	return bounds[1], bounds[2], bounds[3], bounds[4]
end
function f.RegisterForDrag(self, ...)
	local record = ui.rec(self, "RegisterForDrag")
	record.drag = {}
	for _, button in ipairs({ ... }) do record.drag[ui.text(button, "RegisterForDrag")] = true end
end

-- G8: a frame that is moved or sized is left with one anchor, TOPLEFT to the screen's BOTTOMLEFT. A frame that was moved and
-- is at the middle of the screen is left CENTER on the screen's CENTER, as the client was seen to do.
local function anchorInPlace(record)
	local left, bottom, width, height = ui.rect(record.object)
	if not left then return end
	local eff = ui.effectiveScale(record.object)
	record.width, record.height = width / eff, height / eff
	record.points = { { point = "TOPLEFT", toPoint = "BOTTOMLEFT", x = left / eff, y = (bottom + height) / eff } }
end

local function anchorAtMiddle(record)
	local left, bottom, width, height = ui.rect(record.object)
	if not left then return end
	local screenLeft, screenBottom, screenWidth, screenHeight = ui.rect(G.UIParent)
	local dx = left + width / 2 - screenLeft - screenWidth / 2
	local dy = bottom + height / 2 - screenBottom - screenHeight / 2
	if lua.math.abs(dx) > 0.5 or lua.math.abs(dy) > 0.5 then return end
	local eff = ui.effectiveScale(record.object)
	record.points = { { point = "CENTER", toPoint = "CENTER", x = dx / eff, y = dy / eff } }
end

local function start(name, sizing)
	f[name] = function(self, point)
		local record = ui.rec(self, name)
		if ui.blocked(record, name) then return end
		if sizing then
			if not record.resizable then error(name .. ": the frame is not resizable", 2) end
			point = point or "BOTTOMRIGHT"
			if point ~= "BOTTOMRIGHT" and point ~= "RIGHT" and point ~= "BOTTOM" then
				error(name .. ": the mock client sizes from BOTTOMRIGHT, RIGHT and BOTTOM only", 2)
			end
		elseif not record.movable then
			error(name .. ": the frame is not movable", 2)
		end
		anchorInPlace(record)
		ui.moving = { record = record, size = sizing and point or nil }
	end
end
start("StartMoving", false)
start("StartSizing", true)
function f.StopMovingOrSizing(self)
	local record = ui.rec(self, "StopMovingOrSizing")
	if ui.blocked(record, "StopMovingOrSizing") then return end
	if ui.moving and ui.moving.record == record then
		if not ui.moving.size then anchorAtMiddle(record) end
		ui.moving = nil
	end
end

-- The mouse moved by (dx, dy) screen units: what is being moved or sized follows it.
function ui.follow(dx, dy)
	local moving = ui.moving
	if not moving then return end
	local record = moving.record
	local eff = ui.effectiveScale(record.object)
	if not moving.size then
		local p = record.points[1]
		p.x, p.y = p.x + dx / eff, p.y + dy / eff
		return
	end
	local width = record.width + (moving.size ~= "BOTTOM" and dx / eff or 0)
	local height = record.height - (moving.size ~= "RIGHT" and dy / eff or 0)
	local b = record.bounds
	if b then
		width, height = max(width, b[1]), max(height, b[2])
		if b[3] then width = min(width, b[3]) end
		if b[4] then height = min(height, b[4]) end
	end
	record.width, record.height = max(width, 0), max(height, 0)
end

-- Events ----------------------------------------------------------------------------------------------------------------

-- Those the interfaces of the addons register, each found in the documentation of the client (W8).
local events = {}
function Mock.KnowEvent(...)
	for _, name in ipairs({ ... }) do events[name] = true end
end
for name in lua.string.gmatch([[
	ADDON_ACTION_BLOCKED ADDON_ACTION_FORBIDDEN ADDON_LOADED ADDON_RESTRICTION_STATE_CHANGED CHAT_MSG_ADDON
	CHAT_MSG_SYSTEM CHAT_MSG_WHISPER COMPACT_UNIT_FRAME_PROFILES_LOADED DISPLAY_SIZE_CHANGED ENCOUNTER_END
	ENCOUNTER_START GET_ITEM_INFO_RECEIVED GLOBAL_MOUSE_DOWN GROUP_ROSTER_UPDATE GUILDTABARD_UPDATE GUILD_RANKS_UPDATE
	GUILD_ROSTER_UPDATE
	INSPECT_READY ITEM_DATA_LOAD_RESULT LFG_LIST_ACTIVE_ENTRY_UPDATE LFG_LIST_ENTRY_CREATION_FAILED
	LFG_LIST_ENTRY_EXPIRED_TIMEOUT LFG_LIST_ENTRY_EXPIRED_TOO_MANY_PLAYERS LOOT_CLOSED LOOT_OPENED
	MODIFIER_STATE_CHANGED PARTY_LEADER_CHANGED PLAYER_AVG_ITEM_LEVEL_UPDATE PLAYER_CONTROL_GAINED PLAYER_CONTROL_LOST
	PLAYER_ENTERING_WORLD PLAYER_EQUIPMENT_CHANGED PLAYER_GUILD_UPDATE PLAYER_LEVEL_UP PLAYER_LOGIN PLAYER_LOGOUT
	PLAYER_REGEN_DISABLED PLAYER_REGEN_ENABLED PLAYER_ROLES_ASSIGNED PLAYER_SPECIALIZATION_CHANGED PLAYER_TARGET_CHANGED
	QUEST_ACCEPTED QUEST_DATA_LOAD_RESULT QUEST_LOG_UPDATE QUEST_REMOVED QUEST_TURNED_IN SKILL_LINES_CHANGED
	UI_SCALE_CHANGED UNIT_ENTERED_VEHICLE UNIT_EXITED_VEHICLE UNIT_PET UNIT_QUEST_LOG_CHANGED UNIT_TARGET
	UNIT_THREAT_LIST_UPDATE UNIT_THREAT_SITUATION_UPDATE ZONE_CHANGED_NEW_AREA]], "%S+") do events[name] = true end

local function checkEvent(event, method)
	if type(event) ~= "string" then error(method .. ": the name of an event expected", 3) end
	if not events[event] then
		error("Frame:" .. method .. '(): Attempt to register unknown event "' .. event ..
			'" (the mock client knows those of the interfaces: Mock.KnowEvent adds one)', 3)
	end
end
local registrations = 0

-- W9: a frame keeps its turn for an event it registers again without having let go of it.
local function turn(record, event)
	record.turns = record.turns or {}
	if not record.events[event] then
		registrations = registrations + 1
		record.turns[event] = registrations
	end
end

function f.RegisterEvent(self, event)
	local record = ui.rec(self, "RegisterEvent")
	checkEvent(event, "RegisterEvent")
	turn(record, event)
	record.events[event] = true
	return true
end
function f.RegisterUnitEvent(self, event, ...)
	local record = ui.rec(self, "RegisterUnitEvent")
	checkEvent(event, "RegisterUnitEvent")
	local units = {}
	for _, unit in ipairs({ ... }) do units[ui.text(unit, "RegisterUnitEvent")] = true end
	turn(record, event)
	record.events[event] = units
	return true
end
function f.UnregisterEvent(self, event) ui.rec(self, "UnregisterEvent").events[event] = nil end
function f.UnregisterAllEvents(self) ui.rec(self, "UnregisterAllEvents").events = {} end
function f.IsEventRegistered(self, event) return ui.rec(self, "IsEventRegistered").events[event] ~= nil end

-- The frames registered for an event, in the order they registered it (W9).
local function listeners(event)
	local heard = {}
	for _, widget in ipairs(frames) do
		if records[widget].events[event] then heard[#heard + 1] = widget end
	end
	lua.table.sort(heard, function(a, b) return records[a].turns[event] < records[b].turns[event] end)
	return heard
end

-- An event the mock client does not know is refused: a wrong name would have no listener, and pass.
function Mock.Listeners(event)
	if not events[event] then error('Mock.Listeners: "' .. tostring(event) .. '" is not an event the mock client knows', 2) end
	local heard = listeners(event)
	return #heard, heard
end

function Mock.Fire(event, ...)
	if not events[event] then error('Mock.Fire: "' .. tostring(event) .. '" is not an event the mock client knows', 2) end
	local unit = ...
	for _, widget in ipairs(listeners(event)) do
		local registered = records[widget].events[event]   -- a handler before this one may have taken it away
		if registered == true or (registered and registered[unit]) then ui.run(widget, "OnEvent", event, ...) end
	end
end

-- Every frame: sizes that changed, animations, then OnUpdate of what is seen (W13, W14).
function ui.animate() end
local function update(elapsed)
	local list = {}
	for _, widget in ipairs(frames) do
		if ui.has(widget, "OnUpdate") then list[#list + 1] = widget end
	end
	for _, widget in ipairs(list) do
		if visible(widget) then ui.run(widget, "OnUpdate", elapsed) end
	end
end
Mock.OnFrame(function(elapsed)
	ui.layoutPass()
	ui.animate(elapsed)
	update(elapsed)
end)

-- CreateFrame -----------------------------------------------------------------------------------------------------------

ui.types = { Frame = { kind = frame } }   -- what CreateFrame makes: the type, and what a new one starts with
ui.templates = {}

-- The types of frame the client has and nobody needed here yet (W11).
local OTHERS = {}
for name in lua.string.gmatch([[Model PlayerModel CinematicModel DressUpModel TabardModel ModelScene ColorSelect MessageFrame
	GameTooltip Minimap AuraContainer AuraButton ItemButton Browser MovieFrame FogOfWarFrame OffScreenFrame Checkout DropdownButton
	ArchaeologyDigSiteFrame ModelSceneFrame UnitPositionFrame]], "%S+") do OTHERS[name] = true end

function ui.create(kind, name, parent)
	local widget, record = ui.new(kind, name)
	record.parent, record.shown, record.children, record.events = parent, true, {}, {}
	if parent then
		local list = records[parent].children
		list[#list + 1] = widget
	end
	frames[#frames + 1] = widget
	record.made = #frames
	record.reported = visible(widget)
	if name and rawget(G, name) == nil then rawset(G, name, widget) end   -- W10: the name keeps the first
	return widget, record
end

function G.CreateFrame(typeName, name, parent, template, id)
	local made = ui.types[typeName]
	if not made then
		if OTHERS[typeName] then
			error("the client has the frame type '" .. typeName .. "', the mock client does not: add it to Mock/", 2)
		end
		error("CreateFrame(): Unknown frame type '" .. tostring(typeName) .. "'", 2)   -- W11
	end
	if name ~= nil and type(name) ~= "string" then error("CreateFrame(): the name must be a text", 2) end
	if parent ~= nil then ui.widget(parent, "Frame", "CreateFrame(parent)") end
	local from
	if template ~= nil and template ~= "" then   -- W17
		from = ui.templates[template]
		if not from then
			error("CreateFrame(): the mock client does not have the template '" .. tostring(template) .. "': add it to Mock/", 2)
		end
		if from.type ~= typeName then error("CreateFrame(): the template " .. template .. " is for a " .. from.type, 2) end
		if from.create then from.create() end   -- may refuse, before anything is made
	end
	local widget, record = ui.create(made.kind, name, parent)   -- W16: without a parent it has none
	record.id = ui.optional(id, "CreateFrame(id)")
	if from then record.template, record.look.template = template, template end   -- W23
	if made.setup then made.setup(record) end
	if from and from.setup then from.setup(record) end
	return widget
end

-- UIParent is the screen; the minimap is a frame at its top right, of a size we chose.
local parent, root = ui.create(frame, "UIParent")
root.screenRoot, root.scale = true, ui.screen.scale
local minimap = ui.create(ui.kind("Minimap", { frame }, {}), "Minimap", parent)
minimap:SetSize(140, 140)
minimap:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -10, -10)
