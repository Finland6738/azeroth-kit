-- Domain "chat": addon messages with their limits, chat messages, the chat frame and the slash commands. Facts H1 to H8 of
-- docs/client-facts.md.
--
-- Gives the tests:
--   Mock.sent        the addon messages the client took: { prefix=, text=, channel=, target= }. A message to your guild comes
--                    back to you (CHAT_MSG_ADDON); of another player, a test fires it with Mock.Fire
--   Mock.said        the chat messages: { text=, type=, target= }
--   Mock.ChatLockdown(on)   the lockdown of the client, as in a fight of a dungeon
--   Mock.Slash(line)        "/cmd words" typed in the chat: runs the command; false when no command has that name
--   Mock.links, Mock.chatOpen   what ChatEdit_InsertLink was given; true when a chat box is open and takes it
-- A test that sends to the guild or to a group takes "guild" or "group" too: without them you are in none.
local Mock, G, H = ...
local lua = H.lua
local type, error, ipairs, pairs, rawget, min = lua.type, lua.error, lua.ipairs, lua.pairs, lua.rawget, lua.math.min
local find, match, sub, upper = lua.string.find, lua.string.match, lua.string.sub, lua.string.upper

Mock.sent, Mock.said, Mock.links, Mock.chatOpen = {}, {}, {}, false
local lockdown = false
function Mock.ChatLockdown(on) lockdown = on ~= false end

local function codes(name, members)
	return Mock.Namespace("Enum." .. name, members)
end
Mock.Into("Enum", {
	SendAddonMessageResult = codes("SendAddonMessageResult", { Success = 0, InvalidPrefix = 1, InvalidMessage = 2,
		AddonMessageThrottle = 3, InvalidChatType = 4, NotInGroup = 5, TargetRequired = 6, InvalidChannel = 7, ChannelThrottle = 8,
		GeneralError = 9, NotInGuild = 10, AddOnMessageLockdown = 11, TargetOffline = 12 }),
	RegisterAddonMessagePrefixResult = codes("RegisterAddonMessagePrefixResult",
		{ Success = 0, DuplicatePrefix = 1, InvalidPrefix = 2, MaxPrefixes = 3 }),
})

-- What another domain says of you, when it was taken: else you are in no guild, group or instance.
local function ask(name, ...)
	local fn = rawget(G, name)
	if fn then return fn(...) end
	return false
end

local function needText(value, asked)
	if type(value) ~= "string" then error(asked .. ": a text expected", 3) end
end

local registered = {}
local function register(prefix)
	needText(prefix, "RegisterAddonMessagePrefix")
	if prefix == "" or #prefix > 16 then return 2 end
	if registered[prefix] then return 1 end
	registered[prefix] = true
	return 0
end

-- H3: ten messages of each prefix, then one more each second.
local ALLOWANCE, PER_SECOND = 10, 1
local buckets = {}
local function throttled(prefix)
	local now = G.GetTime()
	local bucket = buckets[prefix] or { left = ALLOWANCE, at = now }
	buckets[prefix] = bucket
	bucket.left, bucket.at = min(ALLOWANCE, bucket.left + (now - bucket.at) * PER_SECOND), now
	if bucket.left < 1 then return true end
	bucket.left = bucket.left - 1
	return false
end

local CHANNELS = { PARTY = true, RAID = true, INSTANCE_CHAT = true, GUILD = true, OFFICER = true, WHISPER = true,
	CHANNEL = true }

-- The code of H2, or 0: the message was taken.
local function judge(prefix, text, channel, target)
	if prefix == "" or #prefix > 16 then return 1 end
	if find(text, "%z") then return 2 end
	if not CHANNELS[channel] then return 4 end
	if lockdown then return 11 end
	if channel == "WHISPER" and (target == nil or target == "") then return 6 end
	if channel == "CHANNEL" then return 7 end   -- the mock client has no channels
	if (channel == "GUILD" or channel == "OFFICER") and not ask("IsInGuild") then return 10 end
	if (channel == "PARTY" and not ask("IsInGroup")) or (channel == "RAID" and not ask("IsInRaid"))
		or (channel == "INSTANCE_CHAT" and not ask("IsInGroup", 2)) then return 5 end
	if (channel ~= "WHISPER" or ask("IsInInstance")) and throttled(prefix) then return 3 end
	return 0
end

local function send(prefix, text, channel, target)
	needText(prefix, "SendAddonMessage")
	needText(text, "SendAddonMessage")
	channel = channel or "PARTY"
	if #text > 255 then text = sub(text, 1, 255) end   -- H1: cut, and answered as a success; the prefix is not counted
	local code = judge(prefix, text, channel, target)
	if code ~= 0 then return code end
	Mock.sent[#Mock.sent + 1] = { prefix = prefix, text = text, channel = channel, target = target }
	if channel == "GUILD" and registered[prefix] then   -- H4
		local name, surname = G.UnitName("player")
		G.C_Timer.After(0, function()
			Mock.Fire("CHAT_MSG_ADDON", prefix, text, channel, surname and surname ~= "" and name .. " " .. surname or name, "", 0, 0, "", 0)
		end)
	end
	return 0
end

local function say(text, kind, language, target)
	needText(text, "SendChatMessage")
	if lockdown then error("SendChatMessage: nobody knows what the client does with it in a lockdown (H6)", 2) end
	if #text > 255 then error("SendChatMessage: more than 255 bytes (H6)", 2) end
	Mock.said[#Mock.said + 1] = { text = text, type = kind or "SAY", target = target }
end

Mock.Into("C_ChatInfo", {
	RegisterAddonMessagePrefix = register,
	SendAddonMessage = send,
	SendChatMessage = say,
	InChatMessagingLockdown = function() return lockdown end,
	AreOutgoingAddonChatMessagesRestricted = function() return true end,   -- H5: it says yes, and messages go through
})
G.SendChatMessage = say

-- The chat frame.
G.DEFAULT_CHAT_FRAME = G.CreateFrame("ScrollingMessageFrame", "ChatFrame1", G.UIParent)
function G.ChatEdit_InsertLink(link)
	Mock.links[#Mock.links + 1] = link
	return Mock.chatOpen == true
end

-- H7: the slash commands as the client reads the line.
G.SlashCmdList = {}
function Mock.Slash(line)
	local command = type(line) == "string" and match(line, "^(/[^%s]+)")
	if not command then error("Mock.Slash: a line that begins with /", 2) end
	local words = command ~= line and sub(line, #command + 2) or ""
	words = G.strtrim(match(words, "^%s*(.*)$") or words)
	for key, fn in pairs(G.SlashCmdList) do
		local i = 1
		while rawget(G, "SLASH_" .. key .. i) do
			if upper(rawget(G, "SLASH_" .. key .. i)) == upper(command) then
				Mock.Run(fn, words)
				return true
			end
			i = i + 1
		end
	end
	return false
end
