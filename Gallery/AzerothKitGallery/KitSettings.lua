-- What the gallery gives the kit (docs/look.md of the kit, "What an addon gives"). The choices of the player are kept in the saved
-- variable; nothing changes them but the kit, so `watch` has nothing to tell.
local addonName, ns = ...

local function saved()
	if type(AzerothKitGalleryDB) ~= "table" then AzerothKitGalleryDB = {} end
	return AzerothKitGalleryDB
end
ns.Saved = saved

-- What a value says, for a text of the gallery: the game may hide it.
function ns.Words(value)
	if _G.issecretvalue and _G.issecretvalue(value) then return "<secret>" end
	return tostring(value)
end

-- The version of the gallery, which names the commit of the kit it was made with.
function ns.Version()
	local metadata = _G.C_AddOns and _G.C_AddOns.GetAddOnMetadata or _G.GetAddOnMetadata
	if type(metadata) ~= "function" then return "?" end
	local ok, found = pcall(metadata, addonName, "Version")
	return ok and ns.Words(found) or "?"
end

ns.KitSettings = {
	name = "Azeroth Kit Gallery",
	prefix = "AzerothKitGallery",
	path = "Interface\\AddOns\\" .. addonName .. "\\Libs\\AzerothKit\\",
	-- every other alphabet, for the page of the texts (Media/README.md, "The other alphabets in an addon")
	alphabets = "Interface\\AddOns\\" .. addonName .. "\\Libs\\AzerothKitAlphabets\\",
	get = function(key) return saved().look and saved().look[key] end,
	set = function(key, value)
		local data = saved()
		data.look = data.look or {}
		data.look[key] = value
	end,
	watch = function() end,
	-- wider limits of the size of the windows than the kit's own, as an addon may ask
	scale = { least = 50, most = 200, step = 5 },
	text = function(key) return ns.L[key] end,
}
