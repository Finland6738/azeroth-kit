-- Motion: UI/Motion.lua, on the mock client. An animation of the mock changes no value a script can read (fact N4), so a test looks at what
-- is shown, where, how opaque, and which groups play.
local KIT = "Interface\\AddOns\\ExampleAddon\\Libs\\AzerothKit\\"
local FILES = { "UI/ThemeData.lua", "UI/ThemeCheck.lua", "UI/IconData.lua", "UI/MediaData.lua", "UI/LetterData.lua", "UI/Class.lua", "UI/Signal.lua",
	"UI/Client.lua", "UI/Settings.lua", "UI/Media.lua", "UI/Letters.lua", "UI/Painter.lua", "UI/Theme.lua", "UI/ThemeShape.lua", "UI/ThemeText.lua",
	"UI/Motion.lua" }

-- Gives ns.Kit, `choose(key, value)`, which is the player, and the settings' own callback.
local prefixes = 0
local function load(saved, change, style)
	saved = saved or {}
	prefixes = prefixes + 1
	local watched = {}
	local ns = { KitSettings = { name = "Example Addon", prefix = "ExampleMotion" .. prefixes, path = KIT, style = style,
		get = function(key) return saved[key] end, set = function(key, value) saved[key] = value end,
		watch = function(callback) watched.tell = callback end, text = function() end } }
	Mock.Load(FILES[1], "ExampleAddon", ns)
	if change then change(ns.Kit.ThemeData) end
	for i = 2, #FILES do Mock.Load(FILES[i], "ExampleAddon", ns) end
	return ns.Kit, function(key, value) ns.Kit.Settings.Set(key, value) end, saved, watched
end

local function panel(parent)
	local frame = CreateFrame("Frame", nil, parent or UIParent)
	frame:SetSize(200, 100)
	frame:SetPoint("CENTER", 10, 20)
	return frame
end

