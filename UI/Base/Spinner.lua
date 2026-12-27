-- Component: a ring that turns while something is awaited (family Base). Lua 5.1. GPL-3.0. Written for the kit.
-- With the animations off it stands still: the drawing alone says that something is awaited.
local _, ns = ...
local Kit = ns.Kit
local Motion, Registry, Theme = Kit.Motion, Kit.Registry, Kit.Theme

local ICON = Kit.ThemeData.states.loading.icon

Registry.Add({
	name = "Spinner", family = "Base",
	variants = { { id = "ring" } },
	sizes = { "sm", "md" },
	options = { token = { kind = "token", usual = "control-active" } },
}, {}, {
	build = function(self)
		self.kit.icon = self:CreateTexture(nil, "ARTWORK")
		self.kit.icon:SetPoint("CENTER")
	end,
	fill = function(self, options)
		local points = Theme.Size("spinner", options.size).height
		Theme.Icon(self.kit.icon, ICON, points)
		Motion.Turn(self.kit.icon)
		Registry.Resize(self, points, points)
	end,
	paint = function(self, options) Theme.Tint(self.kit.icon, options.token) end,
	clear = function(self) Motion.StopTurn(self.kit.icon) end,
})
