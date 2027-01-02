-- Part 11: textures, lines, masks and colours.
--
-- Imitates: CreateTexture, CreateMaskTexture, CreateLine, CreateColor and what is set on a texture or a line. Facts G9, G11, G13, G15, G16,
-- G18, G21 to G23 and V1 of docs/client-facts.md. Nothing is drawn: what was set is kept, and Mock.Look gives it to a test.
--
-- Gives the tests:
--   Mock.MissingFile(path, ...)   the client does not have this file or atlas: SetTexture answers true and keeps nothing (G11),
--                                 SetAtlas answers false, SetFont raises
--   Mock.FileSize(path, w, h)     how large a picture is, in pixels: the client knows it, the mock client opens no file
--   Mock.Slice(texture)           how the client draws a texture cut in nine (G13), in points: how wide its left corner is and how high,
--                                 and how many points a pixel of its corners is
local Mock, G, H = ...
local lua = H.lua
local type, error, ipairs, tostring, unpack = lua.type, lua.error, lua.ipairs, lua.tostring, lua.unpack

local ui = Mock.ui
local records = ui.records

local missing = {}
ui.missing = missing
function Mock.MissingFile(...)
	for _, path in ipairs({ ... }) do missing[path] = true end
end

local sizes = {}
function Mock.FileSize(path, width, height) sizes[path] = { width, height or width } end

function Mock.Slice(texture)
	local record = records[texture]
	if not record then error("Mock.Slice: a texture", 2) end
	local file, cut = record.look.texture, record.look.sliceMargins
	local size = sizes[file]
	if not size then error("Mock.Slice: the size of " .. tostring(file) .. " is not known: say it with Mock.FileSize", 2) end
	local scale = lua.math.min(1, texture:GetWidth() / size[1], texture:GetHeight() / size[2])   -- G13
	return cut[1] * scale, cut[2] * scale, scale
end

-- Colours ---------------------------------------------------------------------------------------------------------------

-- A colour as CreateColor gives it: r, g, b and a. No interface calls a method of it, so it has none here.
local colourMeta = { __index = function(_, key)
	error("a colour has no '" .. tostring(key) .. "' in the mock client: add it to Mock/textures.lua with its source", 2)
end }
function G.CreateColor(red, green, blue, alpha)
	local c = ui.colour("CreateColor", red, green, blue, alpha)
	return lua.setmetatable({ r = c[1], g = c[2], b = c[3], a = c[4] }, colourMeta)
end

-- Textures --------------------------------------------------------------------------------------------------------------

local base = ui.kind("TextureBase", { ui.Region }, { "TextureBase" })
local t = base.methods

function t.SetTexture(self, asset, wrapH, wrapV, filter)
	local record = ui.rec(self, "SetTexture")
	local kind = G.type(asset)   -- the type of what a secret hides
	if kind == "string" and G.issecretvalue(asset) then   -- V1
		error("Texture:SetTexture(): Cannot set texture to a secret string value.", 2)
	end
	if asset ~= nil and kind ~= "string" and kind ~= "number" then error("SetTexture: a file expected", 2) end
	if asset ~= nil and missing[asset] then asset = nil end   -- G11
	local look = record.look
	look.texture, look.atlas, look.color = asset, nil, nil
	look.wrap, look.filter = (wrapH or wrapV) and { wrapH, wrapV } or nil, filter
	return true
end
function t.GetTexture(self) return ui.rec(self, "GetTexture").look.texture end
function t.SetColorTexture(self, red, green, blue, alpha)
	local look = ui.rec(self, "SetColorTexture").look
	look.color, look.texture, look.atlas = ui.colour("SetColorTexture", red, green, blue, alpha), nil, nil
end
function t.SetAtlas(self, atlas, useAtlasSize)
	local look = ui.rec(self, "SetAtlas").look
	atlas = ui.text(atlas, "SetAtlas")
	if missing[atlas] then return false end
	look.atlas, look.texture, look.color, look.useAtlasSize = atlas, nil, nil, ui.boolean(useAtlasSize)
	records[self].cutByAtlas = true   -- G18
	records[self].coordsUnknown = "SetAtlas"   -- G21
	return true
end
function t.GetAtlas(self) return ui.rec(self, "GetAtlas").look.atlas end
-- The texture is not cut in nine any more.
function t.ClearTextureSlice(self)
	local look = ui.rec(self, "ClearTextureSlice").look
	look.sliceMargins, look.sliceMode = nil, nil
