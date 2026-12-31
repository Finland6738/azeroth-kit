-- Motion: how things come, go and move (K2.5, layer 2 of ADR 0006). The durations and the distances are data (ThemeData.motion). Lua 5.1.
-- GPL-3.0. After Theme.lua.
--
-- Over 500 lines: every movement shares the same plays and the same ways to start and end them; a second file would have to open them up.
--
-- One rule keeps a panel in its place: a call puts the region where it ends at once, and the animation of the client only draws the way there.
-- No anchor is written here, and an animation changes nothing a script sets. So an animation that is stopped, begun again, or never finished by
-- the client leaves no offset and no opacity behind. The exception is the end of a fade-out: the Hide has to wait, and a timer does it when the
-- client does not.
--
-- A fade that takes the place of one still running begins from what the player sees at that moment, not from where the other one ends.
--
-- With the setting `animations` off every call reaches its end at once, and so does what is running when the setting changes.
--
-- What a component has to know:
--   * a picture whose opacity is moved here is painted with Theme.Ink, never with Theme.Tint: Tint writes its own opacity again at each change
--     of look;
--   * no script of a region is set here: the base of the components calls Motion.Press and Motion.Release from the mouse, and Motion.Finish when
--     the region is hidden, and a window calls Motion.Update when it is shown or hidden;
--   * in a fight: the animations themselves are free, and so are these calls on an ordinary frame of the addon. FadeIn and Rise show, FadeOut
--     hides: none of the three is for a secure frame, or for a frame that holds one or is what one is anchored to.
--
-- It starts from UI/Motion.lua of Azeroth Accord; the movements that never touch the anchors, the end state first, the timer of a fade-out and
-- the slide that places at once are from UI/Motion.lua of Azeroth Unspoken (docs/comparison/motion-and-windows.md). Same owner, GPL-3.0.
local _, ns = ...
local Kit = ns.Kit
local D, Client, Settings, Theme = Kit.ThemeData, Kit.Client, Kit.Settings, Kit.Theme
local data = D.motion

local Motion = {}
Kit.Motion = Motion

-- Everything here is weak: nothing keeps a region alive. No value leads back to its region, but the `done` of a caller, until it has run.
local weakKeys, weak = { __mode = "k" }, { __mode = "kv" }
local plays = setmetatable({}, weakKeys)     -- region -> kind -> { group, its animations }: made once, then used again
local running = setmetatable({}, weak)       -- play -> its region, while it has not ended
local byGroup = setmetatable({}, weak)       -- group -> play
local angles = setmetatable({}, weakKeys)    -- texture -> the angle it was turned to
local pulses = setmetatable({}, weakKeys)    -- region that pulses -> its own opacity
local turning = setmetatable({}, weakKeys)   -- texture that turns and turns -> true
local behind = setmetatable({}, weakKeys)    -- window -> { draw, compact }

local GRACE = 0.1     -- seconds the client has to say that a fade has ended, before the timer does
local HELD = 3600     -- seconds a pressed thing stays small, if nothing lets it go
local NONE = {}

function Motion.On() return Theme.Now("animations") end

local function seconds(speed, usual)
	return data.seconds[speed or usual] or error("no speed of this name: " .. tostring(speed), 3)
end

local function animates(region) return Motion.On() and region:IsVisible() end

-- --- one animation of one region ---------------------------------------------------------------------------------------------

-- Ends a play: the region is where it has to be already, so only a fade-out has something left to do.
local function finish(play)
	local region = running[play]
	if not region then return end
	running[play] = nil
	play.group:Stop()
	local done, leaving = play.done, play.leaving
	play.done, play.leaving = nil, nil
	if leaving then
		region:Hide()
	elseif play.holds then
		-- at the next frame: whether the client is through with it when it says so is not known
		Client.NextFrame(function() Theme.PutAgain(region) end)
	end
	if done then Client.Call(done, region) end
end

local function finished(group)
	local play = byGroup[group]
	if play then finish(play) end
end

-- Takes a play away: nothing is hidden and no `done` runs, because another call says now what happens to the region.
local function drop(region, kind)
	local play = plays[region] and plays[region][kind]
	if not play then return end
	running[play] = nil
	play.done, play.leaving = nil, nil
	play.group:Stop()
end

local function playOf(region, kind, make)
	local of = plays[region]
	if not of then
		of = {}
		plays[region] = of
	end
	local play = of[kind]
	if not play then
		play = { group = region:CreateAnimationGroup(), run = 0 }
		make(play.group, play)
		byGroup[play.group] = play
		play.group:SetScript("OnFinished", finished)
		of[kind] = play
	end
	return play
end

local function start(region, play)
	play.run = play.run + 1
	running[play] = region
	play.group:Play()
end

