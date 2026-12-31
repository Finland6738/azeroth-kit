-- The wait of a chart for its data: the words of the addon (the key KIT_LOADING) and, under them, a bar. With `progress`, from 0 to 1, a
-- Progress that far; without it a Placeholder as large as the bar, which is stronger and weaker while the animations are on. Lua 5.1. GPL-3.0.
-- It is a part a chart holds, not a component: the chart says `loading`, and keeps its own title. After ChartGround.lua.
--
--   Kit.ChartWait.Options(more)                       adds to `more` the options of a chart that can wait, and gives it
--   local wait = Kit.ChartWait.New(owner)             once, in `build`
--   wait:Show(width, height, top, progress, quiet)    in the middle of what is under `top` points of the chart; `quiet`: without the words,
--                                                     for a small chart
--   wait:Hide()                                       what it holds is released
local _, ns = ...
local Kit = ns.Kit
local D, Class, Settings, Theme, Widgets = Kit.ThemeData, Kit.Class, Kit.Settings, Kit.Theme, Kit.Widgets
local shown = Kit.ChartData.Shown

local Wait = Class.New("ChartWait")
Kit.ChartWait = Wait

local SM = D.space.sm
local BAR = 220          -- the width of the bar, as on the drawing the owner approved

function Wait.Options(more)
	-- the client draws a value it hides by itself
	more.progress = { kind = "number", least = 0, most = 1, hidden = true }
	return more
end

function Wait.New(owner)
	local words = owner:CreateFontString(nil, "ARTWORK")
	Theme.Font(words, "body-small")
	words:SetWordWrap(true)
	words:SetJustifyH("CENTER")
	words:Hide()
	return Class.Object(Wait, { owner = owner, words = words })
end

local function release(self, name)
	local one = self[name]
	self[name] = nil
	if one then one:Release() end
end

function Wait:Show(width, height, top, progress, quiet)
	local owner, words = self.owner, self.words
	local size = owner.kit.options.size
	local wide = math.max(math.min(BAR, width), 1)
	local bar
	if progress ~= nil then
		release(self, "skeleton")
		self.bar = self.bar or Widgets.Progress(owner, { token = "control-active", max = 1 })
		self.bar:Set({ value = progress, width = wide, size = size })
		bar = self.bar
	else
		release(self, "bar")
		self.skeleton = self.skeleton or Widgets.Placeholder(owner, {})
		self.skeleton:Set({ width = wide })
		bar = self.skeleton
	end

	local said
	if not quiet then said = Settings.Text("KIT_LOADING") end
	words:SetShown(shown(said))
	Theme.Font(words, "body-small", size)
	Theme.Text(words, "text-2")
	words:SetWidth(math.max(width, 1))
	Theme.SetText(words, said)

	local _, high = bar:GetSize()
	local above = shown(said) and select(2, words:GetFont()) + SM or 0
	local y = top + math.max((height - top - above - high) / 2, 0)
	words:ClearAllPoints()
	words:SetPoint("TOP", owner, "TOPLEFT", width / 2, -y)
	bar:ClearAllPoints()
	bar:SetPoint("TOP", owner, "TOPLEFT", width / 2, -y - above)
end

function Wait:Hide()
	self.words:Hide()
	Theme.SetText(self.words, nil)
	release(self, "bar")
	release(self, "skeleton")
end
