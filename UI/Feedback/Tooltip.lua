-- Component: a tooltip (family Feedback): a text, or a title and lines. Lua 5.1. GPL-3.0. Written for the kit on UI/Tip.lua, which says what
-- comes from the tooltips of Azeroth Accord and Azeroth Unspoken (same owner, GPL-3.0). The look is that of the approved page of the looks.
--
-- For a component of the kit its option `tooltip` is enough. This one is for the rest, and it lies where it is put, as a part of the page:
--   local tip = Kit.Widgets.Tooltip(panel, { title = name, text = { note, { text = L["EXPIRES"], token = "warning" } } })
--   tip:Attach(row)     it is what `row` says: not in the page any more, and seen over it beside `row` (`placement`, "bottom" when it is not
--                       said) under the pointer. Set changes what it says. tip:Attach(nil), or Release, ends it
-- `text` is a text, its lines cut at each newline, or a list of lines, each a text or { text, token }: success, warning and danger have their icon,
-- "text-2" is a secondary line. In `title-and-lines` without a `title`, the first of several lines is the title. `maxLines` is how many lines
-- at most under the title; the rest is cut.
local _, ns = ...
local Kit = ns.Kit
local Client, Registry, Tip = Kit.Client, Kit.Registry, Kit.Tip

local Tooltip = {}

local function titled(self) return self.kit.variant.id == "title-and-lines" end

-- What it says, as the value of a tooltip (Tip.Attach).
local function value(self)
	local text = self.kit.options.text
	if not Client.IsSecret(text) and text == nil then return {} end
	return text
end

local function attach(self)
	local options = self.kit.options
	Tip.Attach(self.kit.target, value(self), options.placement,
		{ title = options.title, first = titled(self), width = options.width, maxLines = options.maxLines })
end

local function layout(self)
	local kit = self.kit
	local options = kit.options
	local room = (Registry.Room(self))
	kit.room = room
	local content = Tip.Read(value(self), options.title, titled(self))
	local width = options.width or room
	if not content then
		Tip.Lay(self, {}, width or 1)
		return Registry.Resize(self, width or 1, 1)
	end
	Registry.Resize(self, Tip.Lay(self, content, width, options.maxLines))
end

function Tooltip:Attach(frame)
	if Registry.Gone(self) then return end
	local kit = self.kit
	if kit.target and kit.target ~= frame then Tip.Attach(kit.target, nil) end
	kit.target = frame
	if frame then
		self:Hide()
		attach(self)
	else
		self:Show()
	end
end

Registry.Add({
	name = "Tooltip", family = "Feedback",
	variants = { { id = "text" }, { id = "title-and-lines" } },
	options = {
		text = { kind = "tip", needed = true, hidden = true },
		title = { kind = "text" },
		maxLines = { kind = "number", least = 1 },
		width = { kind = "number", least = 0 },
		placement = { kind = "choice", values = { "left", "right", "top", "bottom" } },
	},
}, Tooltip, {
	build = function(self) Tip.Box(self) end,
	fill = function(self)
		layout(self)
		if self.kit.target then attach(self) end
	end,
	look = layout,
	scripts = {
		OnSizeChanged = function(self)
			if not self.kit.options.width and Registry.Room(self) ~= self.kit.room then layout(self) end
		end,
	},
	clear = function(self)
		local kit = self.kit
		if kit.target then Tip.Attach(kit.target, nil) end
		kit.target = nil
	end,
})
