-- Component: a line that divides, one real pixel of the screen (family Base). Lua 5.1. GPL-3.0. Written for the kit.
-- It is as long as `width` (lying) or `height` (upright) says, or as its anchors hold it. A lying one is as wide as the Layout it is in.
local _, ns = ...
local Kit = ns.Kit
local Registry, Theme = Kit.Registry, Kit.Theme

local ROOM = 1   -- the points it takes in a Layout

Registry.Add({
	name = "Divider", family = "Base",
	variants = { { id = "horizontal", stretch = true, width = 120, height = ROOM }, { id = "vertical", width = ROOM, height = 24 } },
	options = {
		width = { kind = "number", least = 0 },
		height = { kind = "number", least = 0 },
		token = { kind = "token", usual = "border-subtle" },
	},
}, {}, {
	build = function(self) self.kit.line = self:CreateTexture(nil, "ARTWORK") end,
	fill = function(self, options, changed)
		local variant, line = self.kit.variant, self.kit.line
		if changed.variant then
			local upright = variant.id == "vertical"
			line:ClearAllPoints()
			line:SetPoint(upright and "TOP" or "LEFT")
			line:SetPoint(upright and "BOTTOM" or "RIGHT")
			Theme.Fill(line, options.token)
			Theme.Line(line, nil, upright)
		end
		Registry.Resize(self, options.width or variant.width, options.height or variant.height)
	end,
	paint = function(self, options) Theme.Fill(self.kit.line, options.token) end,
})
