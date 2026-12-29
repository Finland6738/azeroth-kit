-- Component: the place of an item, an ability, a buff or a debuff: its picture and how many (family Game). Lua 5.1. GPL-3.0. Written for the
-- kit; the look is that of the approved page of the looks.
--
--   Kit.Widgets.IconSlot(parent, { variant = "item", texture = icon, count = n, tooltip = name, onClick = fn })
--
-- `texture` is a picture of the game, a file or its number. Without one, or with "", the slot is empty and the sign of the variant is
-- drawn. With one the client refuses or does not have, the question mark of the game is shown, and the sign only if that is not there
-- either; a path the game hides and the client refuses gets the sign. The line around a buff is of `success` and that of a debuff of
-- `danger`. `count` is written at the corner, when there is one: the addon says none where one is not worth saying. A picture and a count
-- the game hides are drawn without being read. `onClick(slot, button)` at a click, and with the keyboard on it; `tooltip` as of a button.
local _, ns = ...
local Kit = ns.Kit
local D, Client, Registry, States, Theme = Kit.ThemeData, Kit.Client, Kit.Registry, Kit.States, Kit.Theme

local TRIM = 0.08   -- the border a picture of the game has in itself

local MISSING = "Interface\\Icons\\INV_Misc_QuestionMark"   -- for a picture that was given and is not there
local SIGNS = { item = "diamond", ability = "swords", buff = "arrow_upward", debuff = "arrow_downward" }

local function lineOf(self) return self.kit.variant.lineWidth or D.line.edge end

-- Puts the picture in, when the client takes it. Gives whether it did. For a file it does not have the client answers true and
-- holds nothing (G11); a file the game hides is not asked about.
local function picture(texture, file)
	if file == nil or not Client.IsSecret(file) and file == "" then return false end
	local ok, done = pcall(texture.SetTexture, texture, file)
	if not ok then return false end
	if Client.IsSecret(file) then return true end
	if not Client.IsSecret(done) and done == false then return false end
	local held = texture:GetTexture()
	return Client.IsSecret(held) or held ~= nil
end

-- The count at the corner, on its own ground; narrowed to the slot when it can be read and is longer.
local function count(self, side)
	local kit = self.kit
	local many, label = kit.options.count, kit.count
	label:SetShown(many ~= nil)
	kit.under:SetShown(many ~= nil)
	label:SetWidth(0)
	if many == nil then return end
	Theme.Font(label, "number-small", kit.options.size)
	if Client.IsSecret(many) then
		label:SetText(many)
	else
		label:SetText(tostring(math.floor(many)))
		if Client.Plain(label:GetStringWidth(), 0) > side - 4 then label:SetWidth(side - 4) end
	end
end

local function layout(self)
	local kit = self.kit
	local measures = Theme.Size("iconSlot", kit.options.size)
	local side, line = measures.height, lineOf(self)
	local inner = side - 2 * line
	States.Height(self, side)
	local file = kit.options.texture
	kit.shown = picture(kit.icon, file)
	-- asked first whether it is hidden: a hidden file is not compared
	if not kit.shown and not Client.IsSecret(file) and file ~= nil and file ~= "" then kit.shown = picture(kit.icon, MISSING) end
	kit.icon:SetShown(kit.shown)
	kit.icon:SetSize(inner, inner)
	kit.sign:SetShown(not kit.shown)
	if not kit.shown then Theme.Icon(kit.sign, SIGNS[kit.variant.id], math.floor(measures.icon * 0.7), true) end
	count(self, side)
	Registry.Resize(self, side, side)
end

local function paint(self)
	local kit = self.kit
	local off = not States.CanClick(self)
	local faded = off and D.states.disabled.textOpacity or 1
	kit.icon:SetDesaturated(off)
	kit.icon:SetAlpha(faded)
	Theme.Fill(kit.under, "surface-1")
	Theme.Text(kit.count, "text-1", faded)
end

Registry.Add({
	name = "IconSlot", family = "Game", kind = "Button",
	variants = {
		{ id = "item", fill = "surface-3", line = "outline", text = "text-2" },
		{ id = "ability", fill = "surface-3", line = "outline", text = "text-2" },
		{ id = "buff", fill = "surface-3", line = "success", lineWidth = D.line.chosen, text = "text-2" },
		{ id = "debuff", fill = "surface-3", line = "danger", lineWidth = D.line.chosen, text = "text-2" },
	},
	sizes = { "sm", "md" },
	behaviours = { "pressable", "focusable", "tooltip" },
	options = {
		texture = { kind = "text" },
		count = { kind = "number", hidden = true, least = 0 },
	},
}, {}, {
	build = function(self)
		local kit = self.kit
		States.Box(self, "field", Theme.Size("iconSlot", "md").height)
		-- between the ground and the layer of the pointer, which tints it too
		kit.icon = self:CreateTexture(nil, "BACKGROUND", nil, 1)
		kit.icon:SetPoint("CENTER")
		kit.icon:SetTexCoord(TRIM, 1 - TRIM, TRIM, 1 - TRIM)
		kit.sign = self:CreateTexture(nil, "ARTWORK")
		kit.sign:SetPoint("CENTER")
		kit.under = self:CreateTexture(nil, "ARTWORK", nil, 1)
		kit.count = self:CreateFontString(nil, "OVERLAY")
		kit.count:SetPoint("BOTTOMRIGHT", -2, 2)
		kit.count:SetJustifyH("RIGHT")
		kit.count:SetWordWrap(false)
		kit.count:SetMaxLines(1)
		Theme.Font(kit.count, "number-small")
		kit.under:SetPoint("TOPLEFT", kit.count, "TOPLEFT", -2, 0)
		kit.under:SetPoint("BOTTOMRIGHT", kit.count, "BOTTOMRIGHT", 2, -1)
		kit.parts.icons = { kit.sign }
	end,
	fill = layout,
	paint = paint,
	look = layout,
	clear = function(self)
		local kit = self.kit
		kit.icon:SetTexture(nil)
		kit.count:SetText("")
		kit.shown = nil
	end,
})
