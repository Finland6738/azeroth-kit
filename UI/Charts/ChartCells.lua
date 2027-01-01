-- The numbers of a heatmap: the ends of its scale, how strong a value is between them, which cells are drawn when there is less room than cells,
-- and which one is under a point. Plain tables, nothing on the screen. Lua 5.1. GPL-3.0. Written for the kit. After ChartData.lua.
--
--   local least, most = Kit.ChartCells.Range(columns, rows)   of all the values; nothing when there is none. `columns` are those of
--                                                             ChartData.Series, `rows` how many series there are
--   local low, high = Kit.ChartCells.Ends(least, most, min, max)   the two ends of the colour: `min` and `max` when said, else zero and the
--                                                             greatest, or the least when it is under zero
--   local strength = Kit.ChartCells.Strength(value, low, high)     from 0 to 1
--   local step = Kit.ChartCells.Step(n, room)                 how many of the n go in one cell when they have `room` points
--   local w, t, side, across, down = Kit.ChartCells.Fit(n, rows, wide, tall)   the largest square cells of a grid of `n` columns and `rows` rows
--                                                             in that room: how wide and how high the grid is, the side of a cell, and how
--                                                             many columns and rows go in one
--   local grid = Kit.ChartCells.Grid(columns, rows, across, down)  the cells that are drawn, by rows from the top: { c, r, wide, tall, value,
--                                                             column, row }, each made of `across` x and `down` rows. Its value is the one
--                                                             furthest from zero of those it holds, `column` and `row` say which it was
--   local cell, i = Kit.ChartCells.At(grid, x, y, wide, tall) the cell under a point of a drawing of that size, from its lower left corner
local _, ns = ...
local Kit = ns.Kit

local Cells = {}
Kit.ChartCells = Cells

local LEAST = 3                          -- the narrowest cell that is drawn alone

function Cells.Range(columns, rows)
	local least, most
	for _, column in ipairs(columns) do
		for r = 1, rows do
			local value = column.values[r]
			if value then
				least, most = math.min(least or value, value), math.max(most or value, value)
			end
		end
	end
	return least, most
end

function Cells.Ends(least, most, min, max)
	local low = min or math.min(least, 0)
	local high = max or math.max(most, 0)
	return low, math.max(high, low)
end

function Cells.Strength(value, low, high)
	-- the two ends the same: what is over them is the greatest there is, the rest the least
	if high <= low then return value > low and 1 or 0 end
	-- halves first: two values near the ends of what a number holds have a difference it does not hold
	return math.min(math.max((value / 2 - low / 2) / (high / 2 - low / 2), 0), 1)
end

function Cells.Step(n, room)
	return math.max(math.ceil(n * LEAST / math.max(room, 1)), 1)
end

-- A cell that holds fewer than the others, at the end of a row or of the grid, has its square too.
function Cells.Fit(n, rows, wide, tall)
	local across, down = Cells.Step(n, wide), Cells.Step(rows, tall)
	local line, high = math.ceil(n / across), math.ceil(rows / down)
	local side = math.min(wide / line, tall / high)
	return line * side, high * side, side, across, down
end

function Cells.Grid(columns, rows, across, down)
	local n = #columns
	local grid = { columns = n, rows = rows, across = across, down = down, line = math.ceil(n / across), high = math.ceil(rows / down) }
	for r = 1, rows, down do
		for c = 1, n, across do
			local cell = { c = c, r = r, wide = math.min(across, n - c + 1), tall = math.min(down, rows - r + 1), column = c, row = r }
			for i = c, c + cell.wide - 1 do
				local values = columns[i].values
				for k = r, r + cell.tall - 1 do
					local value = values[k]
					if value and (not cell.value or math.abs(value) > math.abs(cell.value)) then
						cell.value, cell.column, cell.row = value, i, k
					end
				end
			end
			grid[#grid + 1] = cell
		end
	end
	return grid
end

function Cells.At(grid, x, y, wide, tall)
	if x < 0 or y < 0 or x > wide or y > tall or grid.columns == 0 or grid.rows == 0 then return end
	local c = math.min(math.floor(x / wide * grid.line), grid.line - 1)
	local r = math.min(math.floor((tall - y) / tall * grid.high), grid.high - 1)
	local i = r * grid.line + c + 1
	return grid[i], i
end
