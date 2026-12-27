-- Component: an icon of the kit, alone or with a text beside it (family Base). Lua 5.1. GPL-3.0. Written for the kit. After Text.lua.
-- The pictures of the game, of an item or of a spell, are another component (IconSlot).
local _, ns = ...
local Kit = ns.Kit
local Registry, Theme, Widgets = Kit.Registry, Kit.Theme, Kit.Widgets

local GAP = Kit.ThemeData.space.sm

-- As large as the two together, one beside the other.
local function arrange(self)
	local kit = self.kit
	local points = Theme.Size("iconButton", kit.options.size).icon
	local label = kit.label
	local width, height = points, points
	if label then
		local wide, high = Registry.Size(label)
		width, height = points + GAP + wide, math.max(points, high)
	end
	Registry.Resize(self, width, height)
end

Registry.Add({
	name = "Icon", family = "Base",
	variants = { { id = "outlined" }, { id = "filled", form = true } },
	sizes = { "sm", "md" },
	options = {
		icon = { kind = "icon", needed = true },
		token = { kind = "token", usual = "text-2" },
		text = { kind = "text" },
		width = { kind = "number", least = 0 },
	},
}, {}, {
	build = function(self)
		self.kit.icon = self:CreateTexture(nil, "ARTWORK")
		self.kit.icon:SetPoint("LEFT")
	end,
	fill = function(self, options, changed)
		local kit = self.kit
		local points = Theme.Size("iconButton", options.size).icon
		kit.icon:SetShown(options.icon ~= nil)
		if options.icon then Theme.Icon(kit.icon, options.icon, points, kit.variant.form) end
		if options.text == nil then
			if kit.label then kit.label:Release() end
			kit.label = nil
		elseif changed.text or changed.size or changed.width then
			if not kit.label then
				kit.label = Widgets.Text(self)
				Registry.Hold(self, kit.label)
			end
			kit.label:SetPoint("LEFT", points + GAP, 0)
			kit.label:Set({ text = options.text, size = options.size, wrap = false })
			-- `width` is that of the whole
			kit.label:Set("width", options.width and math.max(options.width - points - GAP, 1) or nil)
		end
		arrange(self)
	end,
	paint = function(self, options) Theme.Tint(self.kit.icon, options.token) end,
	arrange = arrange,
	drop = function(self) self.kit.label = nil end,
	clear = function(self)
		if self.kit.label then self.kit.label:Release() end
	end,
})
