-- The angles of a round chart: from an angle to a point and back, and what is under the pointer. Plain numbers, nothing on the screen.
-- Lua 5.1. GPL-3.0. Written for the kit. After ChartData.lua.
--
-- An angle is in radians, from the top and clockwise, from 0 to a whole turn. A point is { x, y } from the centre, y upwards.
--
--   local x, y = Kit.ChartAngles.Point(angle, far)      the point `far` from the centre
--   local angle, far = Kit.ChartAngles.Of(x, y)         and back
--   Kit.ChartAngles.Find(slices, angle, radius)         the slice { from, to } that holds this angle: its first edge is its own, its second that of
--                                                       the next. One thinner than HIT at `radius` is found as if it were that wide
--   Kit.ChartAngles.Corner(i, n)                        the angle of the corner i of n, the first at the top
--   Kit.ChartAngles.Nearest(angle, n)                   the corner nearest to an angle
--   Kit.ChartAngles.Sector(angle, n)                    of n equal slices, the first from the top, the one that holds an angle
--   Kit.ChartAngles.Steps(radius)                       in how many straight lines a circle of this radius looks round
local _, ns = ...
local Kit = ns.Kit

local Angles = {}
Kit.ChartAngles = Angles

local TURN = 2 * math.pi
local HIT = 8          -- the least a slice is found by the pointer, in points along its outer edge
local FLAT = .25       -- the most a line that stands for a piece of a circle is away from it, in points
Angles.TURN = TURN

function Angles.Point(angle, far) return far * math.sin(angle), far * math.cos(angle) end

function Angles.Of(x, y)
	local angle = math.atan2(x, y)
	if angle < 0 then angle = angle + TURN end
	if angle >= TURN then angle = 0 end   -- a hair before the top is the top
	return angle, math.sqrt(x * x + y * y)
end

-- How far two angles are, the shorter way round.
local function apart(a, b)
	local far = math.abs(a - b) % TURN
	return math.min(far, TURN - far)
end

function Angles.Find(slices, angle, radius)
	local least = HIT / math.max(radius, 1)
	local found, near
	for _, slice in ipairs(slices) do
		if slice.to - slice.from < least then
			local far = apart(angle, (slice.from + slice.to) / 2)
			if far <= least / 2 and (not near or far < near) then found, near = slice, far end
		end
	end
	if found then return found end
	for _, slice in ipairs(slices) do
		if angle >= slice.from and angle < slice.to then return slice end
	end
end

function Angles.Corner(i, n) return (i - 1) * TURN / n end

function Angles.Nearest(angle, n) return math.floor(angle / TURN * n + .5) % n + 1 end

function Angles.Sector(angle, n) return math.min(math.floor(angle / TURN * n), n - 1) + 1 end

function Angles.Steps(radius)
	if radius <= FLAT then return 3 end
	return math.max(math.ceil(math.pi / math.acos(1 - FLAT / radius)), 12)
end
