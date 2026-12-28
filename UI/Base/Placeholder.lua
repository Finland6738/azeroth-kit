-- Component: the place of something that is not there yet, stronger and weaker until it comes (family Base). Lua 5.1. GPL-3.0. Written for the kit.
local _, ns = ...
local Kit = ns.Kit
local Motion, Registry, Theme = Kit.Motion, Kit.Registry, Kit.Theme

local TOKEN = "surface-3"

Registry.Add({
	name = "Placeholder", family = "Base",
	variants = { { id = "line", width = 120, height = 16 }, { id = "block", width = 120, height = 64 } },
	sizes = { "sm", "md" },   -- the same measures in both, as on the page the owner approved: it takes those of what it stands for
	options = { width = { kind = "number", least = 0 }, height = { kind = "number", least = 0 } },
}, {}, {
	build = function(self)
		local ground = self:CreateTexture(nil, "BACKGROUND")
		ground:SetAllPoints()
		self.kit.ground = ground
		Theme.Shape(ground, "fill", "tableHeader")
	end,
	fill = function(self, options)
		local variant = self.kit.variant
		Motion.Pulse(self.kit.ground)
		Registry.Resize(self, options.width or variant.width, options.height or variant.height)
	end,
	paint = function(self) Theme.Ink(self.kit.ground, TOKEN) end,   -- its opacity is the one of the pulse
	clear = function(self) Motion.StopPulse(self.kit.ground) end,
})
