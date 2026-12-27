-- One bar of somebody who is on the screen (docs/look.md, "The bars of who is on the screen"), drawn from ThemeData.healthBar,
-- healthMarks and healthSigns. tools/look/bars.py draws the same for the page the owner approved, and is the model of the places. It is
-- a drawing of the gallery: the component is StatusBar (K3.9). The ring of a control is whole: the one that empties comes with it.
--
-- What there is to say of somebody:
--   tone "self", "ally", "hostile", "neutral", "tapped" or "unknown"; level (a text); who, above, shape: a key of healthSigns;
--   health (a part); greatest (0: the game does not say it); resource { token, part }; marks { { kind, "more" or "less" } };
--   loss (a key); name, threat ("safe", "warning" or "danger") and percent: as beside a bar of an enemy.
--   who "pvp" is a player flagged for PvP. When the game hides whether they are, `flagHidden` is true and `flag` holds what it says.
--   spell: the icon of the spell of a control, as the game gives it, hidden or not.
--
-- A bar of a unit of the game is `live` (Live.lua): its health and resource are not parts but StatusBars laid over the troughs, so
-- nothing is filled here, and the marks go above them, on `frame.ticks`. `frame.box` says where they are. When the game hides the
-- greatest health, Marks.lua draws the marks.
--
-- The order holds by the level of the frames and, should the client merge the layers of a nameplate, by the draw layers too: the
-- grounds in BORDER, the fill of a live bar and then the marks at the bottom of ARTWORK, the signs over them.
local _, ns = ...
local Theme, Kit = ns.Kit.Theme, ns.Kit
local Parts, L = ns.Parts, ns.L

local Bar = {}
ns.Bar = Bar

local TONES = { self = { "health-self", "health-self-back" }, ally = { "health-ally", "health-ally-back" },
	hostile = { "plate-hostile", "plate-hostile-back" }, neutral = { "plate-neutral", "plate-neutral-back" },
	tapped = { "plate-tapped", "plate-other-back" }, unknown = { "plate-unknown", "plate-other-back" } }
local EDGE, STRONG = 1, 2

-- (a short mark, a long one) in health.
function Bar.Scale(greatest)
	local rule = Kit.ThemeData.healthMarks
	if greatest <= rule.little.upTo then return rule.little.short, rule.little.short * rule.longEvery end
	local short, limit = rule.short, rule.upTo
	while greatest > limit do short, limit = short * rule.times, limit * rule.times end
	return short, short * rule.longEvery
end

-- What lies between one mark and the next in the size `size`, which is also what is written under the square, and the worth of a long
-- one. In a size with few short marks only the long ones are drawn over a greatest health of theirs.
function Bar.Step(greatest, size)
	local short, long = Bar.Scale(greatest)
	local limit = Kit.ThemeData.healthMarks.shortUpTo[size]
	if limit and greatest > limit then return long, long end
	return short, long
end

-- Short, so that it takes little room: 20, 200, 2k, 200k, 2m.
function Bar.Worth(number)
	if number >= 1000000 then return L["WORTH_MILLIONS"]:format(number / 1000000) end
	if number >= 1000 then return L["WORTH_THOUSANDS"]:format(number / 1000) end
	return L["WORTH"]:format(number)
end

-- --- the pools --------------------------------------------------------------------------------------------------------------------
-- A redraw takes the textures and texts of the last one again.

local function take(frame, kind, parent)
	local pool = frame.pools[kind]
	pool.used = pool.used + 1
	local one = pool[pool.used]
	if not one then
		if kind == "text" then
			one = parent:CreateFontString(nil, "OVERLAY")
		else
			one = parent:CreateTexture(nil, "ARTWORK")
		end
		pool[pool.used] = one
	end
	one:ClearAllPoints()
	one:SetAlpha(1)
	if kind == "text" then   -- what a row over the bar had set
		one:SetWidth(0)
		one:SetWordWrap(true)
		one:SetJustifyH("CENTER")
	end
	one:Show()
	return one
end

