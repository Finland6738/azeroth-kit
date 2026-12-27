-- The plain frames of the look pages, painted with the theme of the kit: grounds, texts, buttons, edit boxes and icons. They are not
-- components of the kit: those come with K3.
local _, ns = ...
local Theme, Media, Client = ns.Kit.Theme, ns.Kit.Media, ns.Kit.Client

local Parts = {}
ns.Parts = Parts

-- The ground of `frame` in the shape of a kind of thing, with an edge in `edge` when it is said. `height`: of a round kind.
function Parts.ground(frame, kind, token, edge, height)
	local back = frame:CreateTexture(nil, "BACKGROUND")
	back:SetAllPoints()
	Theme.Shape(back, "fill", kind, height)
	Theme.Tint(back, token)
	frame.back = back
	if edge then frame.edge = Theme.Edge(frame, kind, edge, 1, height) end
	return back
end

-- A plain square of one colour, `layer` "ARTWORK" when it is not said.
function Parts.rect(parent, token, layer, sublevel, opacity)
	local texture = parent:CreateTexture(nil, layer or "ARTWORK", nil, sublevel or 0)
	Theme.Fill(texture, token, opacity)
	return texture
end

function Parts.label(parent, kind, token, width, size)
	local text = parent:CreateFontString(nil, "OVERLAY")
	Theme.Font(text, kind, size)
	Theme.Text(text, token)
	text:SetJustifyH("LEFT")
	text:SetJustifyV("TOP")
	if width then text:SetWidth(width) end
	return text
end

-- A window that is dragged, closed by nothing but its buttons and Keys, hidden until somebody shows it.
function Parts.window(name, width, height, strata)
	local frame = CreateFrame("Frame", name, UIParent)
	frame:SetSize(width, height)
	frame:SetFrameStrata(strata or "HIGH")
	frame:EnableMouse(true)
	frame:SetMovable(true)
	frame:SetClampedToScreen(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", frame.StartMoving)
	frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
	Parts.ground(frame, "window", "surface-1", "border")
	if Theme.Frame("highlight") then
		local light = Parts.rect(frame, "highlight", "BORDER")
		light:SetPoint("TOPLEFT", Theme.Radius("window"), -1)
		light:SetPoint("TOPRIGHT", -Theme.Radius("window"), -1)
		Theme.Line(light)
	end
	frame:Hide()
	return frame
end

-- A button with rounded ends and `text`; `click(button)`.
function Parts.button(parent, text, width, height, click)
	height = height or 32
	local one = CreateFrame("Button", nil, parent)
	one:SetSize(width, height)
	Parts.ground(one, "button", "surface-3", "outline", height)
	local over = one:CreateTexture(nil, "HIGHLIGHT")
	over:SetAllPoints()
	Theme.Shape(over, "fill", "button", height)
	Theme.Layer(over, "hover")
	one.text = Parts.label(one, height < 28 and "label-medium" or "label-large", "text-1")
	one.text:SetPoint("CENTER")
	one.text:SetText(text)
	one:SetScript("OnClick", click)
	return one
end

-- Paints a button of a choice as chosen or not.
function Parts.choose(button, chosen)
	Theme.Tint(button.back, chosen and "secondary-container" or "surface-3")
	Theme.Text(button.text, chosen and "on-secondary-container" or "text-1")
end

function Parts.edit(parent, width)
	local box = CreateFrame("EditBox", nil, parent)
	box:SetSize(width, 28)
	box:SetAutoFocus(false)
	box:SetMaxLetters(200)
	Parts.ground(box, "field", "surface-2", "outline")
	Theme.Font(box, "body-medium")
	Theme.Text(box, "text-1")
	box:SetTextInsets(6, 6, 2, 2)
	return box
end

-- Puts the drawing of an icon on a texture, `points` wide; `form` as in Media.Icon. Which sheet it takes follows its size in pixels of
-- the screen.
function Parts.dress(texture, name, points, form)
	local pixels = points / Client.Pixel(texture:GetParent())
	local path, left, right, top, bottom = Media.Icon(name, form, pixels)
	texture:SetTexture(path)
	texture:SetTexCoord(left, right, top, bottom)
	texture:SetSize(points, points)
end

function Parts.icon(parent, name, points, token, form, layer, sublevel)
	local texture = parent:CreateTexture(nil, layer or "ARTWORK", nil, sublevel or 0)
	Parts.dress(texture, name, points, form)
	Theme.Tint(texture, token)
	return texture
end

-- The size in points a text of the kit of `kind` has now, about: for the rows of a page.
function Parts.points(kind, size)
	local spec = ns.Kit.ThemeData.type[kind]
	local points = size == "sm" and spec.sm or spec.size
	return math.floor(points * Theme.Now("textSize") / 100 + 0.5)
end
