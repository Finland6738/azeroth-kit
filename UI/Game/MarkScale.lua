-- The scale of the marks along a health: what lies between two marks, how many scales a hidden health may need, and how the worth of a mark is
-- written (docs/look.md, "The bars of who is on the screen"). Plain numbers, nothing on the screen: Marks.lua draws them. Lua 5.1. GPL-3.0.
-- From Bar.lua and Marks.lua of the gallery of the kit. After Settings.lua.
local _, ns = ...
-- This list may be in a folder of its own, with its own ns: it takes only the core of its version (ADR 0001, point 16).
if not (ns.Kit and ns.Kit.version == "1.1.0") then
	local found = not ns.Kit and "no core" or "the core of " .. tostring(ns.Kit.version or "an older kit")
	local function refuse() error("AzerothKit: this family is of 1.1.0 and this folder has " .. found
		.. " in ns.Kit. Set ns.Kit to the Kit of the core before its lists, with every external of the kit at one tag (ADR 0001, point 16)", 0) end
	ns.Kit = setmetatable({}, { __index = refuse, __newindex = refuse })
end
ns.Kit.Family("Game", ns)
local Kit = ns.Kit
local Settings, rule = Kit.Settings, Kit.ThemeData.healthMarks

local Scale = {}
Kit.MarkScale = Scale

-- (a short mark, a long one) in health.
function Scale.Of(greatest)
	if greatest <= rule.little.upTo then return rule.little.short, rule.little.short * rule.longEvery end
	local short, limit = rule.short, rule.upTo
	while greatest > limit do short, limit = short * rule.times, limit * rule.times end
	return short, short * rule.longEvery
end

-- The greatest health for which marks every `step`, on a bar `length` long, are not nearer than the rules say.
local function reach(step, length) return math.floor(length * step / rule.nearest) end

-- The greatest health with short marks every `short`: the size has a limit of its own, and a short bar less room.
local function shortUpTo(short, size, length) return math.min(rule.shortUpTo[size] or math.huge, reach(short, length)) end

-- What lies between one mark and the next in the size `size` on a bar `length` long, which is also what is written under it, and the worth of a
-- long one. Nothing when no mark is drawn: none is worth less than the health, or there is no room.
function Scale.Step(greatest, size, length)
	local short, long = Scale.Of(greatest)
	local step = greatest > shortUpTo(short, size, length) and long or short
	if step >= greatest or greatest > reach(step, length) then return end
	return step, long
end

-- The scales a hidden health of at most `ceiling` may need, because nobody can say which: { over, upTo, step, long }, seen when the greatest
-- health is over `over` and not over `upTo`. They come from Scale.Step, so that a hidden health has the marks a readable one has. The second
-- answer is every limit among them, each once, from the least.
function Scale.Groups(size, ceiling, length)
	local groups, limits, over, upTo = {}, {}, 0, rule.little.upTo
	local function limit(value)
		if limits[#limits] ~= value then limits[#limits + 1] = value end
	end
	while upTo <= ceiling do
		local short, long = Scale.Of(upTo)
		-- where the marks of this scale change: no short ones any more, then none at all
		local ends = { shortUpTo(short, size, length), reach(long, length), upTo }
		table.sort(ends)
		for _, to in ipairs(ends) do
			if to > over and to <= upTo then
				local step = Scale.Step(to, size, length)
				if step then
					local from = math.max(over, step)
					groups[#groups + 1] = { over = from, upTo = to, step = step, long = long }
					limit(from)
					limit(to)
				end
				over = to
			end
		end
		upTo = upTo == rule.little.upTo and rule.upTo or upTo * rule.times
	end
	return groups, limits
end

-- Short, so that it takes little room: 20, 200, 2k, 200k, 2m. The letters are texts of the addon; without them the number is whole.
function Scale.Worth(number)
	local unit = number >= 1000000 and 1000000 or number >= 1000 and 1000
	local words = unit and Settings.Text(unit == 1000 and "KIT_WORTH_THOUSANDS" or "KIT_WORTH_MILLIONS")
	if words then return words:format(number / unit) end
	return ("%.0f"):format(number)
end
