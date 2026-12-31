-- The bars of casts in the game, a part of /kitg units (UnitFrames.lua): what the player casts, under their own frame, and what their target casts, alone
-- under it. What only the game can say is noted while they run, for the report: what it hides of a cast, whether its bar and its text take the time
-- that it hides, and in what order it tells that a cast ends (V22 to V24 of docs/client-facts.md).
--
--   CastBars.Put(button, frame)   makes the two, on the button of the player's own frame
--   CastBars.Show(on)             shown or not, in a fight too
--   CastBars.Lines()              what was seen: in English, with no name of anybody nor of a spell
local _, ns = ...
local Kit = ns.Kit
local Casts, Client, Widgets = Kit.Casts, Kit.Client, Kit.Widgets

local CastBars = {}
ns.CastBars = CastBars

local APART = 30         -- between the two bars
local KEPT = 14          -- how many of the last events are written
local UNITS = { "player", "target" }
local EVENTS = { "START", "STOP", "FAILED", "INTERRUPTED", "DELAYED", "CHANNEL_START", "CHANNEL_UPDATE", "CHANNEL_STOP", "INTERRUPTIBLE", "NOT_INTERRUPTIBLE" }
local CALLS = { cast = { "UnitCastingInfo", "UnitCastingDuration", 8 }, channel = { "UnitChannelInfo", "UnitChannelDuration", 7 } }

local bars, saw, shown, probe = {}, {}, false, nil

local function kind(value)
	if Client.IsSecret(value) then return "hidden" end
	return value == nil and "nothing" or "readable"
end

-- What the game answers of the cast `unit` is making, and what takes it.
local function answers(unit, casting)
	local call = CALLS[casting]
	local said, duration = Client.Answers(call[1], unit), (Client.Ask(call[2], unit))
	local out = { casting .. ": name " .. kind(said[1]), "picture " .. kind(said[3]), "cannot be interrupted " .. kind(said[call[3]]), "duration " .. kind(duration) }
	if duration ~= nil then
		local ok, secret = pcall(function() return duration:HasSecretValues() end)
		out[#out + 1] = "its time " .. (not ok and "cannot be asked" or Client.IsSecret(secret) and "hidden, and so is whether it is" or secret and "hidden" or "readable")
		local kit = bars[unit].kit
		out[#out + 1] = "the bar " .. (kit.timer:IsShown() and "takes" or "REFUSES") .. " it"
		local words = kit.time:GetText()
		out[#out + 1] = "the time is " .. ((Client.IsSecret(words) or words ~= nil and words ~= "") and "written, " .. kind(words) or "NOT written")
	end
	if Client.IsSecret(said[call[3]]) then
		probe = probe or { bars[unit]:CreateTexture(), bars[unit]:CreateTexture() }
		probe[1]:Hide()
		probe[2]:Hide()
		local colour = Client.PaintEither(probe[1], said[call[3]], { 1, 0, 0 }, { 0, 1, 0 })
		out[#out + 1] = "a colour " .. (colour and "and " or "NOT, ") .. (Client.ShowEither(probe[1], probe[2], said[call[3]]) and "a sign" or "NOT a sign") .. " by it"
	end
	return table.concat(out, ", ")
end

-- An event of a cast: its name, with + when the game still answers that something is cast, and - when not.
local function heard(unit, event)
	local one = saw[unit]
	local casting = Casts.Kind(unit)
	one.events[#one.events + 1] = event .. (casting and "+" or "-")
	if #one.events > KEPT then table.remove(one.events, 1) end
	if not casting then return end
	-- after the bar was given it
	Client.NextFrame(function()
		if shown and Casts.Kind(unit) == casting then one[casting] = answers(unit, casting) end
	end)
end

function CastBars.Show(on)
	if not bars.player then return end
	shown = on
	for _, unit in ipairs(UNITS) do
		bars[unit]:SetShown(on)
		if on then Casts.Follow(bars[unit], unit) else Casts.Leave(bars[unit]) end
	end
end

function CastBars.Put(button, frame)
	for _, unit in ipairs(UNITS) do
		bars[unit], saw[unit] = Widgets.CastBar(button), { events = {} }
		for _, event in ipairs(EVENTS) do
			Client.ListenUnit("UNIT_SPELLCAST_" .. event, unit, saw[unit], function()
				if shown then heard(unit, event) end
			end)
		end
	end
	bars.player:Under(frame)
	bars.target:SetPoint("TOPLEFT", bars.player, "BOTTOMLEFT", 0, -APART)
	bars.target:SetPoint("TOPRIGHT", bars.player, "BOTTOMRIGHT", 0, -APART)
	CastBars.Show(false)
end

function CastBars.Lines()
	if not bars.player then return {} end
	local util, words = _G.C_DurationUtil, _G.C_StringUtil
	local out = { "the calls that write a time " .. (util and util.CreateDurationTextBinding and words and words.CreateNumericRuleFormatter and "are there" or "are NOT there") }
	for _, unit in ipairs(UNITS) do
		local one = saw[unit]
		local whose = unit == "player" and "your cast" or "the cast of your target"
		if not (one.cast or one.channel) then out[#out + 1] = whose .. ": none seen" end
		for _, casting in ipairs({ "cast", "channel" }) do
			if one[casting] then out[#out + 1] = whose .. ", " .. one[casting] end
		end
		if #one.events > 0 then out[#out + 1] = whose .. ", the last events (+ something is still cast): " .. table.concat(one.events, " ") end
	end
	return out
end
