-- Domain "addons": the addons of the character, what their .toc says, loading one of them, and its memory. Facts Z4 to Z8 of
-- docs/client-facts.md.
--
-- Gives the tests:
--   Mock.AddOn(name, fields)   an addon that is installed: title, notes, metadata = {Version = "1.0", ["X-Any"] = ...},
--                   loadOnDemand, disabled (turned off for this character), loaded (else: unless loadOnDemand or disabled),
--                   memory (kilobytes), load = function() ... end (what LoadAddOn runs). Mock.AddOn(name, false) takes it away
-- An addon whose files the test loaded (Mock.Load with its name) is installed and loaded without a word, and its metadata are
-- the "## Name: value" lines of <name>/<name>.toc, when the repository has that file.
local Mock, G, H = ...
local lua = H.lua
local type, error, ipairs, pairs, pcall, tostring, sort = lua.type, lua.error, lua.ipairs, lua.pairs, lua.pcall, lua.tostring,
	lua.table.sort
local match, gmatch = lua.string.match, lua.string.gmatch

local declared = {}   -- name -> fields, or false for one taken away
local memory = {}     -- name -> kilobytes, as of the last UpdateAddOnMemoryUsage

local FIELDS = { title = true, notes = true, metadata = true, loadOnDemand = true, disabled = true, loaded = true,
	memory = true, load = true }

function Mock.AddOn(name, fields)
	if type(name) ~= "string" or name == "" then error("Mock.AddOn: the folder of an addon", 2) end
	if fields == false then
		declared[name] = false
		return
	end
	local one = {}
	for field, value in pairs(fields or {}) do
		if not FIELDS[field] then error("Mock.AddOn: no field '" .. tostring(field) .. "'", 2) end
		one[field] = value
	end
	if one.loaded == nil then one.loaded = not (one.loadOnDemand or one.disabled) end
	declared[name] = one
end

local function known(name)
	local one = declared[name]
	if one == nil and Mock.loadedAs[name] then
		one = { loaded = true }
		declared[name] = one
	end
	return one or nil
end

-- Those that are installed, by name: the order of the client's list is its own, this one is ours.
local function installed()
	local out = {}
	for name in pairs(Mock.loadedAs) do known(name) end
	for name, one in pairs(declared) do
		if one then out[#out + 1] = name end
	end
	sort(out)
	return out
end

-- A function of C_AddOns takes the folder or the place in the list (uiAddon). Gives the folder, and the addon if it is there.
local function addon(value, asked)
	if type(value) == "number" then
		local name = installed()[value]
		if not name then error("C_AddOns." .. asked .. ": no addon at " .. value .. " (docs/client-facts.md, Z5)", 3) end
		value = name
	end
	if type(value) ~= "string" then error("Usage: C_AddOns." .. asked .. "(name)", 3) end
	return value, known(value)
end

-- Z6: a field of the .toc.
local function tocField(name, field)
	local ok, text = pcall(Mock.Read, name .. "/" .. name .. ".toc")
	if not ok then return nil end
	for line in gmatch(text, "[^\r\n]+") do
		local key, value = match(line, "^%s*##%s*([^:]-)%s*:%s*(.-)%s*$")
		if key == field then return value end
	end
	return nil
end

local function metadata(value, field)
	local name, one = addon(value, "GetAddOnMetadata")
	if type(field) ~= "string" then error("Usage: C_AddOns.GetAddOnMetadata(name, variable)", 3) end
	if not one then return nil end
	if one.metadata and one.metadata[field] ~= nil then return one.metadata[field] end
	if field == "Title" and one.title then return one.title end
	if field == "Notes" and one.notes then return one.notes end
	if Mock.loadedAs[name] then return tocField(name, field) end
	return nil
end

Mock.Into("C_AddOns", {
	GetNumAddOns = function() return #installed() end,
	DoesAddOnExist = function(value)
		local _, one = addon(value, "DoesAddOnExist")
		return one ~= nil
	end,
	GetAddOnMetadata = metadata,
	IsAddOnLoaded = function(value)
		local _, one = addon(value, "IsAddOnLoaded")
		local loaded = one ~= nil and one.loaded == true
		return loaded, loaded
	end,
	-- Z5
	GetAddOnInfo = function(value)
		local name, one = addon(value, "GetAddOnInfo")
		if not one then
			error("C_AddOns.GetAddOnInfo: nobody knows what it says of an addon that is not there (docs/client-facts.md, Z5)", 2)
		end
		return name, metadata(name, "Title"), metadata(name, "Notes"), not one.disabled,
			one.disabled and "DISABLED" or "", "INSECURE"
	end,
	-- Z7
	GetAddOnEnableState = function(value)
		local _, one = addon(value, "GetAddOnEnableState")
		return (one and not one.disabled) and 2 or 0
	end,
	LoadAddOn = function(value)
		local name, one = addon(value, "LoadAddOn")
		if not one then return false, "MISSING" end
		if one.loaded then return true end
		if one.disabled then return false, "DISABLED" end
		one.loaded = true
		if one.load then Mock.Run(one.load) end
		Mock.Fire("ADDON_LOADED", name, false)
		return true
	end,
})

-- Z8: the numbers are those of the last update.
function G.UpdateAddOnMemoryUsage()
	for _, name in ipairs(installed()) do memory[name] = declared[name].memory end
end
function G.GetAddOnMemoryUsage(value)
	local name = addon(value, "GetAddOnMemoryUsage")
	local one = declared[name]
	if not one or one.memory == nil then
		error("GetAddOnMemoryUsage: the test did not give the memory of '" .. name .. "' (Mock.AddOn)", 2)
	end
	return memory[name] or 0
end
