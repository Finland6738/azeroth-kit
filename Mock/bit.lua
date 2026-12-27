-- Part 2: the `bit` library of the client. Adapted from Azeroth Accord and Azeroth Prestige (Tests/mock/00_core.lua), same owner,
-- GPL-3.0; the arithmetic is new.
--
-- Imitates the old BitLib of WoW Forever: band, bor, bxor, bnot, lshift, rshift, arshift, mod. Results from 0 to 2^32 - 1.
-- Facts B1 to B3 of docs/client-facts.md. What the game did with them: a number over 32 bits wraps, a fraction is cut, a shift of
-- 32 is one of 0, and `mod` of a negative number keeps its sign. What nobody tried is refused: a negative number out of 32 bits or
-- with a fraction, another shift out of 0 to 31, `mod` by a negative number.
local Mock, G, H = ...
local lua = H.lua
local type, error, select, tostring, floor = lua.type, lua.error, lua.select, lua.tostring, lua.math.floor

local TOP, SIGN = 4294967296, 2147483648

local function word(value, name)
	if type(value) ~= "number" then error("bad argument to 'bit." .. name .. "' (number expected, got " .. type(value) .. ")", 3) end
	local tried = value >= 0 and value <= 2 ^ 52   -- as the game was asked: a positive number wraps, its fraction is cut
	if not tried and (not (value >= -SIGN and value < TOP) or value ~= floor(value)) then
		error("bit." .. name .. ": nobody knows what the client does with " .. tostring(value) .. " (docs/client-facts.md, B3)", 3)
	end
	return floor(value) % TOP
end

-- The two operands go four bits at a time through a table of 256 answers.
local function pairwise(name, one)
	local answers = {}
	for a = 0, 15 do
		for b = 0, 15 do
			local out, x, y, p = 0, a, b, 1
			for _ = 1, 4 do
				if one(x % 2, y % 2) then out = out + p end
				x, y, p = floor(x / 2), floor(y / 2), p * 2
			end
			answers[a * 16 + b] = out
		end
	end
	return function(first, ...)
		local result = word(first, name)
		for i = 1, select("#", ...) do
			local a, b, out, p = result, word((select(i, ...)), name), 0, 1
			for _ = 1, 8 do
				local x, y = a % 16, b % 16
				out = out + answers[x * 16 + y] * p
				a, b, p = (a - x) / 16, (b - y) / 16, p * 16
			end
			result = out
		end
		return result
	end
end

local function shift(name, move)
	return function(value, n)
		value = word(value, name)
		if n == 32 then n = 0 end
		if type(n) ~= "number" or n < 0 or n > 31 or n ~= floor(n) then
			error("bit." .. name .. ": a shift of 0 to 31 (docs/client-facts.md, B3)", 2)
		end
		return move(value, n) % TOP
	end
end

G.bit = Mock.Namespace("bit", {
	band = pairwise("band", function(a, b) return a + b == 2 end),
	bor = pairwise("bor", function(a, b) return a + b > 0 end),
	bxor = pairwise("bxor", function(a, b) return a ~= b end),
	bnot = function(value) return TOP - 1 - word(value, "bnot") end,
	lshift = shift("lshift", function(value, n) return value * 2 ^ n end),
	rshift = shift("rshift", function(value, n) return floor(value / 2 ^ n) end),
	arshift = shift("arshift", function(value, n)
		return floor((value >= SIGN and value - TOP or value) / 2 ^ n)
	end),
	mod = function(a, b)
		-- a negative number divided keeps its sign: the one result that is under 0
		local sign = 1
		if type(a) == "number" and a < 0 and a >= -SIGN and a == floor(a) then a, sign = -a, -1 end
		a, b = word(a, "mod"), word(b, "mod")
		if a >= SIGN or b >= SIGN or b == 0 then
			error("bit.mod: nobody knows what the client does with these numbers (docs/client-facts.md, B3)", 2)
		end
		return sign * (a % b)
	end,
})
