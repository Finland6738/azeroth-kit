"""Measures what the font that follows the letters of a name costs (UI/Letters.lua, UI/ThemeText.lua). Run by hand; some seconds. It is not a
test: the numbers are of this computer.

  python -X utf8 Tests/measure_letters.py

It is Lua 5.1, 64-bit (lupa), and not the game, with the stand-ins of measure_theme.py: what the game takes to draw a text, or to read the
file of a font the first time, is not counted. A time is the least and the middle of many turns. "First" is in a new Lua each time.
"""
import statistics
import time

from lupa import lua51

from measure_theme import STAND_INS
from test_ui_files import files, read

NAMES = b"""
-- a thousand names, each another, of 6 to 9 letters taken from `letters`
function names(letters)
	local all, out = {}, {}
	for letter in letters:gmatch("[%z\\1-\\127\\194-\\244][\\128-\\191]*") do all[#all + 1] = letter end
	for i = 1, 1000 do
		local name = {}
		for k = 1, 6 + i % 4 do name[k] = all[(i * (k * 7 + 3) + k * k * 5 + math.floor(i / #all) * k) % #all + 1] end
		out[i] = table.concat(name)
	end
	return out
end
function prepare(letters)
	local Theme, Letters, list, texts = ns.Kit.Theme, ns.Kit.Letters, names(letters), {}
	for i = 1, 20 do texts[i] = Theme.Font(UIParent:CreateFontString(), "body-medium") end
	return function() for i = 1, 1000 do texts[i % 20 + 1]:SetText(list[i]) end end,
		function() for i = 1, 1000 do Theme.SetText(texts[i % 20 + 1], list[i]) end end,
		function() for i = 1, 1000 do Letters.Of(list[i]) end end
end
"""

ALPHABETS = {
    "usual, plain": "abcdefghijklmnoprstuvz",
    "usual, accents": "abcdeèéöüñçłşğ",
    "Cyrillic": "абвгдежзиклмнопрстуфя",
    "Korean": "가나다라마바사아자차카타파하온누리별",
    "Japanese, kana": "あいうえおかきくけこさしすせそー",
    "Chinese": "山水龙风云天地星月火木金土雨雪花",
}


def new():
    lua = lua51.LuaRuntime(encoding=None)
    lua.execute(STAND_INS)
    lua.globals().ns.KitSettings[b"alphabets"] = b"Interface\\AddOns\\ExampleAddon\\Libs\\AzerothKitAlphabets"
    for path in files():
        lua.globals().load(read(path).encode(), b"@" + path.encode(), lua.globals().ns)
    lua.execute(NAMES)
    return lua


def timed(fn):
    begun = time.perf_counter()
    fn()
    return (time.perf_counter() - begun) * 1000


def main():
    print("1,000 names in 20 texts, in ms: the least, and the middle in brackets")
    print(f"  {'':16} {'SetText alone':>16} {'first':>16} {'again':>16} {'reading alone':>16} {'KB once':>8}")
    for name, letters in ALPHABETS.items():
        runs = {"plain": [], "first": [], "again": [], "read": []}
        for _ in range(8):
            lua = new()
            plain, write, letters_of = lua.globals().prepare(letters.encode())
            runs["plain"] += [timed(plain) for _ in range(20)]
            before = lua.globals().memory()
            runs["first"].append(timed(write))
            more = lua.globals().memory() - before
            runs["again"] += [timed(write) for _ in range(20)]
            runs["read"] += [timed(letters_of) for _ in range(20)]
        print(f"  {name:16} " + " ".join(f"{min(one):7.2f} ({statistics.median(one):5.2f})" + " " for one in runs.values()) + f" {more:6.1f}")


if __name__ == "__main__":
    main()
