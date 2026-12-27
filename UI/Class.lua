-- The ground: how a class is made (ADR 0006, points 3 to 7). A class is one table of methods. Lua 5.1. GPL-3.0. Written for the kit.
--
-- * What is not on the screen is an object with a metatable: Class.Object(class, { ... }).
-- * What is on the screen is a frame of the client, which has a metatable of its own: Class.Put(frame, class) copies the methods on it. They
--   are the same functions for every object, and none takes the place of a method of the client.
local _, ns = ...
ns.Kit = ns.Kit or {}

local Class = {}
ns.Kit.Class = Class

local names = setmetatable({}, { __mode = "k" })     -- class -> its name, for the errors
local fits = setmetatable({}, { __mode = "k" })      -- class -> the types of widget it was already compared with

-- A new class. Each behaviour is a table of methods that are added to it; two with the same method are a mistake.
function Class.New(name, ...)
	local class = {}
	class.__index = class
	names[class], fits[class] = name, {}
	for i = 1, select("#", ...) do
		for key, method in pairs((select(i, ...))) do
			if class[key] ~= nil then error(name .. ": two behaviours have the method " .. tostring(key), 2) end
			class[key] = method
		end
	end
	return class
end

function Class.Object(class, object) return setmetatable(object, class) end

-- Copies the methods of `class` on a frame, and gives it the table of its private values, `frame.kit`. The first frame of each type is
-- looked at: a method the client has already is refused.
function Class.Put(frame, class)
	local kind = frame:GetObjectType()
	if not fits[class][kind] then
		for key in pairs(class) do
			if key ~= "__index" and frame[key] ~= nil then
				error(names[class] .. ": a " .. kind .. " of the client has already " .. tostring(key), 2)
			end
		end
		fits[class][kind] = true
	end
	for key, method in pairs(class) do
		if key ~= "__index" then frame[key] = method end
	end
	frame.kit = {}
	return frame
end
