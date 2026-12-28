-- Domain "encoding": C_EncodingUtil. Facts Y1 to Y5 of docs/client-facts.md. Adapted from Azeroth Accord
-- (Tests/mock/70_encoding.lua, from Azeroth Guild Finder), same owner, GPL-3.0; what a damaged text does is from the checks of
-- azeroth-lib in the game (its ADR 0013).
--
-- Deflate, Zlib and Gzip are the zlib of the computer: the bytes are not those of the client, so no test compares them.
-- CBOR is RFC 8949 without tags: a table that is 1..n is a list, every other one a table with names, sorted.
local Mock, G, H = ...
local lua = H.lua
local type, error, pcall, ipairs, pairs, tostring = lua.type, lua.error, lua.pcall, lua.ipairs, lua.pairs, lua.tostring
local floor, abs, huge, frexp = lua.math.floor, lua.math.abs, lua.math.huge, lua.math.frexp
local byte, char, sub, gsub, find, format = lua.string.byte, lua.string.char, lua.string.sub, lua.string.gsub,
	lua.string.find, lua.string.format
local concat, sort = lua.table.concat, lua.table.sort

local DEEPEST = 100   -- Y3: tables inside tables

local function codes(name, members) return Mock.Namespace("Enum." .. name, members) end
Mock.Into("Enum", {
	CompressionMethod = codes("CompressionMethod", { Deflate = 0, Zlib = 1, Gzip = 2 }),
	CompressionLevel = codes("CompressionLevel", { Default = 0, OptimizeForSpeed = 1, OptimizeForSize = 2 }),
})
local BITS = { [0] = -15, [1] = 15, [2] = 31 }   -- the window of zlib for each method
local LEVELS = { [0] = 6, [1] = 1, [2] = 9 }

local function needText(value, asked)
	if type(value) ~= "string" then error("bad argument to C_EncodingUtil." .. asked .. " (a text expected)", 3) end
	return value
end
local function bits(method, asked)
	local out = BITS[method == nil and 0 or method]
	if not out then error("C_EncodingUtil." .. asked .. ": no such method", 3) end
	return out
end

-- Base64 ----------------------------------------------------------------------------------------------------------------
local ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local URL = sub(ALPHABET, 1, 62) .. "-_"
local function alphabet(variant)
	if variant == nil or variant == 0 then return ALPHABET end
	if variant == 1 then return URL end
	error("C_EncodingUtil: no such Base64 variant", 3)
end