-- `kind` "mark": over the StatusBars of a live bar.
local function rect(frame, x, y, width, height, token, sublevel, kind)
	if width <= 0 or height <= 0 then return end
	local one = take(frame, kind or "rect", kind and frame.ticks or frame)
	one:SetDrawLayer(kind and "ARTWORK" or "BORDER", sublevel)
	one:SetPoint("TOPLEFT", x, -y)
	one:SetSize(width, height)
	Theme.Fill(one, token)
	return one
end

-- A disc `side` wide with its middle at x, y.
local function disc(frame, x, y, side, token, sublevel)
	local one = take(frame, "disc", frame.over)
	one:SetDrawLayer("ARTWORK", sublevel)
	one:SetPoint("CENTER", frame.over, "TOPLEFT", x, -y)
	one:SetSize(side, side)
	Theme.Shape(one, "circle")
	Theme.Tint(one, token)
end

local function sign(frame, name, token, size, x, y, form, sublevel)
	local one = take(frame, "sign", frame.over)
	one:SetDrawLayer("ARTWORK", sublevel)
	one:SetPoint("CENTER", frame.over, "TOPLEFT", x, -y)
	Parts.dress(one, name, size, form)
	Theme.Tint(one, token)
	return one
end

local function text(frame, kind, size, token, words, point, x, y)
	local one = take(frame, "text", frame.over)
	Theme.Font(one, kind, size)
	Theme.Text(one, token)
	one:SetShadowColor(Theme.Colour("vital-back"))
	one:SetShadowOffset(1, -1)
	one:SetText(words)
	one:SetPoint(point, frame.over, "TOPLEFT", x, -y)
	return one
end

-- Over the bar: its StatusBars at one level above it (Live.lua), the marks at two, the signs at three. The game changes the level of
-- a nameplate, so they are set again at each draw.
local function levels(frame)
	local level = frame:GetFrameLevel()
	frame.ticks:SetFrameLevel(level + 2)
	frame.over:SetFrameLevel(level + 3)
end

function Bar.New(parent)
	local frame = CreateFrame("Frame", nil, parent)
	frame.ticks, frame.over = CreateFrame("Frame", nil, frame), CreateFrame("Frame", nil, frame)
	frame.ticks:SetAllPoints()
	frame.over:SetAllPoints()
	levels(frame)
	frame.pools = { rect = {}, mark = {}, disc = {}, sign = {}, text = {}, spell = {} }
	return frame
end

-- --- the drawing --------------------------------------------------------------------------------------------------------------------

-- Gives what was drawn between one mark and the next; nothing when no mark was.
local function marks(frame, case, m, size, x, y, length, height)
	local rule = Kit.ThemeData.healthMarks
	if not case.greatest or case.greatest == 0 then return end
	local step, long = Bar.Step(case.greatest, size)
	for amount = step, case.greatest - 1, step do
		local isLong = amount % long == 0
		local width = rule.width[isLong and size ~= "sm" and "long" or "short"]
		rect(frame, x + length * amount / case.greatest - width / 2, y, width, height * (isLong and 1 or rule.shortHeight), rule.colour,
			case.live and -1 or 3, case.live and "mark" or nil)
	end
	if step < case.greatest then return step end
end

-- Who it is, on the bottom edge. Whether a player is flagged for PvP can be hidden and is then not read: both signs lie there, and the
-- game shows one. Gives where the sign ends.
local function whoSign(frame, case, m, signs, cx, low, tone, inside)
	disc(frame, cx, low, m.who * 1.14, inside, 2)
	if case.who == "player" and case.flagHidden then
		sign(frame, signs.who.player, tone, m.who, cx, low, true, 3):SetAlphaFromBoolean(case.flag, 0, 1)
		sign(frame, signs.who.pvp, tone, m.who, cx, low, true, 4):SetAlphaFromBoolean(case.flag, 1, 0)
	else
		sign(frame, signs.who[case.who], tone, m.who, cx, low, true, 3)
	end
	return low + m.who / 2
end

