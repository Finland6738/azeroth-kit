-- Component: a text (family Base). Lua 5.1. GPL-3.0. Written for the kit; that a cut text says so (IsCut) comes from the interfaces of Azeroth
-- Accord and Azeroth Unspoken, same owner.
--
-- It is as large as its text. With `width`, or held by its anchors from two sides, it goes to a new line there, or is cut when it may not (`wrap`,
-- `maxLines`). A text the game hides can be shown and not measured: it has one line, as wide as `width`, or as HIDDEN without it. Held by its
-- anchors to something whose size is hidden, it is as if they did not hold it: it wants a `width`.
local _, ns = ...
-- This list may be in a folder of its own, with its own ns: it takes only the core of its version (ADR 0001, point 16).
if not (ns.Kit and ns.Kit.version == "1.2.0") then
	local found = not ns.Kit and "no core" or "the core of " .. tostring(ns.Kit.version or "an older kit")
	local function refuse() error("AzerothKit: this family is of 1.2.0 and this folder has " .. found
		.. " in ns.Kit. Set ns.Kit to the Kit of the core before its lists, with every external of the kit at one tag (ADR 0001, point 16)", 0) end
	ns.Kit = setmetatable({}, { __index = refuse, __newindex = refuse })
end
ns.Kit.Family("Base", ns)
local Kit = ns.Kit
local Client, Registry, Theme = Kit.Client, Kit.Registry, Kit.Theme

local HIDDEN = 120
local SIDES = { start = "LEFT", center = "CENTER", ["end"] = "RIGHT" }

local Text = {}

-- Nobody knows whether the client still hides the measures of a text after a hidden one was in it: then a line is as high as its letters.
local function high(text)
	local height = Client.Plain(text:GetStringHeight())
	return math.ceil(height or select(2, text:GetFont()))
end

-- Places the letters and takes their size. Whoever holds the text is told when it changed.
local function measure(self)
	local kit = self.kit
	local options, text = kit.options, kit.text
	local hidden = Client.IsSecret(options.text)
	local room = options.width or (Registry.Room(self))
	kit.room = room
	local wrap = options.wrap
	if wrap == nil then wrap = kit.variant.wrap or false end
	text:SetWordWrap(wrap and not hidden)
	text:SetMaxLines(options.maxLines or 0)
	local width, height
	if hidden then
		Theme.SetText(text, "X")   -- the height of a line
		text:SetWidth(0)
		width, height = room or HIDDEN, high(text)
		text:SetWidth(width)
		Theme.SetText(text, options.text)
	else
		text:SetWidth(room or 0)
		width, height = room or math.ceil(Client.Plain(text:GetStringWidth(), HIDDEN)), high(text)
	end
	Registry.Resize(self, width, height)
end

-- Whether a part of it is not seen. Nobody knows it of a hidden text: false.
function Text:IsCut()
	if Client.IsSecret(self.kit.options.text) then return false end
	return Client.Plain(self.kit.text:IsTruncated(), false)
end

Registry.Add({
	name = "Text", family = "Base",
	-- the role of the text: its font, its colour, and whether it goes to a new line
	variants = {
		{ id = "body", font = "body-medium", token = "text-1", wrap = true },
		{ id = "title", font = "display", token = "text-1" },
		{ id = "heading", font = "title-medium", token = "text-1" },
		{ id = "caption", font = "body-small", token = "text-3", wrap = true },
		{ id = "label", font = "label-large", token = "text-2" },
		{ id = "number", font = "number", token = "text-1" },
	},
	sizes = { "sm", "md" },
	options = {
		text = { kind = "text", needed = true },
		width = { kind = "number", least = 0 },
		align = { kind = "choice", values = { "start", "center", "end" }, usual = "start" },
		wrap = { kind = "flag" },
		maxLines = { kind = "number", least = 0 },
		font = { kind = "font" },
		token = { kind = "token" },
		fontSize = { kind = "number", least = 0 },
	},
}, Text, {
	build = function(self)
		local text = self:CreateFontString(nil, "ARTWORK")
		text:SetPoint("TOPLEFT")
		text:SetJustifyV("TOP")
		self.kit.text = text
	end,
	fill = function(self, options, changed)
		local text = self.kit.text
		if changed.variant or changed.size or changed.font or changed.fontSize then
			Theme.Font(text, options.font or self.kit.variant.font, options.fontSize or options.size)
		end
		if changed.align then text:SetJustifyH(SIDES[options.align]) end
		if changed.text then Theme.SetText(text, options.text) end
		measure(self)
	end,
	paint = function(self, options) Theme.Text(self.kit.text, options.token or self.kit.variant.token) end,
	look = measure,
	scripts = {
		OnSizeChanged = function(self)
			if not self.kit.options.width and Registry.Room(self) ~= self.kit.room then measure(self) end
		end,
	},
	clear = function(self) Theme.SetText(self.kit.text, nil) end,
})
