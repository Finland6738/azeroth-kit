-- The component CastBar, beside what every component does (test_components.lua), and UI/Game/Casts.lua: what the game is asked of a cast, hidden or not,
-- and what a bar shows when the cast ends, is delayed, or the unit is another one.
local ns, Kit, W, Casts, choose, prefixes = nil, nil, nil, nil, nil, 0

local function load()
	Mock.Use("units", "spells")
	prefixes = prefixes + 1
	local saved = {}
	ns = { KitSettings = { name = "Example Addon", prefix = "ExampleCast" .. prefixes, path = "Interface\\AddOns\\ExampleAddon\\",
		get = function(key) return saved[key] end, set = function(key, value) saved[key] = value end, watch = function() end, text = function() end } }
	Mock.LoadList("Kit.xml", "ExampleAddon", ns)
	Mock.LoadFamily("UI/Game/Game.xml", "ExampleAddon", ns)
	Kit = ns.Kit
	W, Casts, choose = Kit.Widgets, Kit.Casts, function(key, value) Kit.Settings.Set(key, value) end
	Mock.Unit("player", { name = "Aaaa", level = 60 })
end

local function make(options)
	local one = W.CastBar(UIParent, options)
	one:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 10, -10)
	return one
end

local function plain(value)
	if issecretvalue(value) then return Mock.Reveal(value) end
	return value
end
local function colourOf(texture)
	local r, g, b = texture:GetVertexColor()
	return { plain(r), plain(g), plain(b) }
end
local function isDyed(one, token, note)
	local want = { Kit.Theme.Colour(token) }
	for _, texture in ipairs({ one.kit.fill, one.kit.stillFill, one.kit.square }) do
		local have = colourOf(texture)
		for i = 1, 3 do near(have[i], want[i], .001, (note or "") .. " " .. token) end
	end
end
local function shown(thing) return thing:IsVisible() and plain(thing:GetAlpha()) > 0 end
-- The name of the icon a texture shows.
local function icon(texture)
	local place = Mock.Look(texture).texCoord
	for name in pairs(Kit.IconData.places) do
		local other = UIParent:CreateTexture()
		Kit.Theme.Icon(other, name, 13)
		local same = true
		for i, value in ipairs(Mock.Look(other).texCoord) do same = same and math.abs(value - place[i]) < 1e-6 end
		if same then return name end
	end
end
-- The one sign that is seen, "none" without one.
local function sign(one)
	local lock, other = shown(one.kit.lock), shown(one.kit.sign)
	falsy(lock and other, "two signs, one on the other")
	return lock and icon(one.kit.lock) or other and icon(one.kit.sign) or "none"
end
local function time(one) return plain(one.kit.time:GetText()) or "" end
local function name(one) return plain(one.kit.name:GetText()) end
local function left(thing) return (thing:GetRect()) end
local function right(thing)
	local x, _, width = thing:GetRect()
	return x + width
end

local LOOKS = {
	{ { notInterruptible = false }, "plate-cast", "front_hand" },
	{ { notInterruptible = false, cooling = true }, "plate-cast-cooling", "timer" },
	{ { notInterruptible = true }, "plate-cast-locked", "lock" },
	{ { notInterruptible = true, cooling = true }, "plate-cast-locked", "lock" },
	{ {}, "plate-cast-unknown", "help" },
	{ { cooling = true }, "plate-cast-unknown", "help" },
	{ { sign = false }, "plate-cast", "none" },
	{ { sign = false, notInterruptible = true, cooling = true }, "plate-cast", "none" },
	{ { notInterruptible = "hidden" }, "plate-cast-locked", "lock" },
	{ { notInterruptible = "hidden", cooling = true }, "plate-cast-locked", "lock" },
	{ { notInterruptible = "hidden no" }, "plate-cast", "front_hand" },
	{ { notInterruptible = "hidden no", cooling = true }, "plate-cast-cooling", "timer" },
}

local function options(look)
	local out = { casting = "cast", text = "Fireball", value = 1, max = 3 }
	for key, value in pairs(look) do out[key] = value end
	if type(out.notInterruptible) == "string" then out.notInterruptible = Mock.Secret(out.notInterruptible == "hidden") end
	return out
end

