-- Part 15: animations, moved by the clock.
--
-- Imitates: CreateAnimationGroup, CreateAnimation (Alpha, Translation, Rotation, Scale), Play, Stop, Pause, Finish, IsPlaying,
-- SetLooping and the settings of an animation, GetSmoothProgress, OnPlay, OnStop, OnFinished. Facts N1 to N5 of docs/client-facts.md.
--
-- An animation changes no value a script can read (N4): only its time and its scripts are here. A group runs its animations
-- order by order, also when its region is not seen (N3). Finish lets the pass that runs get to its end (N2).
--
-- Gives the tests: Mock.FinishAnimations()   the groups that play now end at once, with the scripts the client would run at their
--                                            end: OnFinished of each animation, the earliest first, then of the group. No time
--                                            goes by. A group that is paused, or that repeats for ever, is left: it has no end.
--                                            What a script starts goes on playing. The name is that of the mock client of Azeroth
--                                            Threatwarden (Tests/mock/20_frames.lua), same owner, GPL-3.0.
local Mock, G, H = ...
local lua = H.lua
local type, error, ipairs, pairs, tostring, floor, max = lua.type, lua.error, lua.ipairs, lua.pairs, lua.tostring,
	lua.math.floor, lua.math.max

local ui = Mock.ui
local records = ui.records

local TIGHT = 1e-9   -- ten frames of 0.1 are one second

local group = ui.kind("AnimationGroup", { ui.Object }, { "AnimationGroup" })
local animation = ui.kind("Animation", { ui.Object }, { "Animation" })
ui.scriptable(group)
ui.scriptable(animation)
ui.scripts(group, "OnPlay OnStop OnFinished", "OnLoad OnLoop OnPause OnUpdate")
ui.scripts(animation, "OnPlay OnStop OnFinished", "OnLoad OnPause OnUpdate")
local m, a = group.methods, animation.methods

local kinds = {}
for _, name in ipairs({ "Alpha", "Translation", "Rotation", "Scale" }) do
	kinds[name] = ui.kind(name, { animation }, { name })
end
local OTHERS = { FlipBook = true, Path = true, LineScale = true, LineTranslation = true, TextureCoordTranslation = true,
	VertexColor = true }

local made = {}   -- every group, in the order they were made