local function square(frame, case, m, signs, cx, middle, top, tone, inside, edge)
	local side = m.square
	if case.shape then
		local name = signs.shape[case.shape][1]
		sign(frame, name, inside, m.guard, cx, middle, true, 0)
		sign(frame, name, edge, m.guard, cx, middle, false, 1)
	else
		rect(frame, 0, top, side, side, "health-edge", 4)
		rect(frame, EDGE, top + EDGE, side - 2 * EDGE, side - 2 * EDGE, inside, 5)
	end
	local level = text(frame, "level-number", frame.size, tone, case.level, "CENTER", cx, middle)
	level:SetShadowOffset(0, 0)

	local low = top + side
	if case.who then low = whoSign(frame, case, m, signs, cx, low, tone, inside) end
	if case.above then
		local name, token = unpack(signs.above[case.above])
		disc(frame, cx, top, m.above * 1.06, inside, 2)
		sign(frame, name, token, m.above, cx, top, false, 3)
	end
	for _, mark in ipairs(case.marks or {}) do
		local name, token = unpack(signs.mark[mark[1]][mark[2]])
		local x = cx + (mark[2] == "more" and 0.76 or -0.76) * m.mark
		sign(frame, name, "vital-back", m.mark, x, top - m.mark * 0.68, "under", 4)
		sign(frame, name, token, m.mark, x, top - m.mark * 0.68, false, 5)
	end
	return low
end

-- What a mark is worth, `step`, under the square: the ruler and the number, with their middle under the one of the square, or ending
-- before the inner edge of the bar when the line of numbers lies beside them (proposed: the owner has not seen it). `regions` keeps the
-- three it is made of, on `parent`, whose places are those of `frame`.
function Bar.WriteWorth(frame, parent, regions, m, size, step)
	local box = frame.box
	if not regions.text then
		regions.under = parent:CreateTexture(nil, "ARTWORK", nil, 6)
		regions.sign = parent:CreateTexture(nil, "ARTWORK", nil, 7)
		regions.text = parent:CreateFontString(nil, "OVERLAY")
	end
	local name, token = unpack(Kit.ThemeData.healthSigns.worth)
	local number = regions.text
	Theme.Font(number, "worth-number", size)
	Theme.Text(number, token)
	number:SetShadowColor(Theme.Colour("vital-back"))
	number:SetShadowOffset(1, -1)
	number:SetText(Bar.Worth(step))
	-- Inside a frame that hangs on a hidden fill the game may hide the width too, which was not tried: then it is judged by the digits.
	local ok, whole = pcall(function() return m.ruler + 1 + number:GetStringWidth() end)
	if not ok then whole = m.ruler + 1 + #Bar.Worth(step) * 7 end
	local left = box.side / 2 - whole / 2
	if box.line then left = math.min(left, box.side - 2 - whole) end
	local middle = box.under + 1 + m.ruler / 2
	for region, how in pairs({ [regions.under] = { "vital-back", "under" }, [regions.sign] = { token, false } }) do
		Parts.dress(region, name, m.ruler, how[2])
		Theme.Tint(region, how[1])
		region:ClearAllPoints()
		region:SetPoint("CENTER", frame, "TOPLEFT", left + m.ruler / 2, -middle)
		region:Show()
	end
	number:ClearAllPoints()
	number:SetPoint("LEFT", frame, "TOPLEFT", left + m.ruler + 1, -middle)
	number:Show()
end

local function hideWorth(regions)
	for _, region in pairs(regions) do region:Hide() end
end

-- The line of numbers of an example, under the bars: the health at the left, the resource at the right. The one of a live bar is
-- written by Live.lua at the same places.
function Bar.WriteLine(frame, size, now, left)
	local box = frame.box
	for _, one in ipairs({ { now, "health-worth", "TOPLEFT", box.x }, { left, box.resourceText, "TOPRIGHT", box.x + box.length } }) do
		if one[1] then
			local number = text(frame, "bar-number", size, one[2], one[1], one[3], one[4], box.line)
			number:SetShadowOffset(0, 0)   -- these have an outline
			number:SetPoint(one[3], frame.over, "TOPLEFT", one[4], -box.line)
		end
	end
end