-- For what must happen at the end also when the client says nothing: a hidden parent, a group it stopped.
local function timed(play, duration)
	local run = play.run
	Client.After(duration + GRACE, function()
		if play.run == run then finish(play) end
	end)
end

local function animation(group, kind, order, duration)
	local one = group:CreateAnimation(kind)
	one:SetOrder(order)
	one:SetDuration(duration or 0)
	one:SetSmoothing(data.easing)
	return one
end

-- --- when the setting or the look changes, and in a fight --------------------------------------------------------------------

local fighting = false

local function tell(window, one)
	local layers = one.compact and NONE or Theme.Ambient()
	local moving = layers[1] ~= nil and not fighting and Motion.On() and window:IsVisible()
	Client.Call(one.draw, window, layers, moving and true or false)
end

local function tellAll()
	local all = {}   -- a drawer may ask for another window while this goes through them
	for window, one in pairs(behind) do all[window] = one end
	for window, one in pairs(all) do tell(window, one) end
end

local setPulse, setTurn

local function onTheme(_, changed)
	if changed.animations then
		if not Motion.On() then
			local all = {}
			for play in pairs(running) do all[#all + 1] = play end
			for _, play in ipairs(all) do finish(play) end
		end
		for region in pairs(pulses) do setPulse(region) end
		for texture in pairs(turning) do setTurn(texture) end
	end
	tellAll()
end

-- At the first use, not when the files load: the settings are not there yet.
local followed = false
local function follow()
	if followed then return end
	followed = true
	Theme.Changed:Listen(Motion, onTheme)
end

-- --- pulse ------------------------------------------------------------------------------------------------------------------

local function makePulse(group, play)
	group:SetLooping("BOUNCE")
	play.fade = animation(group, "Alpha", 1, data.pulse.seconds)
	play.fade:SetSmoothing("IN_OUT")
end

-- Moving, or still half way: what the setting says.
function setPulse(region)
	local own = pulses[region]
	local play = playOf(region, "pulse", makePulse)
	if Motion.On() then
		region:SetAlpha(own)
		play.fade:SetFromAlpha(own)
		play.fade:SetToAlpha(own * data.pulse.low)
		play.group:Play()   -- on a region that is not seen it goes on unseen
	else
		play.group:Stop()
		region:SetAlpha(own * (1 + data.pulse.low) / 2)
	end
end

local function endPulse(region)
	local own = pulses[region]
	if not own then return end
	pulses[region] = nil
	plays[region].pulse.group:Stop()
	region:SetAlpha(own)
end

-- Grows stronger and weaker until StopPulse (a placeholder that waits for its data). A fade ends it too.
function Motion.Pulse(region)
	follow()
	drop(region, "fade")
	drop(region, "rise")
	pulses[region] = pulses[region] or region:GetAlpha()
	setPulse(region)
end

-- The region has its own opacity again.
function Motion.StopPulse(region) endPulse(region) end

-- --- turn, again and again ---------------------------------------------------------------------------------------------------

local function makeTurns(group, play)
	group:SetLooping("REPEAT")
	play.turn = animation(group, "Rotation", 1, data.turn)
	play.turn:SetSmoothing("NONE")   -- the same speed all the way, or each turn would begin with a stop
	play.turn:SetOrigin("CENTER", 0, 0)
	play.turn:SetRadians(-2 * math.pi)
end

function setTurn(texture)
	local play = playOf(texture, "turns", makeTurns)
	if Motion.On() then play.group:Play() else play.group:Stop() end
end

-- Turns a texture, clockwise, until StopTurn (what waits). With the animations off it stands still. Like a pulse, Finish leaves it going: on a
-- texture that is not seen it goes on unseen.
function Motion.Turn(texture)
	follow()
	turning[texture] = true
	setTurn(texture)
end

function Motion.StopTurn(texture)
	if not turning[texture] then return end
	turning[texture] = nil
	plays[texture].turns.group:Stop()
end

-- --- fades ------------------------------------------------------------------------------------------------------------------

local FADES = { "fade", "rise" }

-- The opacity the player sees now of a region a fade is moving: between where it began and where it ends, as far as the client says the
-- animation has got. Nothing when none moves, or when the region is not seen.
local function seen(region)
	local of = plays[region]
	if not of or not region:IsVisible() then return end
	for _, kind in ipairs(FADES) do
		local play = of[kind]
		if play and running[play] and play.group:IsPlaying() then
			return play.from + (play.to - play.from) * play.fade:GetSmoothProgress()
		end
	end
end

-- What moved the opacity of the region gives way to the call that follows. Gives the opacity that was seen, when a fade was moving it.
local function clear(region)
	follow()
	local was = seen(region)
	endPulse(region)
	drop(region, "rise")
	drop(region, "fade")
	return was
end

local function makeFade(group, play)
	play.fade = animation(group, "Alpha", 1)
end

-- Whether it is a frame, with other things in it: their colours are put again when it has come.
local DRAWN = { Texture = true, FontString = true, Line = true }
local function holds(region) return not DRAWN[region:GetObjectType()] end

local function fade(region, from, to, duration)
	local play = playOf(region, "fade", makeFade)
	play.from, play.to = from, to
	play.fade:SetFromAlpha(from)
	play.fade:SetToAlpha(to)
	play.fade:SetDuration(duration)
	play.holds = holds(region)
	start(region, play)
	return play
end

-- Goes to the opacity `to`, at "fast", "base" (as when it is not said) or "slow". `done(region)` runs once, when it gets there; not when another
-- call takes the place of this one. Gives whether something moves.
function Motion.Fade(region, to, speed, done)
	local duration = seconds(speed, "base")
	local from = clear(region) or region:GetAlpha()
	region:SetAlpha(to)
	if not animates(region) or from == to then
		if done then Client.Call(done, region) end
		return false
	end
	local play = fade(region, from, to, duration)
	play.done = done
	if done then timed(play, duration) end
	return true
end

-- Shows the region, from nothing (from what is seen of it, while it fades) to the opacity it has.
function Motion.FadeIn(region, speed)
	local duration = seconds(speed, "base")
	local from = clear(region) or 0
	region:Show()
	if not animates(region) then return false end
	fade(region, from, region:GetAlpha(), duration)
	return true
end

-- Fades the region out, then hides it. Its opacity is not written, so it is the same at the next Show.
function Motion.FadeOut(region, speed, done)
	local duration = seconds(speed, "base")
	local leaving = plays[region] and plays[region].fade
	if leaving and leaving.leaving then   -- on its way already: it is not begun again
		leaving.done = done
		return true
	end
	local from = clear(region) or region:GetAlpha()
	if not animates(region) then
		region:Hide()
		if done then Client.Call(done, region) end
		return false
	end
	local play = fade(region, from, 0, duration)
	play.done, play.leaving = done, true
	timed(play, duration)
	return true
end

-- --- movements ---------------------------------------------------------------------------------------------------------------

-- A group that moves what is already where it ends: first, in no time, back to where it came from, then the way to the place it has.
local function wayBack(kind)
	return function(group, play)
		play.back = animation(group, kind, 1)
		play.go = animation(group, kind, 2)
	end
end

local moveBack = wayBack("Translation")

local function makeRise(group, play)
	moveBack(group, play)
	play.unseen = animation(group, "Alpha", 1)   -- the opacity it begins with, already while it is put lower
	play.fade = animation(group, "Alpha", 2)
end

-- A panel enters: it is shown, comes up from below and grows visible ("slow" when the speed is not said). Its anchors are not touched.
function Motion.Rise(frame, speed)
	local duration = seconds(speed, "slow")
	local from = clear(frame) or 0
	frame:Show()
	if not animates(frame) then return false end
	local play = playOf(frame, "rise", makeRise)
	play.back:SetOffset(0, -data.rise)
	play.go:SetOffset(0, data.rise)
	play.go:SetDuration(duration)
	play.from, play.to = from, frame:GetAlpha()
	play.unseen:SetFromAlpha(from)
	play.unseen:SetToAlpha(from)
	play.fade:SetFromAlpha(from)
	play.fade:SetToAlpha(play.to)
	play.fade:SetDuration(duration)
	play.holds = holds(frame)
	start(frame, play)
	return true
end

-- Moves something by (dx, dy): `place()` anchors it where it ends, at once, and the way there is drawn from where it was (the handle of a
-- switch, the line under the tabs).
function Motion.Slide(region, dx, dy, place, speed)
	local duration = seconds(speed, "base")
	follow()
	drop(region, "slide")
	place()
	if not animates(region) then return false end
	local play = playOf(region, "slide", moveBack)
	play.back:SetOffset(-dx, -dy)
	play.go:SetOffset(dx, dy)
	play.go:SetDuration(duration)
	start(region, play)
	return true
end

local turnBack = wayBack("Rotation")

local function makeTurn(group, play)
	turnBack(group, play)
	play.back:SetOrigin("CENTER", 0, 0)
	play.go:SetOrigin("CENTER", 0, 0)
end

-- Turns a texture to `radians`, from the angle this function left it at (the arrow of a menu).
function Motion.Rotate(texture, radians, speed)
	local duration = seconds(speed, "slow")
	follow()
	if angles[texture] == radians then return false end   -- there, or on its way: a component says it at each drawing
	local from = angles[texture] or 0
	drop(texture, "rotate")
	angles[texture] = radians
	texture:SetRotation(radians)
	if not animates(texture) or from == radians then return false end
	local play = playOf(texture, "rotate", makeTurn)
	play.back:SetRadians(from - radians)
	play.go:SetRadians(radians - from)
	play.go:SetDuration(duration)
	start(texture, play)
	return true
end

-- --- press ------------------------------------------------------------------------------------------------------------------

local function scale(group, order, from, to, duration)
	local one = animation(group, "Scale", order, duration)
	one:SetScaleFrom(from, from)
	one:SetScaleTo(to, to)
	one:SetOrigin("CENTER", 0, 0)
end

local function makePress(group)
	local small = D.states.pressed.shrink
	scale(group, 1, 1, small, data.seconds.fast)
	scale(group, 2, small, small, HELD)
end

local function makeRelease(group)
	scale(group, 1, D.states.pressed.shrink, 1, data.seconds.fast)
end

-- The mouse goes down on it: it shrinks (ThemeData.states.pressed) and stays so until Release.
function Motion.Press(frame)
	follow()
	if not animates(frame) then return false end
	local play = playOf(frame, "press", makePress)
	if running[play] then return true end
	drop(frame, "release")
	start(frame, play)
	return true
end

-- The mouse goes up: what was pressed goes back to its size.
function Motion.Release(frame)
	local press = plays[frame] and plays[frame].press
	if not press or not running[press] then return false end
	drop(frame, "press")
	if not animates(frame) then return false end
	start(frame, playOf(frame, "release", makeRelease))
	return true
end

-- --- growing ----------------------------------------------------------------------------------------------------------------

local SHUT = 0.01   -- as good as nothing: a size of exactly 0 is not asked of the client

-- Not seen while it waits, then from nothing to its size.
local function makeGrow(group, play)
	play.unseen = animation(group, "Alpha", 1)
	play.fade = animation(group, "Alpha", 2)
	play.size = animation(group, "Scale", 2)
end

-- A part of a drawing grows to its size after `after` seconds, unseen until then (the columns of a chart, one after the other). `point` is
-- the edge of the region it grows away from, "BOTTOM", "TOP", "LEFT" or "RIGHT", and (x, y) how far from there the line it starts on is:
-- so the parts of one column grow as one. Its anchors, its size and its opacity are not touched. "slow" when the speed is not said.
function Motion.Grow(region, point, x, y, after, speed)
	local duration = seconds(speed, "slow")
	follow()
	drop(region, "grow")
	if not animates(region) then return false end
	local play = playOf(region, "grow", makeGrow)
	local own, flat = region:GetAlpha(), point == "LEFT" or point == "RIGHT"
	play.unseen:SetDuration(after)
	play.unseen:SetFromAlpha(0)
	play.unseen:SetToAlpha(0)
	play.fade:SetDuration(duration)
	play.fade:SetFromAlpha(own)
	play.fade:SetToAlpha(own)
	play.size:SetDuration(duration)
	play.size:SetScaleFrom(flat and SHUT or 1, flat and 1 or SHUT)
	play.size:SetScaleTo(1, 1)
	play.size:SetOrigin(point, x, y)
	start(region, play)
	return true
end

-- --- the end of everything that goes once -----------------------------------------------------------------------------------

local ONCE = { "fade", "rise", "slide", "rotate", "press", "release", "grow" }

-- Everything that moves this region reaches its end now; a pulse and a turn that repeats go on. For the base of the components, when the region is hidden.
function Motion.Finish(region)
	local of = plays[region]
	if not of then return end
	for _, kind in ipairs(ONCE) do
		if of[kind] then finish(of[kind]) end
	end
end

-- --- what moves behind a window ---------------------------------------------------------------------------------------------

local listening = false

local function hearFights()
	if listening then return end
	listening = true
	fighting = Client.InCombat()
	-- In the first event the client does not say yet that there is a fight: the event does.
	Client.Listen("PLAYER_REGEN_DISABLED", Motion, function() fighting = true; tellAll() end)
	Client.Listen("PLAYER_REGEN_ENABLED", Motion, function() fighting = false; tellAll() end)
end

-- The room for the slow layers a theme may name (Theme.Ambient; the three themes of the family have none, and nothing here draws). This says
-- when they are there and when they move; `draw(window, layers, moving)` does the drawing, now and each time one of the two may have changed.
-- They do not move with animations off, in a fight, or with the window closed; a compact window has no layer. `compact` is the one of the
-- addon's windows when it is not said. `draw` receives the window and does not hold it. Without `draw` the window is forgotten.
function Motion.Behind(window, draw, compact)
	if not draw then
		behind[window] = nil
		return
	end
	follow()
	hearFights()
	if compact == nil then compact = Settings.size == "sm" end
	local one = { draw = draw, compact = compact }
	behind[window] = one
	tell(window, one)
end

-- The window was shown or hidden.
function Motion.Update(window)
	local one = behind[window]
	if one then tell(window, one) end
end
