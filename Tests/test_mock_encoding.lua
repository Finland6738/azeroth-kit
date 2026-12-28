-- The domain "encoding": Mock/domains/encoding.lua. "Y1" and the others are the facts of docs/client-facts.md.
Mock.Use("encoding")

local function E() return C_EncodingUtil end
local METHOD = { "Deflate", "Zlib", "Gzip" }
local function hex(text) return (text:gsub(".", function(c) return ("%02x"):format(c:byte()) end)) end

it("Y1 compresses in the three ways and reads them back; Gzip ends with the CRC-32", function()
	local text = string.rep("a text of some length, ", 20) .. "\0\255"
	for _, name in ipairs(METHOD) do
		local method = Enum.CompressionMethod[name]
		local small = E().CompressString(text, method)
		truthy(#small < #text)
		eq(E().DecompressString(small, method), text)
	end
	eq(E().DecompressString(E().CompressString(text)), text)
	eq(E().DecompressString(E().CompressString(text, 0, Enum.CompressionLevel.OptimizeForSize)), text)
	local gzip = E().CompressString("123456789", Enum.CompressionMethod.Gzip)
	eq(hex(gzip:sub(-8, -5)), "2639f4cb")   -- CRC-32 of "123456789", least byte first
	raises(function() E().CompressString("a", 3) end, "no such method")
	raises(function() E().CompressString("a", 0, 3) end, "no such level")
	raises(function() E().CompressString(1) end, "a text expected")
end)

it("Y2 writes Base64, and a damaged one raises nothing and gives what came before", function()
	eq(E().EncodeBase64("any carnal pleasure."), "YW55IGNhcm5hbCBwbGVhc3VyZS4=")
	eq(E().DecodeBase64("YW55IGNhcm5hbCBwbGVhc3VyZS4="), "any carnal pleasure.")
	eq(E().EncodeBase64("\251\255"), "+/8=")
	eq(E().EncodeBase64("\251\255", 1), "-_8=")
	eq(E().DecodeBase64("-_8=", 1), "\251\255")
	for _, text in ipairs({ "", "a", "ab", "abc", "abcd\0\255" }) do eq(E().DecodeBase64(E().EncodeBase64(text)), text) end
	eq(E().DecodeBase64("YW*5"), "a")
	eq(E().DecodeBase64("YW55I"), "any")
	eq(E().DecodeBase64("*"), "")
	raises(function() E().EncodeBase64("a", 2) end, "no such Base64 variant")
end)

it("Y3 raises for a cut text, a wrong sum, a length that lies, tags and 101 tables inside tables", function()
	local text = string.rep("a text of some length, ", 9)
	local deflate, zlib = E().CompressString(text), E().CompressString(text, 1)
	raises(function() E().DecompressString(deflate:sub(1, -4)) end, "damaged")
	raises(function() E().DecompressString(zlib:sub(1, -2) .. string.char((zlib:byte(-1) + 1) % 256), 1) end, "damaged")
	raises(function() E().DecompressString("not compressed at all", 1) end, "damaged")
	eq(E().DecompressString(deflate .. "more"), text)
	local cbor = E().SerializeCBOR({ 1, "a" })
	eq(E().DeserializeCBOR(cbor .. "more")[2], "a")
	raises(function() E().DeserializeCBOR(cbor:sub(1, -2)) end, "too soon")
	raises(function() E().DeserializeCBOR("\154\255\255\255\255\1") end, "more than it has")
	raises(function() E().DeserializeCBOR("\217\1\2\1") end, "tags")
	raises(function() E().DeserializeCBOR("\25\1") end, "too soon")   -- the length itself is cut
	raises(function() E().DeserializeCBOR("\161\246\1") end, "a key that is nothing")
	raises(function() E().SerializeCBOR(print) end, "cannot serialize")
	eq(E().SerializeCBOR(print, { ignoreSerializationErrors = true }), "\247")
	local function deep(n) local t = 1 for _ = 1, n do t = { t } end return t end
	eq(type(E().DeserializeCBOR(E().SerializeCBOR(deep(60)))), "table")
	eq(type(E().DeserializeCBOR(string.rep("\129", 100) .. "\1")), "table")
	raises(function() E().DeserializeCBOR(string.rep("\129", 101) .. "\1") end, "too deep")
	raises(function() E().SerializeCBOR(deep(101)) end, "too deep")
	local itself = {}
	itself[1] = itself
	raises(function() E().SerializeCBOR(itself) end, "too deep")
end)

it("Y4 begins a list with 83, a table with names with a1, and an empty table is 80; values come back", function()
	eq(hex(E().SerializeCBOR({ 1, 2, 3 })), "83010203")
	eq(hex(E().SerializeCBOR({ x = 1 })), "a1617801")
	eq(hex(E().SerializeCBOR({})), "80")
	local value = { list = { 1, -1, 300, 70000, 2 ^ 40, -70000 }, half = 0.5, far = math.huge, less = -math.huge,
		yes = true, no = false, holes = { 1, nil, 3 }, mixed = { "a", b = 2 }, text = "è", bytes = "\255\0", long = string.rep("x", 300) }
	deepEq(E().DeserializeCBOR(E().SerializeCBOR(value)), value)
	local nan = E().DeserializeCBOR(E().SerializeCBOR(0 / 0))
	ne(nan, nan)
	local back = E().DeserializeCBOR(E().SerializeCBOR(-0.0000001))
	eq(back, -0.0000001)
	eq(E().DeserializeCBOR("\249\60\0"), 1)          -- half a float, as another writer may write it
	eq(E().DeserializeCBOR("\250\71\195\80\0"), 100000)
end)

it("Y5 writes a text as text when it is UTF-8, else as bytes, and a whole number as a whole number", function()
	eq(hex(E().SerializeCBOR("a")), "6161")
	eq(hex(E().SerializeCBOR("\255")), "41ff")
	eq(hex(E().SerializeCBOR(10)), "0a")
	eq(hex(E().SerializeCBOR(-10)), "29")
	eq(hex(E().SerializeCBOR(1.5)), "fb3ff8000000000000")
end)
