-- Secret values: Mock/secrets.lua. "S1" and the others are the facts of docs/client-facts.md.
local HERE = "^Tests/test_mock_secrets%.lua:%d+: "
local function samples()
	return { number = Mock.Secret(7), string = Mock.Secret("text"), boolean = Mock.Secret(true), table = Mock.Secret({}) }
end

it("S1 type answers the type of what it hides", function()
	for kind, secret in pairs(samples()) do eq(type(secret), kind) end
	eq(type(nil), "nil")
	eq(type(newproxy()), "userdata")
	raises(function() type() end, "value expected")
end)
it("S2 a secret can be kept and handed on, through pcall and select too, and as the text of an error", function()
	for _, secret in pairs(samples()) do
		local kept = { secret }
		truthy(issecretvalue(kept[1]))
		truthy(issecretvalue(select(2, pcall(function(...) return ... end, secret))))
		eq(select("#", secret, nil, secret), 3)
		truthy(issecretvalue(select(2, pcall(error, secret))))
	end
	C_Timer.After(0, function() error(Mock.Secret("name")) end)
	Mock.NextFrame()
	eq(Mock.errors[1].message, "<secret>")
	Mock.ClearErrors()
end)
it("S3 a number and a text can be joined and formatted, and the result is secret; a boolean and a table raise", function()
	local s = samples()
	for _, kind in ipairs({ "number", "string" }) do
		for _, made in ipairs({ "x" .. s[kind], s[kind] .. "x", format("%s!", s[kind]), ("%s!"):format(s[kind]), strjoin(" ", "a", s[kind]) }) do
			truthy(issecretvalue(made))
			eq(type(made), "string")
		end
	end
	eq(Mock.Reveal("x" .. s.number), "x7")
	eq(Mock.Reveal(format("%s %d", s.string, s.number)), "text 7")
	for _, kind in ipairs({ "boolean", "table" }) do
		raises(function() return "x" .. s[kind] end, HERE .. "attempt to concatenate a secret " .. kind)
		raises(function() local _ = format("%s", s[kind]) end, HERE .. "bad argument #2 to 'format'")
	end
	raises(function() return format("%d", s.string) end, "number expected")
end)
it("S4 arithmetic, length, a field and a call raise", function()
	for kind, s in pairs(samples()) do
		raises(function() return s + 1 end, HERE .. "attempt to perform arithmetic on a secret " .. kind)
		raises(function() return 1 - s end, "arithmetic")
		raises(function() return -s end, "arithmetic")
		raises(function() return #s end, "length of a secret " .. kind)
		raises(function() return s.x end, "attempt to index a secret " .. kind)
		raises(function() s.x = 1 end, "field of a secret " .. kind)
		raises(function() return s() end, "attempt to call a secret " .. kind)
		raises(function() return s < 1 end, "attempt to compare")
	end
end)
it("S5 == with nil works; between two secrets it raises; WITH A TEXT THE CLIENT RAISES AND THE MOCK CANNOT", function()
	for _, s in pairs(samples()) do
		eq(s == nil, false)
		eq(s ~= nil, true)
	end
	raises(function() return Mock.Secret("a") == Mock.Secret("a") end, "attempt to compare a secret string")
	raises(function() return Mock.Secret(1) < Mock.Secret(2) end, "attempt to compare a secret number")
	eq(Mock.Secret("text") == "text", false)   -- the limit: if this ever raises, correct docs/client-facts.md
end)
it("S6 in a condition a secret counts as true; FOR A BOOLEAN THE CLIENT RAISES AND THE MOCK CANNOT", function()
	truthy(Mock.Secret(7))
	truthy(Mock.Secret(false))   -- the limit
end)
it("S7 AS A KEY THE CLIENT RAISES AND THE MOCK CANNOT", function()
	local t = {}
	t[Mock.Secret("a")] = true   -- the limit
	truthy(next(t))
end)
it("S8 the functions for tables speak of the table, not of the secrets it holds", function()
	local s = samples()
	eq(issecrettable(s.table), true)
	eq(canaccesstable(s.table), false)
	eq(issecrettable({ s.number }), false)
	eq(canaccesstable({ s.number }), true)
	eq(issecrettable(s.number), false)
end)
it("S9 what nobody tried is refused, where plain Lua would answer as if nothing were wrong", function()
	raises(function() local _ = tonumber(Mock.Secret("7")) end, HERE .. "tonumber: nobody knows")
	raises(function() return rawequal(Mock.Secret(1), 1) end, "nobody knows")
	raises(function() return secretwrap(nil) end, "nobody knows")
	eq(tonumber("ff", 16), 255)
	eq(tonumber("x"), nil)
	eq(rawequal("a", "a"), true)
end)
it("S10 tostring works, and its answer is secret too", function()
	for _, s in pairs(samples()) do truthy(issecretvalue(tostring(s))) end
	eq(tostring(12), "12")
end)
it("S11 the other functions for secrets", function()
	local s = Mock.Secret(1)
	eq(issecretvalue(1), false)
	eq(canaccessvalue(s), false)
	eq(canaccessvalue(nil), true)
	eq(hasanysecretvalues(1, nil, s), true)
	eq(canaccessallvalues(1, nil), true)
	eq(canaccesssecrets(), false)
	local n = select("#", scrubsecretvalues(1, s, {}, nil))
	eq(n, 4)
	isNil((select(2, scrubsecretvalues(1, s))))
	isNil((scrub({})))
	truthy(issecretvalue((secretwrap("a"))))
	eq(type((secretwrap(true))), "boolean")
end)
