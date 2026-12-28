"""The sources of the media, pinned: repository, commit, path and SHA-256. Read by make_fonts.py, make_icons.py and Tests/test_media.py.

A source is read from tools/.cache/<folder>/<commit>/<name> (git-ignored); what is not there is downloaded from GitHub at that
commit. A file whose SHA-256 is not the one written here is refused, wherever it comes from. The layout of the cache is that of
the owner's addons, so their downloads can be copied into it.

Adapted from tools/make_script_fonts.py and tools/make_icons.py of Azeroth Accord, same owner, GPL-3.0.
"""
import hashlib
import os
import urllib.parse
import urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CACHE = os.path.join(ROOT, "tools", ".cache")

# folder of the cache -> (repository, commit)
ORIGINS = {
    "google-fonts": ("google/fonts", "968634d4d33dfa242e85beec3f738fbe5db237c4"),
    "material-symbols": ("google/material-design-icons", "10ecc14790612ca8fd164e3f4ffe9c16fc50d5b7"),
    "orbitron": ("theleagueof/orbitron", "13e6a5222aa6818d81c9acd27edd701a2d744152"),
}

SYMBOLS = "MaterialSymbolsRounded[FILL,GRAD,opsz,wght]"


def _google(folder, name, sha, cached=None):
    return ("google-fonts", f"ofl/{folder}/{name}", cached or name, sha)


# name -> (folder of the cache, path in the repository, name in the cache, SHA-256)
SOURCES = {
    "Outfit": _google("outfit", "Outfit[wght].ttf", "fc7287273e66929776e2ba54f144fe699080bec29f61bf649d70d871468aeade"),
    "Outfit-OFL": _google("outfit", "OFL.txt", "c676351bf8576b9aba743cd5eaa8c0e7ee0d51f805d720447b4df4ddb6a2e416", "Outfit-OFL.txt"),
    "JetBrainsMono": _google("jetbrainsmono", "JetBrainsMono[wght].ttf", "48715a42ec242c21e9f02692891e147d022299a52e48d5e413e1a942193ffeda"),
    "JetBrainsMono-OFL": _google("jetbrainsmono", "OFL.txt", "b2fe5e8987594e9ffd1d2ca52a2f5d73eb8335243893c5d6254b5ad69269591d", "JetBrainsMono-OFL.txt"),
    "AtkinsonHyperlegibleNext": _google("atkinsonhyperlegiblenext", "AtkinsonHyperlegibleNext[wght].ttf",
                                        "5a455d1cfa099b601ab70751bb9673e8fe1854dc4500c80e1a220d0d75e31745"),
    "AtkinsonHyperlegibleNext-OFL": _google("atkinsonhyperlegiblenext", "OFL.txt", "aca6a428580965d2297d1b718042dd427c2a9443ece3b0d02d758e161e0c4030",
                                            "AtkinsonHyperlegibleNext-OFL.txt"),
    "RobotoCondensed": _google("robotocondensed", "RobotoCondensed[wght].ttf", "dace262afcee68a5276f200d8026c57221735c0118ab5fda8c2c0d3dc409a8d0"),
    "RobotoCondensed-OFL": _google("robotocondensed", "OFL.txt", "0e4cc6ece88573545be2ed25835363662a6182ba4a4c1b5c8feda52add30e8a6",
                                   "RobotoCondensed-OFL.txt"),
    "NotoSans": _google("notosans", "NotoSans[wdth,wght].ttf", "bfb7bb691513f12e734dc346c03a03f784912432d7e3fa8e56efcf906fe86b3d"),
    "NotoSans-OFL": _google("notosans", "OFL.txt", "cee9892f9f0cc8fe882c9e9537ee6a89621d86ee7ceaf70b02e2b2b1c25c061a", "NotoSans-OFL.txt"),
    "NotoSansKR": _google("notosanskr", "NotoSansKR[wght].ttf", "194018e6b2b293a7964f037b25c0249ce1418bc9ab3c971060a03aa57861e252"),
    "NotoSansKR-OFL": _google("notosanskr", "OFL.txt", "1c05c68c34f9708415aada51f17e1b0092d2cea709bf4a94cd38114f9e73d7d9", "NotoSansKR-OFL.txt"),
    "NotoSansSC": _google("notosanssc", "NotoSansSC[wght].ttf", "a3041811a78c361b1de50f953c805e0244951c21c5bd412f7232ef0d899af0da"),
    "NotoSansSC-OFL": _google("notosanssc", "OFL.txt", "1c05c68c34f9708415aada51f17e1b0092d2cea709bf4a94cd38114f9e73d7d9", "NotoSansSC-OFL.txt"),
    "NotoSansTC": _google("notosanstc", "NotoSansTC[wght].ttf", "864727d210d54f2537bbe23b3a839436c3992af72de9322af5270897246bd44f"),
    "NotoSansTC-OFL": _google("notosanstc", "OFL.txt", "1c05c68c34f9708415aada51f17e1b0092d2cea709bf4a94cd38114f9e73d7d9", "NotoSansTC-OFL.txt"),
    "NotoSansJP": _google("notosansjp", "NotoSansJP[wght].ttf", "c2f3b4d463500a2ddcd3849cded1fceeb9fd6d1c32e6cbecd568453ba50fc68f"),
    "NotoSansJP-OFL": _google("notosansjp", "OFL.txt", "1c05c68c34f9708415aada51f17e1b0092d2cea709bf4a94cd38114f9e73d7d9", "NotoSansJP-OFL.txt"),
    "Orbitron": ("orbitron", "Orbitron Bold.ttf", "Orbitron Bold.ttf", "ed4acd72c6ef9ff4d1a2558ba72f2b85b411830a8aa2eb59f1c20b3a1127990c"),
    "Orbitron-OFL": ("orbitron", "Open Font License.markdown", "Open Font License.markdown", "e0dcb396bc35a553c0d7bd8e471434444834f2d3afe91cf40aab1dffe6a75ac1"),
    "symbols-font": ("material-symbols", f"variablefont/{SYMBOLS}.ttf", SYMBOLS + ".ttf", "7e74e36533ccee12c2b81e75bfcf3ccf123d3bb7e7e46d65d94445f23db0c97c"),
    "symbols-codepoints": ("material-symbols", f"variablefont/{SYMBOLS}.codepoints", SYMBOLS + ".codepoints",
                           "a7404d9e5a1b63f496cf05ace45d386075886b5a7f123fba9f29527cb6006fde"),
    "symbols-LICENSE": ("material-symbols", "LICENSE", "LICENSE", "58d1e17ffe5109a7ae296caafcadfdbe6a7d176f0bc4ab01e12a689b0499d8bd"),
}


