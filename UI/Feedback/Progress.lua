-- Component: how far something has got, a thin bar (family Feedback). Lua 5.1. GPL-3.0. Written for the kit, from the thin bar of Azeroth
-- Prestige (UI/Widgets/ThinBar.lua: 2 points thicker with high contrast), with the value that is not a number of Azeroth Unspoken; same owner,
-- GPL-3.0. The fill is a StatusBar of the client, which takes a value the game hides without reading it.
--
-- `value` of `max` (100 when it is not said). A value outside the limits is drawn at them. A value that is not a number is not taken. With
-- `format` the words it gives are written over the bar, at the right: `format(value, max)`; it gets hidden values as they are.
local _, ns = ...
local Kit = ns.Kit
local D, Client, Registry, Theme = Kit.ThemeData, Kit.Client, Kit.Registry, Kit.Theme
local Value = Kit.ProgressValue

local WIDTH = 200                 -- when neither `width` nor the anchors say
local GAP = D.space.xs

local function layout(self)
	local kit = self.kit
	local options = kit.options
	local height = Theme.Size("progress", options.size).height + Theme.ThickerBar()
	local room = (Registry.Room(self))
	kit.room = room
	local width = options.width or room or WIDTH

	local value, most = Value.Limits(options)
	kit.bar:SetMinMaxValues(0, most)
	kit.bar:SetValue(value)

	local words = Value.Words(options)
	local top = 0
	kit.figure:SetShown(words ~= nil)
	if words ~= nil then
		Theme.SetText(kit.figure, words)
		top = math.ceil(Client.Plain(kit.figure:GetStringHeight()) or select(2, kit.figure:GetFont())) + GAP
	end
	kit.bar:SetSize(width, height)
	kit.track:SetSize(width, height)
	Registry.Resize(self, width, top + height)
end

Registry.Add({
	name = "Progress", family = "Feedback",
	variants = {
		{ id = "accent", token = "accent" }, { id = "success", token = "success" }, { id = "warning", token = "warning" }, { id = "danger", token = "danger" },
	},
	sizes = { "sm", "md" },
	options = {
		value = { kind = "number", hidden = true, usual = 0 },
		max = { kind = "number", hidden = true, least = 0, usual = 100 },
		width = { kind = "number", least = 0 },
		format = { kind = "call" },
		token = { kind = "token" },
	},
}, {}, {
	build = function(self)
		local kit = self.kit
		kit.track = self:CreateTexture(nil, "BACKGROUND")
		kit.track:SetPoint("BOTTOMLEFT")
		kit.bar = CreateFrame("StatusBar", nil, self)
		kit.bar:SetPoint("BOTTOMLEFT")
		kit.bar:SetStatusBarTexture(Client.WHITE)
		kit.figure = self:CreateFontString(nil, "ARTWORK")
		kit.figure:SetPoint("TOPRIGHT")
		kit.figure:SetWordWrap(false)
	end,
	fill = function(self, options, changed)
		if changed.size then Theme.Font(self.kit.figure, "number-small", options.size) end
		layout(self)
	end,
	paint = function(self, options)
		local kit = self.kit
		Theme.Fill(kit.track, "surface-3")
		Theme.Tint(kit.bar:GetStatusBarTexture(), options.token or kit.variant.token)
		Theme.Text(kit.figure, "text-1")
	end,
	look = layout,
	scripts = {
		OnSizeChanged = function(self)
			if not self.kit.options.width and Registry.Room(self) ~= self.kit.room then layout(self) end
		end,
	},
	clear = function(self) Theme.SetText(self.kit.figure, nil) end,
})