end
function t.SetTexCoord(self, ...)
	local n = lua.select("#", ...)
	if n ~= 4 and n ~= 8 then error("SetTexCoord: 4 or 8 numbers", 2) end
	local out = { ... }
	for i = 1, n do ui.number(out[i], "SetTexCoord") end
	local record = ui.rec(self, "SetTexCoord")
	record.look.texCoord, record.coordsUnknown = out, nil
end
-- G21: the eight numbers of the four corners. Only what the client was told, or the whole file for a texture that was told nothing.
function t.GetTexCoord(self)
	local record = ui.rec(self, "GetTexCoord")
	if record.fillOf then
		error("GetTexCoord: this is the fill of a StatusBar, and what the bar does with its coordinates is not known (G21)", 2)
	end
	if record.coordsUnknown then
		error("GetTexCoord: " .. record.coordsUnknown .. " gave the texture its coordinates, and which they are is not known (G21)", 2)
	end
	local told = record.look.texCoord
	if not told then return 0, 0, 0, 1, 1, 0, 1, 1 end
	if #told == 8 then return unpack(told) end
	local left, right, top, bottom = unpack(told)
	return left, top, left, bottom, right, top, right, bottom
end
-- G9: the alpha of the vertex colour and the alpha of a texture are one value.
function t.SetVertexColor(self, red, green, blue, alpha)
	local record = ui.rec(self, "SetVertexColor")
	record.look.vertexColor = ui.colour("SetVertexColor", red, green, blue, alpha)
	record.alpha = record.look.vertexColor[4]
end
function t.SetAlpha(self, alpha)
	ui.Region.methods.SetAlpha(self, alpha)
	local record = ui.rec(self, "SetAlpha")
	local c = record.look.vertexColor
	if c then record.look.vertexColor = { c[1], c[2], c[3], record.alpha } end   -- a new one: a test may hold the other
end
function t.GetVertexColor(self)
	local record = ui.rec(self, "GetVertexColor")
	local c = record.look.vertexColor
	if not c then return 1, 1, 1, record.alpha or 1 end
	return c[1], c[2], c[3], record.alpha or 1
end

ui.keep(base, "SetBlendMode", "blendMode", ui.check.one("DISABLE BLEND ALPHAKEY ADD MOD"))
ui.keep(base, "SetDesaturated", "desaturated", ui.check.flag)
ui.keep(base, "SetHorizTile", "horizTile", ui.check.flag)
ui.keep(base, "SetRotation", "rotation", ui.check.number)
ui.keep(base, "SetSnapToPixelGrid", "snapToPixelGrid", ui.check.flag)
-- G22: a texture snaps until it is told not to.
function t.IsSnappingToPixelGrid(self)
	return ui.rec(self, "IsSnappingToPixelGrid").look.snapToPixelGrid ~= false
end
ui.keep(base, "SetTexelSnappingBias", "texelSnappingBias", ui.check.number)
function t.SetTextureSliceMargins(self, left, top, right, bottom)
	local record = ui.rec(self, "SetTextureSliceMargins")
	record.look.sliceMargins = { ui.number(left, "SetTextureSliceMargins"), ui.number(top, "SetTextureSliceMargins"),
		ui.number(right, "SetTextureSliceMargins"), ui.number(bottom, "SetTextureSliceMargins") }
	record.cutByAtlas = nil
end
-- G18: only what SetTextureSliceMargins was told is known.
function t.GetTextureSliceMargins(self)
	local record = ui.rec(self, "GetTextureSliceMargins")
	local cut = record.look.sliceMargins
	if not cut or record.cutByAtlas then
		error("GetTextureSliceMargins: SetTextureSliceMargins was not called (or SetAtlas came after it), and what the client answers "
			.. "then is not known (G18)", 2)
	end
	return cut[1], cut[2], cut[3], cut[4]
end
ui.keep(base, "SetTextureSliceMode", "sliceMode", ui.check.number)
-- The modes of a slice. Here for every client, so that a domain that fills `Enum` does not change what is found in it.
Mock.Into("Enum", { UITextureSliceMode = Mock.Namespace("Enum.UITextureSliceMode", { Stretched = 0, Tiled = 1 }) })

