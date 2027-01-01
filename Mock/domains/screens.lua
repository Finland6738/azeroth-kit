-- Domain "screens": what the client's own interface shows and plays for an addon: its window of options, the box of the
-- chat, a film that runs, a sound. Facts Z9 to Z13 of docs/client-facts.md.
--
-- Gives the tests:
--   Mock.categories      the pages added to the window of options: { name=, frame=, category= }, in order
--   Mock.openedCategory  the name of the page that was opened last, if it was one of those
--   Mock.typed           what ChatFrame_OpenChat wrote in the box of the chat, in order. Nothing is sent
--   Mock.sounds          what was played: { id=, channel= }
--   Mock.SoundKit(name, id)      a number of SOUNDKIT: none is there without it
--   Mock.Cinematic{ film = true, scene = true }   a film, or a scene, runs; Mock.Cinematic{} ends both
local Mock, G, H = ...
local lua = H.lua
local type, error, ipairs, pairs, tostring = lua.type, lua.error, lua.ipairs, lua.pairs, lua.tostring

Mock.categories, Mock.typed, Mock.sounds = {}, {}, {}
Mock.openedCategory = nil

-- The window of options (Z9 to Z11) ---------------------------------------------------------------------------------------

local panel = G.CreateFrame("Frame", "SettingsPanel", G.UIParent)
panel:Hide()

local made, last = {}, 0   -- category -> { name=, frame=, category= }

local function register(frame, name)
	if type(frame) ~= "table" or type(name) ~= "string" then
		error("Usage: Settings.RegisterCanvasLayoutCategory(frame, name)", 2)
	end
	last = last + 1
	local id = last
	local category = { ID = id, GetID = function() return id end }
	made[category] = { name = name, frame = frame, category = category }
	return category, Mock.Namespace("SettingsLayout", {})
end

local function add(category)
	local one = made[category]
	if not one then error("Settings.RegisterAddOnCategory: not a category of Settings.RegisterCanvasLayoutCategory", 2) end
	Mock.categories[#Mock.categories + 1] = one
end

-- Z11: the window opens also when no page has this number.
local function open(id)
	if G.InCombatLockdown() then
		error("Settings.OpenToCategory: nobody knows what the client does with it in a fight (docs/client-facts.md, Z11)", 2)
	end
	panel:Show()
	for _, one in ipairs(Mock.categories) do
		if one.category.ID == id then
			if Mock.openedCategory then
				for _, other in ipairs(Mock.categories) do
					if other ~= one and other.name == Mock.openedCategory then other.frame:Hide() end
				end
			end
			Mock.openedCategory = one.name
			one.frame:SetParent(panel)
			one.frame:SetAllPoints(panel)
			one.frame:Show()
		end
	end
end

G.Settings = Mock.Namespace("Settings", {
	RegisterCanvasLayoutCategory = register,
	RegisterAddOnCategory = add,
	OpenToCategory = open,
})

-- The box of the chat (Z12) -------------------------------------------------------------------------------------------

function G.ChatFrame_OpenChat(text)
	if text ~= nil and type(text) ~= "string" then error("Usage: ChatFrame_OpenChat(text)", 2) end
	Mock.typed[#Mock.typed + 1] = text or ""
end

-- Films (Z10) ---------------------------------------------------------------------------------------------------------

local running = {}
function Mock.Cinematic(fields)
	for field in pairs(fields) do
		if field ~= "film" and field ~= "scene" then error("Mock.Cinematic: no field '" .. tostring(field) .. "'", 2) end
	end
	running = { film = fields.film, scene = fields.scene }
end
function G.InCinematic() return running.film == true end
function G.IsInCinematicScene() return running.scene == true end

-- Sounds (Z13) --------------------------------------------------------------------------------------------------------

local handle = 0
local function play(asked)
	return function(id, channel)
		if type(id) ~= "number" then error("Usage: " .. asked .. "(soundKitID)", 2) end
		handle = handle + 1
		Mock.sounds[#Mock.sounds + 1] = { id = id, channel = channel }
		return true, handle
	end
end
G.PlaySound = play("PlaySound")
Mock.Into("C_Sound", { PlaySound = play("C_Sound.PlaySound") })

G.SOUNDKIT = Mock.Namespace("SOUNDKIT", {})
function Mock.SoundKit(name, id)
	if type(name) ~= "string" or type(id) ~= "number" then error("Mock.SoundKit: a name and a number", 2) end
	lua.rawset(G.SOUNDKIT, name, id)
end
