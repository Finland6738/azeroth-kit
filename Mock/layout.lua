-- Part 9: where each region is: points, sizes, the rectangle they give, and the screen.
--
-- Imitates: SetPoint, SetAllPoints, ClearAllPoints, GetPoint, GetNumPoints, SetSize, SetWidth, SetHeight, GetWidth, GetHeight,
-- GetSize, GetLeft, GetRight, GetTop, GetBottom, GetCenter, GetRect, GetScreenWidth, GetScreenHeight, GetPhysicalScreenSize,
-- GetCursorPosition. Facts G1 to G7, G12 and W14 of docs/client-facts.md.
--
-- The rectangle is worked out from the anchors each time it is asked. Screen units are those of the game: the screen is 768
-- high, and a region's own units are those times its effective scale. OnSizeChanged runs at the next frame (W14).
-- What hangs, also through others, on the fill of a StatusBar that holds a secret has a secret size (V13).
--
-- Gives the tests:
--   Mock.SetScreen(width, height, uiScale)   another screen: the pixels and the scale of the interface; UIParent follows, and
--                                            DISPLAY_SIZE_CHANGED and UI_SCALE_CHANGED are fired
local Mock, G, H = ...
local lua = H.lua
local type, error, ipairs, tostring, max = lua.type, lua.error, lua.ipairs, lua.tostring, lua.math.max

local ui = Mock.ui
local records = ui.records

ui.screen = { width = 1366, height = 768, scale = 1 }   -- G7: chosen
ui.cursor = { x = 0, y = 0 }                            -- in screen units

local AT = {
	TOPLEFT = { 0, 1 }, TOP = { 0.5, 1 }, TOPRIGHT = { 1, 1 }, LEFT = { 0, 0.5 }, CENTER = { 0.5, 0.5 }, RIGHT = { 1, 0.5 },
	BOTTOMLEFT = { 0, 0 }, BOTTOM = { 0.5, 0 }, BOTTOMRIGHT = { 1, 0 },
}

local function screenSize() return 768 * ui.screen.width / ui.screen.height, 768 end

function ui.effectiveScale(widget)
	local scale = 1
	while widget do
		local record = records[widget]
		scale = scale * (record.scale or 1)
		widget = record.parent
	end
	return scale
end

local function naturalSize(record, width)
	if record.natural then return record.natural(record, width) end
	return 0, 0
end

local rect

-- What the anchors say of each axis: position in the screen for each fraction of the region (0 left or bottom, 1 the other side).
local function constraints(record, seen)
	if #record.points == 0 then return nil end
	local eff = ui.effectiveScale(record.object)
	local xs, ys = {}, {}
	for _, p in ipairs(record.points) do
		local left, bottom, width, height
		if p.to then
			left, bottom, width, height = rect(p.to, seen)
		else
			left, bottom = 0, 0
			width, height = screenSize()
		end
		if not left then return nil end
		local own, their = AT[p.point], AT[p.toPoint]
		xs[own[1]] = xs[own[1]] or left + their[1] * width + p.x * eff
		ys[own[2]] = ys[own[2]] or bottom + their[2] * height + p.y * eff
	end
	return xs, ys, eff
end

-- The start and the length of one axis: two anchors give both (G3, G4), one gives the start and the size does the rest.
local function axis(at, size)
	local a, b
	if at[0] and at[1] then
		a, b = 0, 1
	else
		for _, f in ipairs({ 0, 0.5, 1 }) do
			if at[f] then
				if not a then a = f else b = f end
			end
		end
	end
	if b then
		local length = (at[b] - at[a]) / (b - a)
		return at[a] - a * length, max(length, 0)
	end
	local length = size()
	return at[a] - a * length, length
end

-- left, bottom, width, height in screen units, or nothing when it cannot be known (G5).
function rect(widget, seen)
	local record = records[widget]
	if record.screenRoot then
		local width, height = screenSize()
		return 0, 0, width, height
	end
	seen = seen or {}
	if seen[widget] then return nil end
	-- One answer for each region in one question: else two anchors to one region double the work at every step of a chain.
	local known = seen.known or {}
	seen.known = known
	local at = known[widget]
	if at then return at[1], at[2], at[3], at[4] end
	seen[widget] = true
	local xs, ys, eff = constraints(record, seen)
	seen[widget] = nil
	if not xs then
		local scroll = record.scrollParent   -- the child of a scroll frame lies at its top
		if not scroll or #record.points > 0 then return nil end
		local left, bottom, _, height = rect(scroll, seen)
		if not left then return nil end
		local scale = ui.effectiveScale(widget)
		local own = (record.height or 0) * scale
		return left, bottom + height - own + (records[scroll].vscroll or 0) * scale, (record.width or 0) * scale, own
	end
	local left, width = axis(xs, function()
		local set = record.width
		return (set and set > 0 and set or (naturalSize(record))) * eff
	end)
	local bottom, height = axis(ys, function()
		local set = record.height
		if set and set > 0 then return set * eff end
		local _, natural = naturalSize(record, width / eff)
		return natural * eff
	end)
	known[widget] = { left, bottom, width, height }
	return left, bottom, width, height
