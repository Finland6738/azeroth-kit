-- The ground, second file: the effects on a unit (buffs, debuffs), as WoW Forever lets an addon show them. Lua 5.1. GPL-3.0. Written for the kit,
-- after Client.lua, to which it adds. Facts V25 to V28 of docs/client-facts.md: read, not seen.
--
-- In a fight the client hides the effects of everybody. It draws them by itself in a container, on buttons whose pictures an addon gives before. So
-- nothing is read here to show an effect, and all of it is ready before a fight:
--   Client.AurasHidden()          whether an addon cannot read effects now
--   Client.AurasFree()            whether a row can be made or changed now: not in a fight, and not while they are hidden
--   Client.Auras(unit, filter)    the effects on a unit, "HELPFUL" or "HARMFUL", as the client gives them; nothing when it does not give all of them
--   Client.AuraRow(parent, end, dress)   a row that the client fills, from the "LEFT" or the "RIGHT" end of `parent`; nothing when it cannot be made
--     row:Set(unit, groups, side, fit)   what it shows. Gives true; false when it is not free now; nothing when the client refuses it
--     row:Unit(unit)                     another unit, in a fight too
--     row:Again()                        the unit has the same name and is another one (the next target), in a fight too
--   Client.AuraKind(button, texture, colours)          for `dress`: a texture takes the colour of the kind of the effect
--   Client.AuraSign(button, texture, pictures, colour) and the picture of the kind, in one colour or in that of each kind
--   Client.AuraCount(button, fontString)               and a text the client writes how many times the effect is there, from two on
local _, ns = ...
local Kit = ns.Kit
local Class, Client = Kit.Class, Kit.Client

local MOST = 255       -- effects on a unit that are read: more than it can have
local BATCH = 10       -- the client makes the buttons of a group by tens: more than ten could make others in a fight
local BETWEEN = 1      -- from a button to the next

-- The four kinds of what harms and can be taken away, by the name the client gives them.
local KINDS = { magic = "Magic", curse = "Curse", poison = "Poison", disease = "Disease" }

function Client.AurasHidden()
	local secrets = _G.C_Secrets
	if not (secrets and secrets.ShouldAurasBeSecret) then return false end
	local ok, hidden = pcall(secrets.ShouldAurasBeSecret)
	return not ok or Client.IsSecret(hidden) or hidden == true
end

function Client.AurasFree() return not InCombatLockdown() and not Client.AurasHidden() end

function Client.Auras(unit, filter)
	local get = _G.C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
	if not get or Client.AurasHidden() then return end
	local out = {}
	for i = 1, MOST do
		local ok, one = pcall(get, unit, i, filter)
		if not ok or Client.IsSecret(one) then return end
		if one == nil then return out end
		out[i] = one
	end
end

-- --- a row the client fills ------------------------------------------------------------------------------------------------------

local Row = Class.New("AuraRow")

-- `kinds` = true: only the four kinds of what harms. `only` and `without`: lists of the numbers of spells.
local function candidates(group)
	local out = {}
	if group.kinds then
		out.includeDispelTypes = {}
		for _, name in pairs(KINDS) do out.includeDispelTypes[name] = true end
	end
	for key, list in pairs({ includeSpellIDs = group.only, excludeSpellIDs = group.without }) do
		out[key] = {}
		for _, spell in ipairs(list) do out[key][spell] = true end
	end
	return out
end

