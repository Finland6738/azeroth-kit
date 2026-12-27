-- What the gallery gives the kit (docs/look.md of the kit, "What an addon gives"). The choices of the player are kept in the saved
-- variable; nothing changes them but the kit, so `watch` has nothing to tell.
local addonName, ns = ...

local function saved()
	if type(AzerothKitGalleryDB) ~= "table" then AzerothKitGalleryDB = {} end
	return AzerothKitGalleryDB
end
ns.Saved = saved

ns.KitSettings = {
	name = "Azeroth Kit Gallery",
	prefix = "AzerothKitGallery",
	path = "Interface\\AddOns\\" .. addonName .. "\\Libs\\AzerothKit\\",
	get = function(key) return saved().look and saved().look[key] end,
	set = function(key, value)
		local data = saved()
		data.look = data.look or {}
		data.look[key] = value
	end,
	watch = function() end,
	text = function(key) return ns.L[key] end,
}