end
ui.rect = rect

-- The width that text must fit in, in the region's own units: what two anchors give, or what was set; nil for no limit.
function ui.widthLimit(record)
	local xs, _, eff = constraints(record, { [record.object] = true })
	if xs then
		local first, last = xs[0] or xs[0.5], xs[1] or xs[0.5]
		if first and last and first ~= last then
			local _, width = axis(xs, function() return 0 end)
			return width / eff
		end
	end
	if record.width and record.width > 0 then return record.width end
end

local function size(widget)
	local record = records[widget]
	local left, _, width, height = rect(widget)
	if left then
		local eff = ui.effectiveScale(widget)
		return width / eff, height / eff
	end
	local w, h = record.width, record.height
	if not (w and w > 0) then w = naturalSize(record) end
	if not (h and h > 0) then
		local _, natural = naturalSize(record, w)
		h = natural
	end
	return w, h
end
ui.size = size

-- The type ------------------------------------------------------------------------------------------------------------

local region = ui.kind("ScriptRegion", { ui.Object }, { "ScriptRegion" })
ui.ScriptRegion = region
ui.scriptable(region)
local m = region.methods

local function checkPoint(point)
	if not AT[point] then error("SetPoint: a point of the client expected, got " .. tostring(point), 3) end   -- G1
	return point
end

-- Does where `from` is depend on where `widget` is?
local function dependsOn(from, widget, seen)
	if from == widget then return true end
	if not from or seen[from] then return false end
	seen[from] = true
	for _, p in ipairs(records[from].points) do
		if dependsOn(p.to, widget, seen) then return true end
	end
	return false
end

local function relative(record, value)
	if type(value) == "string" then value = lua.rawget(G, value) end
	if not ui.is(value, "ScriptRegion") then error("SetPoint: a region or the name of one expected", 3) end
	if value == record.object then error("SetPoint: cannot anchor to itself", 3) end        -- G2
	if dependsOn(value, record.object, {}) then error("SetPoint: the anchors would make a loop", 3) end
	return value
end

