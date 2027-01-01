-- The reports: a chart and a table in a window. They are made with the Kit of the core, so their theme, sizes, fonts, places and keys are
-- those of the whole addon.
local _, ns = ...
local core, Kit = ns.core, ns.Kit
local L, W = core.L, Kit.Widgets
local window, chart, fights

local function rows()
	return { { id = 1, fight = 1, damage = 320 }, { id = 2, fight = 2, damage = 410 }, { id = 3, fight = 3, damage = 280 } }
end

function core.ShowReports()
	if window then
		window:Open()
		return window, chart, fights
	end
	window = W.Window(UIParent, { id = "reports", title = L["REPORTS"], minWidth = 440, minHeight = 360 })
	local content = window:Content()
	chart = W.LineChart(content, { series = { { text = L["DAMAGE"], points = { 320, 410, 280 } } }, width = 380, height = 140 })
	chart:SetPoint("TOPLEFT")
	fights = W.Table(content, { id = "fights", width = 380, visibleRows = 3, rows = rows(), form = window:Form(),
		columns = { { id = "fight", title = L["FIGHT"] }, { id = "damage", title = L["DAMAGE"], align = "end" } } })
	fights:SetPoint("TOPLEFT", chart, "BOTTOMLEFT", 0, -12)
	return window, chart, fights
end

-- Everything goes back to the kit, to be used again: what the next report makes are the same frames.
function core.CloseReports()
	if not window then return end
	chart:Release()
	fights:Release()
	window:Release()
	window, chart, fights = nil, nil, nil
end
