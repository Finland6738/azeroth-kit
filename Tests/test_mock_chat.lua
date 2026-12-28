-- The domain "chat": Mock/domains/chat.lua. "H1" and the others are the facts of docs/client-facts.md.
Mock.Use("chat", "guild", "group")

local function guild() Mock.Guild({ name = "Aaaa", ranks = { "Leader" } }) end
local function send(...) return C_ChatInfo.SendAddonMessage(...) end

local function heard(event)
	local out = {}
	local frame = CreateFrame("Frame")
	frame:RegisterEvent(event)
	frame:SetScript("OnEvent", function(_, _, ...) out[#out + 1] = { ... } end)
	return out
end

it("H1 an addon message over 255 bytes is cut to 255 and answered as taken, the prefix not counted", function()
	guild()
	eq(send("Kit", string.rep("x", 256), "GUILD"), 0)
	eq(#Mock.sent[1].text, 255)
	eq(send(string.rep("p", 16), string.rep("x", 255), "GUILD"), 0)
	eq(#Mock.sent[2].text, 255)
end)

it("H2 says why a message was not taken", function()
	local R = Enum.SendAddonMessageResult
	eq(send("", "a", "GUILD"), R.InvalidPrefix)
	eq(send(string.rep("p", 17), "a", "GUILD"), R.InvalidPrefix)
	eq(send("Kit", "a\0b", "GUILD"), R.InvalidMessage)
	eq(send("Kit", "a", "SOMEWHERE"), R.InvalidChatType)
	eq(send("Kit", "a", "WHISPER"), R.TargetRequired)
	eq(send("Kit", "a", "CHANNEL", "1"), R.InvalidChannel)
	eq(send("Kit", "a", "GUILD"), R.NotInGuild)
	eq(send("Kit", "a", "OFFICER"), R.NotInGuild)
	eq(send("Kit", "a"), R.NotInGroup)   -- no chat type is the party
	eq(send("Kit", "a", "RAID"), R.NotInGroup)
	eq(send("Kit", "a", "INSTANCE_CHAT"), R.NotInGroup)
	eq(#Mock.sent, 0)
	Mock.Group({ instance = true, { you = true } })
	eq(send("Kit", "a", "PARTY"), 0)
	eq(send("Kit", "a", "INSTANCE_CHAT"), 0)
	eq(send("Kit", "a", "RAID"), R.NotInGroup)
	Mock.ChatLockdown()
	truthy(C_ChatInfo.InChatMessagingLockdown())
	eq(send("Kit", "a", "WHISPER", "Aaaa Bbbb"), R.AddOnMessageLockdown)
	Mock.ChatLockdown(false)
	eq(send("Kit", "a", "WHISPER", "Aaaa Bbbb"), 0)
	deepEq(Mock.sent[#Mock.sent], { prefix = "Kit", text = "a", channel = "WHISPER", target = "Aaaa Bbbb" })
	raises(function() send("Kit", nil, "GUILD") end, "a text expected")
	raises(function() Enum.SendAddonMessageResult.Sent = Enum.SendAddonMessageResult.Sent end, "Enum%.SendAddonMessageResult%.Sent")
end)

it("H3 takes ten messages of a prefix, then one a second; a whisper outside of an instance is not counted", function()
	guild()
	for _ = 1, 10 do eq(send("Kit", "a", "GUILD"), 0) end
	eq(send("Kit", "a", "GUILD"), 3)
	eq(send("Other", "a", "GUILD"), 0)
	eq(send("Kit", "a", "WHISPER", "Aaaa Bbbb"), 0)
	Mock.Advance(1)
	eq(send("Kit", "a", "GUILD"), 0)
	eq(send("Kit", "a", "GUILD"), 3)
	Mock.Instance({ name = "Mines", type = "party" })
	eq(send("Kit", "a", "WHISPER", "Aaaa Bbbb"), 3)
	Mock.Advance(100)
	for _ = 1, 10 do eq(send("Kit", "a", "GUILD"), 0) end
	eq(send("Kit", "a", "GUILD"), 3)
end)

it("H4 gives you your own message to the guild back, later, and none of the other channels", function()
	guild()
	local got = heard("CHAT_MSG_ADDON")
	Mock.Group({ { you = true } })
	eq(C_ChatInfo.RegisterAddonMessagePrefix("Kit"), 0)
	send("Kit", "a", "GUILD")
	send("Kit", "b", "PARTY")
	send("Other", "c", "GUILD")
	eq(#got, 0)
	Mock.NextFrame()
	eq(#got, 1)
	eq(got[1][1], "Kit")
	eq(got[1][2], "a")
	eq(got[1][3], "GUILD")
	eq(got[1][4], "Tester Example")
	Mock.Name("player", "Tester", "")   -- an empty surname is none
	send("Kit", "d", "GUILD")
	Mock.NextFrame()
	eq(got[2][4], "Tester")
end)

it("H5 says that addon messages are restricted while they go through", function()
	guild()
	truthy(C_ChatInfo.AreOutgoingAddonChatMessagesRestricted())
	eq(send("Kit", "a", "GUILD"), 0)
end)

it("H6 keeps the chat messages, and refuses what nobody knows", function()
	C_ChatInfo.SendChatMessage("hello", "GUILD")
	SendChatMessage("there")
	deepEq(Mock.said, { { text = "hello", type = "GUILD" }, { text = "there", type = "SAY" } })
	raises(function() SendChatMessage(string.rep("x", 256)) end, "255 bytes")
	Mock.ChatLockdown()
	raises(function() SendChatMessage("x") end, "lockdown")
end)

it("H7 runs a slash command as the client reads the line", function()
	local got = {}
	SLASH_KITH1, SLASH_KITH2 = "/kith", "/kh"
	SlashCmdList.KITH = function(words) got[#got + 1] = words end
	truthy(Mock.Slash("/kith"))
	truthy(Mock.Slash("/KH   one  two  "))
	falsy(Mock.Slash("/kit"))
	deepEq(got, { "", "one  two" })
	SlashCmdList.KITH = function() error("broken") end
	truthy(Mock.Slash("/kith"))
	eq(#Mock.errors, 1)
	Mock.ClearErrors()
	raises(function() Mock.Slash("kith") end, "begins with /")
end)

it("H8 registers a prefix once, of 1 to 16 bytes", function()
	eq(C_ChatInfo.RegisterAddonMessagePrefix("Kit"), 0)
	eq(C_ChatInfo.RegisterAddonMessagePrefix("Kit"), 1)
	eq(C_ChatInfo.RegisterAddonMessagePrefix(""), 2)
	eq(C_ChatInfo.RegisterAddonMessagePrefix(string.rep("p", 17)), 2)
end)

it("H7 has the chat frame and takes a link only when a chat box is open", function()
	DEFAULT_CHAT_FRAME:AddMessage("hello")
	eq(Mock.Look(DEFAULT_CHAT_FRAME).messages[1], "hello")
	eq(DEFAULT_CHAT_FRAME, ChatFrame1)
	falsy(ChatEdit_InsertLink("[x]"))
	Mock.chatOpen = true
	truthy(ChatEdit_InsertLink("[y]"))
	deepEq(Mock.links, { "[x]", "[y]" })
end)