describe("the bar of a cast", function()
	before_boot(load)

	it("has the colour and the sign of each answer, also where only the client can read it", function()
		for i, look in ipairs(LOOKS) do
			local one = make(options(look[1]))
			isDyed(one, look[2], "look " .. i)
			eq(sign(one), look[3], "look " .. i)
			one:Release()
		end
		deepEq(Mock.errors, {})
	end)

	it("goes from any answer to any other", function()
		local one = make({ casting = "cast" })
		for i, from in ipairs(LOOKS) do
			for j, to in ipairs(LOOKS) do
				for _, look in ipairs({ from, to }) do
					local given = options(look[1])
					for _, key in ipairs({ "notInterruptible", "cooling", "sign" }) do one:Set(key, given[key]) end
				end
				isDyed(one, to[2], i .. " to " .. j)
				eq(sign(one), to[3], i .. " to " .. j)
			end
		end
	end)

	it("keeps the choice of the client when the look changes", function()
		local one = make(options({ notInterruptible = "hidden" }))
		local other = make(options({ notInterruptible = "hidden no" }))
		for _, theme in ipairs(Kit.ThemeData.themes) do
			choose("theme", theme.id)
			for _, palette in ipairs(Kit.ThemeData.palettes) do
				choose("palette", palette)
				isDyed(one, "plate-cast-locked", palette)
				eq(sign(one), "lock")
				isDyed(other, "plate-cast", palette)
				eq(sign(other), "front_hand")
			end
		end
	end)

	it("says it is not known where the client cannot choose", function()
		local one = make(options({ notInterruptible = false }))
		one.kit.square.SetVertexColorFromBoolean = function() error("refused") end
		one:Set("notInterruptible", Mock.Secret(false))
		isDyed(one, "plate-cast-unknown")
		eq(sign(one), "help")
	end)

	it("stands still with seconds: a cast grows, a channel goes down", function()
		local one = make({ casting = "cast", value = 1, max = 4 })
		eq(one.kit.still:GetValue(), 1)
		eq(time(one), "3.0")
		one:Set("casting", "channel")
		eq(one.kit.still:GetValue(), 3)
		eq(time(one), "3.0")
		one:Set({ value = 0, max = 90 })
		eq(time(one), "90")
		one:Set("value", 100)
		eq(time(one), "0.0")
		eq(one.kit.still:GetValue(), 0)
		one:Set("max", 0)
		falsy(one.kit.still:IsVisible())
		eq(time(one), "")
	end)

	it("lets the client move the fill and write the time, with no OnUpdate", function()
		local duration = C_DurationUtil.CreateDuration()
		duration:SetTimeFromStart(GetTime(), 12)
		local one = make({ casting = "cast", duration = duration })
		local timer = Mock.Look(one.kit.timer)
		eq(timer.timerDuration, duration)
		eq(timer.timerDirection, Enum.StatusBarTimerDirection.ElapsedTime)
		eq(time(one), "12")
		Mock.Advance(3.5)
		eq(time(one), "8.5")
		Mock.Advance(9)
		eq(time(one), "")
		for _, frame in ipairs({ one, one.kit.all, one.kit.lane, one.kit.timer, one.kit.over }) do isNil(frame:GetScript("OnUpdate")) end
		one:Set("casting", "channel")
		eq(Mock.Look(one.kit.timer).timerDirection, Enum.StatusBarTimerDirection.RemainingTime)
	end)

	it("has the name and neither fill nor time when the client refuses the duration", function()
		local one = make({ casting = "cast", text = "Fireball", duration = Mock.Secret({}), value = 1, max = 2 })
		falsy(one.kit.timer:IsVisible() or one.kit.still:IsVisible())
		eq(time(one), "")
		eq(name(one), "Fireball")
		deepEq(Mock.errors, {})
	end)

	it("has the fill and no time on a client that cannot write it", function()
		Mock.Remove("C_DurationUtil.CreateDurationTextBinding")
		_G.C_DurationUtil = { CreateDuration = C_DurationUtil.CreateDuration }
		local one = make({ casting = "cast", duration = C_DurationUtil.CreateDuration() })
		truthy(one.kit.timer:IsVisible())
		eq(time(one), "")
	end)

	it("takes the picture away with its place, and has the question mark for one that is not there", function()
		local one = make({ casting = "cast", texture = 135812, value = 1, max = 2 })
		near(left(one.kit.lane) - left(one), 17, .01)
		eq(one.kit.picture:GetTexture(), 135812)
		one:Set("texture", nil)
		falsy(one.kit.picture:IsVisible())
		near(left(one.kit.lane) - left(one), 1, .01)
		one:Set("texture", Mock.Secret(135812))
		truthy(one.kit.picture:IsVisible())
		local put = one.kit.picture.SetTexture
		one.kit.picture.SetTexture = function(self, file)
			if file == "gone" then return false end
			return put(self, file)
		end
		one:Set("texture", "gone")
		eq(one.kit.picture:GetTexture(), Kit.Client.MISSING)
	end)

	it("keeps the name apart from the time, and the fill from the square", function()
		for _, height in ipairs({ 12, 18, 24 }) do
			local one = make({ casting = "cast", text = "A very long name of a spell, longer than the bar", height = height, value = 1, max = 2, notInterruptible = false })
			truthy(right(one.kit.name) <= left(one.kit.time) + .01)
			near(right(one.kit.lane), left(one.kit.square), .01)
			near(right(one.kit.square), right(one) - 1, .01)
			one:Set("sign", false)
			near(right(one.kit.lane), right(one) - 1, .01, "without a sign the fill goes to the end")
			one:Release()
		end
	end)

	it("lies under a frame and is as wide as it, also when that one changes, and moves in a fight", function()
		local button = CreateFrame("Button", nil, UIParent, "SecureActionButtonTemplate")
		button:SetSize(275, 86)
		button:SetPoint("CENTER")
		local frame = W.UnitFrame(button, { variant = "main", value = 50 })
		frame:SetPoint("TOPLEFT")
		local one = W.CastBar(button, { casting = "cast", value = 1, max = 2 })
		one:Under(frame)
		near(one:GetWidth(), 275, .01)
		near(select(2, frame:GetRect()) - (select(2, one:GetRect()) + one:GetHeight()), 2, .01)
		Mock.EnterCombat()
		one:Hide()
		one:Show()
		one:Under(frame)
		one:Set({ casting = "channel", height = 20 })
		one:Set("casting", nil)
		Mock.LeaveCombat()
		deepEq(Mock.blocked, {})
		frame:Set("width", 200)
		near(one:GetWidth(), 200, .01)
	end)

	it("keeps its place when nobody casts, with nothing in it", function()
		local one = make({ casting = "cast", text = "Fireball", value = 1, max = 2 })
		one:Set("casting", nil)
		truthy(one:IsVisible())
		eq(one:GetHeight(), 18)
		falsy(one.kit.all:IsVisible())
	end)
end)

