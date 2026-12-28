-- Part 17: combat, secure frames and protected calls. Ideas from Azeroth Threatwarden (Tests/mock/76_secure.lua), same owner,
-- GPL-3.0.
--
-- Imitates: InCombatLockdown, PLAYER_REGEN_DISABLED and PLAYER_REGEN_ENABLED, the template SecureActionButtonTemplate, and what
-- a protected call does in combat: nothing, and ADDON_ACTION_BLOCKED inside the call; IsProtected. Facts K1 to K8 of
-- docs/client-facts.md.
--
-- A protected call in combat also makes the test fail, as an error would.
--
-- Gives the tests:
--   Mock.EnterCombat()    PLAYER_REGEN_DISABLED, then the lockdown (K1)
--   Mock.LeaveCombat()    no lockdown, then PLAYER_REGEN_ENABLED
--   Mock.AllowBlocked()   this test wants a protected call to be refused: it does not fail for it
--   Mock.blocked          every call that was refused: { addon, call }
local Mock, G, H = ...
local lua = H.lua
local ipairs, error = lua.ipairs, lua.error

local ui = Mock.ui
local records = ui.records

local function set(words)
	local out = {}
	for word in lua.string.gmatch(words, "%S+") do out[word] = true end
	return out
end

-- K5: the methods the documentation of the client marks as protected, of those the mock client has; and SetAttribute.
local PROTECTED = set([[
	EnableMouse EnableMouseWheel EnableKeyboard SetPoint SetAllPoints ClearAllPoints SetSize SetWidth SetHeight SetParent
	SetScale Show Hide SetShown Raise Lower SetClampedToScreen SetClampRectInsets SetHitRectInsets SetFrameLevel
	SetFrameStrata SetHyperlinksEnabled SetToplevel StartMoving StartSizing StopMovingOrSizing SetAttribute SetEnabled Enable
	Disable RegisterForClicks SetScrollChild SetVerticalScroll Clear SetCooldownFromDurationObject
]])
-- K4: refused in combat on every frame.
local RESTRICTED = set("SetPropagateKeyboardInput")

local lockdown = false
local allowed = false
Mock.blocked = {}

function G.InCombatLockdown() return lockdown end

function Mock.EnterCombat()
	if lockdown then error("Mock.EnterCombat: already in combat", 2) end
	Mock.Fire("PLAYER_REGEN_DISABLED")
	lockdown = true
end
function Mock.LeaveCombat()
	if not lockdown then error("Mock.LeaveCombat: not in combat", 2) end
	lockdown = false
	Mock.Fire("PLAYER_REGEN_ENABLED")
end
function Mock.AllowBlocked() allowed = true end

-- K3: what a protected frame is inside of, or anchored to, is protected too.
local function guard(record, found)
	if found[record] then return end
	found[record] = true
	if record.parent then guard(records[record.parent], found) end
	for _, p in ipairs(record.points or {}) do
		if p.to then guard(records[p.to], found) end
	end
end
local secure = {}   -- the frames made protected
local function protected(record)
	local found = {}
	for _, one in ipairs(secure) do guard(one, found) end
	return found[record] or false
end

-- K8: whether the frame is protected, and whether it was made so.
function ui.Frame.methods.IsProtected(self)
	local record = ui.rec(self, "IsProtected")
	return protected(record), record.protected == true
end

function ui.blocked(record, method)
	if not lockdown then return false end
	if not (RESTRICTED[method] or (PROTECTED[method] and protected(record))) then return false end
	local call = (record.name or record.kind.name) .. ":" .. method .. "()"
	local addon = Mock.addonName or "Addon"
	Mock.blocked[#Mock.blocked + 1] = { addon = addon, call = call }
	if not allowed then
		Mock.Record("ADDON_ACTION_BLOCKED: " .. call .. " in combat (Mock.AllowBlocked() for a test that wants it)")
	end
	Mock.Fire("ADDON_ACTION_BLOCKED", addon, call)
	return true
end

ui.templates.SecureActionButtonTemplate = {
	type = "Button",
	create = function()
		if lockdown then
			error("CreateFrame: a secure frame made in combat: nobody knows what the client does (K6)", 3)
		end
	end,
	setup = function(record)
		record.protected = true
		secure[#secure + 1] = record
	end,
}
