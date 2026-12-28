-- Each movement of ns.Kit.Motion on a thing of its own, with a button that starts it again. With the setting *animations* off, all of
-- them are at their end at once: what goes to another place or another angle is seen there, and the rest shows nothing. So that a jump is not
-- taken for a movement, each says beside its button what the kit answered at the last press: whether something moves.
local _, ns = ...
local Motion, Theme = ns.Kit.Motion, ns.Kit.Theme
local Parts, Look, L = ns.Parts, ns.Look, ns.L

local WIDTH, HEIGHT = 256, 190

-- A cell with a title, a button that starts the movement, and a stage where its thing is.
local function cell(content, i, key, start)
	local frame = CreateFrame("Frame", nil, content)
	frame:SetSize(WIDTH, HEIGHT)
	frame:SetPoint("TOPLEFT", (i - 1) % 3 * WIDTH, -math.floor((i - 1) / 3) * HEIGHT)
	local name = Parts.label(frame, "title-small", "text-1", WIDTH - 16)
	name:SetPoint("TOPLEFT", 8, -8)
	name:SetText(L["MOTION_" .. key])
	local answer = Parts.label(frame, "label-medium", "text-2", WIDTH - 152)
	answer:SetPoint("BOTTOMLEFT", 136, 17)
	local button = Parts.button(frame, L["AGAIN"], 120, 24, function()
		answer:SetText(start(frame) and L["MOTION_MOVES"] or L["MOTION_AT_ONCE"])
	end)
	button:SetPoint("BOTTOMLEFT", 8, 12)
	frame.button, frame.answer = button, answer
	return frame
end

local function thing(parent, width, height, kind)
	local one = CreateFrame("Frame", nil, parent)
	one:SetSize(width, height)
	one:SetPoint("CENTER", 0, 4)
	Parts.ground(one, kind or "card", "surface-3", "accent")
	return one
end

local function samples(content)
	local out = {}

	local fade = cell(content, 1, "fade", function(self)
		return Motion.FadeOut(self.thing, "slow", function(region) Motion.FadeIn(region, "slow") end)
	end)
	fade.thing = thing(fade, 140, 70)

	local rise = cell(content, 2, "rise", function(self)
		self.thing:Hide()
		return Motion.Rise(self.thing)
	end)
	rise.thing = thing(rise, 140, 70)

	local slide
	slide = cell(content, 3, "slide", function(self)
		local right = not self.right
		self.right = right
		return Motion.Slide(self.thing, right and 120 or -120, 0, function()
			self.thing:ClearAllPoints()
			self.thing:SetPoint("LEFT", self, "LEFT", right and 160 or 40, 4)
		end)
	end)
	slide.thing = CreateFrame("Frame", nil, slide)
	slide.thing:SetSize(40, 40)
	slide.thing:SetPoint("LEFT", slide, "LEFT", 40, 4)
	Parts.ground(slide.thing, "switch", "control-active", nil, 40)

	local press = cell(content, 4, "press", function(self)
		C_Timer.After(0.5, function() Motion.Release(self.thing) end)
		return Motion.Press(self.thing)
	end)
	press.thing = thing(press, 140, 48, "card")
	press.thing:EnableMouse(true)
	press.thing:SetScript("OnMouseDown", function(self) Motion.Press(self) end)
	press.thing:SetScript("OnMouseUp", function(self) Motion.Release(self) end)

	local pulse = cell(content, 5, "pulse", function(self)
		self.on = not self.on
		if self.on then Motion.Pulse(self.thing) else Motion.StopPulse(self.thing) end
		return self.on and Motion.On()
	end)
	pulse.thing = thing(pulse, 140, 40)

	local rotate = cell(content, 6, "rotate", function(self)
		self.turned = not self.turned
		return Motion.Rotate(self.thing, self.turned and math.pi or 0)
	end)
	rotate.thing = rotate:CreateTexture(nil, "ARTWORK")
	rotate.thing:SetPoint("CENTER", 0, 4)
	Parts.dress(rotate.thing, "expand_more", 48)
	Theme.Tint(rotate.thing, "text-1")

	for i, one in ipairs({ fade, rise, slide, press, pulse, rotate }) do out[i] = one end
	return out
end

Look.Add("motion", function(content)
	ns.MotionSamples = samples(content)
	local said = Parts.label(content, "body-medium", "text-2", 700)
	said:SetPoint("TOPLEFT", 8, -2 * HEIGHT - 12)
	local was
	return function()
		local on = Theme.Now("animations")
		if on ~= was then   -- what was answered before is not true any more
			was = on
			for _, sample in ipairs(ns.MotionSamples) do sample.answer:SetText("") end
		end
		said:SetText(L["ANIMATIONS"]:format(on and L["ON"] or L["OFF"]) .. (on and "" or "\n" .. L["MOTION_OFF"]))
		return 2 * HEIGHT + 100
	end
end)
