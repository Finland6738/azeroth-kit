"""Measures the theme engine: the memory of one copy of the kit's interface, and the time to paint 2,000 objects again. Run by hand; some
seconds. It is not a test: the numbers are of this computer.

  python -X utf8 Tests/measure_theme.py

It is Lua 5.1, 64-bit (lupa), and not the game. The objects are stand-ins whose methods do nothing: what the game takes to paint is not
counted, and only the game can say it. The time is the least and the middle of many turns, so that another program does not count.
"""
import statistics
import time

from lupa import lua51

from test_ui_files import files, read

STAND_INS = b"""
local plain = xpcall   -- the game's gives the other arguments to the function
function xpcall(fn, handler, ...)
	local given, n = { ... }, select("#", ...)
	return plain(function() return fn(unpack(given, 1, n)) end, handler)
end
function geterrorhandler() return function(message) error(message, 0) end end
function issecretvalue() return false end
function GetPhysicalScreenSize() return 1920, 1080 end
function CreateColor(r, g, b, a) return { r = r, g = g, b = b, a = a } end
local function nothing() end
local Widget = {}
for name in ([[SetVertexColor SetTextColor SetTexture SetTextureSliceMargins SetTextureSliceMode SetSnapToPixelGrid SetTexelSnappingBias
	SetAllPoints SetPoint ClearAllPoints SetHeight SetWidth SetShown SetBlendMode SetShadowColor SetShadowOffset SetGradient SetFontObject
	SetScript SetText SetFont RegisterEvent SetAlpha SetTexCoord]]):gmatch("%S+") do Widget[name] = nothing end
Widget.__index = Widget
local function new() return setmetatable({}, Widget) end
Widget.CreateTexture, Widget.CreateFontString = new, new
function Widget:GetEffectiveScale() return 1 end
function Widget:GetAlpha() return 1 end
function Widget:GetObjectType() return "Frame" end
function Widget:GetParent() return UIParent end
function Widget:GetFont() return "Fonts\\\\FRIZQT__.TTF", 12, "" end
local Frame = {}   -- a frame has no colour of its own
for name, method in pairs(Widget) do Frame[name] = name ~= "SetVertexColor" and name ~= "SetTextColor" and method or nil end
Frame.__index = Frame
function CreateFrame() return setmetatable({}, Frame) end
CreateFont, UIParent = new, CreateFrame()
STANDARD_TEXT_FONT = "Fonts\\\\FRIZQT__.TTF"
GameFontNormal = new()

local saved = {}
local function addon() return { KitSettings = { name = "Example Addon", prefix = "ExampleAddon", path = "Interface\\\\AddOns\\\\ExampleAddon\\\\Libs\\\\AzerothKit\\\\",
	get = function(key) return saved[key] end, set = function(key, value) saved[key] = value end, watch = nothing, text = nothing } } end
ns, second = addon(), addon()
function memory()
	collectgarbage() collectgarbage()
	return collectgarbage("count")
end
function load(source, name, space) assert(loadstring(source, name))("ExampleAddon", space) end
"""

# A mix like that of a full window: 2,000 calls, of every kind.
SCENE = b"""
local Theme, objects = ns.Kit.Theme, {}
local tokens = { "surface-1", "surface-2", "accent", "border", "text-1", "success", "warning", "danger", "neon", "outline" }
local function keep(object) objects[#objects + 1] = object return object end
for i = 1, 700 do keep(Theme.Tint(UIParent:CreateTexture(), tokens[i % 10 + 1])) end
for i = 1, 300 do keep(Theme.Tint(Theme.Shape(UIParent:CreateTexture(), "fill", "card"), tokens[i % 10 + 1])) end
for i = 1, 700 do
	local text = keep(Theme.Text(Theme.Font(UIParent:CreateFontString(), "body-medium"), tokens[i % 10 + 1]))
	Theme.SetText(text, "Text")
end
for i = 1, 50 do Theme.SetText(keep(Theme.Font(UIParent:CreateFontString(), "title-medium")), "Title") end
for i = 1, 100 do keep(Theme.GameText(UIParent:CreateFontString(), i % 9 / 9, .5, .8)) end
for i = 1, 50 do keep(Theme.Gradient(UIParent:CreateTexture(), "grad-1", "grad-2")) end
for i = 1, 100 do keep(Theme.Edge(UIParent, i % 2 == 0 and "field" or "card", "outline")) end
held = objects
return #objects
"""


def main():
    lua = lua51.LuaRuntime(encoding=None)
    lua.execute(STAND_INS)
    g = lua.globals()
    before = start = g.memory()

    def load(path, addon, space):
        g.load(read(path).encode(), b"@Interface/AddOns/" + addon + b"/Libs/AzerothKit/" + path.encode(), space)

    print("The memory of one copy, in KB, file by file:")
    for path in files():
        load(path, b"ExampleAddon", g.ns)
        now = g.memory()
        print(f"  {path:24} {now - before:7.1f}")
        before = now
    print(f"  {'one copy':24} {before - start:7.1f}")
    for path in files():
        load(path, b"SecondAddon", g.second)
    print(f"  {'the copy of a 2nd addon':24} {g.memory() - before:7.1f}   (one Lua for all the addons: the texts are there already)")
    before = g.memory()
    count = lua.execute(SCENE)
    print(f"{count} objects painted: {g.memory() - before:.1f} KB more, their stand-ins with them")
    choose = lua.eval(b"function(key, value) ns.Kit.Settings.Set(key, value) end")
    for key, values in {b"theme": (b"aurora", b"comet", b"nebula"), b"palette": (b"red-green", b"standard"),
                        b"highContrast": (True, False), b"textSize": (115, 100), b"scale": (110, 100)}.items():
        times = []
        for turn in range(60):
            begun = time.perf_counter()
            choose(key, values[turn % len(values)])
            times.append((time.perf_counter() - begun) * 1000)
        print(f"  another {key.decode():13} least {min(times):6.2f} ms, middle {statistics.median(times):6.2f} ms")


if __name__ == "__main__":
    main()