class Missing(Exception):
    """A source is not in the cache and may not be downloaded."""


def cached_path(key, cache=CACHE):
    origin, _, name, _ = SOURCES[key]
    return os.path.join(cache, origin, ORIGINS[origin][1], name)


def url(key):
    origin, path, _, _ = SOURCES[key]
    repository, commit = ORIGINS[origin]
    return f"https://raw.githubusercontent.com/{repository}/{commit}/{urllib.parse.quote(path)}"


def write(path, data):
    """Writes the bytes in one step: a stop in the middle leaves the old file."""
    os.makedirs(os.path.dirname(path), exist_ok=True)
    temporary = path + ".part"
    with open(temporary, "wb") as f:
        f.write(data)
    os.replace(temporary, path)


def fetch(key, cache=CACHE, download=True):
    """The bytes of a source, with the recorded SHA-256."""
    want = SOURCES[key][3]
    path = cached_path(key, cache)
    if os.path.isfile(path):
        with open(path, "rb") as f:
            data = f.read()
        if hashlib.sha256(data).hexdigest() == want:
            return data
    if not download:
        raise Missing(f"{key} is not in the cache ({os.path.basename(path)})")
    print(f"downloading {url(key)}")
    request = urllib.request.Request(url(key), headers={"User-Agent": "kit-make-media"})
    with urllib.request.urlopen(request, timeout=300) as response:
        data = response.read()
    got = hashlib.sha256(data).hexdigest()
    if got != want:
        raise SystemExit(f"{key}: SHA-256 {got} is not the recorded {want}")
    write(path, data)
    return data


def licence_text(data):
    """A licence as it is committed: its words, with LF line ends."""
    return data.replace(b"\r\n", b"\n")


def arguments(description, argv=None):
    """The options every maker has: where the files go and where the sources are."""
    import argparse

    parser = argparse.ArgumentParser(description=description)
    parser.add_argument("--out", default=ROOT, help="folder that gets Media/ and UI/ (default: the repository)")
    parser.add_argument("--cache", default=CACHE, help="folder of the downloaded sources (default: tools/.cache)")
    parser.add_argument("--offline", action="store_true", help="never download: fail when a source is not in the cache")
    parser.add_argument("names", nargs="*", help="only these (default: all)")
    return parser.parse_args(argv)