local function encodeBase64(source, variant)
	needText(source, "EncodeBase64")
	local letters = alphabet(variant)
	local function letter(n) return sub(letters, n + 1, n + 1) end
	local out = {}
	for i = 1, #source, 3 do
		local a, b, c = byte(source, i, i + 2)
		local v = a * 65536 + (b or 0) * 256 + (c or 0)
		out[#out + 1] = letter(floor(v / 262144)) .. letter(floor(v / 4096) % 64) ..
			(b and letter(floor(v / 64) % 64) or "=") .. (c and letter(v % 64) or "=")
	end
	return concat(out)
end

-- Y2: a damaged text raises nothing and gives what could be read before the damage.
local function decodeBase64(source, variant)
	needText(source, "DecodeBase64")
	local letters = alphabet(variant)
	local out, value, held = {}, 0, 0
	for i = 1, #source do
		local at = find(letters, sub(source, i, i), 1, true)
		if not at then break end
		value, held = value * 64 + at - 1, held + 6
		if held >= 8 then
			held = held - 8
			local whole = floor(value / 2 ^ held)
			out[#out + 1] = char(whole)
			value = value - whole * 2 ^ held
		end
	end
	return concat(out)
end

-- Compression -----------------------------------------------------------------------------------------------------------
local function compress(source, method, level)
	needText(source, "CompressString")
	local hard = LEVELS[level == nil and 0 or level]
	if not hard then error("C_EncodingUtil.CompressString: no such level", 2) end
	return H.zip(source, bits(method, "CompressString"), hard)
end
local function decompress(source, method)
	needText(source, "DecompressString")
	local ok, out = H.unzip(source, bits(method, "DecompressString"))
	if not ok then error("C_EncodingUtil.DecompressString: the data is damaged", 2) end
	return out
end

-- CBOR ------------------------------------------------------------------------------------------------------------------
local function head(major, n)
	local m = major * 32
	if n < 24 then return char(m + n) end
	local size = n < 256 and 1 or n < 65536 and 2 or n < 4294967296 and 4 or 8
	local out = { char(m + (size == 1 and 24 or size == 2 and 25 or size == 4 and 26 or 27)) }
	for i = size - 1, 0, -1 do out[#out + 1] = char(floor(n / 256 ^ i) % 256) end
	return concat(out)
end

local function double(x)
	if x ~= x then return "\251\127\248\0\0\0\0\0\0" end
	local sign = 0
	if x < 0 or (x == 0 and 1 / x < 0) then sign, x = 128, -x end
	local power, rest = 0, 0
	if x == huge then
		power = 2047
	elseif x ~= 0 then
		local m, e = frexp(x)
		power = e + 1022
		if power <= 0 then power, rest = 0, x / 2 ^ -1074 else rest = (m * 2 - 1) * 2 ^ 52 end
	end
	local out = { "\251", char(sign + floor(power / 16)), char((power % 16) * 16 + floor(rest / 2 ^ 48)) }
	for i = 5, 0, -1 do out[#out + 1] = char(floor(rest / 2 ^ (8 * i)) % 256) end
	return concat(out)
end

local function isUtf8(s)
	local i, n = 1, #s
	while i <= n do
		local c = byte(s, i)
		local size = c < 128 and 1 or (c >= 194 and c < 224) and 2 or (c >= 224 and c < 240) and 3 or (c >= 240 and c < 245) and 4
		if not size or i + size - 1 > n then return false end
		for j = i + 1, i + size - 1 do
			local following = byte(s, j)
			if following < 128 or following > 191 then return false end
		end
		i = i + size
	end
	return true
end

local function byKind(a, b)
	local x, y = type(a), type(b)
	if x ~= y then return x < y end
	if x == "number" or x == "string" then return a < b end
	return tostring(a) < tostring(b)
end

local function encode(value, out, ignore, depth)
	local kind = type(value)
	if value == nil then
		out[#out + 1] = "\246"
	elseif kind == "boolean" then
		out[#out + 1] = value and "\245" or "\244"
	elseif kind == "number" then
		if value == floor(value) and abs(value) < 2 ^ 53 then
			out[#out + 1] = value >= 0 and head(0, value) or head(1, -1 - value)
		else
			out[#out + 1] = double(value)
		end
	elseif kind == "string" then
		out[#out + 1] = head(isUtf8(value) and 3 or 2, #value) .. value
	elseif kind == "table" then
		if depth > DEEPEST then error("C_EncodingUtil.SerializeCBOR: nesting too deep", 0) end
		local keys = {}
		for key in pairs(value) do keys[#keys + 1] = key end
		local list = true
		for i = 1, #keys do list = list and value[i] ~= nil end
		out[#out + 1] = head(list and 4 or 5, #keys)   -- Y4: an empty table is a list
		if not list then sort(keys, byKind) end
		for i = 1, #keys do
			local key = list and i or keys[i]
			if not list then encode(key, out, ignore, depth + 1) end
			encode(value[key], out, ignore, depth + 1)
		end
	elseif ignore then
		out[#out + 1] = "\247"
	else
		error("C_EncodingUtil.SerializeCBOR: cannot serialize a " .. kind, 0)
	end
end

local function serialize(value, options)
	local out = {}
	local ok, err = pcall(encode, value, out, options and options.ignoreSerializationErrors, 1)
	if not ok then error(err, 2) end
	return concat(out)
end

local function bad(why) error("C_EncodingUtil.DeserializeCBOR: " .. why, 0) end

-- `n` bytes from `at` as a whole number.
local function number(s, at, n)
	if at + n - 1 > #s then bad("the data ends too soon") end
	local out = 0
	for i = at, at + n - 1 do out = out * 256 + byte(s, i) end
	return out, at + n
end

local function float(s, at, size)
	local high, after = number(s, at, size == 8 and 4 or size)
	local low = 0
	if size == 8 then low, after = number(s, after, 4) end
	local exponent, mantissaBits, bias = 5, 10, 15
	if size == 4 then exponent, mantissaBits, bias = 8, 23, 127 end
	if size == 8 then exponent, mantissaBits, bias = 11, 20, 1023 end
	local sign = floor(high / 2 ^ (mantissaBits + exponent)) % 2 == 1 and -1 or 1
	local power = floor(high / 2 ^ mantissaBits) % 2 ^ exponent
	local rest, width = high % 2 ^ mantissaBits, mantissaBits
	if size == 8 then rest, width = rest * 4294967296 + low, 52 end
	if power == 2 ^ exponent - 1 then return rest == 0 and sign * huge or 0 / 0, after end
	if power == 0 then return sign * rest * 2 ^ (1 - bias - width), after end
	return sign * (1 + rest / 2 ^ width) * 2 ^ (power - bias), after
end

local function decode(s, at, depth)
	local first
	first, at = number(s, at, 1)
	local major, info = floor(first / 32), first % 32
	local size = info == 24 and 1 or info == 25 and 2 or info == 26 and 4 or info == 27 and 8
	if major == 7 then
		if info == 20 then return false, at elseif info == 21 then return true, at
		elseif info == 22 or info == 23 then return nil, at
		elseif size and size > 1 then return float(s, at, size) end
		bad("a value the mock client does not know")
	end
	local n = info
	if size then n, at = number(s, at, size) elseif info > 23 then bad("a length that is not said") end
	if major == 0 then return n, at end
	if major == 1 then return -1 - n, at end
	if major == 2 or major == 3 then
		if at + n - 1 > #s then bad("the data ends too soon") end
		return sub(s, at, at + n - 1), at + n
	end
	if major ~= 4 and major ~= 5 then bad("tags are not read") end   -- Y3
	if depth > DEEPEST then bad("nesting too deep") end
	if n > #s - at + 1 then bad("the data says more than it has") end
	local out = {}
	for i = 1, n do
		local key, value = i, nil
		if major == 5 then
			key, at = decode(s, at, depth + 1)
			if key == nil then bad("a key that is nothing") end
		end
		value, at = decode(s, at, depth + 1)
		out[key] = value
	end
	return out, at
end

local function deserialize(source)
	needText(source, "DeserializeCBOR")
	local ok, value = pcall(decode, source, 1, 1)   -- Y3: what is behind the first value is not read
	if not ok then error(value, 2) end
	return value
end

Mock.Into("C_EncodingUtil", {
	EncodeBase64 = encodeBase64, DecodeBase64 = decodeBase64,
	CompressString = compress, DecompressString = decompress,
	SerializeCBOR = serialize, DeserializeCBOR = deserialize,
})