-- The animation groups made for a region, in the order they were made.
local function watch(region)
	local made, create = {}, region.CreateAnimationGroup
	region.CreateAnimationGroup = function(self, ...)
		local group = create(self, ...)
		made[#made + 1] = group
		return group
	end
	return made
end

local function playing(groups)
	local n = 0
	for _, group in ipairs(groups) do
		if group:IsPlaying() then n = n + 1 end
	end
	return n
end

local function inPlace(frame, alpha)
	local point, _, _, x, y = frame:GetPoint(1)
	deepEq({ frame:GetNumPoints(), point, x, y }, { 1, "CENTER", 10, 20 })
	near(frame:GetAlpha(), alpha or 1)
end

describe("a panel that rises", function()
	it("is where it ends at once, and the animation ends by itself", function()
		local Motion = load().Motion
		local frame = panel()
		local groups = watch(frame)
		frame:Hide()
		truthy(Motion.Rise(frame))
		truthy(frame:IsShown())
		inPlace(frame)
		eq(playing(groups), 1)
		Mock.Advance(0.4)
		eq(playing(groups), 0)
		inPlace(frame)
	end)

	it("opened twice in a row stays in its place, with one group", function()
		local Motion = load().Motion
		local frame = panel()
		local groups = watch(frame)
		for _ = 1, 3 do
			Motion.Rise(frame)
			Mock.Advance(0.1)
			inPlace(frame)
		end
		eq(#groups, 1)
		Mock.Advance(1)
		eq(playing(groups), 0)
		inPlace(frame)
	end)

	it("closed while it opens keeps its place and its opacity", function()
		local Motion = load().Motion
		local frame = panel()
		Motion.Rise(frame)
		Mock.Advance(0.1)
		frame:Hide()
		Mock.Advance(1)
		inPlace(frame)
		Motion.Rise(frame)
		Mock.Advance(0.1)
		truthy(Motion.FadeOut(frame))
		Mock.Advance(1)
		falsy(frame:IsShown())
		inPlace(frame)
		Motion.Rise(frame)
		truthy(frame:IsShown())
		inPlace(frame)
	end)

	it("keeps the opacity the panel has", function()
		local Motion = load().Motion
		local frame = panel()
		frame:SetAlpha(0.7)
		Motion.Rise(frame)
		Motion.Rise(frame)
		inPlace(frame, 0.7)
		Motion.FadeOut(frame)
		Motion.Rise(frame)
		Mock.Advance(1)
		truthy(frame:IsShown(), "the fade-out that was stopped hides nothing")
		inPlace(frame, 0.7)
	end)

	it("is not animated when it cannot be seen", function()
		local Motion = load().Motion
		local parent = panel()
		local frame = panel(parent)
		local groups = watch(frame)
		parent:Hide()
		falsy(Motion.Rise(frame))
		truthy(frame:IsShown())
		eq(#groups, 0)
	end)
end)

describe("a fade", function()
	it("sets the opacity at once and says when it got there", function()
		local Motion = load().Motion
		local frame, told = panel(), {}
		truthy(Motion.Fade(frame, 0.4, "fast", function(region) told[#told + 1] = region end))
		near(frame:GetAlpha(), 0.4)
		eq(#told, 0)
		Mock.Advance(0.5)
		deepEq({ #told, told[1] == frame }, { 1, true })
	end)

	it("begun twice runs the done of the last one only, once, after its whole time", function()
		local Motion = load().Motion
		local frame, told = panel(), ""
		local function done() told = told .. "x" end
		Motion.Fade(frame, 0, "slow", done)
		Mock.Advance(0.3)
		Motion.Fade(frame, 1, "slow", done)
		Mock.Advance(0.15)   -- the timer of the first one is due
		eq(told, "")
		Mock.Advance(1)
		eq(told, "x")
	end)

	it("out hides at its end, and leaves the opacity alone", function()
		local Motion = load().Motion
		local frame = panel()
		frame:SetAlpha(0.8)
		truthy(Motion.FadeOut(frame))
		truthy(frame:IsShown())
		Mock.Advance(0.3)
		falsy(frame:IsShown())
		near(frame:GetAlpha(), 0.8)
	end)

	it("out asked twice is not begun again", function()
		local Motion = load().Motion
		local frame, told = panel(), ""
		Motion.FadeOut(frame, "base", function() told = told .. "a" end)
		Mock.Advance(0.15)
		Motion.FadeOut(frame, "base", function() told = told .. "b" end)
		Mock.Advance(0.1)
		falsy(frame:IsShown())
		Mock.Advance(1)
		eq(told, "b")
	end)

	it("out stopped in the middle by a fade in leaves it shown", function()
		local Motion = load().Motion
		local frame, told = panel(), ""
		Motion.FadeOut(frame, "base", function() told = "gone" end)
		Mock.Advance(0.1)
		Motion.FadeIn(frame)
		Mock.Advance(1)
		truthy(frame:IsShown())
		inPlace(frame)
		eq(told, "")
	end)

	it("out under a parent that is hidden in the middle still hides", function()
		local Motion = load().Motion
		local parent = panel()
		local frame = panel(parent)
		Motion.FadeOut(frame)
		parent:Hide()
		Mock.Advance(1)   -- the group waits (N3), the timer does not
		falsy(frame:IsShown())
		parent:Show()
		falsy(frame:IsShown())
	end)

	it("of what cannot be seen ends at once", function()
		local Motion = load().Motion
		local parent = panel()
		local frame, told = panel(parent), ""
		parent:Hide()
		falsy(Motion.FadeOut(frame, "base", function() told = "x" end))
		falsy(frame:IsShown())
		eq(told, "x")
	end)

	it("of a speed that does not exist is refused", function()
		local Motion = load().Motion
		raises(function() Motion.Fade(panel(), 1, "quick") end, "no speed of this name: quick")
	end)
end)

describe("a fade that takes the place of one still running", function()
	-- The animations of a region, in the order they were made.
	local function animations(region)
		local made, group = {}, region.CreateAnimationGroup
		region.CreateAnimationGroup = function(self)
			local one = group(self)
			local create = one.CreateAnimation
			one.CreateAnimation = function(owner, kind)
				local animation = create(owner, kind)
				if kind == "Alpha" then made[#made + 1] = animation end
				return animation
			end
			return one
		end
		return made
	end
	local function from(animation) return Mock.Look(animation).fromAlpha end
	-- The way the client has made after this share of the time, with the smoothing OUT (N5).
	local function eased(share) return math.sin(share * math.pi / 2) end

	it("closes a panel that is opening from what is seen of it", function()
		local Motion = load().Motion
		local frame = panel()
		local made = animations(frame)
		Motion.Rise(frame)   -- made[1] while it is put lower, made[2] the way up
		Mock.Advance(0.16)   -- half of "slow"
		Motion.FadeOut(frame)
		near(from(made[3]), eased(0.5), 1e-6)
		inPlace(frame)

		local other = panel()
		local others = animations(other)
		Motion.FadeIn(other, "slow")
		Mock.Advance(0.08)
		Motion.FadeOut(other)   -- the same animation, with another way to go
		near(from(others[1]), eased(0.25), 1e-6)
		eq(#others, 1)
	end)

	it("goes on with Fade from what is seen", function()
		local Motion = load().Motion
		local frame = panel()
		local made = animations(frame)
		Motion.Fade(frame, 0, "slow")
		Mock.Advance(0.08)
		Motion.Fade(frame, 0.5, "slow")
		local seen = 1 - eased(0.25)
		near(from(made[1]), seen, 1e-6)
		near(frame:GetAlpha(), 0.5, 1e-6)
		Mock.Advance(0.16)
		Motion.Fade(frame, 1)
		near(from(made[1]), seen + (0.5 - seen) * eased(0.5), 1e-6)
		Mock.Advance(1)
		Motion.Fade(frame, 0.2)
		near(from(made[1]), 1, 1e-6, "nothing was running")
	end)

	it("comes back with FadeIn or Rise from what is left of a fade out", function()
		local Motion = load().Motion
		local frame = panel()
		local made = animations(frame)
		Motion.FadeOut(frame, "slow")
		Mock.Advance(0.08)
		Motion.FadeIn(frame)
		near(from(made[1]), 1 - eased(0.25), 1e-6)
		Mock.Advance(1)

		Motion.FadeOut(frame, "slow")
		Mock.Advance(0.24)
		Motion.Rise(frame)   -- made[2] and made[3] are its own
		near(from(made[2]), 1 - eased(0.75), 1e-6)
		near(from(made[3]), 1 - eased(0.75), 1e-6)
		inPlace(frame)
	end)

	it("begins from nothing when nothing of it is seen", function()
		local Motion = load().Motion
		local frame = panel()
		local made = animations(frame)
		Motion.FadeOut(frame, "slow")
		Mock.Advance(0.08)
		frame:Hide()
		Motion.FadeIn(frame)
		eq(from(made[1]), 0)
	end)
end)

describe("a slide and a turn", function()
	it("place at once, also when they are asked again", function()
		local Motion = load().Motion
		local frame = panel()
		local groups, placed = watch(frame), 0
		for _, y in ipairs({ 30, 40 }) do
			Motion.Slide(frame, 0, 10, function()
				placed = placed + 1
				frame:SetPoint("CENTER", 10, y)
			end)
		end
		eq(placed, 2)
		eq(select(5, frame:GetPoint(1)), 40)
		deepEq({ #groups, playing(groups) }, { 1, 1 })
		Mock.Advance(1)
		eq(playing(groups), 0)
	end)

	it("turn a texture to the angle asked, at once", function()
		local Motion = load().Motion
		local frame = panel()
		local texture = frame:CreateTexture()
		local groups, set = watch(texture), {}
		local rotate = texture.SetRotation
		texture.SetRotation = function(self, radians)
			set[#set + 1] = radians
			return rotate(self, radians)
		end
		truthy(Motion.Rotate(texture, math.pi))
		Mock.Advance(0.1)
		truthy(Motion.Rotate(texture, 0))
		falsy(Motion.Rotate(texture, 0), "on its way already")
		eq(playing(groups), 1, "asked again, it goes on: a component says it at each drawing")
		Mock.Advance(1)
		falsy(Motion.Rotate(texture, 0), "there already")
		deepEq(set, { math.pi, 0 })
		eq(playing(groups), 0)
	end)
end)

describe("a press", function()
	it("stays until it is released", function()
		local Motion = load().Motion
		local frame = panel()
		local groups = watch(frame)
		truthy(Motion.Press(frame))
		truthy(Motion.Press(frame))
		Mock.Advance(20)
		deepEq({ #groups, playing(groups) }, { 1, 1 })
		truthy(Motion.Release(frame))
		falsy(Motion.Release(frame))
		falsy(groups[1]:IsPlaying())
		truthy(groups[2]:IsPlaying())
		Mock.Advance(1)
		eq(playing(groups), 0)
		inPlace(frame)
	end)

	it("ends with Finish, when the thing is hidden before the mouse is up", function()
		local Motion = load().Motion
		local frame = panel()
		local groups = watch(frame)
		Motion.Press(frame)
		frame:Hide()
		Motion.Finish(frame)
		eq(playing(groups), 0)
	end)
end)

describe("a turn that repeats", function()
	it("goes on until it is stopped, stands still with the animations off, and turns clockwise", function()
		local Kit, choose = load()
		local Motion, texture = Kit.Motion, panel():CreateTexture()
		local groups = watch(texture)
		Motion.StopTurn(texture)
		Motion.Turn(texture)
		Motion.Turn(texture)
		Mock.Advance(10)
		Motion.Finish(texture)
		deepEq({ #groups, playing(groups) }, { 1, 1 })
		local look = Mock.Look(groups[1])
		eq(look.looping, "REPEAT")
		choose("animations", false)
		eq(playing(groups), 0)
		choose("animations", true)
		eq(playing(groups), 1)
		Motion.StopTurn(texture)
		eq(playing(groups), 0)
		choose("animations", false)
		choose("animations", true)
		eq(playing(groups), 0)
	end)
end)

describe("a pulse", function()
	it("goes on until it is stopped, and gives the opacity back", function()
		local Motion = load().Motion
		local frame = panel()
		local groups = watch(frame)
		frame:SetAlpha(0.8)
		Motion.Pulse(frame)
		Motion.Pulse(frame)
		Mock.Advance(10)
		Motion.Finish(frame)
		deepEq({ #groups, playing(groups) }, { 1, 1 })
		Motion.StopPulse(frame)
		eq(playing(groups), 0)
		near(frame:GetAlpha(), 0.8)
	end)

	it("is still and half way without animations, and moves again with them", function()
		local Kit, choose = load()
		local frame = panel()
		local groups = watch(frame)
		frame:SetAlpha(0.8)
		Kit.Motion.Pulse(frame)
		choose("animations", false)
		eq(playing(groups), 0)
		near(frame:GetAlpha(), 0.8 * 1.35 / 2)
		Kit.Motion.Pulse(frame)
		choose("animations", true)
		eq(playing(groups), 1)
		near(frame:GetAlpha(), 0.8)
		Kit.Motion.StopPulse(frame)
		near(frame:GetAlpha(), 0.8)
	end)

	it("gives way to a fade", function()
		local Motion = load().Motion
		local frame = panel()
		local groups = watch(frame)
		Motion.Pulse(frame)
		Motion.FadeOut(frame)
		falsy(groups[1]:IsPlaying())
		Mock.Advance(1)
		falsy(frame:IsShown())
		near(frame:GetAlpha(), 1)
	end)
end)

describe("with animations off", function()
	it("every call reaches its end at once and nothing is made", function()
		local Motion = load({ animations = false }).Motion
		local frame, told = panel(), ""
		local groups = watch(frame)
		local texture = frame:CreateTexture()
		falsy(Motion.Rise(frame))
		falsy(Motion.Fade(frame, 0.5, "base", function() told = told .. "f" end))
		falsy(Motion.FadeIn(frame))
		falsy(Motion.Slide(frame, 1, 1, function() told = told .. "s" end))
		falsy(Motion.Rotate(texture, 1))
		falsy(Motion.Press(frame))
		falsy(Motion.Release(frame))
		Motion.Pulse(frame)
		Motion.StopPulse(frame)
		falsy(Motion.FadeOut(frame, "base", function() told = told .. "o" end))
		falsy(frame:IsShown())
		near(frame:GetAlpha(), 0.5)
		eq(told, "fso")
		eq(playing(groups), 0)
		eq(Mock.PendingTimers(), 0)
	end)

	it("what is running ends when the setting changes", function()
		local Kit, choose = load()
		local Motion = Kit.Motion
		local rising, leaving, pressed, turning = panel(), panel(), panel(), panel()
		local texture, told = turning:CreateTexture(), ""
		local all = { watch(rising), watch(leaving), watch(pressed), watch(texture) }
		Motion.Rise(rising)
		Motion.FadeOut(leaving, "slow", function() told = told .. "x" end)
		Motion.Press(pressed)
		Motion.Rotate(texture, 1)
		Mock.Advance(0.05)
		choose("animations", false)
		for i, groups in ipairs(all) do eq(playing(groups), 0, "region " .. i) end
		falsy(leaving:IsShown())
		eq(told, "x")
		inPlace(rising)
		Mock.Advance(1)
		eq(told, "x", "the timer finds nothing to do")
	end)

	it("also when the addon says it, without the kit", function()
		local Kit, _, saved, watched = load()
		local frame = panel()
		local groups = watch(frame)
		Kit.Motion.Rise(frame)
		saved.animations = false
		watched.tell()
		eq(playing(groups), 0)
	end)

	it("a done that starts another movement starts none", function()
		local Kit, choose = load()
		local Motion = Kit.Motion
		local frame, other = panel(), panel()
		local groups = watch(other)
		Motion.FadeOut(frame, "slow", function() Motion.Rise(other) end)
		choose("animations", false)
		eq(playing(groups), 0)
		falsy(frame:IsShown())
	end)
end)

describe("a fight", function()
	it("blocks nothing on the frames of the addon", function()
		local Motion = load().Motion
		local frame = panel()
		local texture = frame:CreateTexture()
		Mock.EnterCombat()
		Motion.Rise(frame)
		Motion.Slide(frame, 0, 5, function() end)
		Motion.Rotate(texture, 1)
		Motion.Press(frame)
		Motion.Release(frame)
		Motion.FadeOut(frame)
		Mock.Advance(1)
		Motion.FadeIn(frame)
		Mock.Advance(1)
		truthy(frame:IsShown())
		inPlace(frame)
	end)
end)

describe("nothing is held", function()
	-- Stand-ins: the mock client holds its own widgets, as the game holds its own.
	local function region(alive)
		local made = setmetatable({}, { __mode = "v" })
		local nothing = function() end
		local animationOf = setmetatable({}, { __index = function() return nothing end })
		local one = {
			IsVisible = function() return true end, GetObjectType = function() return "Frame" end, Show = nothing, Hide = nothing, SetRotation = nothing,
			GetAlpha = function() return 1 end, SetAlpha = nothing,
			CreateAnimationGroup = function()
				local group = { Play = nothing, Stop = nothing, SetScript = nothing, SetLooping = nothing,
					CreateAnimation = function() return animationOf end }
				made[#made + 1] = group
				return group
			end,
		}
		alive[one] = true
		return one
	end

	it("by what moved once, pulses or waits behind", function()
		local Motion = load().Motion
		local alive = setmetatable({}, { __mode = "k" })
		do
			for _ = 1, 20 do
				Motion.Rise(region(alive))
				Motion.Press(region(alive))
				Motion.Rotate(region(alive), 1)
				Motion.Pulse(region(alive))
				Motion.Turn(region(alive))
				Motion.Fade(region(alive), 0.5)
				Motion.Behind(region(alive), function() end)
			end
		end
		Mock.Advance(5)
		collectgarbage()
		collectgarbage()
		isNil(next(alive))
	end)

	it("and nothing is left to run when nothing moves", function()
		local Motion = load().Motion
		local frame = panel()
		Motion.FadeOut(frame)
		Mock.Advance(1)
		eq(Mock.PendingTimers(), 0)
		isNil(frame:GetScript("OnUpdate"))
	end)
end)

describe("behind a window", function()
	-- No theme of the family moves anything: this one is made up.
	local function moving(D)
		local theme = CopyTable(D.themes[1])
		theme.id, theme.name, theme.extra = "plate", "Plate", true
		theme.ambient = { layers = { { file = "ribbon", size = 400, colour = "neon", opacity = .2, move = "drift", seconds = 40,
			count = 2 } } }
		D.themes[#D.themes + 1] = theme
	end

	local function room(saved, compact, style)
		local Kit, choose = load(saved, moving, style)
		local window, seen = panel(), {}
		Kit.Motion.Behind(window, function(self, layers, moves)
			eq(self, window)
			seen.n, seen.layers, seen.moves = (seen.n or 0) + 1, #layers, moves
		end, compact)
		return Kit, choose, window, seen
	end

	it("has nothing in a theme of the family", function()
		local _, _, _, seen = room({ theme = "comet" })
		deepEq({ seen.layers, seen.moves }, { 0, false })
	end)

	it("moves the layers of a theme that has them, and follows the theme", function()
		local _, choose, _, seen = room({ theme = "plate" })
		deepEq({ seen.layers, seen.moves }, { 1, true })
		choose("theme", "nebula")
		deepEq({ seen.layers, seen.moves }, { 0, false })
		choose("theme", "plate")
		deepEq({ seen.layers, seen.moves }, { 1, true })
	end)

	it("is still with animations off", function()
		local _, choose, _, seen = room({ theme = "plate" })
		choose("animations", false)
		deepEq({ seen.layers, seen.moves }, { 1, false })
		choose("animations", true)
		truthy(seen.moves)
	end)

	it("is still in a fight, also one that was on already", function()
		local _, _, _, seen = room({ theme = "plate" })
		Mock.EnterCombat()
		falsy(seen.moves)
		Mock.LeaveCombat()
		truthy(seen.moves)
		Mock.EnterCombat()
		local _, _, _, late = room({ theme = "plate" })
		falsy(late.moves)
		Mock.LeaveCombat()
		truthy(late.moves)
	end)

	it("is still while the window is closed", function()
		local Kit, _, window, seen = room({ theme = "plate" })
		window:Hide()
		Kit.Motion.Update(window)
		falsy(seen.moves)
		window:Show()
		Kit.Motion.Update(window)
		truthy(seen.moves)
	end)

	it("is not there in a compact window", function()
		local _, _, _, seen = room({ theme = "plate" }, true)
		deepEq({ seen.layers, seen.moves }, { 0, false })
		local _, _, _, ofStyle = room({ theme = "plate" }, nil, "compact")
		eq(ofStyle.layers, 0)
		local _, _, _, full = room({ theme = "plate" }, false, "compact")
		eq(full.layers, 1)
	end)

	it("is forgotten when it is asked without a drawer", function()
		local Kit, choose, window, seen = room({ theme = "plate" })
		Kit.Motion.Behind(window)
		local n = seen.n
		choose("animations", false)
		Kit.Motion.Update(window)
		eq(seen.n, n)
	end)
end)
