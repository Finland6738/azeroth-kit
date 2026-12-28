-- The base of the components: what is dragged (`draggable` of ADR 0006, point 5): the line of a slider, the thumb of what scrolls. Lua 5.1.
-- GPL-3.0. Written for the kit, from the drag that ends when what is held is hidden or the button is let go of Azeroth Unspoken
-- (UI/Widgets/Controls.lua), same owner, GPL-3.0. After Client.lua.
--
--   Kit.Drag.Start(handle, step, finish)   step(handle) at each frame while the left button is held, finish(handle) once at the end
--   Kit.Drag.Stop(handle)                  the drag ends now, if there is one: call it when the handle is hidden, released or disabled
--   Kit.Drag.Going(handle)                 whether there is one
--
-- The functions receive the handle and are not made around it: one for all the handles of a component.
local _, ns = ...
local Kit = ns.Kit
local Client = Kit.Client

local Drag = {}
Kit.Drag = Drag

local steps, ends = setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" })

function Drag.Going(handle) return steps[handle] ~= nil end

function Drag.Stop(handle)
	if not steps[handle] then return end
	local finish = ends[handle]
	steps[handle], ends[handle] = nil, nil
	handle:SetScript("OnUpdate", nil)
	if finish then finish(handle) end
end

local function tick(handle)
	if not Client.MouseHeld("LeftButton") then return Drag.Stop(handle) end
	steps[handle](handle)
end

function Drag.Start(handle, step, finish)
	steps[handle], ends[handle] = step, finish
	handle:SetScript("OnUpdate", tick)
end