local function place(record, point, to, toPoint, x, y)
	for _, p in ipairs(record.points) do
		if p.point == point then
			p.to, p.toPoint, p.x, p.y = to, toPoint, x, y
			return
		end
	end
	record.points[#record.points + 1] = { point = point, to = to, toPoint = toPoint, x = x, y = y }
end

-- `method` gave a region a size or a place (controls.lua replaces it). Not a method around these: their errors would lose the line.
function ui.placed() end

-- G12: a region given as nil is the screen, which `to` nil is; with no argument for it, it is the parent. Seen in the game for
-- SetAllPoints; for SetPoint it is our reading.
function m.SetPoint(self, point, ...)
	local given, a, b, c, d = lua.select("#", ...), ...
	local record = ui.rec(self, "SetPoint")
	if ui.blocked(record, "SetPoint") then return end
	checkPoint(point)
	local to, toPoint, x, y = record.parent, point, 0, 0   -- G6
	if type(a) == "number" then
		x, y = a, ui.number(b, "SetPoint(offsetY)")
	else
		if a ~= nil then to = relative(record, a) elseif given > 0 then to = nil end
		if type(b) == "string" then
			toPoint, b, c = checkPoint(b), c, d
		end
		if b ~= nil or c ~= nil then x, y = ui.number(b, "SetPoint(offsetX)"), ui.number(c, "SetPoint(offsetY)") end
	end
	place(record, point, to, toPoint, x, y)
	ui.placed(record, "SetPoint")
end

function m.SetAllPoints(self, ...)
	local given, other = lua.select("#", ...), ...
	local record = ui.rec(self, "SetAllPoints")
	if ui.blocked(record, "SetAllPoints") then return end
	local to = record.parent
	if other ~= nil then to = relative(record, other) elseif given > 0 then to = nil end   -- G12
	record.points = {}
	place(record, "TOPLEFT", to, "TOPLEFT", 0, 0)
	place(record, "BOTTOMRIGHT", to, "BOTTOMRIGHT", 0, 0)
	ui.placed(record, "SetAllPoints")
end

function m.ClearAllPoints(self)
	local record = ui.rec(self, "ClearAllPoints")
	if ui.blocked(record, "ClearAllPoints") then return end
	record.points = {}
	ui.placed(record, "ClearAllPoints")
end

function m.GetNumPoints(self) return #ui.rec(self, "GetNumPoints").points end
function m.GetPoint(self, index)
	local p = ui.rec(self, "GetPoint").points[index or 1]
	if p then return p.point, p.to, p.toPoint, p.x, p.y end
end

function m.SetSize(self, width, height)
	local record = ui.rec(self, "SetSize")
	if ui.blocked(record, "SetSize") then return end
	width, height = ui.number(width, "SetSize(width)"), ui.number(height, "SetSize(height)")
	record.width, record.height = width, height
	ui.placed(record, "SetSize")
end
function m.SetWidth(self, width)
	local record = ui.rec(self, "SetWidth")
	if ui.blocked(record, "SetWidth") then return end
	record.width = ui.number(width, "SetWidth(width)")
	ui.placed(record, "SetWidth")
end
function m.SetHeight(self, height)
	local record = ui.rec(self, "SetHeight")
	if ui.blocked(record, "SetHeight") then return end
	record.height = ui.number(height, "SetHeight(height)")
	ui.placed(record, "SetHeight")
end

-- V13: is it the fill of a bar that holds a secret, or does it hang on one? `record.fillOf` is written by controls.lua.
local function onHiddenFill(record, seen)
	if seen[record] then return false end   -- once each: two anchors to one region would double the work at every step
	seen[record] = true
	local bar = record.fillOf and records[record.fillOf]
	if bar and (G.issecretvalue(bar.value) or G.issecretvalue(bar.minimum) or G.issecretvalue(bar.maximum)) then return true end
	for _, p in ipairs(record.points) do
		if p.to and onHiddenFill(records[p.to], seen) then return true end
	end
	return false
end
-- The size as the addon hears it.
local function told(widget)
	local width, height = size(widget)
	if onHiddenFill(records[widget], {}) then return Mock.Secret(width), Mock.Secret(height) end
	return width, height
end

function m.GetWidth(self) ui.rec(self, "GetWidth") local width = told(self) return width end
function m.GetHeight(self) ui.rec(self, "GetHeight") local _, height = told(self) return height end
function m.GetSize(self) ui.rec(self, "GetSize") return told(self) end

-- The sides, each in the region's own units; nothing when the region has no place.
local function sides(name, pick)
	m[name] = function(self)
		ui.rec(self, name)
		local left, bottom, width, height = rect(self)
		if not left then return end
		local eff = ui.effectiveScale(self)
		return pick(left / eff, bottom / eff, width / eff, height / eff)
	end
end
sides("GetLeft", function(left) return left end)
sides("GetBottom", function(_, bottom) return bottom end)
sides("GetRight", function(left, _, width) return left + width end)
sides("GetTop", function(_, bottom, _, height) return bottom + height end)
sides("GetCenter", function(left, bottom, width, height) return left + width / 2, bottom + height / 2 end)
sides("GetRect", function(left, bottom, width, height) return left, bottom, width, height end)

-- OnSizeChanged -------------------------------------------------------------------------------------------------------

local watched = {}   -- those with the script, in the order they got it

ui.watchers[#ui.watchers + 1] = function(record, name)
	if name ~= "OnSizeChanged" or record.sizeSeen then return end
	record.sizeSeen = { size(record.object) }
	watched[#watched + 1] = record
end

function ui.layoutPass()
	for _, record in ipairs({ lua.unpack(watched) }) do
		local width, height = size(record.object)
		if width ~= record.sizeSeen[1] or height ~= record.sizeSeen[2] then
			record.sizeSeen = { width, height }
			ui.run(record.object, "OnSizeChanged", told(record.object))
		end
	end
end

-- The screen ----------------------------------------------------------------------------------------------------------

function G.GetPhysicalScreenSize() return ui.screen.width, ui.screen.height end
function G.GetScreenWidth() return (screenSize()) / ui.screen.scale end
function G.GetScreenHeight() return 768 / ui.screen.scale end
function G.GetCursorPosition() return ui.cursor.x, ui.cursor.y end

function Mock.SetScreen(width, height, uiScale)
	if type(width) ~= "number" or type(height) ~= "number" or not (width > 0 and height > 0) then
		error("Mock.SetScreen: the width and the height of the screen in pixels", 2)
	end
	ui.screen = { width = width, height = height, scale = uiScale or 1 }
	records[G.UIParent].scale = ui.screen.scale
	Mock.Fire("DISPLAY_SIZE_CHANGED")
	Mock.Fire("UI_SCALE_CHANGED")
end
