-- What was painted on what, for the theme engine (layer 2 of ADR 0006; the flyweight of its table). Lua 5.1. GPL-3.0.
-- After Class.lua and Client.lua.
--
-- A painter remembers one thing about each object: its colour, its shape, its glow. Thousands of objects are painted in a few dozen ways, so
-- the ways are shared: a style is { paint, what, how } and what was worked out from them (the numbers of a colour), once for all the objects
-- that have it. An object costs one entry in a table, painting it again makes nothing new, and it cannot keep an old colour, because
-- there is no colour of its own to forget.
--
-- `paint` is a table of functions:
--   mix(style)            works out what the style needs, from the look of now; the engine calls it again when the look changes
--   put(object, style)    puts it on the object
--   leave(object)         if there is one: clears what the next paint would not cover
--
-- The objects are held weakly: who has no other holder is let go. The registry with weak keys is from UI/Theme.lua of Azeroth Accord, the
-- colours looked up once for each change from Azeroth Threatwarden; same owner, GPL-3.0.
local _, ns = ...
local Class, Client = ns.Kit.Class, ns.Kit.Client

local Painter = Class.New("Painter")
ns.Kit.Painter = Painter

function Painter.New()
	return Class.Object(Painter, { of = setmetatable({}, { __mode = "k" }), styles = {} })
end

local HELD = { __mode = "v" }   -- a style nobody has any more is let go

-- Paints `object` and remembers it. It takes the place of what this painter had put on it. An error of the object goes to the error
-- handler of the game; one of `mix` (a token that does not exist) to who called.
function Painter:Set(object, paint, what, how)
	local ofPaint = self.styles[paint]
	if not ofPaint then
		ofPaint = {}
		self.styles[paint] = ofPaint
	end
	local alike = ofPaint[what]
	if not alike then
		alike = setmetatable({}, HELD)
		ofPaint[what] = alike
	end
	local style = alike[how]
	if not style then
		style = { paint = paint, what = what, how = how }
		paint.mix(style)
		alike[how] = style
	end
	local before = self.of[object]
	if before and before.paint ~= paint and before.paint.leave then Client.Call(before.paint.leave, object) end
	self.of[object] = style
	Client.Call(paint.put, object, style)
	return object
end

-- Puts on `object` what it has already: something else covered it.
function Painter:Put(object)
	local style = self.of[object]
	if style then Client.Call(style.paint.put, object, style) end
end

function Painter:Forget(object)
	local style = self.of[object]
	if style and style.paint.leave then Client.Call(style.paint.leave, object) end
	self.of[object] = nil
end

-- The look changed: every style is worked out again, then every object is painted, shown or not. An object that fails stops no other.
function Painter:Again()
	for _, ofPaint in pairs(self.styles) do
		for _, alike in pairs(ofPaint) do
			for _, style in pairs(alike) do style.paint.mix(style) end
		end
	end
	local call = Client.Call
	for object, style in pairs(self.of) do call(style.paint.put, object, style) end
end