-- --- what the game is asked -----------------------------------------------------------------------------------------------------------

local function now() return GetTime() * 1000 end
local function cast(unit, fields)
	local one = { name = "Fireball", icon = 135812, start = now(), finish = now() + 3000, castID = "Cast-1", spellID = 133 }
	for key, value in pairs(fields or {}) do one[key] = value end
	Mock.Cast(unit, one)
	return one
end
local function enemy(token) Mock.Unit(token or "target", { name = "Wolf", level = 60, attackable = true }) end
local function empty(one, note)
	falsy(one.kit.all:IsVisible(), note)
	for _, option in ipairs({ "casting", "text", "texture", "duration", "notInterruptible" }) do isNil(one:Get(option), (note or "") .. " " .. option) end
	eq(one:Get("sign"), true, note)
	eq(time(one), "", note)
end

describe("a bar that follows a unit", function()
	before_boot(load)

	it("shows a cast and a channel, hidden or not", function()
		enemy()
		local one = make()
		for _, secret in ipairs({ false, true }) do
			for _, channel in ipairs({ false, true }) do
				cast("target", { secret = secret, channel = channel, notInterruptible = true, text = "Fireball!" })
				Casts.Give(one, "target")
				local note = tostring(secret) .. " " .. tostring(channel)
				eq(one:Get("casting"), channel and "channel" or "cast", note)
				eq(name(one), "Fireball!", note)
				eq(time(one), "3.0", note)
				eq(Mock.Look(one.kit.timer).timerDirection, channel and 1 or 0, note)
				isDyed(one, "plate-cast-locked", note)
				eq(sign(one), "lock", note)
			end
		end
		cast("target", { notInterruptible = "unknown" })
		Casts.Give(one, "target")
		eq(sign(one), "help")
		deepEq(Mock.errors, {})
	end)

	it("has no sign for yourself and for who cannot be attacked, and one where it is not known", function()
		cast("player")
		eq(Casts.Read("player").sign, false)
		Mock.Unit("target", { name = "Bbbb", level = 60, attackable = false })
		cast("target")
		eq(Casts.Read("target").sign, false)
		enemy()
		eq(Casts.Read("target").sign, true)
		_G.UnitCanAttack = function() return Mock.Secret(false) end
		eq(Casts.Read("target").sign, true)
	end)

	it("leaves nothing when the cast is done, stopped or interrupted, in any order of the events", function()
		enemy()
		local one = make()
		Casts.Follow(one, "target")
		empty(one, "at first")
		local endings = {
			{ "UNIT_SPELLCAST_STOP" }, { "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_STOP" }, { "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_INTERRUPTED" },
			{ "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_STOP" }, { "UNIT_SPELLCAST_CHANNEL_STOP", channel = true },
		}
		for i, ending in ipairs(endings) do
			for _, late in ipairs({ false, true }) do
				cast("target", { channel = ending.channel, secret = i % 2 == 0 })
				Mock.Fire(ending.channel and "UNIT_SPELLCAST_CHANNEL_START" or "UNIT_SPELLCAST_START", "target")
				eq(name(one), "Fireball")
				Mock.Advance(1)
				if not late then Mock.Cast("target") end
				for _, event in ipairs(ending) do Mock.Fire(event, "target") end
				-- the game may still answer of the cast while it tells that it ended
				if late then
					Mock.Cast("target")
					Mock.NextFrame()
				end
				empty(one, "ending " .. i)
			end
		end
	end)

	it("goes on when another spell fails during the cast", function()
		local one = make()
		Casts.Follow(one, "player")
		cast("player")
		Mock.Fire("UNIT_SPELLCAST_START", "player")
		Mock.Advance(1)
		Mock.Fire("UNIT_SPELLCAST_FAILED", "player", "Cast-2", 116)
		Mock.Advance(.5)
		eq(name(one), "Fireball")
		eq(time(one), "1.5")
	end)

	it("counts again when the cast is delayed, also with the same object of the client", function()
		enemy()
		local one = make()
		local mine = cast("target")
		local object = C_DurationUtil.CreateDuration()
		object:SetTimeFromStart(GetTime(), 3)
		_G.UnitCastingDuration = function() return object end
		Casts.Follow(one, "target")
		local calls = 0
		hooksecurefunc(one.kit.timer, "SetTimerDuration", function() calls = calls + 1 end)
		Mock.Advance(1)
		mine.finish = mine.finish + 500
		object:SetTimeFromStart(GetTime() - 1, 3.5)
		Mock.Fire("UNIT_SPELLCAST_DELAYED", "target")
		eq(calls, 1)
		eq(time(one), "2.5")
	end)

	it("follows whether it can be interrupted during the cast, and keeps what the addon says of its own interrupt", function()
		enemy()
		local one = make({ cooling = true })
		Casts.Follow(one, "target")
		local it_ = cast("target")
		Mock.Fire("UNIT_SPELLCAST_START", "target")
		eq(sign(one), "timer")
		it_.notInterruptible = true
		Mock.Fire("UNIT_SPELLCAST_NOT_INTERRUPTIBLE", "target")
		eq(sign(one), "lock")
		it_.notInterruptible = false
		Mock.Fire("UNIT_SPELLCAST_INTERRUPTIBLE", "target")
		eq(sign(one), "timer")
		one:Set("cooling", false)
		eq(sign(one), "front_hand")
	end)

	it("shows what the next target does, not the one before", function()
		enemy()
		local one = make()
		Casts.Follow(one, "target")
		cast("target", { name = "Fireball" })
		Mock.Fire("UNIT_SPELLCAST_START", "target")
		cast("target", { name = "Heal", channel = true })
		Mock.Fire("PLAYER_TARGET_CHANGED")
		eq(name(one), "Heal")
		eq(one:Get("casting"), "channel")
		Mock.Cast("target")
		Mock.Fire("PLAYER_TARGET_CHANGED")
		empty(one)
	end)

	it("hears nothing of another unit, and of another focus", function()
		enemy("focus")
		local one = make()
		Casts.Follow(one, "focus")
		cast("focus")
		Mock.Fire("UNIT_SPELLCAST_START", "target")
		empty(one)
		Mock.Fire("PLAYER_FOCUS_CHANGED")
		eq(name(one), "Fireball")
	end)

	it("leaves nothing of a unit that is gone without a word", function()
		enemy()
		local one = make()
		cast("target")
		Casts.Follow(one, "target")
		Mock.Advance(1)
		Mock.Cast("target")
		Mock.Advance(.7)
		empty(one)
		eq(Mock.PendingTimers(), 0, "nobody looks at an empty bar")
	end)

	it("ends when it is told to, when it follows another, and when it is released", function()
		enemy()
		enemy("focus")
		local one = make()
		cast("target")
		Casts.Follow(one, "target")
		Casts.Leave(one)
		empty(one, "left")
		Mock.Fire("UNIT_SPELLCAST_START", "target")
		empty(one, "left")
		Casts.Follow(one, "target")
		Casts.Follow(one, "focus")
		empty(one, "another")
		Mock.Fire("UNIT_SPELLCAST_START", "target")
		empty(one, "another")
		Casts.Follow(one, "target")
		one:Release()
		local again = make({ casting = "cast", text = "Mine" })
		eq(again, one, "the same object")
		Mock.Fire("UNIT_SPELLCAST_DELAYED", "target")
		Mock.Advance(1)
		eq(name(again), "Mine")
		Casts.Leave(again)
		eq(name(again), "Mine", "it followed for another use")
		deepEq(Mock.errors, {})
	end)

	it("is empty on a client that has none of the calls", function()
		enemy()
		for _, call in ipairs({ "UnitCastingInfo", "UnitChannelInfo" }) do Mock.Remove(call) end
		local one = make()
		Casts.Follow(one, "target")
		empty(one)
		deepEq(Mock.errors, {})
	end)
end)