-- A control, across the right end. When the game gives the icon of its spell and the client takes it, the icon is in the disc and
-- the chain beside it, small (proposed: the owner has not seen it). `spellTaken` says how it went.
local function control(frame, case, m, signs, right, middle)
	local name, token = unpack(signs.loss[case.loss])
	disc(frame, right, middle, m.loss, token, 3)
	disc(frame, right, middle, m.loss - 2 * m.ring, "loss-disc", 4)
	frame.spellTaken = nil
	if case.spell ~= nil then
		local icon = take(frame, "spell", frame.over)
		icon:SetDrawLayer("ARTWORK", 5)
		icon:SetPoint("CENTER", frame.over, "TOPLEFT", right, -middle)
		icon:SetSize(m.lossIcon * .9, m.lossIcon * .9)
		local taken, why = pcall(icon.SetTexture, icon, case.spell)
		frame.spellTaken = taken or tostring(why)
		if taken then
			icon:SetTexCoord(.08, .92, .08, .92)
			local x, y = right + m.loss * .36, middle + m.loss * .36
			disc(frame, x, y, m.lossIcon * .8, "loss-disc", 6)
			sign(frame, name, token, m.lossIcon * .65, x, y, false, 7)
			return
		end
		icon:Hide()
	end
	sign(frame, name, token, m.lossIcon, right, middle, false, 5)
end

local function pill(frame, case, m, middle)
	local word = text(frame, "label-small", frame.size, "on-state", L["THREAT_" .. case.threat], "RIGHT", -11, middle)
	word:SetShadowOffset(0, 0)
	local width = word:GetStringWidth() + 24
	local back = take(frame, "rect", frame)
	back:SetDrawLayer("ARTWORK", 0)
	back:SetPoint("TOPRIGHT", frame, "TOPLEFT", -6, -middle + 9)
	back:SetSize(width, 18)
	Theme.Fill(back, "state-" .. case.threat)
	sign(frame, "state_" .. case.threat, "on-state", 11, -width + 3, middle, false, 1)
end

-- --- the rows over the bar ----------------------------------------------------------------------------------------------------------

-- The places of the rows of healthRows over the bar of `box`: `there[id]` says which have something. `x`: the middle of the health
-- bar; `y`: the bottom of the row, from the top of the frame.
function Bar.Rows(box, there)
	local places, bottom = {}, box.y
	for _, row in ipairs(Kit.ThemeData.healthRows) do
		if there[row.id] then
			bottom = bottom - row.gap
			places[row.id] = { x = box.x + box.length / 2, y = bottom, width = box.length - 2 * row.clear, row = row }
			bottom = bottom - row.height
		end
	end
	return places
end

-- The points the rows of `there` take over the bar.
local function rowsHeight(there)
	local height = 0
	for _, row in ipairs(Kit.ThemeData.healthRows) do
		if there[row.id] then height = height + row.gap + row.height end
	end
	return height
end

-- `one`, a text, in the place of a row: the game cuts it with "…", a hidden one too, which nobody can measure.
function Bar.PutText(one, over, place)
	one:ClearAllPoints()
	one:SetPoint("BOTTOM", over, "TOPLEFT", place.x, -place.y)
	one:SetWidth(place.width)
	one:SetWordWrap(false)
	one:SetJustifyH("CENTER")
end

-- An example of the advice of an addon: its mark, its words, then the icon and the name of the spell, centred as one line. The words
-- keep their width and the game cuts the name.
local function advice(frame, size, said, place)
	local row, y = place.row, place.y - place.row.height / 2
	local words = text(frame, "label-small", size, said.state, L[said.words], "LEFT", 0, y)
	local tool = text(frame, "label-small", size, "health-worth", L[said.tool], "LEFT", 0, y)
	local first, spell = row.mark + row.space, words:GetStringWidth() + 2 * row.space
	local before = first + spell + row.tool + row.space
	local name = math.min(tool:GetStringWidth(), place.width - before)
	local x = place.x - (before + name) / 2
	sign(frame, "coach", said.state, row.mark, x + row.mark / 2, y, false, 5)
	words:SetPoint("LEFT", frame.over, "TOPLEFT", x + first, -y)
	disc(frame, x + first + spell + row.tool / 2, y, row.tool, "vital-back", 4)
	sign(frame, said.icon, "health-worth", row.tool - 2, x + first + spell + row.tool / 2, y, false, 5)
	tool:SetWidth(name)
	tool:SetWordWrap(false)
	tool:SetJustifyH("LEFT")
	tool:SetPoint("LEFT", frame.over, "TOPLEFT", x + before, -y)
