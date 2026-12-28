"""Makes the gallery an addon of its own, as the tools want one: copies Gallery/ to an empty folder, with the licence of the
kit, one commit, and the local kit in place of the tag (there is no tag yet: `kit.py use`). Nothing of it is published.

Usage: python -X utf8 tools/gallery_addon.py <folder> [--install] [--addons <folder>]

In <folder> then: tools/kit.py test, check-addon, build-package, install-addon.
--install copies it in the AddOns folder of the game: --addons, else `addons` of [paths] in tools/local.ini of the kit.
"""
import argparse
import os
import re
import shutil
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import check_structure  # noqa: E402
import install_addon  # noqa: E402
import kit  # noqa: E402
import repo  # noqa: E402
import trial_addon  # noqa: E402  (a repository of one commit)

GALLERY = "Gallery"
TOC = "AzerothKitGallery/AzerothKitGallery.toc"
FAMILIES = re.compile(r"^# @families@.*$", re.M)
# Six copies of one font at the root of the gallery, each asked for the first time at another moment (FontTries.lua), with its licence.
MOMENTS = ("File", "Loaded", "Login", "World", "Later", "Report")
COPIES = tuple(("Media/Fonts/Outfit-Regular.ttf", f"AzerothKitGallery/Outfit-{moment}.ttf") for moment in MOMENTS) + (
    ("Media/Fonts/Outfit-OFL.txt", "AzerothKitGallery/Outfit-OFL.txt"),)


def files():
    """The files of Gallery/, those not yet committed too."""
    listed = repo.git(repo.KIT, "ls-files", "-z", "--cached", "--others", "--exclude-standard", "--", GALLERY).stdout
    return [p for p in listed.split("\0") if p and os.path.isfile(os.path.join(repo.KIT, p))]


def version():
    """What the report of the gallery says it was made of: "kit-<commit>", with "+changes" when the kit has some."""
    commit = repo.out(repo.KIT, "rev-parse", "--short", "HEAD", check=False) or "unknown"
    dirty = repo.out(repo.KIT, "status", "--porcelain", check=False)
    return f"kit-{commit}" + ("+changes" if dirty else "")


def with_families(toc, lists):
    """The .toc of the gallery with one line for each list of the families of the kit, in the order given."""
    lines = "\n".join("Libs\\AzerothKit\\" + path.replace("/", "\\") for path in lists)
    text, count = FAMILIES.subn(lambda _: lines, toc)
    if count != 1:
        raise repo.ToolError("the .toc of the gallery has no line # @families@")
    return text


def make(out):
    """The gallery as an addon in the folder `out`, with the kit fetched in it."""
    out = os.path.abspath(out)
    if os.path.isdir(out) and os.listdir(out):
        raise repo.ToolError(f"{out} is not empty")
    for path in files():
        target = os.path.join(out, *path.split("/")[1:])
        os.makedirs(os.path.dirname(target), exist_ok=True)
        shutil.copyfile(os.path.join(repo.KIT, *path.split("/")), target)
    shutil.copyfile(os.path.join(repo.KIT, "LICENSE"), os.path.join(out, "LICENSE"))
    for source, target in COPIES:
        shutil.copyfile(os.path.join(repo.KIT, *source.split("/")), os.path.join(out, *target.split("/")))
    toc = os.path.join(out, *TOC.split("/"))
    with open(toc, "rb") as f:
        data = f.read()
    text = with_families(data.decode("utf-8"), check_structure.lists(repo.KIT))
    kit.write_bytes(toc, text.replace(install_addon.VERSION, version()).encode("utf-8"))
    trial_addon.repository(out, "main")
    done = subprocess.run([sys.executable, "-I", "-X", "utf8", os.path.join(out, "tools", "kit.py"), "use", repo.KIT],
                          cwd=out, capture_output=True, encoding="utf-8", errors="replace")
    if done.returncode != 0:
        raise repo.ToolError(f"the kit could not be taken:\n{done.stdout}{done.stderr}")
    return out


def main(argv):
    parser = argparse.ArgumentParser(prog="gallery_addon", description="Makes the gallery an addon of its own.")
    parser.add_argument("folder", help="an empty folder, or one that is not there")
    parser.add_argument("--install", action="store_true", help="copy it in the AddOns folder of the game")
    parser.add_argument("--addons", help="the AddOns folder, in place of the one of tools/local.ini")
    options = parser.parse_args(argv)
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    try:
        addons = ""
        if options.install:     # asked before anything is made
            addons = (options.addons or repo.local_value(repo.KIT, "paths", "addons")).strip().strip('"')
            if not addons or "<" in addons or not os.path.isdir(addons):
                raise repo.ToolError("the AddOns folder of the game is not known: `addons` of [paths] in tools/local.ini, or --addons")
        out = make(options.folder)
        print(f"the gallery is in {out}, with the local kit ({version()})")
        if options.install:
            installed, _ = install_addon.install(out, os.path.abspath(addons))
            for target in installed:
                print(f"installed {target}")
            # the safe way for files the client has not seen (Gallery/README.md, "In the game")
            print("Close the game if it is open and start it again: it is the safe way for new files. Then /kitg help.")
    except (repo.ToolError, kit.KitError, OSError, shutil.Error) as e:
        print(f"gallery_addon: {e}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
