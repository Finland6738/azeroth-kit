-- Domain "progress": your log of quests and your list of reputations. Facts Z19 and Z20 of docs/client-facts.md.
--
-- Gives the tests:
--   Mock.QuestLog{ {questID=, title=, level=, isHeader=, complete=, ...}, ... }   the rows of the log, headers too, with the
--               names of the client's QuestInfo; `complete` is what C_QuestLog.IsComplete answers
--   Mock.Factions{ {factionID=, name=, reaction=, currentStanding=, isHeader=, ...}, ... }   the rows, with the names of the
--               client's FactionData
-- A yes or no the test did not say is no; a number or a text it did not say is not there. The events are fired by the test.
local Mock, G, H = ...
local lua = H.lua
local type, error, ipairs, pairs, tostring = lua.type, lua.error, lua.ipairs, lua.pairs, lua.tostring
local gmatch = lua.string.gmatch

local function set(words)
	local out = {}
	for word in gmatch(words, "%S+") do out[word] = true end
	return out
end

local QUEST_NUMBERS = set("questID title campaignID level difficultyLevel suggestedGroup frequency complete")
local QUEST_BOOLEANS = set([[isHeader useMinimalHeader sortAsNormalQuest isCollapsed startEvent isTask isBounty isStory
	isScaling isOnMap hasLocalPOI isHidden isAutoComplete overridesSortOrder readyForTranslation isInternalOnly
	isAbandonOnDisable]])
local FACTION_NUMBERS = set([[factionID name description reaction currentReactionThreshold nextReactionThreshold
	currentStanding]])
local FACTION_BOOLEANS = set([[atWarWith canToggleAtWar isChild isHeader isHeaderWithRep isCollapsed isWatched
	hasBonusRepGain canSetInactive isAccountWide]])

local function rows(given, asked, values, booleans)
	local out = {}
	for i, row in ipairs(given or {}) do
		for field in pairs(row) do
			if not (values[field] or booleans[field]) then error(asked .. ": no field '" .. tostring(field) .. "'", 3) end
		end
		local copy = {}
		for field in pairs(booleans) do copy[field] = false end
		for field, value in pairs(row) do copy[field] = value end
		out[i] = copy
	end
	return out
end

local quests, factions = {}, {}
function Mock.QuestLog(given) quests = rows(given, "Mock.QuestLog", QUEST_NUMBERS, QUEST_BOOLEANS) end
function Mock.Factions(given) factions = rows(given, "Mock.Factions", FACTION_NUMBERS, FACTION_BOOLEANS) end

local function copy(row)
	local out = {}
	for key, value in pairs(row) do out[key] = value end
	return out
end

local function row(questID)
	for _, one in ipairs(quests) do
		if not one.isHeader and one.questID == questID then return one end
	end
end

Mock.Into("C_QuestLog", {
	GetNumQuestLogEntries = function()
		local count = 0
		for _, one in ipairs(quests) do
			if not one.isHeader then count = count + 1 end
		end
		return #quests, count
	end,
	GetInfo = function(index)
		if type(index) ~= "number" then error("Usage: C_QuestLog.GetInfo(questLogIndex)", 2) end
		if not quests[index] then return nil end
		local out = copy(quests[index])
		out.complete, out.questLogIndex = nil, index
		return out
	end,
	IsOnQuest = function(id)
		if type(id) ~= "number" then error("Usage: C_QuestLog.IsOnQuest(questID)", 2) end
		return row(id) ~= nil
	end,
	IsComplete = function(id)
		if type(id) ~= "number" then error("Usage: C_QuestLog.IsComplete(questID)", 2) end
		local one = row(id)
		return one ~= nil and one.complete == true
	end,
})

Mock.Into("C_Reputation", {
	GetNumFactions = function() return #factions end,
	GetFactionDataByIndex = function(index)
		if type(index) ~= "number" then error("Usage: C_Reputation.GetFactionDataByIndex(index)", 2) end
		if factions[index] then return copy(factions[index]) end
		return nil
	end,
})