end

-- The name of an example, and what an addon would put over it.
local function overBar(frame, case, size, there)
	local places = Bar.Rows(frame.box, there)
	if places.name then
		local name = text(frame, "label-medium", size, "health-worth", L[case.name], "BOTTOM", 0, 0)
		Bar.PutText(name, frame.over, places.name)
	end
	if places.advice then advice(frame, size, case.advice, places.advice) end
	if places.call then
		local icon, token = unpack(case.call)
		local y = places.call.y - places.call.row.height / 2
		disc(frame, places.call.x, y, places.call.row.height + 2, "vital-back", 4)
		sign(frame, icon, token, places.call.row.height - 2, places.call.x, y, false, 5)
	end
end

-- Draws `case` in `frame` in the size "md" or "sm"; `over`: points kept free above the square. Gives the width and the height it takes.
function Bar.Draw(frame, case, size, over)
	for _, pool in pairs(frame.pools) do pool.used = 0 end
	frame.size = size
	levels(frame)
	local m, signs = Theme.Size("healthBar", size), Kit.ThemeData.healthSigns
	local thick = Theme.ThickerBar()
	local height, resource = m.height + thick, case.resource and m.resource + thick or 0
	local tone, inside = unpack(TONES[case.tone])
	local side, width = m.square, m.width
	local bars = height + (case.resource and EDGE + resource or 0)
	local there = { name = case.name ~= nil, advice = case.advice ~= nil, call = case.call ~= nil }
	local top = math.max(over or m.mark * 1.2, rowsHeight(there) - (side - bars) / 2)
	local cx, middle = side / 2, top + side / 2
	local x, y, length = side - EDGE, middle - bars / 2, width - 2 * EDGE
	local edge, strong = "health-edge", EDGE
	if case.shape then edge, strong = signs.shape[case.shape][2], STRONG end

	rect(frame, x + EDGE - strong, y - strong, length + 2 * strong, bars + 2 * strong, edge, 0)
	rect(frame, x + EDGE, y, length, bars, "vital-back", 1)
	if not case.live then
		rect(frame, x + EDGE, y, length * case.health, height, tone, 2)
		if case.resource then
			rect(frame, x + EDGE, y + height + EDGE, length * case.resource[2], resource, case.resource[1], 2)
		end
	end
	local step = marks(frame, case, m, size, x + EDGE, y, length, height)
	frame.box = { x = x + EDGE, y = y, length = length, height = height, resource = resource, resourceY = y + height + EDGE,
		tone = tone, middle = middle, right = x + width, side = side, percent = m.percent,
		resourceText = case.resource and case.resource[1] .. "-text" or nil }
	-- the line of numbers: under the bars, and under where the disc of a control ends
	if case.numbers then frame.box.line = math.max(y + bars + 2, middle + m.loss / 2) end

	local low = square(frame, case, m, signs, cx, middle, top, tone, inside, edge)
	frame.box.under = low
	local bottom = low + 2
	frame.worth = frame.worth or {}
	if step then
		Bar.WriteWorth(frame, frame.over, frame.worth, m, size, step)
	else
		hideWorth(frame.worth)
	end
	-- room for the worth, which the game may show on a bar whose greatest health is hidden
	if step or case.greatestHidden then bottom = low + m.ruler + 3 end
	if case.numbers then
		bottom = math.max(bottom, frame.box.line + Parts.points("bar-number", size) + 2)
		if type(case.numbers) == "table" then Bar.WriteLine(frame, size, unpack(case.numbers)) end
	end

	local right = x + width
	if case.loss then control(frame, case, m, signs, right, middle) end
	if case.percent then
		text(frame, "number-small", size, "health-worth", L["PERCENT"]:format(math.floor(case.health * 100 + 0.5)), "LEFT",
			right + m.percent, middle)
	end
	overBar(frame, case, size, there)
	if case.threat then pill(frame, case, m, middle) end

	for _, pool in pairs(frame.pools) do
		for i = pool.used + 1, #pool do pool[i]:Hide() end
	end
	local wide = right + (case.percent and m.percent + 34 or case.loss and m.loss / 2 + 2 or 4)
	frame:SetSize(wide, bottom)
	return wide, bottom
end
