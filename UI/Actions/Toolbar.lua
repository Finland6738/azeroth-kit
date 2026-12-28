-- Component: what a page or a list is worked with, in a row that goes to a new line where it has no room (family Actions; a composition of
-- ADR 0006). Lua 5.1. GPL-3.0. Written for the kit; the look is that of the approved page of the looks.
--
--   Kit.Widgets.Toolbar(parent, { form = keys, children = { search, classes, { spacer, grow = true }, reload, new } })
--
-- `children` are placed as a Layout of the variant "flow" places them, `gap` apart (sm without it), each in the middle of its line: an entry
-- `{ thing, grow = true }` takes what the line leaves. The keyboard passes through it: `form` goes to the things that have none, in their order.
-- The components in it are released with it. It is as wide as `width` says or its anchors, else as wide as its things on one line.
local _, ns = ...
local Kit = ns.Kit
local Client, Registry, Widgets = Kit.Client, Kit.Registry, Kit.Widgets

-- Those of the entries that are still in the toolbar.
local function held(self)
	local out, body = {}, self.kit.body
	for _, entry in ipairs(self.kit.options.children or {}) do
		local one = entry.GetObjectType and entry or entry[1]
		if body and one:GetParent() == body and not (one.kit and one.kit.released) then out[#out + 1] = one end
	end
	return out
end

local function layout(self)
	local kit = self.kit
	if kit.busy or kit.released then return end
	if Client.Locked(self) then return Client.AfterFight(self, layout) end
	kit.busy = true
	local room = (Registry.Room(self))
	kit.room = room
	local width = kit.options.width or room
	local wide, high = 1, 1
	if kit.body then
		kit.body:Set("width", width)
		kit.body:ClearAllPoints()
		kit.body:SetPoint("TOPLEFT", self, "TOPLEFT")
		wide, high = Registry.Size(kit.body)
	end
	Registry.Resize(self, width or math.max(wide, 1), math.max(high, 1))
	kit.busy = nil
end

local function releaseBody(self)
	local body = self.kit.body
	self.kit.body = nil
	if body and not body.kit.released then body:Release() end
end

local function fillBody(self)
	local kit = self.kit
	local list = kit.options.children
	if list and list[1] then
		if kit.body then
			kit.body:Set("children", list)
		else
			kit.body = Widgets.Layout(self, { variant = "flow", gap = kit.options.gap, children = list })
			Registry.Hold(self, kit.body)
		end
	elseif kit.body then
		kit.body:Set("children", {})   -- the addon's things are only taken out
		releaseBody(self)
	end
end

Registry.Add({
	name = "Toolbar", family = "Actions",
	variants = { { id = "plain" } },
	options = {
		children = { kind = "children", needed = true },
		gap = { kind = "space", usual = "sm" },
		width = { kind = "number", least = 0 },
		form = { kind = "form" },
	},
}, {}, {
	build = function(self) self.kit.given = {} end,
	fill = function(self, options, changed)
		local kit = self.kit
		kit.busy = true
		if changed.children then
			Registry.TakeForm(kit.given, kit.form)
			fillBody(self)
		end
		if changed.gap and kit.body then kit.body:Set("gap", options.gap) end
		if changed.children or changed.form then
			Registry.TakeForm(kit.given, kit.form)
			kit.form = options.form
			Registry.GiveForm(held(self), kit.form, kit.given)
		end
		kit.busy = nil
		layout(self)
	end,
	arrange = layout,
	drop = function(self, child)
		if self.kit.body == child then self.kit.body = nil end
	end,
	scripts = {
		OnSizeChanged = function(self)
			if not self.kit.options.width and Registry.Room(self) ~= self.kit.room then layout(self) end
		end,
	},
	clear = function(self)
		local kit = self.kit
		kit.busy = true
		Registry.TakeForm(kit.given, kit.form)
		kit.form = nil
		releaseBody(self)
		kit.busy = nil
	end,
})