-- The button is under the pointer for nobody: a click goes to what is behind it, the button of the unit.
local function starter(self)
	return function(button)
		self.buttons[#self.buttons + 1] = button
		button:EnableMouse(false)
		button:SetSize(self.side, self.side)
		self.dress(button)
	end
end

function Client.AuraRow(parent, from, dress)
	if not Client.AurasFree() then return end
	local ok, frame = pcall(CreateFrame, "AuraContainer", nil, parent, "CustomAuraContainerTemplate")
	if not ok then return end
	local row = Class.Object(Row, { frame = frame, right = from == "RIGHT", dress = dress, buttons = {}, groups = {} })
	local corner = row.right and "TOPRIGHT" or "TOPLEFT"
	ok = pcall(function()
		frame:SetEnabled(false)
		frame:SetPoint(corner)
		local ways = _G.AnchorUtil and AnchorUtil.FlowDirection or { Left = -1, Right = 1, Down = -1 }
		frame:SetFlowLayoutAnchorPoint(corner)
		frame:SetFlowLayoutGrowthDirection(row.right and ways.Left or ways.Right, ways.Down)
	end)
	if ok then return row end
	frame:Hide()
end

-- `groups` = { { filter = "HELPFUL|PLAYER", kinds, only, without }, ... }, one after the other; `side` that of a button, `fit` how many there is room
-- for. A group cannot be taken away: one that is not needed is turned off. The row is turned on at the end, when all of it is there.
function Row:Set(unit, groups, side, fit)
	if not Client.AurasFree() then return false end
	self.side = side
	return pcall(function()
		local frame, most = self.frame, math.min(fit, BATCH)
		for _, button in ipairs(self.buttons) do button:SetSize(side, side) end
		frame:SetUnit(unit)
		frame:SetFlowLayoutMaximumLineSize(math.max(fit * (side + BETWEEN) - BETWEEN, side))
		for i, group in ipairs(groups) do
			local key = "kit" .. i
			local layout = { elementSpacing = BETWEEN, groupSpacing = 0, layoutIndex = i, elementWidth = side, elementHeight = side }
			if self.groups[i] then
				frame:SetAuraGroupFilterString(key, group.filter)
				frame:SetAuraGroupCandidateFilters(key, candidates(group))
				frame:SetAuraGroupMaxFrameCount(key, most)
				frame:SetAuraGroupLayout(key, layout)
				frame:SetAuraGroupEnabled(key, true)
			else
				frame:AddAuraGroup(key, group.filter, { maxFrameCount = most, layout = layout, candidateFilters = candidates(group),
					initializeFrame = starter(self) })
				self.groups[i] = true
			end
		end
		for i = #groups + 1, #self.groups do frame:SetAuraGroupEnabled("kit" .. i, false) end
		frame:SetEnabled(true)
	end) or nil
end

function Row:Unit(unit) return (pcall(self.frame.SetUnit, self.frame, unit)) end

function Row:Again() pcall(self.frame.UpdateAllAuras, self.frame) end

-- --- what is on a button of it ------------------------------------------------------------------------------------------------------

local function style(name, usual)
	local styles = _G.Enum and Enum.CustomAuraButtonDispelTypeTextureStyle
	return styles and styles[name] or usual
end

-- `colours`: { magic = { r, g, b }, ... }.
function Client.AuraKind(button, texture, colours)
	local map = {}
	for kind, colour in pairs(colours) do map[KINDS[kind]] = CreateColor(unpack(colour, 1, 3)) end
	button:AddDispelTypeTexture(texture, { style = style("PreserveAsset", 3), customDispelColorMap = map })
end

-- A client that takes no text for it leaves it empty: the effects are shown all the same.
function Client.AuraCount(button, text) return (pcall(button.SetApplicationCount, button, text, {})) end

-- `pictures`: { magic = { file, left, right, top, bottom }, ... }; all of them in `colour`, or each in `colour[kind]`.
function Client.AuraSign(button, texture, pictures, colour)
	local assets, colours = {}, {}
	for kind, one in pairs(pictures) do
		assets[KINDS[kind]] = { asset = one[1], texCoords = { left = one[2], right = one[3], top = one[4], bottom = one[5] } }
		colours[KINDS[kind]] = CreateColor(unpack(colour[kind] or colour, 1, 3))
	end
	button:AddDispelTypeTexture(texture, { style = style("CustomAsset", 4), customDispelAssetMap = assets, customDispelColorMap = colours })
end