local function creator(kind)
	kind.methods.CreateAnimationGroup = function(self, name)
		local record = ui.rec(self, "CreateAnimationGroup")
		if name ~= nil then error("CreateAnimationGroup: the mock client has no names for groups", 2) end
		local object, own = ui.new(group, nil)
		own.target, own.parent, own.animations, own.time = record.object, record.object, {}, 0
		made[#made + 1] = own
		return object
	end
end
creator(ui.Region)
creator(ui.Frame)

function m.CreateAnimation(self, kind)
	local record = ui.rec(self, "CreateAnimation")
	if OTHERS[kind] then error("the client has the animation '" .. kind .. "', the mock client does not: add it to Mock/", 2) end
	if not kinds[kind] then error("CreateAnimation: unknown animation type '" .. tostring(kind) .. "'", 2) end
	local object, own = ui.new(kinds[kind], nil)
	own.parent, own.duration, own.delay, own.order = self, 0, 0, 1
	record.animations[#record.animations + 1] = own
	return object
end

-- The start and the end of each animation in the group, and the length of the whole.
local function plan(record)
	local orders, list = {}, {}
	for _, one in ipairs(record.animations) do
		if not orders[one.order] then
			orders[one.order] = 0
			list[#list + 1] = one.order
		end
		orders[one.order] = max(orders[one.order], one.delay + one.duration)
	end
	lua.table.sort(list)
	local start, at = {}, 0
	for _, order in ipairs(list) do
		start[order] = at
		at = at + orders[order]
	end
	return start, at
end

-- `still`, when given, says whether the pass is the one that was being ended: a script may stop it or play it again.
local function finishEach(record, upTo, still)
	local start = plan(record)
	for _, one in ipairs(record.animations) do
		if still and not still() then return end
		if not one.done and start[one.order] + one.delay + one.duration <= upTo + TIGHT then
			one.done = true
			ui.run(one.object, "OnFinished", false)
		end
	end
end

local function rewind(record)
	record.time, record.finishing = 0, false
	for _, one in ipairs(record.animations) do one.done = false end
end

function m.Play(self)
	local record = ui.rec(self, "Play")
	if record.paused then
		record.paused = false
		return
	end
	if record.playing then return end
	rewind(record)
	record.playing, record.run = true, (record.run or 0) + 1
	ui.run(self, "OnPlay")
end
function m.Pause(self)
	local record = ui.rec(self, "Pause")
	if record.playing then record.paused = true end
end
function m.Stop(self)
	local record = ui.rec(self, "Stop")
	if not record.playing then return end
	record.playing, record.paused = false, false
	rewind(record)
	ui.run(self, "OnStop", true)
end
-- N2: not at once: the pass that runs gets to its end, and that is the last. What it does to a group that is paused was not asked:
-- it goes on.
function m.Finish(self)
	local record = ui.rec(self, "Finish")
	if not record.playing then return end
	record.finishing, record.paused = true, false
end
function m.IsPlaying(self)
	local record = ui.rec(self, "IsPlaying")
	return (record.playing and not record.paused) or false
end
ui.keep(group, "SetLooping", "looping", ui.check.one("NONE REPEAT BOUNCE"))
ui.keep(group, "SetToFinalAlpha", "toFinalAlpha", ui.check.flag)   -- kept only (N4): LibDBIcon sets it

local function forEver(record, length)
	local looping = record.look.looping
	return looping ~= nil and looping ~= "NONE" and length > 0 and not record.finishing
end

function ui.animate(elapsed)
	for _, record in ipairs({ lua.unpack(made) }) do
		if record.playing and not record.paused then   -- N3: seen or not
			record.time = record.time + elapsed
			local _, length = plan(record)
			finishEach(record, record.time)
			if record.playing and record.time + TIGHT >= length then
				if forEver(record, length) then
					local over = max(0, record.time - length) % length
					rewind(record)
					record.time = over
				else
					record.playing = false
					ui.run(record.object, "OnFinished", record.finishing or false)
				end
			end
		end
	end
end

local function endNow(record, run)
	local function still() return record.playing and not record.paused and record.run == run end
	if not still() then return end   -- a script of one ended before it stopped it, or played it again
	local start, ends = plan(record), {}
	for _, one in ipairs(record.animations) do ends[#ends + 1] = start[one.order] + one.delay + one.duration end
	lua.table.sort(ends)
	for _, at in ipairs(ends) do
		if still() then
			record.time = max(record.time, at)
			finishEach(record, record.time, still)
		end
	end
	if still() then
		record.playing = false
		ui.run(record.object, "OnFinished", record.finishing or false)
	end
end

function Mock.FinishAnimations()
	local playing = {}
	for _, record in ipairs(made) do
		local _, length = plan(record)
		if record.playing and not record.paused and not forEver(record, length) then
			playing[#playing + 1] = { record, record.run }
		end
	end
	for _, one in ipairs(playing) do endNow(one[1], one[2]) end
end

-- N5: how far an animation of a group that plays has got: the share of its time, and after the curve of its smoothing. Only the
-- curve OUT was measured, a quarter of a sine; the others are not imitated.
local function progress(self, method)
	local record = ui.rec(self, method)
	local whole = ui.rec(record.parent, method)
	if not whole.playing then return 0 end
	local passed = whole.time - plan(whole)[record.order] - record.delay
	if record.duration <= 0 then return passed >= 0 and 1 or 0 end
	return max(0, lua.math.min(1, passed / record.duration))
end
function a.GetProgress(self) return progress(self, "GetProgress") end
function a.GetSmoothProgress(self)
	local share = progress(self, "GetSmoothProgress")
	if ui.rec(self, "GetSmoothProgress").look.smoothing == "OUT" then return lua.math.sin(share * lua.math.pi / 2) end
	return share
end

-- The settings of one animation -----------------------------------------------------------------------------------------

local function seconds(method, field)
	a[method] = function(self, value)
		local record = ui.rec(self, method)
		if not (ui.number(value, method) >= 0) then error(method .. ": 0 or more seconds", 2) end
		record[field] = value
	end
end
seconds("SetDuration", "duration")
seconds("SetStartDelay", "delay")
function a.SetOrder(self, value)
	local record = ui.rec(self, "SetOrder")
	if ui.number(value, "SetOrder") < 1 or value ~= floor(value) then error("SetOrder: a whole number, 1 or more", 2) end
	record.order = value
end
ui.keep(animation, "SetSmoothing", "smoothing", ui.check.one("NONE IN OUT IN_OUT OUT_IN"))
function a.SetTarget(self, target)
	local record = ui.rec(self, "SetTarget")
	ui.widget(target, "ScriptRegion", "SetTarget")
	record.look.target = target
end

ui.keep(kinds.Alpha, "SetFromAlpha", "fromAlpha", ui.check.number)
ui.keep(kinds.Alpha, "SetToAlpha", "toAlpha", ui.check.number)
ui.keep(kinds.Translation, "SetOffset", "offset", ui.check.numbers(2))
ui.keep(kinds.Rotation, "SetRadians", "radians", ui.check.number)
ui.keep(kinds.Scale, "SetScaleFrom", "scaleFrom", ui.check.numbers(2))
ui.keep(kinds.Scale, "SetScaleTo", "scaleTo", ui.check.numbers(2))
for _, kind in ipairs({ kinds.Rotation, kinds.Scale }) do
	function kind.methods.SetOrigin(self, point, x, y)
		local record = ui.rec(self, "SetOrigin")
		record.look.origin = { point, ui.number(x, "SetOrigin"), ui.number(y, "SetOrigin") }
	end
end
