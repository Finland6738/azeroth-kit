-- Motion: what the client has no animation for, and is drawn by a step at each frame: the line of a chart that draws itself (K3.27). Apart
-- from Motion.lua, which is at its limit and holds what the animations of the client move; it has its switch, the setting `animations`.
-- Lua 5.1. GPL-3.0. Written for the kit. After Motion.lua.
--
--   local moves = Kit.Motion.Wipe(region, seconds, slowing, step)   step(part) runs at each frame with the part that is done, from 0 to 1, for
--                                             `seconds`: at an even speed, or with `slowing` fast at first and softly at the end. The last
--                                             call is step(1), once: at the end, at EndWipe, or when the animations are turned off. With
--                                             the animations off, or `region` not seen, nothing is called and nothing moves (false)
--   Kit.Motion.EndWipe(region)                now at its end
--   Kit.Motion.DropWipe(region)               forgotten: no call any more
--
-- What a step draws is what the region ends with at 1, as in Motion.lua: nothing is left half way.
local _, ns = ...
local Kit = ns.Kit
local Client, Motion, Theme = Kit.Client, Kit.Motion, Kit.Theme

local running = {}   -- region -> { at, seconds, slowing, step }: only while it moves
local driver

local function arrive(region)
	local run = running[region]
	if not run then return end
	running[region] = nil
	Client.Call(run.step, 1)
end

-- A step may end or begin another: what runs now is listed first.
local function regions()
	local out = {}
	for region in pairs(running) do out[#out + 1] = region end
	return out
end

local function tick(_, elapsed)
	for _, region in ipairs(regions()) do
		local run = running[region]
		if run then
			run.at = run.at + elapsed
			local part = run.at / run.seconds
			if part >= 1 then
				arrive(region)
			else
				if run.slowing then part = 1 - (1 - part) ^ 3 end
				Client.Call(run.step, part)
			end
		end
	end
	if next(running) == nil then driver:Hide() end
end

local function onTheme(_, changed)
	if changed.animations and not Motion.On() then
		for _, region in ipairs(regions()) do arrive(region) end
	end
end

function Motion.Wipe(region, seconds, slowing, step)
	running[region] = nil
	if not (Motion.On() and region:IsVisible()) then return false end
	if not driver then
		driver = CreateFrame("Frame", nil, UIParent)
		driver:SetScript("OnUpdate", tick)
		Theme.Changed:Listen(driver, onTheme)
	end
	running[region] = { at = 0, seconds = seconds, slowing = slowing, step = step }
	driver:Show()
	return true
end

function Motion.EndWipe(region) arrive(region) end

function Motion.DropWipe(region) running[region] = nil end
