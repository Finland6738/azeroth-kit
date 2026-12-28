-- Component: a button of an icon alone (family Actions). Lua 5.1. GPL-3.0. Written for the kit, from the icon button of Azeroth Accord and
-- Azeroth Unspoken, same owner, GPL-3.0. It is not a kind of Button: both are pressable.
-- A chosen one is drawn full, with the filled form of its icon. With `menu` a click opens the menu under it, after `onClick` was told; its icon says
-- what is in it (`more_vert`), so it has no arrow.
local _, ns = ...
local Kit = ns.Kit
local Registry, States, Theme = Kit.Registry, Kit.States, Kit.Theme

Registry.Add({
	name = "IconButton", family = "Actions", kind = "Button",
	variants = {
		{ id = "plain", ink = "text-2" },
		{ id = "filled", fill = "secondary-container", ink = "on-secondary-container" },
		{ id = "close", ink = "text-1" },
	},
	sizes = { "sm", "md" },
	behaviours = { "pressable", "focusable", "selectable", "opensMenu", "tooltip" },
	chosenAs = "on",
	options = { icon = { kind = "icon", needed = true } },
}, {}, {
	build = function(self)
		local kit = self.kit
		States.Box(self, "iconButton", Theme.Size("iconButton", "md").height)
		kit.icon = self:CreateTexture(nil, "ARTWORK")
		kit.icon:SetPoint("CENTER")
		kit.parts.icons = { kit.icon }
	end,
	fill = function(self, options)
		local side = Theme.Size("iconButton", options.size).height
		States.Height(self, side)
		Registry.Resize(self, side, side)
	end,
	paint = function(self, options)
		local icon = self.kit.icon
		icon:SetShown(options.icon ~= nil)
		if options.icon then
			Theme.Icon(icon, options.icon, Theme.Size("iconButton", options.size).icon, self.kit.flags.on and true or nil)
		end
	end,
})
