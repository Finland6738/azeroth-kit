-- Domain "items": items and what the client knows of them, loot, trade, the merchant, and the line of an item in the tooltip.
-- Facts O1 to O7 of docs/client-facts.md.
--
-- Gives the tests:
--   Mock.Item(id, fields)   the item: name, quality, level, minLevel, type, subType, stack, equipLoc, icon, sellPrice,
--                           classID, subClassID, bindType, expansionID, setID, reagent, and cached = false for one the client
--                           has not loaded yet. Gives its link back. Mock.Item(id, false) takes it away
--   Mock.Equip(unit, slot, id)      what a unit wears; no id takes it off
--   Mock.Loot{ {id=, quantity=, source=}, ... }   what is in the loot window; Mock.Loot() closes it
--   Mock.Trade{ mine = {[slot] = id}, theirs = {[slot] = id} }
--   Mock.merchant           what was bought, repaired or used: { "BuyMerchantItem", ... }
-- The events of loot, trade and merchant are fired by the test.
local Mock, G, H = ...
local lua = H.lua
local type, error, ipairs, pairs, tonumber, select, unpack = lua.type, lua.error, lua.ipairs, lua.pairs, lua.tonumber,
	lua.select, lua.unpack
local match, format = lua.string.match, lua.string.format

local items, equipped, loot, trade = {}, {}, {}, {}
Mock.merchant = {}

local FIELDS = { name = true, quality = true, level = true, minLevel = true, type = true, subType = true, stack = true,
	equipLoc = true, icon = true, sellPrice = true, classID = true, subClassID = true, bindType = true, expansionID = true,
	setID = true, reagent = true, cached = true }

local function linkOf(id)
	local one = items[id]
	return one and format("|cffffffff|Hitem:%d::::::::60:::::|h[%s]|h|r", id, one.name)
end

function Mock.Item(id, fields)
	if type(id) ~= "number" then error("Mock.Item: the number of an item", 2) end
	if fields == false then
		items[id] = nil
		return
	end
	for field in pairs(fields) do
		if not FIELDS[field] then error("Mock.Item: no field '" .. lua.tostring(field) .. "'", 2) end
	end
	if not fields.name then error("Mock.Item: an item has a name", 2) end
	local one = {}
	for field, value in pairs(fields) do one[field] = value end
	if one.cached == nil then one.cached = true end
	items[id] = one
	return linkOf(id)
end

-- The number of an item given as a number, a link or "item:123", or a name (of a loaded one, O1).
local function idOf(info, asked)
	if type(info) == "number" then return info end
	if type(info) ~= "string" then error("Usage: " .. asked .. "(itemInfo)", 3) end
	local id = match(info, "item:(%d+)") or match(info, "^(%d+)$")
	if id then return tonumber(id) end
	for number, one in pairs(items) do
		if one.cached and one.name == info then return number end
	end
end

-- The data come on a later frame (O2).
local function load(id, event)
	G.C_Timer.After(0, function()
		local one = items[id]
		if one then one.cached = true end
		Mock.Fire(event, id, one ~= nil)
	end)
end

local function info(value)
	local id = idOf(value, "C_Item.GetItemInfo")
	local one = id and items[id]
	if not one then return end
	if not one.cached then
		load(id, "GET_ITEM_INFO_RECEIVED")
		return
	end
	return one.name, linkOf(id), one.quality, one.level, one.minLevel, one.type, one.subType, one.stack, one.equipLoc,
		one.icon, one.sellPrice, one.classID, one.subClassID, one.bindType, one.expansionID, one.setID, one.reagent == true
end

Mock.Into("C_Item", {
	GetItemInfo = info,
	-- O3: these do not wait for the data.
	GetItemInfoInstant = function(value)
		local id = idOf(value, "C_Item.GetItemInfoInstant")
		local one = id and items[id]
		if not one then return end
		return id, one.type, one.subType, one.equipLoc, one.icon, one.classID, one.subClassID
	end,
	GetItemQualityByID = function(value)
		local one = items[idOf(value, "C_Item.GetItemQualityByID") or 0]
		if one and one.cached then return one.quality end
		return nil
	end,
	IsItemDataCachedByID = function(value)
		local one = items[idOf(value, "C_Item.IsItemDataCachedByID") or 0]
		return one ~= nil and one.cached == true
	end,
	RequestLoadItemDataByID = function(value)
		local id = idOf(value, "C_Item.RequestLoadItemDataByID")
		if id then load(id, "ITEM_DATA_LOAD_RESULT") end
	end,
})

function Mock.Equip(unit, slot, id)
	equipped[unit] = equipped[unit] or {}
	equipped[unit][slot] = id
end
function G.GetInventoryItemLink(unit, slot) return linkOf((equipped[unit] or {})[slot]) end

function Mock.Loot(slots) loot = slots or {} end
function G.GetNumLootItems() return #loot end
function G.GetLootSlotLink(slot) return linkOf(loot[slot] and loot[slot].id) end
function G.GetLootSourceInfo(slot)
	local one = loot[slot]
	if one and one.source then return one.source, one.quantity or 1 end
end

function Mock.Trade(sides) trade = sides or {} end
function G.GetTradePlayerItemLink(slot) return linkOf((trade.mine or {})[slot]) end
function G.GetTradeTargetItemLink(slot) return linkOf((trade.theirs or {})[slot]) end

local function note(name)
	return function(...) Mock.merchant[#Mock.merchant + 1] = { name, ... } end
end
G.BuyMerchantItem, G.RepairAllItems = note("BuyMerchantItem"), note("RepairAllItems")
Mock.Into("C_Container", { UseContainerItem = note("C_Container.UseContainerItem") })

-- O5: the English lines of the chat for what you got.
G.LOOT_ITEM_SELF = "You receive loot: %s."
G.LOOT_ITEM_SELF_MULTIPLE = "You receive loot: %sx%d."
G.LOOT_ITEM_PUSHED_SELF = "You receive item: %s."
G.LOOT_ITEM_PUSHED_SELF_MULTIPLE = "You receive item: %sx%d."

-- O6: the tooltip of a loaded item has its name, one line; of one the client does not know, none.
function Mock.ui.tooltipData(tooltip, field, value)
	local id = field == "item" and value or field == "link" and tonumber(match(value, "item:(%d+)"))
	local one = id and items[id]
	if one and one.cached then
		tooltip:AddLine(one.name)
		Mock.ui.showTooltipData(tooltip, G.Enum.TooltipDataType.Item, id)   -- I29
	end
end
