-- The base of the components: what comes and goes is used again (the object pool of ADR 0006). Lua 5.1. GPL-3.0. Written for the kit.
-- After Class.lua. A frame of the client is never thrown away, so a row, a menu or a short message that is not needed any more waits here.
local _, ns = ...
local Kit = ns.Kit
local Class = Kit.Class

local Pool = Class.New("Pool")
Kit.Pool = Pool

-- `make(...)` makes one, with what Take was given; `clean(object)` puts away what the next one must not find, when it is given back.
function Pool.New(make, clean)
	return Class.Object(Pool, { make = make, clean = clean, free = {}, waits = {} })
end

-- One that waits, or a new one. The second answer says that it is new.
function Pool:Take(...)
	local last = #self.free
	local object = self.free[last]
	if object == nil then return self.make(...), true end
	self.free[last], self.waits[object] = nil, nil
	return object, false
end

-- Gives one back. Twice is a mistake: two would have the same one.
function Pool:Give(object)
	if self.waits[object] then return Kit.Client.Wrong("a pool was given the same thing twice", 2) end
	self.waits[object] = true
	if self.clean then self.clean(object) end
	self.free[#self.free + 1] = object
end