-- G15: 1 upper left, 2 lower left, 3 upper right, 4 lower right; how far each corner is from its place, y upwards.
local function corner(value, name)
	value = ui.number(value, name)
	if value ~= 1 and value ~= 2 and value ~= 3 and value ~= 4 then error(name .. ": a corner is a number from 1 to 4 (G15)", 3) end
	return value
end
function t.SetVertexOffset(self, index, x, y)
	local look = ui.rec(self, "SetVertexOffset").look
	index = corner(index, "SetVertexOffset")
	look.corners = look.corners or {}
	look.corners[index] = { ui.number(x, "SetVertexOffset"), ui.number(y, "SetVertexOffset") }
end
function t.GetVertexOffset(self, index)
	local at = (ui.rec(self, "GetVertexOffset").look.corners or {})[corner(index, "GetVertexOffset")]
	return at and at[1] or 0, at and at[2] or 0
end
function t.ClearVertexOffsets(self) ui.rec(self, "ClearVertexOffsets").look.corners = nil end

function t.SetGradient(self, orientation, from, to)
	local look = ui.rec(self, "SetGradient").look
	if orientation ~= "HORIZONTAL" and orientation ~= "VERTICAL" then error("SetGradient: HORIZONTAL or VERTICAL", 2) end
	if type(from) ~= "table" or type(to) ~= "table" then error("SetGradient: two colours of CreateColor expected", 2) end
	look.gradient = { orientation, ui.colour("SetGradient", from.r, from.g, from.b, from.a),
		ui.colour("SetGradient", to.r, to.g, to.b, to.a) }
end
function t.SetSpriteSheetCell(self, cell, ...)
	local record = ui.rec(self, "SetSpriteSheetCell")
	record.look.spriteCell = { ui.number(cell, "SetSpriteSheetCell"), ... }
	record.coordsUnknown = "SetSpriteSheetCell"   -- G21
end

local texture = ui.kind("Texture", { base }, {})
function texture.methods.AddMaskTexture(self, mask)
	local record = ui.rec(self, "AddMaskTexture")
	ui.widget(mask, "MaskTexture", "AddMaskTexture")
	record.look.masks = record.look.masks or {}
	record.look.masks[#record.look.masks + 1] = mask
end
local mask = ui.kind("MaskTexture", { base }, {})
local line = ui.kind("Line", { base }, { "Line" })

local function ends(name, field)
	line.methods[name] = function(self, point, relativeTo, x, y)
		local record = ui.rec(self, name)
		if relativeTo ~= nil then ui.widget(relativeTo, "ScriptRegion", name) end
		record.look[field] = { point, relativeTo, ui.optional(x, name) or 0, ui.optional(y, name) or 0 }
	end
end
ends("SetStartPoint", "startPoint")
ends("SetEndPoint", "endPoint")
ui.keep(line, "SetThickness", "thickness", ui.check.number)

-- G23: a line gives back what it was told, and what a new one answers is not known.
local function end_(name, field, setter)
	line.methods[name] = function(self)
		local told = ui.rec(self, name).look[field]
		if not told then
			error(name .. ": " .. setter .. " was not called, and what a new line answers is not known (G23)", 2)
		end
		if not told[2] then
			error(name .. ": " .. setter .. " was given no region, and what the client answers for it is not known (G23)", 2)
		end
		return told[1], told[2], told[3], told[4]
	end
end
end_("GetStartPoint", "startPoint", "SetStartPoint")
end_("GetEndPoint", "endPoint", "SetEndPoint")
function line.methods.GetThickness(self)
	local told = ui.rec(self, "GetThickness").look.thickness
	if not told then error("GetThickness: SetThickness was not called, and what a new line answers is not known (G23)", 2) end
	return told
end

-- On a frame ------------------------------------------------------------------------------------------------------------

local function creator(name, kind)
	ui.Frame.methods[name] = function(self, globalName, layer, inherits, sublevel)
		ui.rec(self, name)
		if inherits ~= nil then error(name .. ": the mock client has no templates for a region", 2) end
		layer = ui.layer(layer or "ARTWORK", name)
		local widget, record = ui.newRegion(kind, self, globalName)
		record.look.layer, record.look.sublevel = layer, ui.optional(sublevel, name)
		return widget
	end
end
creator("CreateTexture", texture)
creator("CreateMaskTexture", mask)
creator("CreateLine", line)
