-- The ground: one small signal (the observer of ADR 0006), for the theme, the settings and the events of the game. Lua 5.1. GPL-3.0.
-- Written for the kit.
--
-- Who listens is an object, and is held weakly: when nothing else holds it, it is let go with what it listens to. For that the function must
-- not hold the object: it receives it, so that all the objects of a class can give the same function.
--   signal:Listen(frame, Class.OnTheme)     then     signal:Fire(changed)     runs     Class.OnTheme(frame, changed)
local _, ns = ...
local Class = ns.Kit.Class

local Signal = Class.New("Signal")
ns.Kit.Signal = Signal

function Signal.New()
	return Class.Object(Signal, { of = setmetatable({}, { __mode = "k" }) })
end

-- `fn(owner, ...)` runs at each Fire. The same function twice for one owner counts once.
function Signal:Listen(owner, fn)
	local list = self.of[owner]
	if not list then
		list = {}
		self.of[owner] = list
	end
	for _, one in ipairs(list) do
		if one == fn then return end
	end
	list[#list + 1] = fn
end

-- `owner` listens no more: to `fn`, or to nothing at all without it.
function Signal:Leave(owner, fn)
	local list = self.of[owner]
	if not list then return end
	for i = #list, 1, -1 do
		if fn == nil or list[i] == fn then table.remove(list, i) end
	end
	if not list[1] then self.of[owner] = nil end
end

-- Tells who listens now, in no order between two owners. An error of one goes to the error handler of the game and stops nobody else.
-- Who begins to listen while the signal is fired hears the next one; who leaves is not called any more.
function Signal:Fire(...)
	local owners, calls = {}, {}
	for owner, list in pairs(self.of) do
		for _, fn in ipairs(list) do
			owners[#owners + 1], calls[#calls + 1] = owner, fn
		end
	end
	for i, fn in ipairs(calls) do
		for _, one in ipairs(self.of[owners[i]] or {}) do
			if one == fn then
				ns.Kit.Client.Call(fn, owners[i], ...)
				break
			end
		end
	end
end
